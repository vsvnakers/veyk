#pragma once

#include <array>
#include <string_view>

namespace veyk {
// This is the execution order. Names are shared by the driver and the plugin.
inline constexpr std::array<std::string_view, 9> passes{
    "ssa", "fold", "algebra", "cfg", "cse", "load", "dce", "licm", "reduce"};
} // namespace veyk
