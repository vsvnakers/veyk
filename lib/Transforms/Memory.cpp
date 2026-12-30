#include "Transforms.h"
#include "llvm/Analysis/IteratedDominanceFrontier.h"
#include "llvm/IR/Dominators.h"
#include "llvm/IR/IntrinsicInst.h"

using namespace llvm;
namespace veyk {
namespace {
bool promoteOne(AllocaInst *slot, DominatorTree &dt) {
  Type *type = slot->getAllocatedType();
  if (!type->isIntegerTy() || !slot->isStaticAlloca() ||
      slot->isArrayAllocation() || slot->isUsedWithInAlloca() ||
      slot->isSwiftError())
    return false;
  SmallPtrSet<BasicBlock *, 16> definitions;
  SmallVector<Instruction *> lifetime;
  for (auto *user : slot->users()) {
    if (auto *load = dyn_cast<LoadInst>(user)) {
      if (!load->isSimple() || load->getType() != type)
        return false;
    } else if (auto *store = dyn_cast<StoreInst>(user)) {
      if (!store->isSimple() || store->getValueOperand()->getType() != type)
        return false;
      definitions.insert(store->getParent());
    } else if (auto *call = dyn_cast<IntrinsicInst>(user);
               call && call->isLifetimeStartOrEnd()) {
      lifetime.push_back(call);
    } else {
      return false; // Address taken, type punning, or unmodelled use.
    }
  }
  // Place PHIs at the iterated dominance frontier of stores, then propagate
  // the last definition down each dominator subtree. Fill every CFG edge,
  // including duplicate switch edges and loop backedges.
  ForwardIDFCalculator frontier(dt);
  frontier.setDefiningBlocks(definitions);
  SmallVector<BasicBlock *> joins;
  frontier.calculate(joins);
  DenseMap<BasicBlock *, PHINode *> phis;
  for (auto *block : joins)
    phis[block] =
        PHINode::Create(type, pred_size(block), "veyk.join", &block->front());
  for (auto *i : lifetime)
    i->eraseFromParent();

  SmallVector<std::pair<DomTreeNode *, Value *>> pending;
  pending.emplace_back(dt.getRootNode(), UndefValue::get(type));
  while (!pending.empty()) {
    auto [node, value] = pending.pop_back_val();
    auto *block = node->getBlock();
    if (auto *phi = phis.lookup(block))
      value = phi;
    for (auto &inst : make_early_inc_range(*block)) {
      if (auto *load = dyn_cast<LoadInst>(&inst);
          load && load->getPointerOperand() == slot) {
        load->replaceAllUsesWith(value);
        load->eraseFromParent();
      } else if (auto *store = dyn_cast<StoreInst>(&inst);
                 store && store->getPointerOperand() == slot) {
        value = store->getValueOperand();
        store->eraseFromParent();
      }
    }
    for (auto *succ : successors(block))
      if (auto *phi = phis.lookup(succ))
        phi->addIncoming(value, block);
    for (auto *child : *node)
      pending.emplace_back(child, value);
  }
  slot->eraseFromParent();
  return true;
}
} // namespace

Result promote(Function &f, FunctionAnalysisManager &am) {
  if (f.getSubprogram())
    return {0, "debug-info"};
  auto &dt = am.getResult<DominatorTreeAnalysis>(f);
  for (auto &bb : f)
    if (!dt.isReachableFromEntry(&bb))
      return {0, "unreachable-block"};
  Result r;
  SmallVector<AllocaInst *> slots;
  for (auto &inst : f.getEntryBlock())
    if (auto *slot = dyn_cast<AllocaInst>(&inst))
      slots.push_back(slot);
  if (slots.size() > 64 || f.size() > 1024)
    return {0, "promotion-budget"};
  for (auto *slot : slots)
    r.changed += promoteOne(slot, dt);
  return r;
}

static bool plainLoad(LoadInst &load) {
  if (!load.isSimple() || !load.getType()->isIntegerTy())
    return false;
  // TBAA describes aliasing. Never rely on it, nor discard value constraints
  // such as !range or !noundef when substituting a previous access.
  SmallVector<std::pair<unsigned, MDNode *>, 4> md;
  load.getAllMetadataOtherThanDebugLoc(md);
  return llvm::all_of(
      md, [](auto &entry) { return entry.first == LLVMContext::MD_tbaa; });
}

Result forward(Function &f, FunctionAnalysisManager &) {
  Result r;
  for (auto &block : f) {
    DenseMap<Value *, Value *> available;
    for (auto &inst : make_early_inc_range(block)) {
      if (auto *load = dyn_cast<LoadInst>(&inst); load && plainLoad(*load)) {
        auto *ptr = load->getPointerOperand();
        auto *previous = available.lookup(ptr);
        if (previous && previous->getType() == load->getType()) {
          load->replaceAllUsesWith(previous);
          load->eraseFromParent();
          ++r.changed;
        } else {
          available[ptr] = load;
        }
        continue;
      }
      // Even a store to a different SSA pointer may alias the cached address.
      if (inst.mayWriteToMemory() || inst.isAtomic() ||
          isa<CallBase, LoadInst, FenceInst>(inst))
        available.clear();
      if (auto *store = dyn_cast<StoreInst>(&inst);
          store && store->isSimple() &&
          store->getValueOperand()->getType()->isIntegerTy())
        available[store->getPointerOperand()] = store->getValueOperand();
    }
  }
  return r;
}
} // namespace veyk
