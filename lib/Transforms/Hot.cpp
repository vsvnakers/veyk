#include "../CostModel/Growth.h"
#include "Transforms.h"
#include "llvm/Analysis/BlockFrequencyInfo.h"
#include "llvm/Analysis/InlineCost.h"
#include "llvm/Analysis/ProfileSummaryInfo.h"
#include "llvm/Analysis/TargetTransformInfo.h"
#include "llvm/IR/InstIterator.h"
#include "llvm/Transforms/Utils/Cloning.h"
#include <chrono>
using namespace llvm;
namespace veyk {
namespace {
using Clock = std::chrono::steady_clock;
using Durations = DenseMap<Function *, Clock::duration>;
struct Timer {
  Clock::duration *elapsed;
  Clock::time_point start;
  Timer(Durations &times, Function *f, bool timing)
      : elapsed(timing ? &times[f] : nullptr),
        start(timing ? Clock::now() : Clock::time_point{}) {}
  ~Timer() {
    if (elapsed)
      *elapsed += Clock::now() - start;
  }
};

void logResult(Function &f, StringRef pass, Result r, const Durations &times) {
  if (times.count(&f))
    report(
        f, pass, r,
        std::chrono::duration_cast<std::chrono::microseconds>(times.lookup(&f))
            .count());
}
bool eligible(Function &f) {
  auto count = f.getEntryCount();
  return count && !count->isSynthetic() && count->getCount() &&
         !f.hasOptSize() && !f.hasOptNone() &&
         !f.hasFnAttribute(Attribute::Cold) &&
         !f.hasFnAttribute(Attribute::Naked);
}
} // namespace

bool hotInline(Module &m, ModuleAnalysisManager &am) {
  auto &fam = am.getResult<FunctionAnalysisManagerModuleProxy>(m).getManager();
  const auto model = growth();
  Durations times;
  bool timing = setting("VEYK_REPORT") == "1";
  const bool profile = ProfileSummaryInfo(m).hasInstrumentationProfile();
  struct Site {
    WeakTrackingVH inst;
    uint64_t hits;
    unsigned size;
  };
  SmallVector<Site> sites;
  SmallVector<Function *> functions;
  for (auto &f : m) {
    if (f.isDeclaration())
      continue;
    Timer timer(times, &f, timing);
    functions.push_back(&f);
    if (!profile || !model.inlineBudget || !eligible(f))
      continue;
    for (auto &i : instructions(f)) {
      auto *call = dyn_cast<CallInst>(&i);
      if (!call || call->isMustTailCall() || call->isNoInline() ||
          call->hasOperandBundles() || call->isConvergent())
        continue;
      auto *g = call->getCalledFunction();
      if (!g || g == &f || g->isDeclaration() ||
          (!g->hasExactDefinition() && !g->hasLinkOnceODRLinkage() &&
           !g->hasWeakODRLinkage()) ||
          g->isInterposable() || !eligible(*g) || g->isVarArg() ||
          g->hasFnAttribute(Attribute::NoInline) || g->hasPersonalityFn() ||
          call->getCallingConv() != g->getCallingConv() ||
          call->getFunctionType() != g->getFunctionType() ||
          !AttributeFuncs::areInlineCompatible(f, *g) ||
          !fam.getResult<TargetIRAnalysis>(f).areInlineCompatible(&f, g))
        continue;
      auto cost = g->getInstructionCount();
      if (cost > model.maxSite || !cost || !isInlineViable(*g).isSuccess())
        continue;
      auto hits = fam.getResult<BlockFrequencyAnalysis>(f).getBlockProfileCount(
          i.getParent());
      if (!hits || *hits < 1024 || *hits < cost * 8u)
        continue;
      sites.push_back({call, *hits, cost});
    }
  }
  // Spend the shared growth allowance on frequent, cheap sites first.
  llvm::stable_sort(sites, [](const Site &a, const Site &b) {
    return a.hits / a.size > b.hits / b.size;
  });
  unsigned left = model.inlineBudget;
  DenseMap<Function *, Result> results;
  for (auto &site : sites) {
    auto *c = dyn_cast_or_null<CallInst>(site.inst);
    if (!c || !c->getCalledFunction())
      continue;
    auto *caller = c->getFunction(), *g = c->getCalledFunction();
    Timer timer(times, caller, timing);
    unsigned cost = g->getInstructionCount();
    auto &r = results[caller];
    if (cost > left || cost > model.maxSite || r.changed >= 6)
      continue;
    InlineFunctionInfo info;
    if (InlineFunction(*c, info).isSuccess()) {
      left -= cost;
      ++r.changed;
      r.score += cost;
      fam.invalidate(*caller, PreservedAnalyses::none());
    }
  }
  for (auto *f : functions) {
    auto r = results.lookup(f);
    r.reason = !profile              ? "no-profile"
               : !model.inlineBudget ? "growth-budget"
                                     : "no-hot-site";
    logResult(*f, "hotinline", r, times);
  }
  return left != model.inlineBudget;
}

bool hotLayout(Module &m, ModuleAnalysisManager &) {
  Durations times;
  bool timing = setting("VEYK_REPORT") == "1";
  const bool profile = ProfileSummaryInfo(m).hasInstrumentationProfile();
  unsigned left = growth().padding;
  SmallVector<Function *> ranked;
  for (auto &f : m) {
    if (f.isDeclaration())
      continue;
    Timer timer(times, &f, timing);
    if (profile && left && eligible(f) && !f.hasSection() &&
        f.getEntryCount()->getCount() >= 1024)
      ranked.push_back(&f);
    else
      logResult(f, "hotlayout",
                {0, !profile ? "no-profile"
                    : !left  ? "growth-budget"
                             : "not-hot"},
                times);
  }
  llvm::stable_sort(ranked, [](Function *a, Function *b) {
    return a->getEntryCount()->getCount() > b->getEntryCount()->getCount();
  });
  // COMDATs may be aligned, but their final placement belongs to the linker.
  bool changed = false;
  for (auto *f : ranked) {
    Result r{0, "fixed-layout"};
    {
      Timer timer(times, f, timing);
      auto &fs = m.getFunctionList();
      if (!f->hasComdat()) {
        fs.splice(fs.end(), fs, f->getIterator());
        r.changed = 1;
      }
      if (left >= 31 && f->getAlign().valueOrOne() < Align(32)) {
        f->setAlignment(Align(32));
        left -= 31;
        r.changed = 1;
        r.score = 31;
      }
    }
    changed |= r.changed != 0;
    logResult(*f, "hotlayout", r, times);
  }
  return changed;
}
} // namespace veyk
