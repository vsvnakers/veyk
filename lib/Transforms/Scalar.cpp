#include "Transforms.h"
#include "llvm/ADT/DepthFirstIterator.h"
#include "llvm/ADT/SetVector.h"
#include "llvm/IR/Constants.h"
#include "llvm/IR/Dominators.h"
#include "llvm/IR/InstIterator.h"
#include "llvm/IR/Instructions.h"
#include "llvm/Transforms/Utils/Local.h"
#include <map>

using namespace llvm;
namespace veyk {
namespace {
Value *evaluate(Instruction &inst) {
  if (inst.getNumOperands() != 2 || inst.hasPoisonGeneratingFlags())
    return nullptr;
  auto *x = dyn_cast<ConstantInt>(inst.getOperand(0));
  auto *y = dyn_cast<ConstantInt>(inst.getOperand(1));
  if (!x || !y || x->getType() != y->getType())
    return nullptr;
  const APInt &a = x->getValue(), &b = y->getValue();
  if (auto *cmp = dyn_cast<ICmpInst>(&inst))
    return ConstantInt::get(cmp->getType(),
                            ICmpInst::compare(a, b, cmp->getPredicate()));
  if (!isa<BinaryOperator>(inst))
    return nullptr;
  if (inst.isShift() && b.uge(a.getBitWidth()))
    return nullptr;
  auto number = [&](APInt n) { return ConstantInt::get(inst.getContext(), n); };
  switch (inst.getOpcode()) {
  case Instruction::Add:
    return number(a + b);
  case Instruction::Sub:
    return number(a - b);
  case Instruction::Mul:
    return number(a * b);
  case Instruction::And:
    return number(a & b);
  case Instruction::Or:
    return number(a | b);
  case Instruction::Xor:
    return number(a ^ b);
  case Instruction::Shl:
    return number(a.shl(b));
  case Instruction::LShr:
    return number(a.lshr(b));
  case Instruction::AShr:
    return number(a.ashr(b));
  default:
    return nullptr;
  }
}

Value *identity(Instruction &inst) {
  if (!isa<BinaryOperator>(inst) || !inst.getType()->isIntegerTy() ||
      inst.hasPoisonGeneratingFlags())
    return nullptr;
  Value *x = inst.getOperand(0), *y = inst.getOperand(1);
  if (inst.isCommutative() && isa<ConstantInt>(x))
    std::swap(x, y);
  auto *k = dyn_cast<ConstantInt>(y);
  if (!k)
    return nullptr;
  switch (inst.getOpcode()) {
  case Instruction::Add:
  case Instruction::Sub:
  case Instruction::Or:
  case Instruction::Xor:
  case Instruction::Shl:
  case Instruction::LShr:
  case Instruction::AShr:
    return k->isZero() ? x : nullptr;
  case Instruction::And:
    return k->isMinusOne() ? x : nullptr;
  case Instruction::Mul:
    if (k->isOne())
      return x;
    if (k->getValue().isPowerOf2()) {
      auto *shift = BinaryOperator::CreateShl(
          x, ConstantInt::get(x->getType(), k->getValue().logBase2()),
          "veyk.scale", &inst);
      shift->setDebugLoc(inst.getDebugLoc());
      return shift;
    }
    return nullptr;
  default:
    return nullptr;
  }
}

Result rewrite(Function &f, Value *(*rule)(Instruction &)) {
  Result r;
  for (auto &block : f)
    for (auto &inst : make_early_inc_range(block))
      if (Value *v = rule(inst)) {
        inst.replaceAllUsesWith(v);
        inst.eraseFromParent();
        ++r.changed;
      }
  return r;
}
} // namespace

Result fold(Function &f, FunctionAnalysisManager &) {
  return rewrite(f, evaluate);
}
Result algebra(Function &f, FunctionAnalysisManager &) {
  return rewrite(f, identity);
}

Result simplifyCFG(Function &f, FunctionAnalysisManager &) {
  Result r;
  for (auto &block : f) {
    auto *branch = dyn_cast<BranchInst>(block.getTerminator());
    if (!branch || !branch->isConditional() ||
        branch->getSuccessor(0) == branch->getSuccessor(1))
      continue;
    auto *flag = dyn_cast<ConstantInt>(branch->getCondition());
    if (!flag)
      continue;
    auto *taken = branch->getSuccessor(flag->isZero());
    branch->getSuccessor(!flag->isZero())->removePredecessor(&block);
    BranchInst::Create(taken, branch)->setDebugLoc(branch->getDebugLoc());
    branch->eraseFromParent();
    ++r.changed;
  }
  if (r.changed)
    removeUnreachableBlocks(f);
  return r;
}

Result cse(Function &f, FunctionAnalysisManager &am) {
  auto &dt = am.getResult<DominatorTreeAnalysis>(f);
  // Unwind the expression table on each dominator-tree exit. Expressions
  // created on one side of a diamond must never leak into its sibling.
  using Key = std::tuple<unsigned, unsigned, Value *, Value *>;
  std::map<Key, Instruction *> table;
  struct Frame {
    DomTreeNode *node;
    SmallVector<Key, 4> added;
  };
  SmallVector<Frame> stack;
  Result r;
  for (auto *node : depth_first(dt.getRootNode())) {
    while (!stack.empty() && stack.back().node != node->getIDom()) {
      for (auto key : stack.back().added)
        table.erase(key);
      stack.pop_back();
    }
    stack.push_back({node, {}});
    for (auto &inst : make_early_inc_range(*node->getBlock())) {
      auto *cmp = dyn_cast<ICmpInst>(&inst);
      if ((!cmp && !isa<BinaryOperator>(inst)) ||
          !inst.getOperand(0)->getType()->isIntegerTy() ||
          inst.hasPoisonGeneratingFlags() ||
          inst.hasMetadataOtherThanDebugLoc())
        continue;
      Value *x = inst.getOperand(0), *y = inst.getOperand(1);
      if (inst.isCommutative() && std::less<Value *>{}(y, x))
        std::swap(x, y);
      Key key{inst.getOpcode(), cmp ? unsigned(cmp->getPredicate()) : 0u, x, y};
      auto [it, added] = table.emplace(key, &inst);
      if (added)
        stack.back().added.push_back(key);
      else {
        inst.replaceAllUsesWith(it->second);
        inst.eraseFromParent();
        ++r.changed;
      }
    }
  }
  return r;
}

Result dce(Function &f, FunctionAnalysisManager &) {
  SmallSetVector<Instruction *, 32> work;
  for (auto &inst : instructions(f))
    if (isInstructionTriviallyDead(&inst))
      work.insert(&inst);
  Result r;
  while (!work.empty()) {
    auto *dead = work.pop_back_val();
    for (Use &use : dead->operands()) {
      auto *producer = dyn_cast<Instruction>(use.get());
      use.set(nullptr);
      if (producer && producer->use_empty() &&
          isInstructionTriviallyDead(producer))
        work.insert(producer);
    }
    dead->eraseFromParent();
    ++r.changed;
  }
  return r;
}
} // namespace veyk
