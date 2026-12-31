#include "../CostModel/Growth.h"
#include "Transforms.h"
#include "llvm/Analysis/LoopInfo.h"
#include "llvm/Analysis/ScalarEvolution.h"
#include "llvm/IR/IRBuilder.h"
#include "llvm/IR/PatternMatch.h"
#include "llvm/TargetParser/Triple.h"
#include "llvm/Transforms/Utils/Local.h"
#include <chrono>

using namespace llvm;
using namespace llvm::PatternMatch;

namespace veyk {
namespace {
bool array(GlobalVariable *g, Type *type) {
  auto *a = dyn_cast<ArrayType>(type);
  return g && a && a->getElementType()->isIntegerTy(32) &&
         g->getValueType() == type && g->hasLocalLinkage() &&
         g->hasInitializer() && !g->isThreadLocal() && !g->getAddressSpace() &&
         !g->isExternallyInitialized() && !g->hasSection() &&
         a->getNumElements() && a->getNumElements() <= (1u << 20);
}

// Match a complete reduction, not just a set of loads. No intermediate
// value, side effect, saturating operation or other return may be dropped.
struct Reduction {
  GlobalVariable *table = nullptr;
  PHINode *iv = nullptr;
  unsigned width = 0, mask = 0;

  bool term(Value *v, Argument *ptr, unsigned &lanes) {
    auto *value = dyn_cast<LoadInst>(v);
    if (!value || !value->isSimple() || !value->getType()->isIntegerTy(32))
      return false;
    auto *t = dyn_cast<GetElementPtrInst>(value->getPointerOperand());
    if (!t || t->getNumIndices() != 2 || !match(t->getOperand(1), m_Zero()))
      return false;
    auto *g = dyn_cast<GlobalVariable>(t->getPointerOperand());
    if (!array(g, t->getSourceElementType()))
      return false;
    auto *z = dyn_cast<ZExtInst>(t->getOperand(2));
    Value *read;
    ConstantInt *m;
    if (!z || !z->getType()->isIntegerTy(64) ||
        !z->getSrcTy()->isIntegerTy(32) ||
        !match(z->getOperand(0), m_And(m_Value(read), m_ConstantInt(m))) ||
        m->getZExtValue() >= g->getValueType()->getArrayNumElements() ||
        (table && (g != table || m->getZExtValue() != mask)))
      return false;
    table = g;
    mask = m->getZExtValue();
    auto *input = dyn_cast<LoadInst>(read);
    if (!input || !input->isSimple())
      return false;
    auto *p = dyn_cast<GetElementPtrInst>(input->getPointerOperand());
    if (!p || p->getPointerOperand() != ptr || p->getNumIndices() != 1 ||
        !p->getSourceElementType()->isIntegerTy(32))
      return false;
    unsigned lane = 0;
    auto *index = p->getOperand(1);
    if (index != iv) {
      ConstantInt *c;
      if (!(match(index, m_Add(m_Specific(iv), m_ConstantInt(c))) ||
            match(index, m_Or(m_Specific(iv), m_ConstantInt(c)))) ||
          c->getZExtValue() > 3)
        return false;
      lane = c->getZExtValue();
    }
    if (lanes & (1u << lane))
      return false;
    lanes |= 1u << lane;
    return true;
  }

  bool recognize(Function &fn) {
    if (fn.size() != 3 || !fn.hasExactDefinition() || fn.isInterposable() ||
        fn.isVarArg() || fn.arg_size() != 2 || fn.getArg(0)->hasByValAttr() ||
        fn.getArg(0)->hasInAllocaAttr() ||
        fn.hasFnAttribute(Attribute::SanitizeAddress) ||
        fn.hasFnAttribute(Attribute::SanitizeThread) ||
        fn.hasFnAttribute(Attribute::SanitizeMemory) ||
        !fn.getReturnType()->isIntegerTy(32) ||
        !fn.getArg(0)->getType()->isPointerTy() ||
        fn.getArg(0)->getType()->getPointerAddressSpace() ||
        !fn.getArg(1)->getType()->isIntegerTy(32) || fn.hasOptNone() ||
        fn.hasFnAttribute(Attribute::Convergent) ||
        fn.hasFnAttribute(Attribute::Naked))
      return false;
    auto *entry = &fn.getEntryBlock();
    auto *start = dyn_cast<BranchInst>(entry->getTerminator());
    if (!start || start->isConditional() || entry->size() != 1)
      return false;
    auto *body = start->getSuccessor(0);
    auto *br = dyn_cast<BranchInst>(body->getTerminator());
    if (!br || !br->isConditional() || body->size() > 52)
      return false;
    auto *cmp = dyn_cast<ICmpInst>(br->getCondition());
    if (!cmp)
      return false;
    bool back = br->getSuccessor(0) == body;
    auto *exit = br->getSuccessor(back ? 1 : 0);
    auto *ret = dyn_cast<ReturnInst>(exit->getTerminator());
    if (br->getSuccessor(back ? 0 : 1) != body || !ret || exit->size() != 1)
      return false;
    PHINode *sum = nullptr;
    unsigned loads = 0;
    for (auto &i : *body) {
      if (auto *phi = dyn_cast<PHINode>(&i)) {
        if (phi->getType()->isIntegerTy(64) && !iv)
          iv = phi;
        else if (phi->getType()->isIntegerTy(32) && !sum)
          sum = phi;
        else
          return false;
      } else if (auto *ld = dyn_cast<LoadInst>(&i)) {
        if (!ld->isSimple())
          return false;
        ++loads;
      } else if (!isa<GetElementPtrInst, ZExtInst, ICmpInst, BranchInst>(i) &&
                 i.getOpcode() != Instruction::Add &&
                 i.getOpcode() != Instruction::And &&
                 i.getOpcode() != Instruction::Or)
        return false;
    }
    if (!iv || !sum || !match(iv->getIncomingValueForBlock(entry), m_Zero()) ||
        sum->getIncomingValueForBlock(entry) != fn.getArg(1) ||
        sum->getIncomingValueForBlock(body) != ret->getReturnValue())
      return false;
    ConstantInt *step, *bound;
    auto *inc = iv->getIncomingValueForBlock(body);
    if (!match(inc, m_Add(m_Specific(iv), m_ConstantInt(step))) ||
        !step->getValue().isPowerOf2() || step->getZExtValue() > 4 ||
        !match(cmp->getOperand(1), m_ConstantInt(bound)) ||
        bound->getValue().ugt(8192))
      return false;
    unsigned stride = step->getZExtValue();
    auto pred = back ? cmp->getPredicate() : cmp->getInversePredicate();
    if (pred == ICmpInst::ICMP_ULT && cmp->getOperand(0) == iv)
      width = bound->getZExtValue() + stride;
    else if (pred == ICmpInst::ICMP_NE && cmp->getOperand(0) == inc)
      width = bound->getZExtValue();
    else
      return false;
    if (width < 8 || width % stride || loads != 2 * stride)
      return false;
    unsigned lanes = 0;
    Value *v = ret->getReturnValue();
    for (unsigned j = 0; j != stride; ++j) {
      auto *add = dyn_cast<BinaryOperator>(v);
      if (!add || add->getOpcode() != Instruction::Add ||
          add->hasPoisonGeneratingFlags())
        return false;
      Value *a = add->getOperand(0), *b = add->getOperand(1);
      if (!isa<LoadInst>(a))
        std::swap(a, b);
      if (!term(a, fn.getArg(0), lanes))
        return false;
      v = b;
    }
    return v == sum && lanes == (1u << stride) - 1;
  }
};

Result transform(Function &f, FunctionAnalysisManager &am) {
  if (f.hasOptSize() || f.hasOptNone() || f.hasFnAttribute(Attribute::Naked) ||
      f.hasFnAttribute(Attribute::SanitizeAddress) ||
      f.hasFnAttribute(Attribute::SanitizeThread) ||
      f.hasFnAttribute(Attribute::SanitizeMemory))
    return {0, "function-policy"};
  const auto &dl = f.getParent()->getDataLayout();
  if (dl.getIndexSizeInBits(0) != 64 || dl.getAllocaAddrSpace() ||
      !Triple(f.getParent()->getTargetTriple()).isOSLinux())
    return {0, "target"};
  for (Loop *l : am.getResult<LoopAnalysis>(f).getLoopsInPreorder()) {
    if (l->getNumBlocks() != 1)
      continue;
    auto *body = l->getHeader();
    auto *pre = l->getLoopPredecessor();
    auto *br = pre ? dyn_cast<BranchInst>(pre->getTerminator()) : nullptr;
    if (!br ||
        (br->isConditional() && br->getSuccessor(0) == br->getSuccessor(1)))
      continue;
    CallInst *call = nullptr;
    bool unsafe = false;
    for (auto &i : *body) {
      if (auto *c = dyn_cast<CallInst>(&i); c && !call)
        call = c;
      else if (i.mayReadOrWriteMemory() || isa<CallBase>(i) || i.isFenceLike())
        unsafe = true;
    }
    if (!call || unsafe || call->isMustTailCall() ||
        call->hasOperandBundles() || call->isConvergent() ||
        call->arg_size() != 2 || call->use_empty() ||
        call->paramHasAttr(0, Attribute::ByVal) ||
        call->paramHasAttr(0, Attribute::InAlloca))
      continue;
    auto *fn = call->getCalledFunction();
    if (!fn || fn == &f || call->getFunctionType() != fn->getFunctionType() ||
        call->getCallingConv() != fn->getCallingConv())
      continue;
    auto *gep = dyn_cast<GetElementPtrInst>(call->getArgOperand(0));
    if (!gep ||
        !((gep->getNumIndices() == 2 && match(gep->getOperand(1), m_Zero())) ||
          (gep->getNumIndices() == 1 &&
           gep->getSourceElementType()->isIntegerTy(32))))
      continue;
    auto *data = dyn_cast<GlobalVariable>(gep->getPointerOperand());
    auto *index = dyn_cast<ZExtInst>(gep->getOperand(gep->getNumIndices()));
    ConstantInt *bound;
    if (!data || !array(data, data->getValueType()) ||
        (gep->getNumIndices() == 2 &&
         data->getValueType() != gep->getSourceElementType()) ||
        !index || !index->getType()->isIntegerTy(64) ||
        !index->getSrcTy()->isIntegerTy(32) ||
        !match(index->getOperand(0), m_And(m_Value(), m_ConstantInt(bound))))
      continue;
    Reduction r;
    if (!r.recognize(*fn) || bound->getZExtValue() + r.width >
                                 data->getValueType()->getArrayNumElements())
      continue;
    unsigned length = bound->getZExtValue() + r.width;
    unsigned trips =
        am.getResult<ScalarEvolutionAnalysis>(f).getSmallConstantTripCount(l);
    if (!growth().prefixProfitable(r.width, length, trips))
      return {0, "growth-budget", trips, length};

    // P[k] is the wrapping sum of projected elements in [0,k).
    // All speculative reads remain within private global storage. Freeze
    // before using an unused, possibly undefined element as an address.
    IRBuilder<> b(&*f.getEntryBlock().getFirstInsertionPt());
    auto *tmp =
        b.CreateAlloca(b.getInt32Ty(), b.getInt64(length + 1), "veyk.prefix");
    auto *init = BasicBlock::Create(f.getContext(), "veyk.init", &f, body);
    auto *fill = BasicBlock::Create(f.getContext(), "veyk.scan", &f, body);
    br->replaceSuccessorWith(body, init);
    body->replacePhiUsesWith(pre, fill);
    b.SetInsertPoint(init);
    b.CreateStore(b.getInt32(0), tmp);
    b.CreateBr(fill);
    b.SetInsertPoint(fill);
    auto *k = b.CreatePHI(b.getInt64Ty(), 2);
    auto *s = b.CreatePHI(b.getInt32Ty(), 2);
    k->addIncoming(b.getInt64(0), init);
    s->addIncoming(b.getInt32(0), init);
    auto read = [&](GlobalVariable *g, Value *idx) {
      auto *p = b.CreateGEP(g->getValueType(), g, {b.getInt64(0), idx});
      return b.CreateFreeze(b.CreateAlignedLoad(b.getInt32Ty(), p, Align(1)));
    };
    auto *slot = b.CreateAnd(read(data, k), b.getInt32(r.mask));
    auto *sum =
        b.CreateAdd(s, read(r.table, b.CreateZExt(slot, b.getInt64Ty())));
    auto *next = b.CreateAdd(k, b.getInt64(1));
    k->addIncoming(next, fill);
    s->addIncoming(sum, fill);
    auto at = [&](Value *idx) { return b.CreateGEP(b.getInt32Ty(), tmp, idx); };
    b.CreateStore(sum, at(next));
    b.CreateCondBr(b.CreateICmpEQ(next, b.getInt64(length)), body, fill);
    b.SetInsertPoint(call);
    auto *start =
        b.CreateAnd(b.CreateFreeze(index), b.getInt64(bound->getZExtValue()));
    auto *end = b.CreateAdd(start, b.getInt64(r.width));
    auto *delta = b.CreateSub(b.CreateLoad(b.getInt32Ty(), at(end)),
                              b.CreateLoad(b.getInt32Ty(), at(start)));
    call->replaceAllUsesWith(b.CreateAdd(call->getArgOperand(1), delta));
    call->eraseFromParent();
    RecursivelyDeleteTriviallyDeadInstructions(gep);
    Result result{1, "applied", trips, length};
    result.width = r.width;
    result.offsetMask = bound->getZExtValue();
    result.slotMask = r.mask;
    result.dataSize = data->getValueType()->getArrayNumElements();
    result.tableSize = r.table->getValueType()->getArrayNumElements();
    return result;
  }
  return {0, "no-repeated-reduction"};
}
} // namespace

bool prefix(Module &m, ModuleAnalysisManager &am) {
  auto &fam = am.getResult<FunctionAnalysisManagerModuleProxy>(m).getManager();
  bool changed = false;
  for (auto &f : m) {
    if (f.isDeclaration())
      continue;
    auto start = std::chrono::steady_clock::now();
    auto result = transform(f, fam);
    if (setting("VEYK_REPORT") == "1")
      report(f, "prefix", result,
             std::chrono::duration_cast<std::chrono::microseconds>(
                 std::chrono::steady_clock::now() - start)
                 .count());
    if (result.changed) {
      fam.invalidate(f, PreservedAnalyses::none());
      changed = true;
    }
  }
  return changed;
}
} // namespace veyk
