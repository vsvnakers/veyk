// Same arithmetic on the native and bare-metal paths. All wraparound is
// unsigned.
#ifdef BARE
#include "uart.h"
#else
#include <stdio.h>
#endif

_Static_assert(sizeof(unsigned) == 4, "32-bit unsigned required");
static volatile unsigned seed = 17;
static unsigned a[1024], b[1024];

static unsigned compute(unsigned state) {
  for (unsigned i = 0; i < 1024; ++i) {
    a[i] = (state + 37u * i) % 251u;
    b[i] = (state + 61u * i) % 241u;
  }
  for (unsigned round = 0; round < 1024; ++round) {
    unsigned sum = 0;
    const unsigned offset = state & 1023u;
    for (unsigned i = 0; i < 1024; ++i) {
      const unsigned j = (i + offset) & 1023u;
#if CASE == 1
      sum += a[i] * b[j];
#elif CASE == 2
      if (a[i] > b[j])
        sum += a[i] - b[j];
      else
        sum += 3u * (b[j] - a[i]);
#elif CASE == 3
      sum += a[i] * (b[(j + 1023u) & 1023u] + 2u * b[j] + b[(j + 1u) & 1023u]);
#else
#error Select CASE=1, 2 or 3
#endif
    }
    state = state * 33u + sum;
  }
  return state;
}

int main(void) {
  const unsigned result = compute(seed);
#ifdef BARE
  print_signature(result);
#else
  printf("%08x\n", result);
#endif
  return 0;
}
