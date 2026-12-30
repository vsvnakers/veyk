// Diagnostic workload for front-end IR. The local constants and repeated
// expressions test interactions between SSA, folding, CFG and CSE.
#ifdef BARE
#include "uart.h"
#else
#include <stdio.h>
#endif
_Static_assert(sizeof(unsigned) == 4, "32-bit unsigned required");
static volatile unsigned seed = 17;

__attribute__((noinline)) unsigned mix(unsigned x, unsigned salt) {
  unsigned tag = 7u;
  for (unsigned i = 0; i < 1048576; ++i) {
    unsigned a = (x ^ i) * 9u;
    unsigned b = (x ^ i) * 9u;
    unsigned unused = b + salt;
    (void)unused;
    if (tag == 7u) {
      x = (a + b) ^ (salt * 13u);
      x = (x >> 3) | (x << 29);
      if (x & 1u)
        x += salt * 8u;
    } else {
      x = 0;
    }
  }
  return x;
}

int main(void) {
  unsigned state = seed;
  unsigned result = mix(state, state + 3);
#ifdef BARE
  print_signature(result);
#else
  printf("%08x\n", result);
#endif
  return 0;
}
