#include <stdio.h>

unsigned rotation(const unsigned *, const unsigned *, unsigned, unsigned);

int main(void) {
  unsigned a[1024], b[1024], seed = 17;
  for (unsigned i = 0; i < 1024; ++i) {
    a[i] = seed = 1664525u * seed + 1013904223u;
    b[i] = seed = 1664525u * seed + 1013904223u;
  }
  for (unsigned t = 0; t < 2048; ++t) {
    const unsigned off = t < 1024 ? t : t | 0xfffffc00u;
    unsigned expected = seed ^ off;
    for (unsigned i = 0; i < 1024; ++i) {
      unsigned j = (i + off) & 1023;
#ifdef NEIGHBORS
      expected += a[i] * (b[(j - 1) & 1023] + b[j] + b[(j + 1) & 1023]);
#else
      expected += a[i] * b[j];
#endif
    }
    if (rotation(a, b, off, seed ^ off) != expected) {
      fprintf(stderr, "unexpected rotation at %u\n", off);
      return 1;
    }
  }
}
