#include "../CostModel/Growth.h"
#include "Transforms.h"
#include "llvm/ADT/SmallPtrSet.h"
#include "llvm/Analysis/BlockFrequencyInfo.h"
#include "llvm/Analysis/InlineCost.h"
#include "llvm/Analysis/LoopInfo.h"
#include "llvm/Analysis/ProfileSummaryInfo.h"
#include "llvm/Analysis/TargetTransformInfo.h"
#include "llvm/Analysis/ValueTracking.h"
#include "llvm/IR/IRBuilder.h"
#include "llvm/IR/InstIterator.h"
#include "llvm/IR/MDBuilder.h"
#include "llvm/IR/ProfDataUtils.h"
#include "llvm/Transforms/InstCombine/InstCombine.h"
#include "llvm/Transforms/Scalar/SROA.h"
#include "llvm/Transforms/Scalar/SimplifyCFG.h"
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
// Estimate scalar pressure within each basic block. Seed the live set
// with escaping definitions, then walk backwards to the call or peak.
unsigned liveValues(BasicBlock &bb, Instruction *site = nullptr) {
  SmallPtrSet<Value *, 32> live;
  auto track = [&](Value *v) {
    if (!isa<Constant>(v) && v->getType()->isIntOrPtrTy())
      live.insert(v);
  };
  for (auto &i : bb)
    if (i.isUsedOutsideOfBlock(&bb))
      track(&i);
  unsigned peak = live.size();
  for (auto &i : reverse(bb)) {
    live.erase(&i);
    if (&i == site)
      return live.size();
    if (!isa<PHINode>(i))
      for (Value *v : i.operands())
        track(v);
    peak = std::max<unsigned>(peak, live.size());
  }
  return peak;
}

bool eligible(Function &f) {
  auto count = f.getEntryCount();
  return count && !count->isSynthetic() && count->getCount() &&
         !f.hasOptSize() && !f.hasOptNone() &&
         !f.hasFnAttribute(Attribute::Cold) &&
         !f.hasFnAttribute(Attribute::Naked);
}
} // namespace

static bool inlineRound(Module &m, ModuleAnalysisManager &am, StringRef name) {
  const bool revisit = name == "inline-revisit";
  const bool nested = name == "context-inline";
  const bool measured = nested || name == "edge-inline";
  const bool cross = measured && setting("VEYK_PIPELINE").contains("cross");
  const bool dispatch = name == "dispatch-inline";
  const bool scratch = name == "scratch-inline";
  auto &fam = am.getResult<FunctionAnalysisManagerModuleProxy>(m).getManager();
  auto model = growth();
  if (revisit) {
    // Post-IPO sites see simplified callees and newly exposed direct calls.
    // Use a separate budget and prefer calls repeated in a hot context.
    model.inlineBudget /= 2;
  }
  if (measured) {
    model.inlineBudget /= 2;
    model.maxSite = std::min(model.maxSite * 2, 768u);
  }
  if (nested && model.inlineBudget) {
    model.inlineBudget = 3072;
    model.maxSite = 2048;
  }
  if (dispatch || scratch) {
    model.inlineBudget /= 3;
    model.maxSite = std::min(model.maxSite, scratch ? 128u : 96u);
  }
  Durations times;
  bool timing = setting("VEYK_REPORT") == "1";
  const bool profile = ProfileSummaryInfo(m).hasInstrumentationProfile();
  struct Site {
    WeakTrackingVH inst;
    uint64_t hits;
    unsigned size;
    bool dominant;
  };
  const auto policy = setting("VEYK_PIPELINE");
  DenseMap<Function *, Result> results;
  SmallVector<Site> sites;
  SmallVector<Function *> functions;
  for (auto &f : m) {
    if (f.isDeclaration())
      continue;
    if (nested && !f.hasFnAttribute("veyk.context"))
      continue;
    Timer timer(times, &f, timing);
    functions.push_back(&f);
    if (!model.inlineBudget || (cross ? (f.hasOptNone() || f.hasOptSize() ||
                                         f.hasFnAttribute(Attribute::Naked))
                                      : (!profile || !eligible(f))))
      continue;
    // Focus on interpreter loops, including calls nested inside a case.
    SmallPtrSet<Loop *, 4> switches;
    auto *li = dispatch ? &fam.getResult<LoopAnalysis>(f) : nullptr;
    if (li) {
      for (auto &bb : f)
        if (auto *sw = dyn_cast<SwitchInst>(bb.getTerminator()))
          if (sw->getNumCases() >= 4 && li->getLoopFor(&bb))
            switches.insert(li->getLoopFor(&bb));
      if (switches.empty())
        continue;
    }
    for (auto &i : instructions(f)) {
      auto *call = dyn_cast<CallBase>(&i);
      if (!isa_and_nonnull<CallInst>(call) &&
          !(nested && isa_and_nonnull<InvokeInst>(call)))
        continue;
      if (!call || call->isMustTailCall() || call->isNoInline() ||
          call->hasOperandBundles() || call->isConvergent())
        continue;
      auto *g = call->getCalledFunction();
      if (!g || g == &f || g->isDeclaration() ||
          (!g->hasExactDefinition() && !g->hasLinkOnceODRLinkage() &&
           !g->hasWeakODRLinkage()) ||
          g->isInterposable() ||
          (cross ? (!g->isDSOLocal() || g->hasOptNone() ||
                    g->hasFnAttribute(Attribute::Naked) ||
                    g->hasFnAttribute(Attribute::Cold))
                 : !eligible(*g)) ||
          g->isVarArg() || g->hasFnAttribute(Attribute::NoInline) ||
          (g->hasPersonalityFn() &&
           (!cross || (f.hasPersonalityFn() &&
                       f.getPersonalityFn() != g->getPersonalityFn()))) ||
          call->getCallingConv() != g->getCallingConv() ||
          call->getFunctionType() != g->getFunctionType() ||
          !AttributeFuncs::areInlineCompatible(f, *g) ||
          !fam.getResult<TargetIRAnalysis>(f).areInlineCompatible(&f, g))
        continue;
      if (dispatch) {
        auto *loop = li->getLoopFor(i.getParent());
        while (loop && !switches.contains(loop))
          loop = loop->getParentLoop();
        if (!loop)
          continue;
      }
      // A pointer into a static stack object lets later SROA see through
      // the call. Never assume the pointer is unique or non-escaping.
      if (scratch && !llvm::any_of(call->args(), [](Value *v) {
            if (!v->getType()->isPointerTy())
              return false;
            auto *a = dyn_cast<AllocaInst>(getUnderlyingObject(v));
            return a && a->isStaticAlloca();
          }))
        continue;
      auto cost = g->getInstructionCount();
      if (cost > model.maxSite || !cost || !isInlineViable(*g).isSuccess())
        continue;
      if (measured) {
        if (auto *node = i.getMetadata("veyk.calls")) {
          auto n = mdconst::extract<ConstantInt>(node->getOperand(0))
                       ->getZExtValue();
          if (nested) {
            uint64_t entries = 0;
            if (f.getFnAttribute("veyk.context")
                    .getValueAsString()
                    .getAsInteger(10, entries) ||
                entries < 32 || n < divideCeil(entries, 2u) ||
                (cost > 128 && n < cost * 8ULL))
              continue;
          }
          const bool amortized =
              nested || !policy.contains("edge-cost") || n >= 2ULL * cost;
          if (cross ? n >= 32 && amortized : (n >= 1024 && n >= cost * 16u))
            sites.push_back({call, n, cost, false});
        }
        continue;
      }
      auto hits = fam.getResult<BlockFrequencyAnalysis>(f).getBlockProfileCount(
          i.getParent());
      if (dispatch || scratch) {
        // Interprocedural simplification can reduce block estimates to
        // one in large dispatch loops. Require a live site and use the
        // callee's measured popularity for ranking, not as a site count.
        auto entries = g->getEntryCount()->getCount();
        if (!hits || !*hits || entries < 4096)
          continue;
        sites.push_back({call, entries, cost, false});
        continue;
      }
      if (!hits || *hits < 1024 || *hits < cost * 8u)
        continue;
      if (revisit && *hits < divideCeil(g->getEntryCount()->getCount(), 8u))
        continue;
      // Require at least one execution per four caller entries.
      if (policy.contains("hot-path") &&
          *hits < divideCeil(f.getEntryCount()->getCount(), 4u)) {
        ++results[&f].coldSites;
        continue;
      }
      // Prefer callers that account for most of the callee's executions.
      // This changes ranking only. Charge the full growth cost below.
      bool dominant = policy.contains("inline-affinity") &&
                      *hits >= divideCeil(g->getEntryCount()->getCount(), 2u);
      sites.push_back({call, *hits, cost, dominant});
    }
  }
  // Spend the shared growth allowance on frequent, cheap sites first.
  llvm::stable_sort(sites, [](const Site &a, const Site &b) {
    auto rank = [](const Site &s) {
      return s.hits / (s.dominant ? divideCeil(s.size, 2u) : s.size);
    };
    return rank(a) > rank(b);
  });
  unsigned left = model.inlineBudget;
  for (auto &site : sites) {
    auto *c = dyn_cast_or_null<CallBase>(site.inst);
    if (!c || !c->getCalledFunction())
      continue;
    auto *caller = c->getFunction(), *g = c->getCalledFunction();
    Timer timer(times, caller, timing);
    unsigned cost = g->getInstructionCount();
    auto &r = results[caller];
    if (cost > left || cost > model.maxSite || r.changed >= 6)
      continue;
    if (policy.contains("pressure")) {
      auto &tti = fam.getResult<TargetIRAnalysis>(*caller);
      unsigned regs =
          tti.getNumberOfRegisters(tti.getRegisterClassForType(false));
      unsigned peak = 0;
      for (auto &bb : *g)
        peak = std::max(peak, liveValues(bb));
      // Leave half the class for live-through blocks and lowering temporaries.
      if (regs && liveValues(*c->getParent(), c) + peak > regs / 2) {
        ++r.pressureSites;
        continue;
      }
    }
    InlineFunctionInfo info;
    if (InlineFunction(*c, info).isSuccess()) {
      left -= cost;
      ++r.changed;
      r.score += cost;
      r.preferred += site.dominant;
      fam.invalidate(*caller, PreservedAnalyses::none());
    }
  }
  for (auto *f : functions) {
    auto r = results.lookup(f);
    if (nested && r.changed)
      f->addFnAttr("veyk.used");
    if (cross && r.changed) {
      FunctionPassManager cleanup;
      cleanup.addPass(SROAPass(SROAOptions::ModifyCFG));
      cleanup.addPass(InstCombinePass());
      cleanup.addPass(SimplifyCFGPass());
      cleanup.run(*f, fam);
    }
    r.reason = !profile && !cross    ? "no-profile"
               : !model.inlineBudget ? "growth-budget"
                                     : "no-hot-site";
    logResult(*f, name, r, times);
  }
  return left != model.inlineBudget;
}

bool hotInline(Module &m, ModuleAnalysisManager &am) {
  return inlineRound(m, am, "hotinline");
}
bool revisitInline(Module &m, ModuleAnalysisManager &am) {
  return inlineRound(m, am, "inline-revisit");
}
bool contextInline(Module &m, ModuleAnalysisManager &am) {
  return inlineRound(m, am, "context-inline");
}
bool edgeInline(Module &m, ModuleAnalysisManager &am) {
  return inlineRound(m, am, "edge-inline");
}
bool dispatchInline(Module &m, ModuleAnalysisManager &am) {
  return inlineRound(m, am, "dispatch-inline");
}
bool scratchInline(Module &m, ModuleAnalysisManager &am) {
  return inlineRound(m, am, "scratch-inline");
}

namespace {
// Split one edge at a time. removeCase may swap the last case into the
// removed slot, so find the label again instead of retaining an iterator.
static void splitCase(SwitchInst &sw, ConstantInt *value, uint64_t hits,
                      uint64_t total) {
  auto item = sw.findCaseValue(value);
  auto *block = sw.getParent();
  auto *target = item->getCaseSuccessor();
  auto *rest = block->splitBasicBlock(&sw, "veyk.dispatch");
  for (auto &phi : target->phis())
    phi.setIncomingBlock(phi.getBasicBlockIndex(rest), block);
  SwitchInstProfUpdateWrapper(sw).removeCase(item);
  auto *old = block->getTerminator();
  IRBuilder<> b(old);
  b.SetCurrentDebugLocation(sw.getDebugLoc());
  uint64_t miss = total - hits;
  while (miss > UINT32_MAX) {
    miss = (miss + 1) / 2;
    hits = (hits + 1) / 2;
  }
  b.CreateCondBr(b.CreateICmpEQ(sw.getCondition(), value), target, rest,
                 MDBuilder(sw.getContext()).createBranchWeights(hits, miss));
  old->eraseFromParent();
}

static unsigned peelCases(Function &f, FunctionAnalysisManager &fam,
                          StringRef policy) {
  auto &bfi = fam.getResult<BlockFrequencyAnalysis>(f);
  auto *loops =
      policy == "loop-dispatch" ? &fam.getResult<LoopAnalysis>(f) : nullptr;
  SmallVector<SwitchInst *> hot;
  for (auto &bb : f) {
    auto *sw = dyn_cast<SwitchInst>(bb.getTerminator());
    if (sw && sw->getNumCases() >= 4 && !bb.isEHPad() &&
        !sw->getMetadata(LLVMContext::MD_loop) &&
        (!loops || loops->getLoopFor(&bb)) &&
        bfi.getBlockProfileCount(&bb).value_or(0) >=
            (policy == "switch-peel" ? 4096u : 1024u))
      hot.push_back(sw);
  }
  unsigned count = 0;
  for (auto *sw : hot) {
    SmallVector<uint32_t> weights;
    if (!extractBranchWeights(*sw, weights) ||
        weights.size() != sw->getNumSuccessors())
      continue;
    uint64_t sum = weights[0];
    SmallVector<std::pair<ConstantInt *, uint64_t>> cases;
    for (auto item : sw->cases()) {
      auto w = weights[item.getSuccessorIndex()];
      cases.emplace_back(item.getCaseValue(), w);
      sum += w;
    }
    if (!sum)
      continue;
    llvm::stable_sort(cases,
                      [](auto a, auto b) { return a.second > b.second; });
    unsigned take = 1;
    if (policy == "case-chain") {
      // Keep a real switch for the tail. Count the default against coverage.
      uint64_t covered = cases.front().second;
      while (take < 3 && covered * 20 < sum * 19 &&
             cases[take].second * 10 >= sum)
        covered += cases[take++].second;
      if (covered * 20 < sum * 19 || cases.size() < take + 2)
        continue;
    } else if (cases.front().second * 4 < sum * 3)
      continue;
    if (count + take > 4)
      continue;
    IRBuilder<> builder(sw);
    sw->setCondition(builder.CreateFreeze(sw->getCondition()));
    for (unsigned i = 0; i < take; ++i) {
      auto [value, weight] = cases[i];
      splitCase(*sw, value, weight, sum);
      sum -= weight;
    }
    count += take;
  }
  if (count)
    fam.invalidate(f, PreservedAnalyses::none());
  return count;
}

// Grow a hot trace from each remaining root. Follow the most frequently
// executed direct call, skipping fixed-layout functions and cycles.
void cluster(SmallVectorImpl<Function *> &ranked, FunctionAnalysisManager &fam,
             SmallPtrSetImpl<Function *> &followers) {
  SmallPtrSet<Function *, 32> remaining(ranked.begin(), ranked.end());
  SmallVector<Function *> order;
  for (auto *root : ranked) {
    Function *f = root;
    while (f && remaining.erase(f)) {
      order.push_back(f);
      if (root != f)
        followers.insert(f);
      if (f->hasComdat())
        break;
      auto &bfi = fam.getResult<BlockFrequencyAnalysis>(*f);
      Function *next = nullptr;
      uint64_t best = 0;
      DenseMap<Function *, uint64_t> calls;
      for (auto &bb : *f) {
        auto count = bfi.getBlockProfileCount(&bb);
        if (!count || !*count)
          continue;
        for (auto &i : bb) {
          auto *call = dyn_cast<CallBase>(&i);
          auto *g = call ? call->getCalledFunction() : nullptr;
          if (!g || !remaining.contains(g) || g->hasComdat())
            continue;
          auto &weight = calls[g];
          weight = SaturatingAdd(weight, *count);
          if (weight > best && weight >= 1024 &&
              weight >= divideCeil(g->getEntryCount()->getCount(), 4u)) {
            best = weight;
            next = g;
          }
        }
      }
      f = next;
    }
  }
  ranked.assign(order.begin(), order.end());
}
} // namespace

bool hotLayout(Module &m, ModuleAnalysisManager &am) {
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
  bool changed = false;
  // Entry counts alone miss hot interpreter loops in infrequently entered
  // functions. Keep their placement independent of the dispatch policy.
  for (StringRef policy : {"loop-dispatch", "switch-peel", "case-chain"}) {
    if (!profile || !left || !setting("VEYK_PIPELINE").contains(policy))
      continue;
    auto &fam =
        am.getResult<FunctionAnalysisManagerModuleProxy>(m).getManager();
    for (auto &f : m) {
      if (f.isDeclaration() || !eligible(f) || f.hasSection() ||
          (policy == "switch-peel" && f.getEntryCount()->getCount() < 1024))
        continue;
      if (llvm::none_of(f, [](BasicBlock &bb) {
            return isa<SwitchInst>(bb.getTerminator());
          }))
        continue;
      Result r;
      r.reason = "no-dominant-case";
      {
        Timer timer(times, &f, timing);
        r.changed = peelCases(f, fam, policy);
        changed |= r.changed != 0;
      }
      logResult(f, policy, r, times);
    }
  }
  SmallPtrSet<Function *, 32> followers;
  if (setting("VEYK_PIPELINE").contains("call-chain")) {
    auto &fam =
        am.getResult<FunctionAnalysisManagerModuleProxy>(m).getManager();
    cluster(ranked, fam, followers);
  }
  // COMDATs may be aligned, but their final placement belongs to the linker.
  for (auto *f : ranked) {
    Result r{0, "fixed-layout"};
    {
      Timer timer(times, f, timing);
      auto &fs = m.getFunctionList();
      if (!f->hasComdat()) {
        fs.splice(fs.end(), fs, f->getIterator());
        r.changed = 1;
      }
      r.preferred = followers.contains(f);
      if (!r.preferred && left >= 31 &&
          f->getAlign().valueOrOne() < Align(32)) {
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
