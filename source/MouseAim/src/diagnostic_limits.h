#pragma once
#include <cstdio>

namespace diagnostic_limits {
inline constexpr unsigned long text_part_bytes = 1024 * 1024;
inline constexpr long long csv_file_bytes = 4 * 1024 * 1024;

inline bool csv_has_room(FILE* file, long long max_row_bytes) {
    const auto bytes = _ftelli64(file);
    return bytes >= 0 && bytes <= csv_file_bytes - max_row_bytes;
}
}
