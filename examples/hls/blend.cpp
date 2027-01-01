#include <cstdint>

// Reconvergent edges with unequal depths. The low byte bypasses both products.
extern "C" std::uint32_t blend(std::uint32_t a, std::uint32_t b, std::uint32_t c) {
  const auto x = a & 255u;
  const auto y = b & 255u;
  const auto z = c & 255u;
  const auto p = x * y;
  const auto q = ((p >> 4u) & 255u) * z;
  return ((p + q) ^ (z << 5u)) + x;
}
