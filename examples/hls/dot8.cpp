#include <cstdint>

extern "C" std::uint32_t dot8(std::uint64_t a, std::uint64_t b) {
  std::uint32_t sum = 0;
  for (unsigned i = 0; i < 8; ++i) {
    const auto x = static_cast<std::uint32_t>((a >> (8u * i)) & 255u);
    const auto y = static_cast<std::uint32_t>((b >> (8u * i)) & 255u);
    sum += x * y;
  }
  return sum;
}
