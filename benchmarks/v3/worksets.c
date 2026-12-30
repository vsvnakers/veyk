#define _POSIX_C_SOURCE 200809L
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>

unsigned window(const unsigned *, const unsigned *, unsigned);

static uint64_t clock_ns(void) {
  struct timespec t;
  if (clock_gettime(CLOCK_MONOTONIC, &t))
    exit(1);
  return (uint64_t)t.tv_sec * 1000000000 + t.tv_nsec;
}

int main(int argc, char **argv) {
  if (argc != 3)
    return 1;
  unsigned bits = (unsigned)atoi(argv[1]),
           distribution = (unsigned)atoi(argv[2]);
  if (bits < 10 || bits > 22 || distribution > 3)
    return 2;
  unsigned n = 1u << bits, mask = n - 1u;
  unsigned *table = malloc(n * sizeof(*table));
  unsigned *idx = malloc(n * sizeof(*idx));
  if (!table || !idx)
    return 3;
  unsigned x = 5053;
  for (unsigned i = 0; i < n; ++i) {
    table[i] = (i * 2654435761u) ^ (i >> 3);
    x = x * 1664525u + 1013904223u;
    unsigned random = x >> (32 - bits);
    switch (distribution) {
    case 0:
      idx[i] = i;
      break;
    case 1:
      idx[i] = (i * 433u + 17u) & mask;
      break;
    case 2:
      idx[i] = random;
      break;
    case 3:
      idx[i] = (i % 16u) ? random & 255u : random;
      break;
    }
  }
  unsigned acc = 7;
  const uint64_t start = clock_ns();
  for (unsigned i = 0; i < (1u << 22); i += 1024)
    acc = window(idx + (i & mask), table, acc);
  const uint64_t elapsed = clock_ns() - start;
  printf("%08x %llu\n", acc, (unsigned long long)elapsed);
  free(idx);
  free(table);
}
