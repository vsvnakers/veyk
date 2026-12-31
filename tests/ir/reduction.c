// Exercise four indirect loads and a nonzero initial sum with unsigned
// wraparound.
#include <stdio.h>

__attribute__((noinline)) unsigned window(const unsigned *indices,
                                          const unsigned *table, unsigned sum) {
  for (unsigned i = 0; i < 128; i += 4) {
    sum += table[indices[i]];
    sum += table[indices[i + 1]];
    sum += table[indices[i + 2]];
    sum += table[indices[i + 3]];
  }
  return sum;
}

int main(void) {
  unsigned indices[128];
  const unsigned table[] = {0u, 19u, 0xffffffffu, 42u, 0x80000000u};
  for (unsigned i = 0; i < 128; ++i)
    indices[i] = (i * 3u + 1u) % 5u;
  printf("%u\n", window(indices, table, 17u));
  return 0;
}
