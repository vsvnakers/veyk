#pragma once
#include "../Transforms/Transforms.h"
#include <cstdint>

namespace veyk {
// Charge a fixed setup allowance for prefix construction and a per-element
// cost for two loads, a dependent add and a store. Costs are relative work
// units, not predicted CPU cycles.
struct Growth {
  unsigned stackBytes, inlineBudget, maxSite, padding, margin;
  bool prefixProfitable(unsigned n, unsigned length, unsigned queries) const {
    if (4 * (length + 1) > stackBytes || queries < 2)
      return false;
    uint64_t prior = uint64_t(n) * queries;
    uint64_t projected = 64 + 3 * length + uint64_t(queries) * 3;
    return prior >= margin * projected;
  }
};

inline Growth growth() {
  auto config = setting("VEYK_PIPELINE");
  if (config.contains("cost-size"))
    return {0, 0, 0, 0, 4};
  if (config.contains("cost-speed"))
    return {32768, 5000, 700, 2048, 2};
  return {16384, 1800, 380, 512, 4};
}
} // namespace veyk
