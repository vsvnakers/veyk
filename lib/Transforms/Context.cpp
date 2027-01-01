#include "Transforms.h"
#include "llvm/Analysis/InlineCost.h"
#include "llvm/IR/Constants.h"
#include "llvm/IR/InstIterator.h"
#include "llvm/IR/Instructions.h"
#include "llvm/IR/Module.h"
#include "llvm/Transforms/InstCombine/InstCombine.h"
#include "llvm/Transforms/Scalar/SimplifyCFG.h"
#include "llvm/Transforms/Utils/Cloning.h"

using namespace llvm;
namespace veyk {
// A context is one incoming boundary edge. Build every copy from the original
// graph before redirecting any calls, so even cyclic unit graphs stay bounded.
bool contextProfile(Module &m, ModuleAnalysisManager &am) {
  struct Site {
    CallInst *call;
    Function *original;
    Function *copy;
  };
  SmallVector<Site> sites;
  unsigned left = 8192;
  for (auto &f : m) {
    if (f.isDeclaration() || f.hasOptNone() || f.hasOptSize() ||
        f.hasFnAttribute(Attribute::Naked))
      continue;
    for (auto &i : instructions(f)) {
      auto *c = dyn_cast<CallInst>(&i);
      auto *g = c ? c->getCalledFunction() : nullptr;
      if (!g || g->isDeclaration() || g->isInterposable() || !g->isDSOLocal() ||
          !g->hasExactDefinition() || g->isVarArg() || g->hasOptNone() ||
          g->hasSection() || g->hasFnAttribute(Attribute::NoDuplicate) ||
          g->hasFnAttribute(Attribute::Naked) ||
          g->hasFnAttribute(Attribute::NoInline) ||
          g->hasFnAttribute(Attribute::ReturnsTwice) || c->isNoInline() ||
          c->hasOperandBundles() || c->isConvergent() || c->isMustTailCall() ||
          c->getCallingConv() != g->getCallingConv() ||
          c->getFunctionType() != g->getFunctionType() ||
          f.getFnAttribute("veyk.unit") == g->getFnAttribute("veyk.unit"))
        continue;
      unsigned cost = g->getInstructionCount();
      if (sites.size() >= 32 || cost > std::min(left, 1024u) ||
          !isInlineViable(*g).isSuccess() ||
          llvm::any_of(instructions(g), [](Instruction &inst) {
            auto *cb = dyn_cast<CallBase>(&inst);
            return cb && (cb->cannotDuplicate() || cb->isConvergent());
          }))
        continue;
      left -= cost;
      sites.push_back({c, g, nullptr});
    }
  }
  for (auto &s : sites) {
    ValueToValueMapTy map;
    auto *g = s.copy = CloneFunction(s.original, map);
    g->setLinkage(GlobalValue::InternalLinkage);
    g->setVisibility(GlobalValue::DefaultVisibility);
    g->setComdat(nullptr);
    g->setName(s.original->getName() + ".veyk.ctx." + Twine(&s - sites.data()));
    g->addFnAttr("veyk.context", "0");
  }
  for (auto &s : sites)
    s.call->setCalledFunction(s.copy);
  if (!edgeProfile(m, am))
    return false;
  auto policy = setting("VEYK_PIPELINE");
  if (policy.contains("edge-record"))
    return true;
  auto &fam = am.getResult<FunctionAnalysisManagerModuleProxy>(m).getManager();
  for (auto [call, original, copy] : sites) {
    auto *md = call->getMetadata("veyk.calls");
    auto hits =
        mdconst::extract<ConstantInt>(md->getOperand(0))->getZExtValue();
    copy->addFnAttr("veyk.context", std::to_string(hits));
    if (hits < 32 || !policy.contains("context-specialize"))
      continue;
    unsigned replaced = 0;
    for (auto &arg : copy->args()) {
      auto *value = call->getArgOperand(arg.getArgNo());
      auto *constant = dyn_cast<Constant>(value);
      if (constant && !arg.use_empty() &&
          (isa<ConstantInt>(constant) || isa<ConstantArray>(constant) ||
           isa<ConstantStruct>(constant) ||
           isa<ConstantDataSequential>(constant))) {
        arg.replaceAllUsesWith(value);
        ++replaced;
      }
    }
    if (replaced) {
      copy->addFnAttr("veyk.used");
      FunctionPassManager pm;
      pm.addPass(InstCombinePass());
      pm.addPass(SimplifyCFGPass());
      pm.run(*copy, fam);
      report(*copy, "context-specialize", {1, "applied"}, 0);
    }
  }
  if (policy.contains("context-inline"))
    contextInline(m, am);
  for (auto [call, original, copy] : sites) {
    if (!copy->hasFnAttribute("veyk.used")) {
      copy->replaceAllUsesWith(original);
      fam.clear(*copy, copy->getName());
      copy->eraseFromParent();
      continue;
    }
    copy->removeFnAttr("veyk.used");
    copy->removeFnAttr("veyk.context");
    for (auto &i : instructions(copy))
      i.setMetadata("veyk.calls", nullptr);
  }
  return true;
}
} // namespace veyk
