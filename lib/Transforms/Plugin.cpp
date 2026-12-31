#include "Transforms.h"
#include "veyk/Passes.h"
#include "llvm/Passes/PassBuilder.h"
#include "llvm/Passes/PassPlugin.h"
#include "llvm/Support/JSON.h"
#include <chrono>
#include <cstdlib>

using namespace llvm;
namespace veyk {
StringRef setting(const char *key) {
  const char *value = std::getenv(key);
  return value ? value : "";
}
void report(Function &f, StringRef name, Result r, int64_t micros) {
  if (setting("VEYK_REPORT") != "1")
    return;
  json::Object record{
      {"module", json::fixUTF8(f.getParent()->getSourceFileName())},
      {"function", json::fixUTF8(f.getName())},
      {"pass", name},
      {"changed", r.changed},
      {"reason", r.changed ? "applied" : r.reason},
      {"us", micros}};
  if (name == "ring" || name == "stencil") {
    record["trips"] = r.trips;
    record["streams"] = r.lanes;
  }
  if (name == "reduce") {
    record["trips"] = r.trips;
    record["lanes"] = r.lanes;
    record["score"] = r.score;
  }
  if (name == "unroll" || name == "tile" || name == "gather") {
    record["trips"] = r.trips;
    record["factor"] = r.lanes;
  }
  errs() << "veyk-opt " << json::Value(std::move(record)) << "\n";
}
} // namespace veyk

namespace {
enum class Stage { Start, Simplified, BeforeVectors, Late };
struct Entry {
  StringRef name;
  Stage stage;
  veyk::Transform run;
};
constexpr Entry transforms[] = {
    {"coldsize", Stage::Start, veyk::coldSize},
    {"ssa", Stage::Start, veyk::promote},
    {"fold", Stage::Start, veyk::fold},
    {"algebra", Stage::Start, veyk::algebra},
    {"cfg", Stage::Start, veyk::simplifyCFG},
    {"cse", Stage::Start, veyk::cse},
    {"load", Stage::Start, veyk::forward},
    {"dce", Stage::Start, veyk::dce},
    {"mem", Stage::Simplified, veyk::memory},
    {"loadlicm", Stage::Simplified, veyk::loadHoist},
    {"licm", Stage::Simplified, veyk::hoist},
    {"ring", Stage::BeforeVectors, veyk::ring},
    {"stencil", Stage::BeforeVectors, veyk::stencil},
    {"fuse", Stage::BeforeVectors, veyk::fuse},
    {"interchange", Stage::BeforeVectors, veyk::interchange},
    {"tile", Stage::BeforeVectors, veyk::tile},
    {"unroll", Stage::BeforeVectors, veyk::unroll},
    {"reduce", Stage::BeforeVectors, veyk::reduce},
    {"gather", Stage::Late, veyk::gather}};
static_assert(std::size(transforms) + 2 == veyk::passes.size());

struct FunctionTransform : PassInfoMixin<FunctionTransform> {
  Entry entry;
  explicit FunctionTransform(Entry desc) : entry(desc) {}
  PreservedAnalyses run(Function &f, FunctionAnalysisManager &am) {
    using Clock = std::chrono::steady_clock;
    bool timing = veyk::setting("VEYK_REPORT") == "1";
    auto start = timing ? Clock::now() : Clock::time_point{};
    auto r = entry.run(f, am);
    if (timing)
      veyk::report(f, entry.name, r,
                   std::chrono::duration_cast<std::chrono::microseconds>(
                       Clock::now() - start)
                       .count());
    if (!r.changed && !r.invalidate)
      return PreservedAnalyses::all();
    PreservedAnalyses preserved;
    if (entry.name != "ring" && entry.name != "stencil" &&
        entry.name != "cfg" && entry.name != "fuse" &&
        entry.name != "interchange" && entry.name != "unroll")
      preserved.preserveSet<CFGAnalyses>();
    return preserved;
  }
};
struct IPO : PassInfoMixin<IPO> {
  bool specialize;
  explicit IPO(bool value) : specialize(value) {}
  PreservedAnalyses run(Module &m, ModuleAnalysisManager &am) {
    return veyk::interprocedural(m, am, specialize) ? PreservedAnalyses::none()
                                                    : PreservedAnalyses::all();
  }
};
bool enabled(StringRef name) {
  SmallVector<StringRef> selected;
  veyk::setting("VEYK_PIPELINE").split(selected, ',');
  return is_contained(selected, name);
}
void schedule(FunctionPassManager &fpm, Stage s) {
  for (auto &entry : transforms)
    if (entry.stage == s && enabled(entry.name))
      fpm.addPass(FunctionTransform(entry));
}
void schedule(ModulePassManager &mpm, Stage s) {
  FunctionPassManager fpm;
  schedule(fpm, s);
  if (!fpm.isEmpty())
    mpm.addPass(createModuleToFunctionPassAdaptor(std::move(fpm)));
}
void registerPlugin(PassBuilder &b) {
  b.registerPipelineStartEPCallback(
      [](ModulePassManager &m, OptimizationLevel) {
        schedule(m, Stage::Start);
      });
  b.registerPipelineEarlySimplificationEPCallback(
      [](ModulePassManager &m, OptimizationLevel) {
        schedule(m, Stage::Simplified);
        if (enabled("specialize"))
          m.addPass(IPO(true));
        if (enabled("inline"))
          m.addPass(IPO(false));
      });
  b.registerOptimizerLastEPCallback(
      [](ModulePassManager &m, OptimizationLevel) {
        schedule(m, Stage::Late);
      });
  b.registerVectorizerStartEPCallback(
      [](FunctionPassManager &fpm, OptimizationLevel) {
        schedule(fpm, Stage::BeforeVectors);
      });
  b.registerPipelineParsingCallback(
      [](StringRef name, FunctionPassManager &fpm,
         ArrayRef<PassBuilder::PipelineElement> inner) {
        if (!inner.empty() || !name.consume_front("veyk-"))
          return false;
        for (auto &entry : transforms)
          if (name == entry.name) {
            fpm.addPass(FunctionTransform(entry));
            return true;
          }
        return false;
      });
  b.registerPipelineParsingCallback(
      [](StringRef name, ModulePassManager &mpm,
         ArrayRef<PassBuilder::PipelineElement> inner) {
        if (!inner.empty() ||
            (name != "veyk-specialize" && name != "veyk-inline"))
          return false;
        mpm.addPass(IPO(name == "veyk-specialize"));
        return true;
      });
}
} // namespace
extern "C" LLVM_ATTRIBUTE_WEAK PassPluginLibraryInfo llvmGetPassPluginInfo() {
  return {LLVM_PLUGIN_API_VERSION, "Veyk", "0.5.1", registerPlugin};
}
