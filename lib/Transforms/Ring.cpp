#include "Transforms.h"
#include "llvm/Analysis/LoopInfo.h"
#include "llvm/Analysis/TargetTransformInfo.h"
#include "llvm/IR/IRBuilder.h"
#include "llvm/IR/PatternMatch.h"
#include "llvm/Transforms/Utils/Cloning.h"
#include "llvm/Transforms/Utils/Local.h"

using namespace llvm;
using namespace llvm::PatternMatch;

namespace veyk {
namespace {
struct Stream {
  Instruction *mask;
  unsigned displacement;
};

struct Ring {
  BasicBlock *body, *pre, *exit;
  PHINode *iv = nullptr, *sum = nullptr;
  Value *offset = nullptr;
  ICmpInst *done = nullptr;
  unsigned n = 0;
  SmallVector<Stream, 3> streams{};

  // Accept a direct rotation and optional adjacent taps. Truncation of
  // the induction variable is exact modulo the power-of-two length.
  bool index(Value *v, Loop &loop) {
    if (auto *ext = dyn_cast<ZExtInst>(v))
      v = ext->getOperand(0);
    auto *mask = dyn_cast<BinaryOperator>(v);
    if (!mask || !mask->getType()->isIntegerTy(32) ||
        mask->getParent() != body || mask->getOpcode() != Instruction::And ||
        !match(mask->getOperand(1), m_SpecificInt(n - 1)))
      return false;
    if (llvm::any_of(streams, [&](auto s) { return s.mask == mask; }))
      return true;
    Value *base = mask->getOperand(0);
    unsigned delta = 0;
    ConstantInt *c;
    Value *inner;
    if (match(base, m_Add(m_Value(inner), m_ConstantInt(c)))) {
      delta = c->getZExtValue() & (n - 1);
      base = inner;
    }
    Value *off;
    if (!match(base, m_c_Add(m_Trunc(m_Specific(iv)), m_Value(off))) ||
        !loop.isLoopInvariant(off) || isa<Constant>(off) ||
        (offset && offset != off) || streams.size() >= 3 ||
        (delta != 0 && delta != 1 && delta != n - 1))
      return false;
    offset = off;
    streams.push_back({mask, delta});
    return true;
  }

  const char *recognize(Loop &loop, bool neighbors) {
    if (!pre || !exit || loop.getNumBlocks() != 1 || body->size() > 48 ||
        exit->getSinglePredecessor() != body ||
        !isa<BranchInst>(pre->getTerminator()) || body->hasAddressTaken())
      return "loop-shape";
    if (auto *id = loop.getLoopID())
      for (auto &op : id->operands())
        if (auto *node = dyn_cast_or_null<MDNode>(op);
            node && node->getNumOperands())
          if (auto *tag = dyn_cast_or_null<MDString>(node->getOperand(0));
              tag && (tag->getString().starts_with("llvm.loop.vectorize.") ||
                      tag->getString().starts_with("llvm.loop.unroll.")))
            return "explicit-loop-hint";
    iv = loop.getCanonicalInductionVariable();
    auto *br = dyn_cast<BranchInst>(body->getTerminator());
    if (!iv || !iv->getType()->isIntegerTy(64) || !br || !br->isConditional())
      return "induction";
    done = dyn_cast<ICmpInst>(br->getCondition());
    ConstantInt *limit;
    if (!done || !done->hasOneUse() || done->getParent() != body ||
        !done->isEquality() ||
        (done->isTrueWhenEqual() != (br->getSuccessor(0) == exit)) ||
        done->getOperand(0) != iv->getIncomingValueForBlock(body) ||
        !match(done->getOperand(1), m_ConstantInt(limit)) ||
        !limit->getValue().isPowerOf2() || limit->getValue().ugt(1u << 24))
      return "trip-count";
    n = limit->getZExtValue();
    if (n < (neighbors ? 256u : 64u))
      return "short-loop";

    for (auto &p : body->phis()) {
      if (&p == iv)
        continue;
      if (sum || !p.getType()->isIntegerTy(32) || !p.hasOneUse())
        return "recurrence";
      sum = &p;
    }
    if (!sum)
      return "no-sum";
    auto *next = dyn_cast<BinaryOperator>(sum->getIncomingValueForBlock(body));
    if (!next || next->getParent() != body ||
        next->getOpcode() != Instruction::Add ||
        next->hasPoisonGeneratingFlags() ||
        !match(next, m_c_Add(m_Specific(sum), m_Value())))
      return "non-wrapping-sum";
    unsigned linear = 0;
    for (auto &inst : *body) {
      if (&inst != next && llvm::any_of(inst.users(), [&](User *u) {
            return cast<Instruction>(u)->getParent() != body;
          }))
        return "extra-output";
      if (auto *ld = dyn_cast<LoadInst>(&inst)) {
        if (!ld->isSimple() || !ld->getType()->isIntegerTy(32))
          return "ordered-or-wide-load";
        auto *gep = dyn_cast<GetElementPtrInst>(ld->getPointerOperand());
        if (!gep || !gep->getNumIndices() ||
            !loop.isLoopInvariant(gep->getPointerOperand()) ||
            !gep->getResultElementType()->isIntegerTy(32))
          return "load-base";
        for (unsigned i = 1; i < gep->getNumOperands() - 1; ++i)
          if (!isa<ConstantInt>(gep->getOperand(i)))
            return "varying-base";
        auto *idx = gep->getOperand(gep->getNumOperands() - 1);
        if (idx == iv)
          ++linear;
        else if (!index(idx, loop))
          return "index-pattern";
      } else if (!isa<PHINode, BinaryOperator, ICmpInst, SelectInst, CastInst,
                      GetElementPtrInst, BranchInst>(inst))
        return "unsupported-operation";
    }
    if (!linear || streams.size() != (neighbors ? 3u : 1u))
      return "stream-count";
    unsigned taps = 0;
    for (auto s : streams)
      taps |= s.displacement == 0 ? 1 : s.displacement == 1 ? 2 : 4;
    if (taps != (neighbors ? 7u : 1u))
      return "tap-pattern";
    return nullptr;
  }

  // Use one masked scalar step at a boundary. Otherwise the three inputs
  // are left, left+1 and left+2 for an entire multiple of eight iterations.
  void splitStencil() {
    auto &ctx = body->getContext();
    auto *f = body->getParent();
    auto *phase = BasicBlock::Create(ctx, "veyk.ring", f, body);
    auto *edge = BasicBlock::Create(ctx, "veyk.edge", f, body);
    auto *interior = BasicBlock::Create(ctx, "veyk.interior", f, body);
    auto *latch = BasicBlock::Create(ctx, "veyk.wrap", f, exit);
    IRBuilder<> b(pre->getTerminator());
    auto *stable = b.CreateFreeze(offset);
    auto *next = cast<Instruction>(sum->getIncomingValueForBlock(body));
    pre->getTerminator()->setSuccessor(0, phase);
    b.SetInsertPoint(phase);
    auto *cursor = b.CreatePHI(iv->getType(), 2, "veyk.cursor");
    auto *partial = b.CreatePHI(sum->getType(), 2, "veyk.partial");
    cursor->addIncoming(b.getInt64(0), pre);
    partial->addIncoming(sum->getIncomingValueForBlock(pre), pre);
    auto *base = b.CreateAdd(b.CreateTrunc(cursor, b.getInt32Ty()), stable);
    auto *left =
        b.CreateAnd(b.CreateSub(base, b.getInt32(1)), b.getInt32(n - 1));
    auto *avail =
        b.CreateBinaryIntrinsic(Intrinsic::usub_sat, b.getInt32(n - 2), left);
    auto *remain = b.CreateSub(b.getInt64(n), cursor);
    auto *span = b.CreateBinaryIntrinsic(Intrinsic::umin, remain,
                                         b.CreateZExt(avail, b.getInt64Ty()));
    auto *wide = b.CreateAnd(span, b.getInt64(-8));
    auto *end = b.CreateAdd(cursor, wide);
    b.CreateCondBr(b.CreateICmpEQ(wide, b.getInt64(0)), edge, interior);
    b.SetInsertPoint(edge);
    ValueToValueMapTy map;
    map[iv] = cursor;
    map[sum] = partial;
    map[offset] = stable;
    for (auto &inst : *body) {
      if (isa<PHINode>(inst) || inst.isTerminator() || &inst == done)
        continue;
      auto *copy = inst.clone();
      RemapInstruction(copy, map,
                       RF_IgnoreMissingLocals | RF_NoModuleLevelChanges);
      b.Insert(copy);
      map[&inst] = copy;
    }
    Value *one = map.lookup(iv->getIncomingValueForBlock(body));
    Value *single = map.lookup(next);
    b.CreateBr(latch);
    b.SetInsertPoint(interior);
    auto *origin = b.CreateZExt(left, b.getInt64Ty());
    b.CreateBr(body);
    IRBuilder<> at(&*body->getFirstInsertionPt());
    auto *start = at.CreateAdd(at.CreateSub(iv, cursor), origin);
    for (auto s : streams) {
      auto *idx =
          at.CreateAdd(start, at.getInt64((s.displacement + 1) & (n - 1)));
      for (User *u : make_early_inc_range(s.mask->users()))
        if (auto *ext = dyn_cast<ZExtInst>(u);
            ext && ext->getType()->isIntegerTy(64)) {
          ext->replaceAllUsesWith(idx);
          ext->eraseFromParent();
        }
      s.mask->replaceAllUsesWith(at.CreateTrunc(idx, at.getInt32Ty()));
    }
    for (auto *p : {iv, sum}) {
      int i = p->getBasicBlockIndex(pre);
      p->setIncomingBlock(i, interior);
      p->setIncomingValue(i, p == iv ? cursor : partial);
    }
    done->setOperand(1, end);
    body->getTerminator()->replaceSuccessorWith(exit, latch);
    b.SetInsertPoint(latch);
    auto *result = b.CreatePHI(sum->getType(), 2, "veyk.segment.sum");
    auto *resume = b.CreatePHI(iv->getType(), 2, "veyk.resume");
    next->replaceUsesOutsideBlock(result, body);
    result->addIncoming(next, body);
    result->addIncoming(single, edge);
    resume->addIncoming(end, body);
    resume->addIncoming(one, edge);
    cursor->addIncoming(resume, latch);
    partial->addIncoming(result, latch);
    b.CreateCondBr(b.CreateICmpEQ(resume, b.getInt64(n)), exit, phase);
    exit->replacePhiUsesWith(body, latch);
    for (auto s : streams)
      RecursivelyDeleteTriviallyDeadInstructions(s.mask);
  }

  void split() {
    auto &ctx = body->getContext();
    auto *f = body->getParent();
    auto *phase = BasicBlock::Create(ctx, "veyk.ring", f, body);
    auto *latch = BasicBlock::Create(ctx, "veyk.wrap", f, exit);
    IRBuilder<> b(pre->getTerminator());
    // The new branch count must never depend on undef or poison.
    auto *stable = b.CreateFreeze(offset);
    pre->getTerminator()->setSuccessor(0, phase);
    b.SetInsertPoint(phase);
    auto *cursor = b.CreatePHI(iv->getType(), 2, "veyk.cursor");
    auto *partial = b.CreatePHI(sum->getType(), 2, "veyk.partial");
    cursor->addIncoming(b.getInt64(0), pre);
    partial->addIncoming(sum->getIncomingValueForBlock(pre), pre);
    auto *start = b.CreateTrunc(cursor, b.getInt32Ty());
    auto *base = b.CreateAdd(start, stable);
    Value *span = b.CreateSub(b.getInt32(n), start);
    IRBuilder<> at(&*body->getFirstInsertionPt());
    auto *local = at.CreateSub(iv, cursor);
    for (auto s : streams) {
      auto *first = b.CreateAnd(b.CreateAdd(base, b.getInt32(s.displacement)),
                                b.getInt32(n - 1));
      // Stop at the first wrap of ANY stream. Every span is nonempty.
      span = b.CreateBinaryIntrinsic(Intrinsic::umin, span,
                                     b.CreateSub(b.getInt32(n), first));
      auto *idx = at.CreateAdd(local, at.CreateZExt(first, b.getInt64Ty()));
      s.mask->replaceAllUsesWith(at.CreateTrunc(idx, b.getInt32Ty()));
    }
    auto *end = b.CreateAdd(cursor, b.CreateZExt(span, b.getInt64Ty()));
    b.CreateBr(body);
    for (auto *p : {iv, sum}) {
      int i = p->getBasicBlockIndex(pre);
      p->setIncomingBlock(i, phase);
      p->setIncomingValue(i, p == iv ? cursor : partial);
    }
    done->setOperand(1, end);
    body->getTerminator()->replaceSuccessorWith(exit, latch);
    b.SetInsertPoint(latch);
    auto *result = b.CreatePHI(sum->getType(), 1, "veyk.segment.sum");
    auto *next = cast<Instruction>(sum->getIncomingValueForBlock(body));
    next->replaceUsesOutsideBlock(result, body);
    result->addIncoming(next, body);
    cursor->addIncoming(end, latch);
    partial->addIncoming(result, latch);
    b.CreateCondBr(b.CreateICmpEQ(end, b.getInt64(n)), exit, phase);
    exit->replacePhiUsesWith(body, latch);
    for (auto s : streams)
      RecursivelyDeleteTriviallyDeadInstructions(s.mask);
  }
};

Result runRing(Function &f, FunctionAnalysisManager &am, bool neighbors) {
  if (f.hasOptSize())
    return {0, "size-mode"};
  if (!StringRef(f.getParent()->getTargetTriple()).starts_with("aarch64") ||
      am.getResult<TargetIRAnalysis>(f)
              .getRegisterBitWidth(TargetTransformInfo::RGK_FixedWidthVector)
              .getKnownMinValue() < 128)
    return {0, "target"};
  auto &li = am.getResult<LoopAnalysis>(f);

  const char *reason = "no-loop";
  for (auto *loop : li.getLoopsInPreorder()) {
    Ring ring{loop->getHeader(), loop->getLoopPreheader(),
              loop->getUniqueExitBlock()};
    reason = ring.recognize(*loop, neighbors);
    if (reason)
      continue;
    if (neighbors && !setting("VEYK_PIPELINE").contains("original-stencil"))
      ring.splitStencil();
    else
      ring.split();
    return {1, "applied", ring.n, unsigned(ring.streams.size())};
  }
  return {0, reason};
}
} // namespace
Result ring(Function &f, FunctionAnalysisManager &am) {
  return runRing(f, am, false);
}
Result stencil(Function &f, FunctionAnalysisManager &am) {
  return runRing(f, am, true);
}
} // namespace veyk
