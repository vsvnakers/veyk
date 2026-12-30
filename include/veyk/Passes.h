#pragma once

#include <array>
#include <string_view>

namespace veyk {
// The first nine names are the stable V2 comparison group.
inline constexpr std::array<std::string_view, 17> passes{
    "ssa",         "fold", "algebra", "cfg",        "cse",     "load",
    "dce",         "licm", "reduce",  "mem",        "unroll",  "fuse",
    "interchange", "tile", "inline",  "specialize", "loadlicm"};
inline constexpr unsigned v2Count = 9;
} // namespace veyk
