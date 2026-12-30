#include "Transforms.h"
#include "llvm/Analysis/AliasAnalysis.h"
#include "llvm/Analysis/AssumptionCache.h"
#include "llvm/Analysis/LoopInfo.h"
#include "llvm/Analysis/OptimizationRemarkEmitter.h"
#include "llvm/Analysis/ScalarEvolution.h"
#include "llvm/Analysis/TargetTransformInfo.h"
#include "llvm/Analysis/ValueTracking.h"
#include "llvm/IR/Dominators.h"
#include "llvm/IR/IRBuilder.h"
#include "llvm/Transforms/Scalar/LoopFuse.h"
#include "llvm/Transforms/Scalar/LoopInterchange.h"
#include "llvm/Transforms/Scalar/LoopPassManager.h"
#include "llvm/Transforms/Utils/UnrollLoop.h"

using namespace llvm;
namespace veyk {
Result unroll(Function &f, FunctionAnalysisManager &am) {
  if (f.hasOptSize())
    return {0, "size-mode"};
  auto &li = am.getResult<LoopAnalysis>(f);
  if (li.empty())
    return {0, "no-loop"};
  auto &se = am.getResult<ScalarEvolutionAnalysis>(f);
  auto &dt = am.getResult<DominatorTreeAnalysis>(f);
  for (auto *l : li.getLoopsInPreorder()) {
    auto *bb = l->getHeader();
    if (l->getNumBlocks() != 1 || !l->isLoopSimplifyForm() ||
        !l->isLCSSAForm(dt) || !l->isSafeToClone() || bb->size() > 16 ||
        !isa<BranchInst>(bb->getTerminator()))
      continue;
    if (auto *id = l->getLoopID()) {
      bool hinted = false;
      for (auto &op : id->operands())
        if (auto *node = dyn_cast_or_null<MDNode>(op);
            node && node->getNumOperands())
          if (auto *tag = dyn_cast_or_null<MDString>(node->getOperand(0)))
            hinted |= tag->getString().starts_with("llvm.loop.unroll");
      if (hinted)
        continue;
    }
    auto count = se.getSmallConstantTripCount(l);
    if (count < 8 || count % 2)
      continue;
    unsigned loads = 0, stores = 0;
    bool unsafe = false;
    for (auto &i : *bb) {
      loads += isa<LoadInst>(i);
      stores += isa<StoreInst>(i);
      unsafe |= isa<CallBase, FenceInst>(i) || i.isAtomic() || i.isVolatile();
    }
    // Store-only initialization loops have no load latency to hide. Avoid
    // expanding inner loops on the scalar RV target without a measured gain.
    if (unsafe || loads > 2 || (stores && !loads) ||
        (l->getParentLoop() &&
         StringRef(f.getParent()->getTargetTriple()).starts_with("riscv")))
      continue;
    unsigned factor = (count % 4 == 0 && bb->size() <= 8 && loads == 1) ? 4 : 2;
    auto state =
        UnrollLoop(l, {factor, true, false, false, false, true}, &li, &se, &dt,
                   &am.getResult<AssumptionAnalysis>(f),
                   &am.getResult<TargetIRAnalysis>(f),
                   &am.getResult<OptimizationRemarkEmitterAnalysis>(f), true);
    if (state != LoopUnrollResult::Unmodified)
      return {1, "applied", count, factor};
  }
  return {0, "unroll-budget-or-shape"};
}

Result fuse(Function &f, FunctionAnalysisManager &am) {
  if (f.hasOptSize() || f.size() > 128)
    return {0, "function-budget"};
  auto &li = am.getResult<LoopAnalysis>(f);
  auto &top = li.getTopLevelLoops();
  if (top.size() != 2 || top[0]->getNumBlocks() != 1 ||
      top[1]->getNumBlocks() != 1)
    return {0, "need-two-flat-loops"};
  auto &aa = am.getResult<AAManager>(f);
  SmallVector<Value *> objects[2];
  for (unsigned n = 0; n < 2; ++n) {
    for (auto &i : *top[n]->getHeader()) {
      if (isa<CallBase, FenceInst>(i) || i.isAtomic() || i.isVolatile())
        return {0, "ordering-barrier"};
      if (!i.mayReadOrWriteMemory())
        continue;
      if (!isa<LoadInst, StoreInst>(i) || objects[n].size() >= 16)
        return {0, "memory-budget"};
      auto *base = getUnderlyingObject(getLoadStorePointerOperand(&i));
      if (!top[n]->isLoopInvariant(base))
        return {0, "varying-base"};
      objects[n].push_back(base);
    }
  }
  for (auto *x : objects[0])
    for (auto *y : objects[1])
      if (aa.alias(MemoryLocation::getBeforeOrAfter(x),
                   MemoryLocation::getBeforeOrAfter(y)) != AliasResult::NoAlias)
        return {0, "possible-dependence"};
  // LLVM owns the remaining dependency checks, peeling and CFG repair.
  auto pa = LoopFusePass().run(f, am);
  if (pa.areAllPreserved())
    return {0, "fusion-declined"};
  DominatorTree afterDT(f);
  LoopInfo after(afterDT);
  return {unsigned(after.getTopLevelLoops().size() < 2),
          "prepared-only",
          0,
          0,
          0,
          true};
}

Result interchange(Function &f, FunctionAnalysisManager &am) {
  if (f.hasOptSize() || f.size() > 128)
    return {0, "function-budget"};
  auto &li = am.getResult<LoopAnalysis>(f);
  if (llvm::none_of(li, [](Loop *l) { return !l->getSubLoops().empty(); }))
    return {0, "no-nest"};
  DenseMap<BasicBlock *, unsigned> depths;
  for (auto *l : li.getLoopsInPreorder())
    depths[l->getHeader()] = l->getLoopDepth();
  auto pass = createFunctionToLoopPassAdaptor(LoopInterchangePass());
  auto pa = pass.run(f, am);
  if (pa.areAllPreserved())
    return {0, "interchange-declined"};
  // The loop adaptor can perform canonicalization even when the order
  // stays the same. Only count a change of nesting among existing headers.
  DominatorTree afterDT(f);
  LoopInfo after(afterDT);
  for (auto *l : after.getLoopsInPreorder())
    if (auto depth = depths.lookup(l->getHeader());
        depth && depth != l->getLoopDepth())
      return {1};
  return {0, "prepared-only", 0, 0, 0, true};
}

namespace {
// Recognize a flat square map with unique output slots and invariant,
// disjoint input arrays. No loop-carried state other than its induction.
bool canTile(Loop &loop, PHINode &iv, unsigned bits, AAResults &aa) {
  auto *bb = loop.getHeader();
  auto *next = dyn_cast<BinaryOperator>(iv.getIncomingValueForBlock(bb));
  auto *branch = dyn_cast<BranchInst>(bb->getTerminator());
  if (!branch || !branch->isConditional() || !next || !next->hasNUses(2))
    return false;
  auto *test = dyn_cast<ICmpInst>(branch->getCondition());
  if (!test || !test->hasOneUse() || test->getOperand(0) != next ||
      !isa<ConstantInt>(test->getOperand(1)))
    return false;
  StoreInst *output = nullptr;
  SmallVector<LoadInst *> inputs;
  bool row = false;
  for (auto &i : *bb) {
    for (auto *u : i.users())
      if (cast<Instruction>(u)->getParent() != bb)
        return false;
    if (&i == &iv || &i == next || &i == branch || &i == test)
      continue;
    if (auto *s = dyn_cast<StoreInst>(&i)) {
      auto *addr = dyn_cast<GetElementPtrInst>(s->getPointerOperand());
      if (output || !s->isSimple() || !addr || addr->getNumIndices() != 1 ||
          !loop.isLoopInvariant(addr->getPointerOperand()) ||
          addr->getOperand(1) != &iv ||
          addr->getSourceElementType() != s->getValueOperand()->getType() ||
          !s->getValueOperand()->getType()->isIntegerTy(32) ||
          addr->getPointerAddressSpace() != 0)
        return false;
      output = s;
    } else if (auto *l = dyn_cast<LoadInst>(&i)) {
      if (!l->isSimple() || !l->getType()->isIntegerTy(32))
        return false;
      inputs.push_back(l);
    } else if (isa<BinaryOperator>(i) && i.getType()->isIntegerTy()) {
      if (i.isIntDivRem())
        return false;
      if (i.getOpcode() == Instruction::LShr && i.getOperand(0) == &iv)
        if (auto *n = dyn_cast<ConstantInt>(i.getOperand(1)))
          row |= n->equalsInt(bits);
    } else if (!isa<GetElementPtrInst, CastInst, ICmpInst, SelectInst>(i))
      return false;
  }
  if (!row || !output || inputs.empty())
    return false;
  auto *base =
      cast<GetElementPtrInst>(output->getPointerOperand())->getPointerOperand();
  for (auto *l : inputs) {
    auto *read = getUnderlyingObject(l->getPointerOperand());
    if (!loop.isLoopInvariant(read) ||
        aa.alias(MemoryLocation::getBeforeOrAfter(base),
                 MemoryLocation::getBeforeOrAfter(read)) !=
            AliasResult::NoAlias)
      return false;
  }
  return true;
}
} // namespace

Result tile(Function &f, FunctionAnalysisManager &am) {
  if (f.hasOptSize())
    return {0, "size-mode"};
  auto &li = am.getResult<LoopAnalysis>(f);
  for (auto *l : li.getLoopsInPreorder()) {
    if (l->getNumBlocks() != 1 || !l->isLoopSimplifyForm())
      continue;
    auto *iv = l->getCanonicalInductionVariable();
    if (!iv ||
        (!iv->getType()->isIntegerTy(32) && !iv->getType()->isIntegerTy(64)))
      continue;
    unsigned t =
        am.getResult<ScalarEvolutionAnalysis>(f).getSmallConstantTripCount(l);
    if (!isPowerOf2_32(t) || t < 1024 || t > (1u << 24) || Log2_32(t) % 2)
      continue;
    unsigned k = Log2_32(t) / 2;
    if (!canTile(*l, *iv, k, am.getResult<AAManager>(f)))
      continue;
    // Repartition the bit fields of the flat iteration number:
    // [tile row | tile column | local row | local column] -> [row | column].
    // The mapping is bijective. Keep the original latch and trip count.
    auto *bb = l->getHeader();
    Value *next = iv->getIncomingValueForBlock(bb);
    SmallVector<Use *> indices;
    for (auto &u : iv->uses())
      if (u.getUser() != next)
        indices.push_back(&u);
    IRBuilder<> b(&*bb->getFirstInsertionPt());
    constexpr unsigned bits = 3;
    auto *row = b.CreateOr(b.CreateShl(b.CreateLShr(iv, k + bits), bits),
                           b.CreateAnd(b.CreateLShr(iv, bits), 7));
    auto *column =
        b.CreateOr(b.CreateShl(b.CreateAnd(b.CreateLShr(iv, 2 * bits),
                                           (1u << (k - bits)) - 1),
                               bits),
                   b.CreateAnd(iv, 7));
    auto *logical = b.CreateOr(b.CreateShl(row, k), column, "veyk.tile");
    for (auto *u : indices)
      u->set(logical);
    return {1, "applied", t, 8};
  }
  return {0, "non-independent-or-nonsquare"};
}
} // namespace veyk
