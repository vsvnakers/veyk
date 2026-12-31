#include "Transforms.h"
#include "llvm/Analysis/BlockFrequencyInfo.h"
#include "llvm/Analysis/InlineCost.h"
#include "llvm/Analysis/ProfileSummaryInfo.h"
#include "llvm/IR/Constants.h"
#include "llvm/IR/InstIterator.h"
#include "llvm/IR/Instructions.h"
#include "llvm/Transforms/Utils/Cloning.h"
#include <chrono>

using namespace llvm;
namespace veyk {
namespace {
// Restrict cloning and early inlining to small, non-interposable, direct
// leaves.
bool eligible(CallInst &call, Function &caller) {
  auto *fn = call.getCalledFunction();
  if (!fn || fn == &caller || fn->isDeclaration() || !fn->hasLocalLinkage() ||
      fn->isVarArg() || fn->hasAddressTaken() || fn->hasPersonalityFn() ||
      fn->hasComdat() || fn->hasOptNone() || fn->hasOptSize() ||
      fn->hasFnAttribute(Attribute::NoInline) ||
      fn->hasFnAttribute(Attribute::Naked) || call.isNoInline() ||
      call.isMustTailCall() || call.hasOperandBundles() ||
      fn->getCallingConv() != call.getCallingConv() ||
      call.getFunctionType() != fn->getFunctionType() ||
      !AttributeFuncs::areInlineCompatible(caller, *fn) || fn->size() > 4 ||
      fn->getInstructionCount() > 32)
    return false;
  for (auto &i : instructions(*fn))
    if (isa<CallBase, IndirectBrInst, AllocaInst>(i) ||
        i.getParent()->hasAddressTaken())
      return false;
  return isInlineViable(*fn).isSuccess();
}
} // namespace
// Use only actual instrumentation counts. A zero-count sample profile or
// missing profile is insufficient evidence for changing the size policy.
Result coldSize(Function &f, FunctionAnalysisManager &) {
  auto count = f.getEntryCount();
  if (!count || count->isSynthetic() || count->getCount() ||
      !ProfileSummaryInfo(*f.getParent()).hasInstrumentationProfile())
    return {0, "no-zero-profile"};
  if (f.hasOptSize() || f.hasOptNone() || f.hasFnAttribute(Attribute::Hot) ||
      f.hasFnAttribute(Attribute::AlwaysInline) ||
      f.hasFnAttribute(Attribute::Naked) || f.getInstructionCount() < 16)
    return {0, "size-or-explicit-policy"};
  f.addFnAttr(Attribute::OptimizeForSize);
  f.addFnAttr(Attribute::MinSize);
  return {1, "profile-cold"};
}

bool interprocedural(Module &m, ModuleAnalysisManager &am, bool specialize) {
  using Clock = std::chrono::steady_clock;
  auto &fam = am.getResult<FunctionAnalysisManagerModuleProxy>(m).getManager();
  SmallVector<Function *> originals;
  for (auto &f : m)
    if (!f.isDeclaration())
      originals.push_back(&f);
  unsigned budget = 256;
  bool any = false;
  for (auto *f : originals) {
    const bool timing = setting("VEYK_REPORT") == "1";
    auto start = timing ? Clock::now() : Clock::time_point{};
    Result result;
    if (f->hasOptNone() || f->hasOptSize() ||
        f->hasFnAttribute(Attribute::Cold))
      result.reason = "cold-or-size";
    else if (budget == 0)
      result.reason = "module-budget";
    else {
      // Collect counts before mutating the caller's CFG. Never run analysis
      // queries against the previous CFG after a successful inline.
      SmallVector<std::pair<CallInst *, bool>> sites;
      auto entry = f->getEntryCount();
      for (auto &inst : instructions(*f)) {
        auto *call = dyn_cast<CallInst>(&inst);
        if (!call || !eligible(*call, *f))
          continue;
        bool hot = false;
        if (entry) {
          auto hits =
              fam.getResult<BlockFrequencyAnalysis>(*f).getBlockProfileCount(
                  inst.getParent());
          if (hits && !*hits) {
            result.reason = "profile-cold";
            continue;
          }
          hot = hits && *hits >= entry->getCount() && *hits >= 16;
        }
        sites.emplace_back(call, hot);
        if (sites.size() >= 16)
          break;
      }
      for (auto [call, hot] : sites) {
        auto *fn = call->getCalledFunction();
        unsigned cost = fn->getInstructionCount();
        if (cost > budget || cost > (hot ? 32u : 16u) || result.changed >= 4)
          continue;
        if (specialize) {
          if (fn->hasOneUse() || fn->getSubprogram())
            continue;
          unsigned index = 0;
          for (; index < fn->arg_size(); ++index)
            if (isa<ConstantInt>(call->getArgOperand(index)) &&
                !fn->getArg(index)->use_empty())
              break;
          if (index == fn->arg_size())
            continue;
          ValueToValueMapTy mapping;
          auto *copy = CloneFunction(fn, mapping);
          copy->setName(fn->getName() + ".veyk.const");
          copy->getArg(index)->replaceAllUsesWith(call->getArgOperand(index));
          call->setCalledFunction(copy);
        } else {
          InlineFunctionInfo info;
          if (!InlineFunction(*call, info).isSuccess())
            continue;
        }
        budget -= cost;
        ++result.changed;
        any = true;
      }
      if (result.changed)
        fam.invalidate(*f, PreservedAnalyses::none());
    }
    if (timing)
      report(*f, specialize ? "specialize" : "inline", result,
             std::chrono::duration_cast<std::chrono::microseconds>(
                 Clock::now() - start)
                 .count());
  }
  return any;
}
} // namespace veyk
