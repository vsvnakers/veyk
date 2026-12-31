#pragma once
#include "llvm/ADT/StringRef.h"
#include <array>

namespace veyk {
struct LoopFacts {
  unsigned trips, terms, depth, body, registers, live, loads;
  bool indirect, vector, scalarRV, aarch64;
};
struct Decision {
  llvm::StringRef choice = "keep";
  const char *reason = "no-benefit";
  unsigned lanes = 1;
  int score = 0;
  // Relative units for keep, late, pair and full. They are not measured cycles.
  std::array<int, 4> costs{};
};
Decision choose(const LoopFacts &facts, llvm::StringRef policy);
} // namespace veyk
