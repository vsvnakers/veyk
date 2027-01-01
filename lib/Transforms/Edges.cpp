#include "Transforms.h"
#include "llvm/ADT/StringExtras.h"
#include "llvm/IR/IRBuilder.h"
#include "llvm/IR/InstIterator.h"
#include "llvm/Support/MemoryBuffer.h"
#include "llvm/Support/SHA256.h"
#include "llvm/Transforms/Utils/ModuleUtils.h"

using namespace llvm;
namespace veyk {
namespace {
struct Edge {
  CallBase *call;
  std::string label;
};

bool fail(Module &m, StringRef msg) {
  m.getContext().emitError(msg);
  return false;
}
} // namespace

bool markOrigin(Module &m, ModuleAnalysisManager &) {
  auto id = setting("VEYK_UNIT");
  if (id.empty())
    return fail(m, "missing unit id");
  for (auto &f : m) {
    if (f.isDeclaration())
      continue;
    f.removeFnAttr("veyk.context");
    f.removeFnAttr("veyk.used");
    f.addFnAttr("veyk.unit", id);
    for (auto &i : instructions(f))
      i.setMetadata("veyk.calls", nullptr);
  }
  return true;
}

// Profile the same post-IPO IR that will consume the counts. Distinguish two
// calls to the same helper even when they have no source location.
bool edgeProfile(Module &m, ModuleAnalysisManager &) {
  const bool cross = setting("VEYK_PIPELINE").contains("cross");
  SmallVector<Edge> edges;
  std::string ir;
  raw_string_ostream stream(ir);
  m.print(stream, nullptr);
  auto id =
      (setting("VEYK_PIPELINE").contains("context-") ? "VEYKC1 " : "VEYKE1 ") +
      toHex(SHA256::hash(arrayRefFromStringRef(ir))) + "\n";
  for (auto &f : m) {
    unsigned ordinal = 0;
    for (auto &i : instructions(f)) {
      if (i.getMetadata("veyk.calls"))
        return fail(m, "preexisting call-site metadata");
      auto *call = dyn_cast<CallBase>(&i);
      if (!isa_and_nonnull<CallInst>(call) &&
          !(f.hasFnAttribute("veyk.context") &&
            isa_and_nonnull<InvokeInst>(call)))
        continue;
      auto *g = call ? call->getCalledFunction() : nullptr;
      if (!g || g->isDeclaration() || call->isMustTailCall() ||
          call->hasOperandBundles() || f.hasFnAttribute(Attribute::Naked))
        continue;
      if (cross) {
        if (!f.hasFnAttribute("veyk.unit") || !g->hasFnAttribute("veyk.unit"))
          return fail(m, "missing origin");
        if (!f.hasFnAttribute("veyk.context") &&
            f.getFnAttribute("veyk.unit") == g->getFnAttribute("veyk.unit"))
          continue;
      }
      auto label =
          (f.getName() + "\t" + g->getName() + "\t" + Twine(ordinal++) + "\t")
              .str();
      if (label.find_first_of("\n\r\0", 0, 3) != std::string::npos)
        return fail(m, "unsupported edge name");
      edges.push_back({call, label});
    }
  }
  if (edges.empty())
    return fail(m, "no direct call edges");
  auto &ctx = m.getContext();
  IRBuilder<> b(ctx);
  if (!setting("VEYK_PIPELINE").contains("edge-record")) {
    auto data = MemoryBuffer::getFile(setting("VEYK_EDGE_PROFILE"));
    if (!data)
      return fail(m, "cannot read edge profile");
    auto buf = (*data)->getBuffer();
    if (!buf.consume_front(id))
      return fail(m, "edge profile IR mismatch");
    SmallVector<uint64_t> counts;
    for (auto &edge : edges) {
      auto [line, next] = buf.split('\n');
      uint64_t count = 0;
      if (!line.consume_front(edge.label) || line.getAsInteger(10, count))
        return fail(m, "malformed edge profile");
      counts.push_back(count);
      buf = next;
    }
    if (!buf.empty())
      return fail(m, "extra edge profile records");
    for (auto [n, e] : enumerate(edges))
      e.call->setMetadata(
          "veyk.calls",
          MDNode::get(ctx, {ConstantAsMetadata::get(b.getInt64(counts[n])),
                            ConstantAsMetadata::get(b.getInt64(n))}));
    return true;
  }
  if (m.getNamedValue("__veyk_flush_edges"))
    return fail(m, "edge runtime name collision");
  auto *array = ArrayType::get(b.getInt64Ty(), edges.size());
  auto *counters =
      new GlobalVariable(m, array, false, GlobalValue::InternalLinkage,
                         ConstantAggregateZero::get(array), "veyk.edges");
  counters->setAlignment(Align(8));
  auto *flush = Function::Create(FunctionType::get(b.getVoidTy(), false),
                                 GlobalValue::InternalLinkage, "veyk.flush", m);
  std::string table;
  for (auto [n, e] : enumerate(edges)) {
    table += e.label;
    table.push_back('\0');
    b.SetInsertPoint(e.call);
    auto *p =
        b.CreateInBoundsGEP(array, counters, {b.getInt32(0), b.getInt64(n)});
    b.CreateAtomicRMW(AtomicRMWInst::Add, p, b.getInt64(1), Align(8),
                      AtomicOrdering::Monotonic)
        ->setVolatile(true);
    e.call->getFunction()->removeFnAttr(Attribute::Memory);
  }
  b.SetInsertPoint(BasicBlock::Create(ctx, "entry", flush));
  auto *ptr = b.getPtrTy();
  auto writer = m.getOrInsertFunction("__veyk_flush_edges", b.getVoidTy(), ptr,
                                      ptr, ptr, b.getInt64Ty());
  b.CreateCall(writer,
               {b.CreateGlobalStringPtr(id), b.CreateGlobalStringPtr(table),
                counters, b.getInt64(edges.size())});
  b.CreateRetVoid();
  appendToGlobalDtors(m, flush, 65535);
  return true;
}

// Greedy directed chains in descending measured traffic order. A site
// cloned by a later pass may contribute its original count only once.
bool edgeLayout(Module &m, ModuleAnalysisManager &) {
  SmallVector<Function *> roots;
  DenseMap<Function *, DenseMap<Function *, uint64_t>> weights;
  DenseMap<Function *, uint64_t> total;
  DenseSet<uint64_t> seen;
  for (auto &f : m) {
    if (f.isDeclaration() || f.hasSection())
      continue;
    roots.push_back(&f);
    for (auto &i : instructions(f)) {
      auto *call = dyn_cast<CallInst>(&i);
      auto *g = call ? call->getCalledFunction() : nullptr;
      auto *md = i.getMetadata("veyk.calls");
      if (!g || !md || g == &f || g->isDeclaration() || g->hasSection())
        continue;
      auto count =
          mdconst::extract<ConstantInt>(md->getOperand(0))->getZExtValue();
      auto id =
          mdconst::extract<ConstantInt>(md->getOperand(1))->getZExtValue();
      if (!seen.insert(id).second ||
          count < (setting("VEYK_PIPELINE").contains("cross") ? 32u : 1024u))
        continue;
      weights[&f][g] = SaturatingAdd(weights[&f][g], count);
      total[&f] = SaturatingAdd(total[&f], count);
      total[g] = SaturatingAdd(total[g], count);
    }
  }
  llvm::stable_sort(roots, [&](auto *a, auto *b) {
    return total.lookup(a) > total.lookup(b);
  });
  auto &fs = m.getFunctionList();
  DenseSet<Function *> placed;
  for (auto *f : roots) {
    while (f && total.lookup(f) && placed.insert(f).second) {
      fs.splice(fs.end(), fs, f->getIterator());
      report(*f, "edge-layout", {1, "applied"}, 0);
      Function *next = nullptr;
      uint64_t best = 0;
      for (auto [g, count] : weights[f])
        if (!placed.contains(g) &&
            (count > best ||
             (count == best && g->getName() < next->getName()))) {
          best = count;
          next = g;
        }
      f = next;
    }
  }
  return !placed.empty();
}
} // namespace veyk
