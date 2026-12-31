#include <cstdio>
#include <fmt/format.h>

int main() {
  unsigned hash = 43;
  for (int i = -30000; i < 30000; ++i) {
    auto row = fmt::format("{:>7} {:+010d} {:06o}\n", i < 0 ? "debit" : "credit",
                           i * 137, (unsigned)(i + 30000));
    for (unsigned char c : row)
      hash = hash * 33 + c;
  }
  std::printf("%08x\n", hash);
}
