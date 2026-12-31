#include "Transforms.h"
#include "llvm/ADT/DepthFirstIterator.h"
#include "llvm/Analysis/AliasAnalysis.h"
#include "llvm/Analysis/IteratedDominanceFrontier.h"
#include "llvm/Analysis/LoopInfo.h"
#include "llvm/Analysis/MemorySSA.h"
#include "llvm/IR/Dominators.h"
#include "llvm/IR/InstIterator.h"
#include "llvm/IR/IntrinsicInst.h"

using namespace llvm;
namespace veyk {
namespace {
struct Slot {
  AllocaInst *alloca;
  Value *value;
  SmallVector<Instruction *, 2> lifetimes;
  SmallVector<BasicBlock *, 4> joins;
};

bool analyze(Slot &s, DominatorTree &dt) {
  auto *slot = s.alloca;
  Type *type = slot->getAllocatedType();
  if (!type->isIntegerTy() || !slot->isStaticAlloca() ||
      slot->isArrayAllocation() || slot->isUsedWithInAlloca() ||
      slot->isSwiftError())
    return false;
  SmallPtrSet<BasicBlock *, 16> defs, reads;
  for (auto *user : slot->users()) {
    if (auto *l = dyn_cast<LoadInst>(user)) {
      if (!l->isSimple() || l->getType() != type)
        return false;
      reads.insert(l->getParent());
    } else if (auto *st = dyn_cast<StoreInst>(user)) {
      if (!st->isSimple() || st->getValueOperand()->getType() != type)
        return false;
      defs.insert(st->getParent());
    } else if (auto *call = dyn_cast<IntrinsicInst>(user);
               call && call->isLifetimeStartOrEnd()) {
      s.lifetimes.push_back(call);
    } else {
      return false;
    }
  }
  s.value = UndefValue::get(type);
  if (defs.empty() || reads.empty())
    return true;
  // A block with a definition only needs its incoming value when it reads
  // before the first store. Propagate that demand backwards to the last def.
  SmallVector<BasicBlock *> pending;
  for (auto *bb : reads) {
    if (!defs.contains(bb)) {
      pending.push_back(bb);
      continue;
    }
    for (auto &i : *bb) {
      if (auto *st = dyn_cast<StoreInst>(&i);
          st && st->getPointerOperand() == slot)
        break;
      if (auto *l = dyn_cast<LoadInst>(&i);
          l && l->getPointerOperand() == slot) {
        pending.push_back(bb);
        break;
      }
    }
  }
  SmallPtrSet<BasicBlock *, 16> live;
  while (!pending.empty()) {
    auto *bb = pending.pop_back_val();
    if (live.insert(bb).second)
      for (auto *pred : predecessors(bb))
        if (!defs.contains(pred))
          pending.push_back(pred);
  }
  ForwardIDFCalculator frontier(dt);
  frontier.setDefiningBlocks(defs);
  frontier.setLiveInBlocks(live);
  frontier.calculate(s.joins);
  return true;
}
} // namespace

Result promote(Function &f, FunctionAnalysisManager &am) {
  if (f.getSubprogram())
    return {0, "debug-info"};
  SmallVector<Slot, 8> slots;
  for (auto &i : f.getEntryBlock())
    if (auto *a = dyn_cast<AllocaInst>(&i))
      slots.push_back({a, nullptr, {}, {}});
  if (slots.empty())
    return {};
  if (slots.size() > 64 || f.size() > 1024)
    return {0, "promotion-budget"};
  auto &dt = am.getResult<DominatorTreeAnalysis>(f);
  for (auto &bb : f)
    if (!dt.isReachableFromEntry(&bb))
      return {0, "unreachable-block"};
  DenseMap<Value *, Slot *> map;
  DenseMap<BasicBlock *, SmallVector<std::pair<Slot *, PHINode *>, 2>> joins;
  for (auto &s : slots) {
    if (!analyze(s, dt))
      continue;
    map[s.alloca] = &s;
    for (auto *l : s.lifetimes)
      l->eraseFromParent();
    for (auto *bb : s.joins)
      joins[bb].emplace_back(&s,
                             PHINode::Create(s.value->getType(), pred_size(bb),
                                             "veyk.join", &bb->front()));
  }
  if (map.empty())
    return {};
  // One iterative dominator traversal for every selected slot. Roll back the
  // value stack before visiting siblings instead of copying an entire map.
  struct Frame {
    DomTreeNode *node;
    size_t depth;
  };
  SmallVector<Frame> work{{dt.getRootNode(), 0}};
  SmallVector<std::pair<Slot *, Value *>> history;
  auto assign = [&](Slot *s, Value *v) {
    history.emplace_back(s, s->value);
    s->value = v;
  };
  while (!work.empty()) {
    auto [node, depth] = work.pop_back_val();
    while (history.size() > depth) {
      auto [s, value] = history.pop_back_val();
      s->value = value;
    }
    auto *bb = node->getBlock();
    if (auto it = joins.find(bb); it != joins.end())
      for (auto [s, phi] : it->second)
        assign(s, phi);
    for (auto &i : make_early_inc_range(*bb)) {
      if (auto *l = dyn_cast<LoadInst>(&i)) {
        if (auto *s = map.lookup(l->getPointerOperand())) {
          l->replaceAllUsesWith(s->value);
          l->eraseFromParent();
        }
      } else if (auto *st = dyn_cast<StoreInst>(&i)) {
        if (auto *s = map.lookup(st->getPointerOperand())) {
          assign(s, st->getValueOperand());
          st->eraseFromParent();
        }
      }
    }
    for (auto *succ : successors(bb))
      if (auto it = joins.find(succ); it != joins.end())
        for (auto [s, phi] : it->second)
          phi->addIncoming(s->value, bb);
    for (auto *child : *node)
      work.push_back({child, history.size()});
  }
  for (auto &s : slots)
    if (map.contains(s.alloca))
      s.alloca->eraseFromParent();
  return {unsigned(map.size())};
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

Result loadHoist(Function &f, FunctionAnalysisManager &am) {
  Result r;
  for (auto *loop : am.getResult<LoopAnalysis>(f).getLoopsInPreorder()) {
    auto *pre = loop->getLoopPreheader();
    auto *header = loop->getHeader();
    // The preheader enters the header unconditionally. Only move loads
    // guaranteed to execute there, never a load guarded inside the loop.
    if (!pre || loop->getNumBlocks() != 1 || header->size() > 64 ||
        !isa<BranchInst>(pre->getTerminator()))
      continue;
    SmallVector<StoreInst *> writes;
    SmallVector<LoadInst *> reads;
    bool barrier = false;
    for (auto &i : *header) {
      barrier |= isa<CallBase, FenceInst>(i) || i.isVolatile() || i.isAtomic();
      if (auto *store = dyn_cast<StoreInst>(&i))
        writes.push_back(store);
      else if (i.mayWriteToMemory())
        barrier = true;
      if (auto *load = dyn_cast<LoadInst>(&i);
          load && plainLoad(*load) &&
          loop->isLoopInvariant(load->getPointerOperand()))
        reads.push_back(load);
    }
    if (barrier || reads.empty() || writes.size() > 8)
      continue;
    auto &aa = am.getResult<AAManager>(f);
    for (auto *load : reads) {
      // Compare complete objects, not a per-iteration offset that can
      // alias the invariant address on a subsequent iteration.
      if (llvm::any_of(writes, [&](StoreInst *s) {
            return aa.alias(
                       MemoryLocation::getBeforeOrAfter(s->getPointerOperand()),
                       MemoryLocation::get(load)) != AliasResult::NoAlias;
          }))
        continue;
      load->moveBefore(pre->getTerminator());
      ++r.changed;
    }
  }
  return r;
}

Result memory(Function &f, FunctionAnalysisManager &am) {
  unsigned reads = 0;
  for (auto &i : instructions(f)) {
    if (auto *l = dyn_cast<LoadInst>(&i)) {
      if (!l->isSimple())
        return {0, "ordering-barrier"};
      reads += plainLoad(*l);
    } else if (auto *s = dyn_cast<StoreInst>(&i)) {
      if (!s->isSimple())
        return {0, "ordering-barrier"};
    } else if (isa<CallBase, FenceInst>(i) || i.mayWriteToMemory())
      return {0, "unmodelled-memory"};
  }
  if (!reads || reads > 512)
    return {0, reads ? "memory-budget" : "no-load"};
  auto &dt = am.getResult<DominatorTreeAnalysis>(f);
  auto &aa = am.getResult<AAManager>(f);
  auto &mssa = am.getResult<MemorySSAAnalysis>(f).getMSSA();
  DenseMap<std::pair<Value *, MemoryAccess *>, LoadInst *> cache;
  SmallVector<std::pair<LoadInst *, Value *>> replacements;
  for (auto *n : depth_first(dt.getRootNode())) {
    for (auto &i : *n->getBlock()) {
      auto *load = dyn_cast<LoadInst>(&i);
      if (!load || !plainLoad(*load))
        continue;
      // Cap the def walk. A MemoryPhi is a distinct version, never evidence
      // that the values written along its incoming paths are identical.
      auto *access = mssa.getMemoryAccess(load)->getDefiningAccess();
      Value *replacement = nullptr;
      for (unsigned budget = 24; budget && !mssa.isLiveOnEntryDef(access);
           --budget) {
        auto *def = dyn_cast<MemoryDef>(access);
        if (!def)
          break;
        auto *store = dyn_cast<StoreInst>(def->getMemoryInst());
        if (!store)
          break;
        auto alias =
            aa.alias(MemoryLocation::get(load), MemoryLocation::get(store));
        if (alias == AliasResult::NoAlias) {
          access = def->getDefiningAccess();
          continue;
        }
        if (alias == AliasResult::MustAlias &&
            store->getValueOperand()->getType() == load->getType() &&
            dt.dominates(store, load))
          replacement = store->getValueOperand();
        break;
      }
      auto key = std::make_pair(load->getPointerOperand(), access);
      if (auto *other = cache.lookup(key);
          !replacement && other && other->getType() == load->getType() &&
          dt.dominates(other, load))
        replacement = other;
      if (replacement)
        replacements.emplace_back(load, replacement);
      else
        cache[key] = load;
    }
  }
  // All analysis queries precede mutations. Reverse order keeps replacement
  // chains alive until the last dependent load has been redirected.
  for (auto [load, value] : reverse(replacements)) {
    load->replaceAllUsesWith(value);
    load->eraseFromParent();
  }
  return {unsigned(replacements.size())};
}
} // namespace veyk
