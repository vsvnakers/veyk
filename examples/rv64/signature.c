#include "uart.h"

static volatile unsigned seed = 17;
static volatile unsigned result;

int main(void) {
  if (result != 0)
    return 1;
  unsigned value = seed;
  for (unsigned i = 0; i < 100; ++i)
    value = value * 33u + i;
  result = value;
  print_signature(result);
  return result != 0xdc39d867u;
}
