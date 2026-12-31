#include <stdio.h>

void fuse_yes(unsigned *, unsigned *);
void fuse_no(unsigned *);
void interchange_yes(unsigned (*)[64], unsigned (*)[64]);
void tile_yes(unsigned *, const unsigned *);
void tile_no(unsigned *, const unsigned *);
unsigned unroll_yes(unsigned);
unsigned unroll_no(unsigned);

int main(void) {
  static unsigned a[64][64], b[64][64], x[4096], y[4096];
  unsigned state = 7;
  for (unsigned i = 0; i < 4096; i++) {
    b[i / 64][i % 64] = x[i] = i;
    y[i] = (i + 13) * 611;
  }
  fuse_yes(x, y);
  fuse_no(x);
  for (unsigned i = 0; i < 64; i++)
    state = state * 33 + (x[i] ^ y[i]);
  interchange_yes(a, b);
  tile_yes(x, y);
  for (unsigned i = 0; i < 4096; i++) {
    if (a[i / 64][i % 64] != i + 1 || x[i] != y[(i % 64) * 64 + i / 64] + 1)
      return 1;
    state = state * 33 + x[i];
  }
  tile_no(x, x);
  for (unsigned i = 0; i < 4096; i++)
    state = unroll_no(state) ^ unroll_yes(x[i]);
  printf("%08x\n", state);
}
