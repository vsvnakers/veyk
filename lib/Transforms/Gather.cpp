#include "Transforms.h"
#include "llvm/Analysis/LoopInfo.h"
#include "llvm/IR/IRBuilder.h"
#include "llvm/IR/PatternMatch.h"
#include "llvm/Transforms/Utils/Local.h"

using namespace llvm;
using namespace llvm::PatternMatch;

namespace veyk {
namespace {
// Match four adjacent i32 indices feeding four independent table reads.
// The comparison is on the *old* induction value, not its increment.
struct Walk {
  PHINode *iv = nullptr;
  ICmpInst *cmp = nullptr;
  Value *base = nullptr;
  GetElementPtrInst *slots[4] = {};
  unsigned count = 0;

  bool matchLoop(Loop &loop) {
    auto *body = loop.getHeader();
    auto *br = dyn_cast<BranchInst>(body->getTerminator());
    if (loop.getNumBlocks() != 1 || !loop.getLoopPreheader() ||
        body->size() > 48 || !br || !br->isConditional() ||
        br->getSuccessor(0) != body)
      return false;
    cmp = dyn_cast<ICmpInst>(br->getCondition());
    if (!cmp || !cmp->hasOneUse() || cmp->getPredicate() != ICmpInst::ICMP_ULT)
      return false;
    iv = dyn_cast<PHINode>(cmp->getOperand(0));
    auto *limit = dyn_cast<ConstantInt>(cmp->getOperand(1));
    if (!iv || iv->getParent() != body || !iv->getType()->isIntegerTy(64) ||
        !limit || limit->getZExtValue() > (1u << 24) ||
        limit->getZExtValue() < 60 || limit->getZExtValue() % 4 ||
        !match(iv->getIncomingValueForBlock(loop.getLoopPreheader()),
               m_Zero()) ||
        !match(iv->getIncomingValueForBlock(body),
               m_Add(m_Specific(iv), m_SpecificInt(4))))
      return false;
    count = limit->getZExtValue() + 4;
    unsigned loads = 0;
    for (auto &i : *body) {
      auto *ld = dyn_cast<LoadInst>(&i);
      if (!ld) {
        if (i.mayReadOrWriteMemory() || isa<CallBase>(i))
          return false;
        continue;
      }
      if (!ld->isSimple() || !ld->getType()->isIntegerTy(32))
        return false;
      ++loads;
      auto *gep = dyn_cast<GetElementPtrInst>(ld->getPointerOperand());
      if (!gep || !gep->getNumIndices())
        return false;
      Value *idx = gep->getOperand(gep->getNumOperands() - 1);
      auto *ext = dyn_cast<ZExtInst>(idx);
      if (!ext)
        continue;
      idx = ext->getOperand(0);
      Value *input;
      if (match(idx, m_And(m_Value(input), m_ConstantInt())))
        idx = input;
      auto *read = dyn_cast<LoadInst>(idx);
      if (!read || read->getParent() != body)
        return false;
      auto *ptr = dyn_cast<GetElementPtrInst>(read->getPointerOperand());
      if (!ptr || ptr->getNumIndices() != 1 || ptr->getAddressSpace() != 0 ||
          ptr->getParent() != body || !ptr->hasOneUse() ||
          !ptr->getSourceElementType()->isIntegerTy(32) ||
          !loop.isLoopInvariant(ptr->getPointerOperand()) ||
          (base && base != ptr->getPointerOperand()))
        return false;
      base = ptr->getPointerOperand();
      unsigned lane = 0;
      Value *index = ptr->getOperand(1);
      if (index != iv) {
        ConstantInt *off;
        if (!(match(index, m_Or(m_Specific(iv), m_ConstantInt(off))) ||
              match(index, m_Add(m_Specific(iv), m_ConstantInt(off)))) ||
            off->getZExtValue() > 3 || !index->hasOneUse())
          return false;
        lane = off->getZExtValue();
      }
      if (slots[lane])
        return false;
      slots[lane] = ptr;
    }
    return loads == 8 && llvm::all_of(slots, [](auto *p) { return p; }) &&
           iv->getNumUses() == 6 &&
           iv->getIncomingValueForBlock(body)->hasOneUse();
  }

  void apply(Loop &loop) {
    BasicBlock *body = loop.getHeader(), *pre = loop.getLoopPreheader();
    IRBuilder<> b(pre->getTerminator());
    // The original loop dereferences base unconditionally. Use non-inbounds
    // GEP for the sentinel, which is never dereferenced. With a 64-bit
    // address index, no earlier 16-byte step can equal the bounded sentinel.
    base = b.CreateFreeze(base);
    auto *end =
        b.CreateGEP(b.getInt32Ty(), base, b.getInt64(count), "veyk.end");
    auto *ptr = PHINode::Create(base->getType(), 2, "veyk.ptr", iv);
    ptr->addIncoming(base, pre);
    for (unsigned lane = 0; lane != 4; ++lane) {
      b.SetInsertPoint(slots[lane]);
      auto *addr = b.CreateGEP(b.getInt32Ty(), ptr, b.getInt64(lane));
      slots[lane]->replaceAllUsesWith(addr);
      RecursivelyDeleteTriviallyDeadInstructions(slots[lane]);
    }
    b.SetInsertPoint(cmp);
    auto *next = b.CreateGEP(b.getInt32Ty(), ptr, b.getInt64(4), "veyk.step");
    ptr->addIncoming(next, body);
    cmp->replaceAllUsesWith(b.CreateICmpNE(next, end));
    cmp->eraseFromParent();
    RecursivelyDeleteDeadPHINode(iv);
  }
};
} // namespace

Result gather(Function &f, FunctionAnalysisManager &am) {
  if (f.hasOptSize())
    return {0, "size-mode"};
  const auto &dl = f.getParent()->getDataLayout();
  if (!StringRef(f.getParent()->getTargetTriple()).starts_with("aarch64") ||
      dl.getIndexSizeInBits(0) != 64 || dl.isNonIntegralAddressSpace(0))
    return {0, "target"};
  for (Loop *loop : am.getResult<LoopAnalysis>(f).getLoopsInPreorder()) {
    Walk walk;
    if (walk.matchLoop(*loop)) {
      walk.apply(*loop);
      return {1, "applied", walk.count / 4, 4};
    }
  }
  return {0, "no-index-walk"};
}
} // namespace veyk
