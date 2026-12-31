#include <stdio.h>

static volatile unsigned seed = 0x843ad0f1u;
static volatile unsigned observed;

// p and q deliberately alias on some calls.
__attribute__((noinline)) static unsigned step(unsigned *p, unsigned *q,
                                               unsigned x) {
  *p = x;
  *q = x * 9u;
  unsigned a = *p;
  if (a & 8u)
    a = (a + x) ^ (x >> 3);
  else
    a = (a - x) | 1u;
  observed = a;
  return observed + *q;
}

int main(void) {
  unsigned data[64];
  unsigned x = seed;
  for (unsigned i = 0; i < 64; ++i)
    data[i] = x += 0x9e3779b9u;
  for (unsigned i = 0; i < 4096; ++i) {
    x = x * 1664525u + 1013904223u;
    x = step(data + (x & 63u), data + (i & 63u), x);
    for (unsigned j = 0; j < 64; j += 2) {
      x += data[j];
      x += data[j + 1];
    }
    printf("%08x\n", x);
  }
  return 0;
}
