#include <cstdint>

// Four dependent fixed-point gains. Retain a side input for the final sum.
extern "C" std::uint32_t cascade(std::uint32_t a, std::uint32_t gains) {
  const auto x = a & 255u;
  const auto p = (x * (gains & 255u)) >> 8u;
  const auto q = (p * ((gains >> 8u) & 255u)) >> 8u;
  const auto r = (q * ((gains >> 16u) & 255u)) >> 8u;
  return r * (gains >> 24u) + x;
}
