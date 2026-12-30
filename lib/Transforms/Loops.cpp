#include "Transforms.h"
#include "llvm/Analysis/LoopInfo.h"
#include "llvm/Analysis/ScalarEvolution.h"
#include "llvm/Analysis/ScalarEvolutionExpressions.h"
#include "llvm/Analysis/TargetTransformInfo.h"
#include "llvm/Analysis/ValueTracking.h"
#include "llvm/IR/Constants.h"
#include "llvm/IR/Instructions.h"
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
  unsigned occurrences = 0;

  // Only reassociate wrapping integer additions. No partial sum may escape.
  bool collect(Value *v, unsigned depth = 0) {
    if (depth > 4 || terms.size() > 4)
      return false;
    if (v == &sum) {
      ++occurrences;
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

  void split(BasicBlock *pre) {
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
} // namespace

Result reduce(Function &f, FunctionAnalysisManager &am) {
  if (f.hasOptSize())
    return {0, "size-mode"};
  auto &loops = am.getResult<LoopAnalysis>(f);
  if (loops.empty())
    return {0, "no-loop"};
  auto &se = am.getResult<ScalarEvolutionAnalysis>(f);
  Result r{0, "loop-shape"};
  for (Loop *loop : loops.getLoopsInPreorder()) {
    BasicBlock *pre = loop->getLoopPreheader(),
               *exit = loop->getUniqueExitBlock();
    BasicBlock *body = loop->getHeader();
    if (!pre || loop->getNumBlocks() != 1 || !exit ||
        exit->getSinglePredecessor() != body || exit->isEHPad() ||
        !isa<BranchInst>(body->getTerminator()) ||
        exit->getFirstInsertionPt() == exit->end())
      continue;
    if (!r.lanes)
      r.reason = "no-independent-chain";
    for (auto &sum : body->phis()) {
      if (!sum.getType()->isIntegerTy(32) && !sum.getType()->isIntegerTy(64))
        continue;
      Chain chain{sum,
                  dyn_cast<BinaryOperator>(sum.getIncomingValueForBlock(body)),
                  exit,
                  {},
                  {}};
      if (!chain.match())
        continue;
      r.lanes = chain.terms.size();
      r.trips = se.getSmallConstantTripCount(loop);
      // A serial add per extra term per iteration can leave the recurrence.
      // Charge an exit add and four units of register cost per extra lane.
      // Penalize large bodies where register pressure can dominate.
      int savings = int(std::min(r.trips, 4096u)) - 5;
      r.score = (savings - (body->size() > 48 ? 4096 : 0)) * int(r.lanes - 1);
      if (!r.trips || r.trips < 8 || r.score <= 0) {
        r.reason = !r.trips
                       ? "unknown-trip-count"
                       : (r.trips < 8 ? "short-loop" : "register-pressure");
        continue;
      }
      if (chain.preferVector(loop, se, am.getResult<TargetIRAnalysis>(f))) {
        r.reason = "prefer-vector";
        continue;
      }
      chain.split(pre);
      r.changed = 1;
      return r; // Invalidate ScalarEvolution before examining another loop.
    }
  }
  return r;
}
} // namespace veyk
