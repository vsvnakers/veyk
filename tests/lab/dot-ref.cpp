#include <cstdint>
#include <iostream>

extern "C" std::uint32_t dot8(std::uint64_t, std::uint64_t);
int main() {
  std::uint64_t a, b;
  while (std::cin >> std::hex >> a >> b)
    std::cout << std::hex << dot8(a, b) << '\n';
}
