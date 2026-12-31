#include <stdio.h>

static unsigned scalar, vector;

void count_elements(unsigned width) {
  if (width == 1)
    ++scalar;
  else
    vector += width;
}

__attribute__((destructor)) static void report(void) {
  fprintf(stderr, "%u %u\n", scalar, vector);
}
