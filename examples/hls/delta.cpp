#include <cstdint>

extern "C" std::uint32_t delta(std::uint32_t a, std::uint32_t b) {
  const auto span = (a - b) ^ (b >> 3u);
  const auto low = span & 65535u;
  return (low + (a | b)) ^ (span + (low << 3u));
}
