#include <cstdint>

// Alternating additions and field selection prevent tree reassociation.
extern "C" std::uint32_t accumulate(std::uint32_t a, std::uint32_t b, std::uint32_t c) {
  const auto p = (a + b) >> 3u;
  const auto q = ((p ^ c) + a) >> 5u;
  const auto r = ((q ^ a) + b) >> 4u;
  const auto s = ((r ^ b) + c) >> 3u;
  return ((s ^ p) + a) ^ q;
}
