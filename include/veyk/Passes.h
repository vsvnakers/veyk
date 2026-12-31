#pragma once

#include <array>
#include <string_view>

namespace veyk {
// The first nine names are the stable V2 comparison group.
inline constexpr std::array<std::string_view, 24> passes{
    "ssa",        "fold",     "algebra",     "cfg",      "cse",
    "load",       "dce",      "licm",        "reduce",   "mem",
    "unroll",     "fuse",     "interchange", "tile",     "inline",
    "specialize", "loadlicm", "ring",        "stencil",  "gather",
    "coldsize",   "prefix",   "hotinline",   "hotlayout"};
inline constexpr unsigned v41Count = 21;
inline constexpr unsigned v4Count = 19;
inline constexpr unsigned v3Count = 17;
inline constexpr unsigned v2Count = 9;
} // namespace veyk
