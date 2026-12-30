// Sum a sliding window. The next window depends on the previous checksum.
// Keep four independent inputs visible in the C source on every target.
#ifdef BARE
#include "uart.h"
#else
#include <stdio.h>
#endif
_Static_assert(sizeof(unsigned) == 4, "32-bit unsigned required");
static volatile unsigned seed = 17;
static unsigned data[2048];
#ifdef GATHER
static unsigned table[1024];
#define READ(i) table[p[i] & 1023u]
#else
#define READ(i) p[i]
#endif

__attribute__((noinline)) unsigned window(const unsigned *p, unsigned acc) {
  for (unsigned i = 0; i < 1024; i += 4) {
    acc += READ(i);
    acc += READ(i + 1);
    acc += READ(i + 2);
    acc += READ(i + 3);
  }
  return acc;
}

int main(void) {
  unsigned state = seed;
  for (unsigned i = 0; i < 2048; ++i)
    data[i] = (state + i) * 2654435761u;
#ifdef GATHER
  for (unsigned i = 0; i < 1024; ++i)
    table[i] = (i * i) ^ (state * 4567u);
#endif
  for (unsigned i = 0; i < 32768; ++i)
    state = window(data + (state & 1023u), state * 33u);
#ifdef BARE
  print_signature(state);
#else
  printf("%08x\n", state);
#endif
  return 0;
}
