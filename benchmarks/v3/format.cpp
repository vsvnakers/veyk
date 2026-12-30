#include <fmt/format.h>
#include <cstdio>

int main() {
  unsigned code = 17;
  for (unsigned i = 0; i < 100000; ++i) {
    auto text = fmt::format("{}:{:08x}\n", i, i * 2654435761u);
    for (unsigned char c : text)
      code = code * 33u + c;
  }
  std::printf("%08x\n", code);
}
