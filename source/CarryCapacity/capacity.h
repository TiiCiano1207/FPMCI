#pragma once
#include <cstdint>
#include <limits>
#include <optional>

namespace carry_capacity {
struct Counts {
    int32_t maximum;
    int32_t remaining;
};

inline std::optional<Counts> enlarge(Counts current, int multiplierNumerator) {
    if (current.maximum <= 0 || current.remaining < 0 || current.remaining > current.maximum) {
        return std::nullopt;
    }
    const int64_t maximum = (int64_t{current.maximum} * multiplierNumerator + 1) / 2;
    if (maximum > std::numeric_limits<int32_t>::max()) return std::nullopt;

    // Add the extra capacity while preserving rounds used before this update.
    const auto expanded = static_cast<int32_t>(maximum);
    return Counts{expanded, expanded - (current.maximum - current.remaining)};
}
}
