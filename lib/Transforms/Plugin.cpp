#include "Transforms.h"
#include "veyk/Passes.h"
#include "llvm/Passes/PassBuilder.h"
#include "llvm/Passes/PassPlugin.h"
#include "llvm/Support/JSON.h"
#include <cstdlib>

using namespace llvm;
namespace {
constexpr veyk::Transform transforms[] = {
    veyk::promote, veyk::fold, veyk::algebra, veyk::simplifyCFG, veyk::cse,
    veyk::forward, veyk::dce,  veyk::hoist,   veyk::reduce};
static_assert(std::size(transforms) == veyk::passes.size());

StringRef setting(const char *key) {
  const char *value = std::getenv(key);
  return value ? value : "";
}

class VeykPass : public PassInfoMixin<VeykPass> {
  unsigned index;

public:
  explicit VeykPass(unsigned i) : index(i) {}
  PreservedAnalyses run(Function &f, FunctionAnalysisManager &am) {
    auto result = transforms[index](f, am);
    if (setting("VEYK_REPORT") == "1") {
      json::Object record{
          {"function", json::fixUTF8(f.getName())},
          {"pass", StringRef(veyk::passes[index])},
          {"changed", result.changed},
          {"reason", result.changed ? "applied" : result.reason}};
      if (veyk::passes[index] == "reduce") {
        record["trips"] = result.trips;
        record["lanes"] = result.lanes;
        record["score"] = result.score;
      }
      errs() << "veyk-opt " << json::Value(std::move(record)) << "\n";
    }
    return result.changed ? PreservedAnalyses::none()
                          : PreservedAnalyses::all();
  }
};

enum class Stage { Start, Simplified, BeforeVectors };

void schedule(FunctionPassManager &fpm, Stage stage) {
  SmallVector<StringRef> selected;
  setting("VEYK_PIPELINE").split(selected, ',');
  for (unsigned i = 0; i < veyk::passes.size(); ++i) {
    StringRef name(veyk::passes[i]);
    auto at = name == "reduce" ? Stage::BeforeVectors
              : name == "licm" ? Stage::Simplified
                               : Stage::Start;
    if (stage == at && is_contained(selected, name))
      fpm.addPass(VeykPass(i));
  }
}

void schedule(ModulePassManager &mpm, Stage stage) {
  FunctionPassManager fpm;
  schedule(fpm, stage);
  if (!fpm.isEmpty())
    mpm.addPass(createModuleToFunctionPassAdaptor(std::move(fpm)));
}

void registerPlugin(PassBuilder &builder) {
  builder.registerPipelineStartEPCallback(
      [](ModulePassManager &mpm, OptimizationLevel) {
        schedule(mpm, Stage::Start);
      });
  builder.registerPipelineEarlySimplificationEPCallback(
      [](ModulePassManager &mpm, OptimizationLevel) {
        schedule(mpm, Stage::Simplified);
      });
  // Wait for loop rotation and LCSSA, while scalar recurrences are visible.
  builder.registerVectorizerStartEPCallback(
      [](FunctionPassManager &fpm, OptimizationLevel) {
        schedule(fpm, Stage::BeforeVectors);
      });
  builder.registerPipelineParsingCallback(
      [](StringRef name, FunctionPassManager &fpm,
         ArrayRef<PassBuilder::PipelineElement> inner) {
        if (!inner.empty() || !name.consume_front("veyk-"))
          return false;
        for (unsigned i = 0; i < veyk::passes.size(); ++i)
          if (name == StringRef(veyk::passes[i])) {
            fpm.addPass(VeykPass(i));
            return true;
          }
        return false;
      });
}
} // namespace
extern "C" LLVM_ATTRIBUTE_WEAK PassPluginLibraryInfo llvmGetPassPluginInfo() {
  return {LLVM_PLUGIN_API_VERSION, "Veyk", "0.3.0", registerPlugin};
}
