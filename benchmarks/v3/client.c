#include <stdio.h>
unsigned lookup(unsigned);
int main(int argc, char **argv) {
  unsigned state = argc == 1 ? 7937 : 397;
  const unsigned count = argc == 1 ? 1048576u : 262144u;
  for (unsigned i = 0; i < count; ++i)
    state = lookup(state ^ i);
  printf("%08x\n", state);
  return 0;
}
