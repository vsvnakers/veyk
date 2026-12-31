#include "Reduction.h"
#include <algorithm>

namespace veyk {
Decision choose(const LoopFacts &f, llvm::StringRef policy) {
  Decision d;
  const unsigned t = std::min(4096u, f.trips);
  // Estimate the recurrence, load issue and integer issue bounds separately.
  // Cost units are quarter issue slots. Extra accumulators increase live
  // ranges.
  const unsigned issue = f.scalarRV ? 1 : 2;
  const unsigned floor = std::max(4 * f.loads / issue, 4 * f.terms / issue);
  const auto cost = [&](unsigned lanes, unsigned recurrence, unsigned tail) {
    const unsigned demand = f.live + lanes - 1;
    const unsigned spills = demand > f.registers ? demand - f.registers : 0;
    return int(t * (std::max(floor, 4 * recurrence) + tail + spills * 12) +
               (lanes - 1) * 12);
  };
  const unsigned delay = f.indirect ? 3 : 1;
  // If scalar load issue already dominates the recurrence, do not credit
  // extra lanes with hiding more latency than our target model can justify.
  unsigned exposed = f.scalarRV && f.loads >= f.depth ? 0 : delay;
  d.costs = {cost(1, f.depth, exposed),
             cost(1, 1, delay + (f.terms > 2 ? 1 : 0)),
             cost(2, 1, f.terms > 2 ? delay : 0), cost(f.terms, 1, 0)};
  // The compact policy budgets one accumulator. On AArch64 with
  // independent indirect terms the local tree can overlap the running sum.
  // Charge its inputs to the load floor instead of serializing the full
  // load delay after that floor. Do not grow a second live recurrence.
  const bool compact = policy == "compact";
  if (compact && f.aarch64 && f.indirect && f.depth >= 3 &&
      f.loads >= 2 * f.terms)
    d.costs[1] = cost(1, 1, 0);
  if (!f.trips || f.trips < 8) {
    d.reason = !f.trips ? "unknown-trip-count" : "short-loop";
    return d;
  }
  if (policy == "keep") {
    d.reason = "forced-keep";
    return d;
  }
  unsigned best = 0;
  if (policy == "late" || policy == "pair" || policy == "full") {
    best = policy == "late" ? 1 : policy == "pair" ? 2 : 3;
  } else if (f.body > 48 || (policy != "legacy" && f.live >= f.registers)) {
    d.reason = "register-pressure";
    return d;
  } else if (f.vector) {
    d.reason = "prefer-vector";
    return d;
  } else if (policy == "legacy") {
    best = 3;
  } else {
    // Require a margin over the unmodified pipeline. A small advantage
    // over two lanes does not justify growing a hot loop to four lanes.
    const unsigned count = compact ? 2 : 4;
    for (unsigned i = 1; i != count; ++i)
      if (d.costs[i] * 100 < d.costs[best] * (best ? 92 : 95))
        best = i;
  }
  constexpr const char *names[] = {"keep", "late", "pair", "full"};
  d.choice = names[best];
  d.lanes = best == 3 ? f.terms : best == 2 ? 2 : 1;
  d.score = d.costs[0] - d.costs[best];
  d.reason = best ? "selected" : "no-benefit";
  return d;
}
} // namespace veyk
