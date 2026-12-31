#include "../CostModel/Reduction.h"
#include "Transforms.h"
#include "llvm/ADT/SmallPtrSet.h"
#include "llvm/Analysis/LoopInfo.h"
#include "llvm/Analysis/ScalarEvolution.h"
#include "llvm/Analysis/ScalarEvolutionExpressions.h"
#include "llvm/Analysis/TargetTransformInfo.h"
#include "llvm/Analysis/ValueTracking.h"
#include "llvm/IR/Constants.h"
#include "llvm/IR/Instructions.h"
#include "llvm/Support/JSON.h"
#include "llvm/Transforms/Utils/Local.h"

using namespace llvm;
namespace veyk {
Result hoist(Function &f, FunctionAnalysisManager &am) {
  auto &info = am.getResult<LoopAnalysis>(f);
  Result r;
  auto preorder = info.getLoopsInPreorder();
  for (Loop *loop : reverse(preorder)) {
    auto *pre = loop->getLoopPreheader();
    if (!pre)
      continue;
    for (auto *bb : loop->blocks()) {
      if (info.getLoopFor(bb) != loop)
        continue;
      for (auto &i : make_early_inc_range(*bb)) {
        if (!isa<BinaryOperator, ICmpInst>(i) ||
            !i.getOperand(0)->getType()->isIntegerTy() ||
            i.hasPoisonGeneratingFlags() ||
            !loop->hasLoopInvariantOperands(&i) ||
            !isSafeToSpeculativelyExecute(&i))
          continue;
        i.moveBefore(pre->getTerminator());
        ++r.changed;
      }
    }
  }
  return r;
}

namespace {
struct Chain {
  PHINode &sum;
  BinaryOperator *root;
  BasicBlock *exit;
  SmallVector<Value *, 4> terms;
  SmallVector<PHINode *> exitPhis;
  unsigned occurrences = 0, depthToSum = 0;

  // Only reassociate wrapping integer additions. No partial sum may escape.
  bool collect(Value *v, unsigned depth = 0) {
    if (depth > 4 || terms.size() > 4)
      return false;
    if (v == &sum) {
      ++occurrences;
      depthToSum = depth;
      return true;
    }
    auto *op = dyn_cast<BinaryOperator>(v);
    if (op && op->getOpcode() == Instruction::Add &&
        op->getParent() == sum.getParent() && !op->hasPoisonGeneratingFlags() &&
        (op == root || op->hasOneUse()))
      return collect(op->getOperand(0), depth + 1) &&
             collect(op->getOperand(1), depth + 1);
    terms.push_back(v);
    return true;
  }

  bool match() {
    if (!sum.hasOneUse() || !root || root->getParent() != sum.getParent() ||
        root->getOpcode() != Instruction::Add ||
        root->hasPoisonGeneratingFlags() || !collect(root) ||
        occurrences != 1 || terms.size() < 2 || terms.size() > 4)
      return false;
    bool live = false;
    for (auto *u : root->users()) {
      if (u == &sum)
        continue;
      auto *inst = dyn_cast<Instruction>(u);
      if (!inst || inst->getParent() != exit)
        return false;
      if (auto *phi = dyn_cast<PHINode>(inst)) {
        if (phi->getNumIncomingValues() != 1)
          return false;
        exitPhis.push_back(phi);
      }
      live = true;
    }
    return live;
  }

  // Simple strided loads can already feed vector accumulators. Splitting the
  // recurrence first may multiply their live register count after interleaving.
  bool preferVector(const Loop *loop, ScalarEvolution &se,
                    TargetTransformInfo &tti) const {
    auto width =
        tti.getRegisterBitWidth(TargetTransformInfo::RGK_FixedWidthVector);
    if (width.getKnownMinValue() < 2 * sum.getType()->getIntegerBitWidth())
      return false;
    return llvm::all_of(terms, [&](Value *v) {
      auto *load = dyn_cast<LoadInst>(v);
      if (!load || !load->isSimple())
        return false;
      auto *addr =
          dyn_cast<SCEVAddRecExpr>(se.getSCEV(load->getPointerOperand()));
      return addr && addr->getLoop() == loop &&
             isa<SCEVConstant>(addr->getStepRecurrence(se));
    });
  }

  Value *combine(Value *a, Value *b) {
    auto *i = BinaryOperator::CreateAdd(a, b, "veyk.local", root);
    i->setDebugLoc(root->getDebugLoc());
    return i;
  }

  void apply(BasicBlock *pre, StringRef choice) {
    if (choice == "late" || choice == "pair") {
      while (terms.size() > (choice == "late" ? 1u : 2u)) {
        SmallVector<Value *, 4> next;
        for (size_t i = 0; i < terms.size(); i += 2)
          next.push_back(i + 1 == terms.size()
                             ? terms[i]
                             : combine(terms[i], terms[i + 1]));
        terms.swap(next);
      }
      if (choice == "late") {
        root->replaceAllUsesWith(combine(&sum, terms.front()));
        RecursivelyDeleteTriviallyDeadInstructions(root);
        return;
      }
    }
    BasicBlock *body = sum.getParent();
    Type *type = sum.getType();
    auto *insert = &*exit->getFirstInsertionPt();
    Value *total = nullptr;
    for (auto *term : terms) {
      // The original initial value belongs to exactly one lane.
      PHINode *lane = &sum;
      if (total) {
        lane = PHINode::Create(type, 2, "veyk.lane", &sum);
        lane->addIncoming(ConstantInt::get(type, 0), pre);
      }
      auto *next = BinaryOperator::CreateAdd(lane, term, "veyk.next", root);
      next->setDebugLoc(root->getDebugLoc());
      if (lane == &sum)
        lane->setIncomingValueForBlock(body, next);
      else
        lane->addIncoming(next, body);
      auto *out = PHINode::Create(type, 1, "veyk.out", &exit->front());
      out->addIncoming(next, body);
      if (total)
        total = BinaryOperator::CreateAdd(total, out, "veyk.total", insert);
      else
        total = out;
    }
    for (auto *phi : exitPhis) {
      phi->replaceAllUsesWith(total);
      phi->eraseFromParent();
    }
    root->replaceAllUsesWith(total);
    RecursivelyDeleteTriviallyDeadInstructions(root);
  }
};
// Estimate peak live integer values within a single block by traversing
// backwards. Count backedge values and live-outs before the first step.
unsigned peakLive(BasicBlock *bb) {
  SmallPtrSet<Value *, 32> live;
  auto mark = [&](Value *v) {
    if (!isa<Constant>(v) && v->getType()->isIntOrPtrTy())
      live.insert(v);
  };
  for (auto &inst : *bb)
    for (auto *u : inst.users())
      if (auto *use = dyn_cast<Instruction>(u);
          use && (isa<PHINode>(use) || use->getParent() != bb))
        mark(&inst);
  unsigned peak = live.size();
  for (auto &i : reverse(*bb)) {
    live.erase(&i);
    if (!isa<PHINode>(i))
      for (Value *v : i.operands())
        mark(v);
    peak = std::max(peak, unsigned(live.size()));
  }
  return peak;
}

bool indirect(Value *v, unsigned limit = 5) {
  if (isa<LoadInst>(v))
    return true;
  auto *i = dyn_cast<Instruction>(v);
  if (!limit || !i || isa<PHINode>(i))
    return false;
  return llvm::any_of(i->operands(),
                      [&](Value *x) { return indirect(x, limit - 1); });
}

void logLoop(Function &f, unsigned index, unsigned candidate,
             const LoopFacts &facts, const Decision &d, bool selected) {
  if (setting("VEYK_REPORT") != "1")
    return;
  json::Object costs;
  unsigned i = 0;
  for (StringRef name : {"keep", "late", "pair", "full"})
    costs[name] = d.costs[i++];
  errs() << "veyk-plan "
         << json::Value(json::Object{
                {"module", json::fixUTF8(f.getParent()->getSourceFileName())},
                {"function", json::fixUTF8(f.getName())},
                {"loop", index},
                {"candidate", candidate},
                {"reason", d.reason},
                {"choice", d.choice},
                {"selected", selected},
                {"terms", facts.terms},
                {"trips", facts.trips},
                {"live", facts.live},
                {"registers", facts.registers},
                {"indirect", facts.indirect},
                {"depth", facts.depth},
                {"score", d.score},
                {"costs", std::move(costs)}})
         << "\n";
}
} // namespace

Result reduce(Function &f, FunctionAnalysisManager &am) {
  if (f.hasOptSize())
    return {0, "size-mode"};
  auto &loops = am.getResult<LoopAnalysis>(f);
  if (loops.empty())
    return {0, "no-loop"};
  auto &se = am.getResult<ScalarEvolutionAnalysis>(f);
  auto &tti = am.getResult<TargetIRAnalysis>(f);
  auto policy = setting("VEYK_REDUCTION");
  const unsigned regs =
      std::max(1u, tti.getNumberOfRegisters(tti.getRegisterClassForType(
                       false, Type::getInt32Ty(f.getContext()))));
  const bool rv =
      StringRef(f.getParent()->getTargetTriple()).starts_with("riscv");
  struct Proposal {
    unsigned index, candidate;
    PHINode *phi;
    BasicBlock *pre, *exit;
    LoopFacts facts;
    Decision decision;
  };
  SmallVector<Proposal> plans;
  unsigned index = 0;
  for (Loop *loop : loops.getLoopsInPreorder()) {
    ++index;
    auto *pre = loop->getLoopPreheader(), *exit = loop->getUniqueExitBlock(),
         *body = loop->getHeader();
    const char *skip = "loop-shape";
    unsigned count = 0;
    if (pre && loop->getNumBlocks() == 1 && exit &&
        exit->getSinglePredecessor() == body && !exit->isEHPad() &&
        isa<BranchInst>(body->getTerminator()) &&
        exit->getFirstInsertionPt() != exit->end()) {
      skip = "no-independent-chain";
      for (auto &sum : body->phis()) {
        if (!sum.getType()->isIntegerTy(32) && !sum.getType()->isIntegerTy(64))
          continue;
        Chain chain{
            sum,
            dyn_cast<BinaryOperator>(sum.getIncomingValueForBlock(body)),
            exit,
            {},
            {}};
        if (!chain.match())
          continue;
        unsigned loads = 0;
        bool gather = false;
        for (auto &i : *body)
          if (auto *l = dyn_cast<LoadInst>(&i)) {
            ++loads;
            gather |= indirect(l->getPointerOperand());
          }
        LoopFacts facts{se.getSmallConstantTripCount(loop),
                        unsigned(chain.terms.size()),
                        chain.depthToSum,
                        unsigned(body->size()),
                        regs,
                        peakLive(body),
                        loads,
                        gather,
                        chain.preferVector(loop, se, tti),
                        rv};
        plans.push_back(
            {index, ++count, &sum, pre, exit, facts, choose(facts, policy)});
        if (count >= 8)
          break;
      }
    }
    if (!count)
      plans.push_back({index, 0, nullptr, pre, exit, {}, {"keep", skip}});
  }
  // One mutation per function. Rank all candidates before invalidating SCEV.
  Proposal *best = nullptr;
  for (auto &p : plans)
    if (p.phi && p.decision.choice != "keep" &&
        (!best ||
         (policy != "legacy" && p.decision.score > best->decision.score)))
      best = &p;
  const Proposal *last = &plans.front();
  for (auto &p : plans) {
    logLoop(f, p.index, p.candidate, p.facts, p.decision,
            &p == best && policy != "report");
    if (p.phi)
      last = &p;
  }
  auto &p = best ? *best : *last;
  Result r{0, p.decision.reason, p.facts.trips, p.decision.lanes,
           p.decision.score};
  if (!best)
    return r;
  if (policy == "report") {
    r.reason = "report-only";
    return r;
  }
  auto &sum = *best->phi;
  Chain chain{
      sum,
      cast<BinaryOperator>(sum.getIncomingValueForBlock(sum.getParent())),
      best->exit,
      {},
      {}};
  if (chain.match()) {
    chain.apply(best->pre, best->decision.choice);
    r.changed = 1;
  }
  return r;
}
} // namespace veyk
