#pragma once

#include "llvm/IR/PassManager.h"

namespace veyk {
struct Result {
  unsigned changed = 0;
  const char *reason = "no-match";
  unsigned trips = 0;
  unsigned lanes = 0;
  int score = 0;
};
using Transform = Result (*)(llvm::Function &, llvm::FunctionAnalysisManager &);
Result promote(llvm::Function &, llvm::FunctionAnalysisManager &);
Result fold(llvm::Function &, llvm::FunctionAnalysisManager &);
Result algebra(llvm::Function &, llvm::FunctionAnalysisManager &);
Result simplifyCFG(llvm::Function &, llvm::FunctionAnalysisManager &);
Result cse(llvm::Function &, llvm::FunctionAnalysisManager &);
Result forward(llvm::Function &, llvm::FunctionAnalysisManager &);
Result dce(llvm::Function &, llvm::FunctionAnalysisManager &);
Result hoist(llvm::Function &, llvm::FunctionAnalysisManager &);
Result reduce(llvm::Function &, llvm::FunctionAnalysisManager &);
} // namespace veyk
