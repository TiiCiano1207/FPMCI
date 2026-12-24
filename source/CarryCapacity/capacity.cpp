#define WIN32_LEAN_AND_MEAN
#define NOMINMAX
#include <windows.h>
#include <cmath>
#include <cstring>
#include "capacity.h"
#include "../MouseAim/src/lua_bridge.h"

namespace {
using carry_capacity::Counts;

constexpr uintptr_t AircraftOffset = 0x2d0;
constexpr uintptr_t WeaponManagerOffset = 0x2e0;
constexpr uintptr_t EquippedWeaponsOffset = 0x2e8;
constexpr uintptr_t MaximumFlaresOffset = 0x27c;
constexpr uintptr_t RemainingFlaresOffset = 0xc4;
constexpr uintptr_t ConfigsOffset = 0x28;
constexpr uintptr_t ConfigStride = 0xa0;
constexpr uintptr_t WeaponCountsOffset = 0x08;
constexpr uintptr_t WeaponDefaultOffset = 0x40;
constexpr uintptr_t WeaponIdOffset = 0x2b1;
constexpr int MaxConfigs = 16;

bool accessible(uintptr_t address, size_t size, bool write = false) {
    MEMORY_BASIC_INFORMATION region{};
    if (!VirtualQuery(reinterpret_cast<const void*>(address), &region, sizeof region) ||
        region.State != MEM_COMMIT || (region.Protect & PAGE_GUARD)) return false;
    const auto start = reinterpret_cast<uintptr_t>(region.BaseAddress);
    if (address < start || size > region.RegionSize ||
        address - start > region.RegionSize - size) return false;

    const DWORD protection = region.Protect & 0xff;
    const bool writable = protection == PAGE_READWRITE || protection == PAGE_WRITECOPY ||
                          protection == PAGE_EXECUTE_READWRITE || protection == PAGE_EXECUTE_WRITECOPY;
    return writable || (!write && (protection == PAGE_READONLY || protection == PAGE_EXECUTE_READ));
}

template <typename T>
bool copy_from(uintptr_t address, T& value) {
    if (!accessible(address, sizeof(T))) return false;
    std::memcpy(&value, reinterpret_cast<const void*>(address), sizeof(T));
    return true;
}

bool pointer_equals(uintptr_t field, uintptr_t expected) {
    uintptr_t actual = 0;
    return copy_from(field, actual) && actual == expected;
}

template <size_t N>
bool matches(uintptr_t image, uintptr_t rva, const char (&bytes)[N]) {
    const auto address = image + rva;
    return accessible(address, N - 1) &&
           std::memcmp(reinterpret_cast<const void*>(address), bytes, N - 1) == 0;
}

bool compatible_game() {
    const auto image = reinterpret_cast<uintptr_t>(GetModuleHandleW(nullptr));
    if (!image) return false;
    // Exact, independently checked sites for the two HUD getters and their
    // capacity/rearm writes. The object layout is accepted only when all four
    // instructions match one reviewed Steam build.
    const auto build_26002268 =
        matches(image, 0x6f9f9f5, "\x48\x8b\x81\xe0\x02\x00\x00\x8b\x88\xc4\x00\x00\x00\x41\x89\x08\xc3") &&
        matches(image, 0x6f9fb10, "\x48\x8b\x95\xe8\x02\x00\x00\x3b\x42\x30\x7d\x14\x48\x8d\x0c\x80\x48\x8b\x42\x28\x48\xc1\xe1\x05\x8b\x4c\x01\x0c") &&
        matches(image, 0x7f51bc6, "\xe8\x85\xfc\xff\xff\x89\x46\x08\x4c\x8d\x76\x08") &&
        matches(image, 0x7f51d3f, "\x48\x8b\x8b\xe0\x02\x00\x00\x8b\x83\x7c\x02\x00\x00\x48\x8b\x5c\x24\x50\x89\x81\xc4\x00\x00\x00");
    const auto build_26581806 =
        matches(image, 0x6fa5be5, "\x48\x8b\x81\xe0\x02\x00\x00\x8b\x88\xc4\x00\x00\x00\x41\x89\x08\xc3") &&
        matches(image, 0x6fa5d00, "\x48\x8b\x95\xe8\x02\x00\x00\x3b\x42\x30\x7d\x14\x48\x8d\x0c\x80\x48\x8b\x42\x28\x48\xc1\xe1\x05\x8b\x4c\x01\x0c") &&
        matches(image, 0x7f6e4a6, "\xe8\x85\xfc\xff\xff\x89\x46\x08\x4c\x8d\x76\x08") &&
        matches(image, 0x7f6e61f, "\x48\x8b\x8b\xe0\x02\x00\x00\x8b\x83\x7c\x02\x00\x00\x48\x8b\x5c\x24\x50\x89\x81\xc4\x00\x00\x00");
    const auto build_27079173_or_27524536 =
        matches(image, 0x6f9ea05, "\x48\x8b\x81\xe0\x02\x00\x00\x8b\x88\xc4\x00\x00\x00\x41\x89\x08\xc3") &&
        matches(image, 0x6f9eb20, "\x48\x8b\x95\xe8\x02\x00\x00\x3b\x42\x30\x7d\x14\x48\x8d\x0c\x80\x48\x8b\x42\x28\x48\xc1\xe1\x05\x8b\x4c\x01\x0c") &&
        matches(image, 0x7f65316, "\xe8\x85\xfc\xff\xff\x89\x46\x08\x4c\x8d\x76\x08") &&
        matches(image, 0x7f6548f, "\x48\x8b\x8b\xe0\x02\x00\x00\x8b\x83\x7c\x02\x00\x00\x48\x8b\x5c\x24\x50\x89\x81\xc4\x00\x00\x00");
    return build_26002268 || build_26581806 || build_27079173_or_27524536;
}

bool compatible() {
    static const bool supported = compatible_game() && compatible_lua_runtime();
    return supported;
}

struct ConfigArray {
    uintptr_t data;
    int32_t count;
    int32_t reserved;
};
static_assert(sizeof(ConfigArray) == 16 && sizeof(Counts) == 8);

bool integer_in_range(double value, int low, int high) {
    return value >= low && value <= high && value == std::floor(value);
}

int apply(LuaView& lua, uintptr_t maximumAddress, uintptr_t remainingAddress, double hudRemaining,
          uintptr_t identity, double previousIdentity, double previousMaximum, int numerator) {
    Counts current{};
    if (!copy_from(maximumAddress, current.maximum) ||
        !copy_from(remainingAddress, current.remaining) ||
        current.remaining != hudRemaining ||
        (identity == previousIdentity && current.maximum == previousMaximum)) return 0;

    const auto expanded = carry_capacity::enlarge(current, numerator);
    if (!expanded || !accessible(maximumAddress, sizeof(int32_t), true) ||
        !accessible(remainingAddress, sizeof(int32_t), true)) return 0;

    // Called on the game thread after the engine initializes both counters.
    std::memcpy(reinterpret_cast<void*>(maximumAddress), &expanded->maximum, sizeof(int32_t));
    std::memcpy(reinterpret_cast<void*>(remainingAddress), &expanded->remaining, sizeof(int32_t));
    Counts confirmed{};
    if (!copy_from(maximumAddress, confirmed.maximum) || !copy_from(remainingAddress, confirmed.remaining) ||
        confirmed.maximum != expanded->maximum || confirmed.remaining != expanded->remaining) return 0;

    lua.set_number(static_cast<double>(identity));
    lua.set_number(confirmed.maximum);
    lua.set_number(current.maximum);
    lua.set_number(confirmed.remaining);
    return 4;
}
}

extern "C" __declspec(dllexport) int fpmci_capacity_supported(lua_State* state) {
    if (!compatible()) return 0;
    LuaView lua(state);
    lua.set_number(1);
    return 1;
}

extern "C" __declspec(dllexport) int fpmci_capacity_flare(lua_State* state) {
    if (!compatible()) return 0;
    LuaView lua(state);
    double args[6]{};
    if (!read_numbers(lua, args)) return 0;
    const auto [activatorArg, aircraftArg, managerArg, hudRemaining, previousIdentity, previousMaximum] = args;
    if (!live_pointer_number(activatorArg) || !live_pointer_number(aircraftArg) ||
        !live_pointer_number(managerArg)) return 0;
    const auto activator = static_cast<uintptr_t>(activatorArg);
    const auto manager = static_cast<uintptr_t>(managerArg);
    if (!pointer_equals(activator + AircraftOffset, static_cast<uintptr_t>(aircraftArg)) ||
        !pointer_equals(activator + WeaponManagerOffset, manager)) return 0;
    return apply(lua, activator + MaximumFlaresOffset, manager + RemainingFlaresOffset, hudRemaining,
                 manager, previousIdentity, previousMaximum, 4);
}

extern "C" __declspec(dllexport) int fpmci_capacity_weapon(lua_State* state) {
    if (!compatible()) return 0;
    LuaView lua(state);
    double args[10]{};
    if (!read_numbers(lua, args)) return 0;
    const auto [activatorArg, aircraftArg, equipmentArg, total, index, weaponDefault, weaponId,
                hudRemaining, previousIdentity, previousMaximum] = args;
    if (!live_pointer_number(activatorArg) || !live_pointer_number(aircraftArg) ||
        !live_pointer_number(equipmentArg) || !live_pointer_number(weaponDefault) ||
        !integer_in_range(total, 1, MaxConfigs) || !integer_in_range(index, 0, static_cast<int>(total) - 1) ||
        !integer_in_range(weaponId, 3, 255)) return 0;

    const auto activator = static_cast<uintptr_t>(activatorArg);
    const auto equipment = static_cast<uintptr_t>(equipmentArg);
    ConfigArray configs{};
    if (!pointer_equals(activator + AircraftOffset, static_cast<uintptr_t>(aircraftArg)) ||
        !pointer_equals(activator + EquippedWeaponsOffset, equipment) ||
        !copy_from(equipment + ConfigsOffset, configs) || configs.count != total ||
        configs.reserved < configs.count || !live_pointer_number(static_cast<double>(configs.data))) return 0;

    const auto row = configs.data + static_cast<uintptr_t>(index) * ConfigStride;
    uint8_t id = 0;
    if (!pointer_equals(row + WeaponDefaultOffset, static_cast<uintptr_t>(weaponDefault)) ||
        !copy_from(static_cast<uintptr_t>(weaponDefault) + WeaponIdOffset, id) || id != weaponId) return 0;

    const auto maximum = row + WeaponCountsOffset;
    return apply(lua, maximum, maximum + sizeof(int32_t), hudRemaining,
                 row, previousIdentity, previousMaximum, 3);
}
