// Link the original kernel.o unchanged. Each invocation prints its signature.
#define _POSIX_C_SOURCE 200809L
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>

extern int __real_main(void);

static int64_t now(clockid_t clock) {
  struct timespec t;
  if (clock_gettime(clock, &t))
    exit(2);
  return (int64_t)t.tv_sec * 1000000000 + t.tv_nsec;
}

int __wrap_main(void) {
  const int64_t wall = now(CLOCK_MONOTONIC);
  const int64_t cpu = now(CLOCK_PROCESS_CPUTIME_ID);
  for (int i = 0; i < BATCH; ++i)
    if (__real_main() != 0)
      return 1;
  const int64_t cpu_time = now(CLOCK_PROCESS_CPUTIME_ID) - cpu;
  const int64_t wall_time = now(CLOCK_MONOTONIC) - wall;
  fprintf(stderr, "%lld %lld\n", (long long)wall_time, (long long)cpu_time);
  return 0;
}
