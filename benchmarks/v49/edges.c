// Link with one instrumented translation unit. Never overwrite a profile.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <inttypes.h>

void __veyk_flush_edges(const char *id, const char *label,
                        const uint64_t *counts, uint64_t n) {
  const char *path = getenv("VEYK_EDGE_OUT");
  FILE *f = path ? fopen(path, "wx") : NULL;
  if (!f || fputs(id, f) == EOF)
    abort();
  for (uint64_t i = 0; i < n; ++i) {
    if (fprintf(f, "%s%" PRIu64 "\n", label, counts[i]) < 0)
      abort();
    label += strlen(label) + 1;
  }
  if (fclose(f))
    abort();
}
