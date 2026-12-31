// Instrument only the optimized, untimed copy of kernels.c. Its linear input
// 'a' contributes one i32 per logical iteration, independent of tap count.
#include "llvm/Analysis/ValueTracking.h"
#include "llvm/IR/IRBuilder.h"
#include "llvm/IR/InstIterator.h"
#include "llvm/IR/Verifier.h"
#include "llvm/IRReader/IRReader.h"
#include "llvm/Support/SourceMgr.h"

using namespace llvm;

int main(int argc, char **argv) {
  if (argc != 2)
    return 1;
  LLVMContext ctx;
  SMDiagnostic diag;
  auto m = parseIRFile(argv[1], diag, ctx);
  if (!m) {
    diag.print(argv[0], errs());
    return 1;
  }
  auto *a = m->getNamedGlobal("a");
  if (!a)
    return 1;
  IRBuilder<> b(ctx);
  auto count =
      m->getOrInsertFunction("count_elements", b.getVoidTy(), b.getInt32Ty());
  for (auto &f : *m) {
    if (f.isDeclaration())
      continue;
    for (auto &i : instructions(f)) {
      auto *ld = dyn_cast<LoadInst>(&i);
      if (!ld || getUnderlyingObject(ld->getPointerOperand()) != a)
        continue;
      auto *type = ld->getType();
      if (!type->getScalarType()->isIntegerTy(32) ||
          isa<ScalableVectorType>(type))
        return 1;
      auto *vec = dyn_cast<FixedVectorType>(type);
      b.SetInsertPoint(ld);
      b.CreateCall(count, b.getInt32(vec ? vec->getNumElements() : 1));
    }
  }
  if (verifyModule(*m, &errs()))
    return 1;
  m->print(outs(), nullptr);
}
