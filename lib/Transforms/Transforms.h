#pragma once
#include "llvm/IR/PassManager.h"

namespace veyk {
struct Result {
  unsigned changed = 0;
  const char *reason = "no-match";
  unsigned trips = 0;
  unsigned lanes = 0;
  int score = 0;
  bool invalidate = false;
  unsigned width = 0, offsetMask = 0, slotMask = 0, dataSize = 0, tableSize = 0;
  unsigned coldSites = 0, pressureSites = 0, preferred = 0;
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
Result loadHoist(llvm::Function &, llvm::FunctionAnalysisManager &);
Result memory(llvm::Function &, llvm::FunctionAnalysisManager &);
Result unroll(llvm::Function &, llvm::FunctionAnalysisManager &);
Result fuse(llvm::Function &, llvm::FunctionAnalysisManager &);
Result interchange(llvm::Function &, llvm::FunctionAnalysisManager &);
Result ring(llvm::Function &, llvm::FunctionAnalysisManager &);
Result stencil(llvm::Function &, llvm::FunctionAnalysisManager &);
Result gather(llvm::Function &, llvm::FunctionAnalysisManager &);
Result coldSize(llvm::Function &, llvm::FunctionAnalysisManager &);
Result tile(llvm::Function &, llvm::FunctionAnalysisManager &);
bool prefix(llvm::Module &, llvm::ModuleAnalysisManager &);
bool markOrigin(llvm::Module &, llvm::ModuleAnalysisManager &);
bool contextProfile(llvm::Module &, llvm::ModuleAnalysisManager &);
bool contextInline(llvm::Module &, llvm::ModuleAnalysisManager &);
bool edgeProfile(llvm::Module &, llvm::ModuleAnalysisManager &);
bool edgeInline(llvm::Module &, llvm::ModuleAnalysisManager &);
bool edgeLayout(llvm::Module &, llvm::ModuleAnalysisManager &);
bool dispatchInline(llvm::Module &, llvm::ModuleAnalysisManager &);
bool scratchInline(llvm::Module &, llvm::ModuleAnalysisManager &);
bool revisitInline(llvm::Module &, llvm::ModuleAnalysisManager &);
bool hotInline(llvm::Module &, llvm::ModuleAnalysisManager &);
bool hotLayout(llvm::Module &, llvm::ModuleAnalysisManager &);
bool interprocedural(llvm::Module &, llvm::ModuleAnalysisManager &,
                     bool specialize);
llvm::StringRef setting(const char *key);
void report(llvm::Function &f, llvm::StringRef name, Result r, int64_t micros);
} // namespace veyk
