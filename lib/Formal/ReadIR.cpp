#include "../HLS/Kernel.h"
#include "llvm/IR/Constants.h"
#include "llvm/IR/Instructions.h"
#include "llvm/IR/Module.h"
#include "llvm/IR/Verifier.h"
#include "llvm/IRReader/IRReader.h"
#include "llvm/Support/SourceMgr.h"

using namespace llvm;
namespace veyk {
// A total fragment shared with the hardware interpreter. In particular,
// never translate LLVM poison or undef into an ordinary bit-vector.
Kernel parseIR(const std::string &source) {
  LLVMContext ctx;
  SMDiagnostic diagnostic;
  auto m = parseIRFile(source, diagnostic, ctx);
  if (!m || verifyModule(*m, &errs()) || m->size() != 1 || !m->global_empty() ||
      !m->alias_empty() || !m->ifunc_empty() ||
      !m->getModuleInlineAsm().empty())
    throw std::runtime_error("expected a module with one scalar definition");
  auto &f = *m->begin();
  if (f.size() != 1 || f.isVarArg() || f.hasLocalLinkage() || !f.hasName() ||
      !f.getAttributes().isEmpty() || f.getCallingConv() != CallingConv::C ||
      !isa<ReturnInst>(f.front().getTerminator()) ||
      f.getReturnType()->isVoidTy())
    throw std::runtime_error(
        "expected a single-block function without attributes");
  Kernel k;
  k.name = f.getName().str();
  DenseMap<Value *, unsigned> ids;
  auto width = [](Value *v) {
    if (!v->getType()->isIntegerTy())
      throw std::runtime_error("expected integer");
    return v->getType()->getIntegerBitWidth();
  };
  for (auto &arg : f.args()) {
    ids[&arg] = k.add({"arg", width(&arg)});
    ++k.args;
  }
  auto id = [&](Value *v) {
    if (auto *c = dyn_cast<ConstantInt>(v); c && width(v) <= 64)
      return k.add({"const", width(v), 0, 0, c->getZExtValue()});
    auto it = ids.find(v);
    if (it == ids.end())
      throw std::runtime_error("unsupported operand");
    return it->second;
  };
  for (auto &i : f.front()) {
    if (i.hasPoisonGeneratingFlags() || i.hasMetadataOtherThanDebugLoc())
      throw std::runtime_error("unsupported instruction flags or metadata");
    if (auto *ret = dyn_cast<ReturnInst>(&i)) {
      k.result = id(ret->getReturnValue());
      return k;
    }
    if (isa<ZExtInst, TruncInst>(i)) {
      ids[&i] = k.add({"cast", width(&i), id(i.getOperand(0))});
      continue;
    }
    switch (i.getOpcode()) {
    case Instruction::Shl:
    case Instruction::LShr: {
      auto *c = dyn_cast<ConstantInt>(i.getOperand(1));
      if (!c || c->getValue().uge(width(&i)))
        throw std::runtime_error("expected a defined constant shift");
      break;
    }
    case Instruction::Add:
    case Instruction::Sub:
    case Instruction::Mul:
    case Instruction::And:
    case Instruction::Or:
    case Instruction::Xor:
      break;
    default:
      throw std::runtime_error("unsupported LLVM instruction");
    }
    ids[&i] = k.add({i.getOpcodeName(), width(&i), id(i.getOperand(0)),
                     id(i.getOperand(1))});
  }
  throw std::runtime_error("missing return");
}
} // namespace veyk
