#include <stdint.h>

void fuse_yes(unsigned *restrict a, unsigned *restrict b) {
  for (unsigned i = 0; i < 64; ++i)
    a[i] += 5;
  for (unsigned j = 0; j < 64; ++j)
    b[j] ^= 13;
}

void fuse_no(unsigned *a) {
  for (unsigned i = 0; i < 64; ++i)
    a[i] += 5;
  for (unsigned j = 0; j < 64; ++j)
    a[j] += a[63 - j];
}

void interchange_yes(unsigned (*restrict a)[64], unsigned (*restrict b)[64]) {
  for (uint64_t j = 0; j < 64; ++j)
    for (uint64_t i = 0; i < 64; ++i)
      a[i][j] = b[i][j] + 1;
}

void tile_yes(unsigned *restrict a, const unsigned *restrict b) {
  for (uint64_t i = 0; i < 4096; ++i)
    a[i] = b[(i >> 6) | ((i & 63) << 6)] + 1;
}

void tile_no(unsigned *a, const unsigned *b) {
  for (uint64_t i = 0; i < 4096; ++i)
    a[i] = b[(i >> 6) | ((i & 63) << 6)] + 1;
}

unsigned unroll_yes(unsigned seed) {
  for (unsigned i = 0; i < 64; ++i)
    seed = seed * 13u ^ i;
  return seed;
}

unsigned unroll_no(unsigned seed) {
  for (unsigned i = 0; i < 13; ++i)
    seed = seed * 13u ^ i;
  return seed;
}

void unroll_init(unsigned *a) {
  for (unsigned i = 0; i < 64; ++i)
    a[i] = i * 17u;
}

unsigned unroll_nested(const unsigned *a, unsigned state) {
  for (unsigned i = 0; i < 32; ++i) {
    unsigned sum = 0;
    for (unsigned j = 0; j < 64; ++j)
      sum += a[(j + state) & 255];
    state = state * 17u + sum;
  }
  return state;
}
