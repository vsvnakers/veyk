#include <array>
#include <iostream>
#include <numeric>

int main() {
  constexpr std::array numbers{10, 20, 12};
  constexpr auto answer = std::accumulate(numbers.begin(), numbers.end(), 0);
  static_assert(answer == 42);
  std::cout << "Hello from Veyk! " << answer << '\n';
}
