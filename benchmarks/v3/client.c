#include <stdio.h>
unsigned lookup(unsigned);
int main(int argc, char **argv) {
  unsigned state = argc == 1 ? 7937 : 397;
  for (unsigned i = 0; i < 1048576; ++i)
    state = lookup(state ^ i);
  printf("%08x\n", state);
  return 0;
}
