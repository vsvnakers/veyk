#include <cstdint>

// Four dependent fixed-point gains. Retain a side input for the final sum.
extern "C" std::uint32_t cascade(std::uint32_t a, std::uint32_t gains) {
  const auto x = a & 63u;
  const auto p = (x * (gains & 63u)) >> 6u;
  const auto q = (p * ((gains >> 6u) & 63u)) >> 6u;
  const auto r = (q * ((gains >> 12u) & 63u)) >> 6u;
  return r * ((gains >> 18u) & 63u) + x;
}
