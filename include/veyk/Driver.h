#pragma once

#include <filesystem>
#include <optional>
#include <set>
#include <span>
#include <string>
#include <string_view>
#include <vector>

namespace veyk {

enum class Language { C, Cxx };

enum class Action { Preprocess, Check, Assembly, Object, CompileAndLink, Link };
std::string_view actionName(Action action);

struct Target {
  std::string triple, arch, abi, sysroot, linker;
  bool hasScript = false;
  bool hostOnly = false;
  bool cross() const { return !triple.empty(); }
};

// A linker depfile path may occupy only part of an argument.
struct LinkDepFile {
  std::size_t index, offset, length;
};

struct Plan {
  Target target;
  Action action = Action::CompileAndLink;
  bool trace = false;
  bool observe = false, report = false, optimizing = false, emitIR = false;
  std::set<std::string_view> enabled;
  bool originalStencil = false;
  bool legacy = false, thin = false, generate = false, optionalProfile = false;
  std::string reduction, cache, profile;
  std::string cost, gather, hotPath, pressure, affinity, chains, revisit, peel;
  std::string edgeRecord, edgeProfile, edgeInline, edgeLayout;
  std::string loopDispatch, caseChain, dispatchInline, scratchInline;
  std::vector<std::filesystem::path> inputs;
  std::vector<std::size_t> inputIndices;
  std::vector<std::filesystem::path> auxiliaryInputs;
  std::optional<std::size_t> outputIndex;
  std::optional<std::size_t> depIndex;
  std::optional<LinkDepFile> linkDep;
  bool dependencies = false;
  bool namedDependencyTarget = false;
  Language language = Language::C;
  bool dryRun = false;
  std::vector<std::string> arguments;
};

// Parsing is independent of installed tools. Invalid requests throw
// std::invalid_argument before any subprocess is started.
Plan planCompilation(std::span<const std::string_view> args);

struct Command {
  std::filesystem::path program;
  std::vector<std::string> arguments;
  bool isolate = false;
  std::string pipeline{};
  bool report = false;
  std::string reduction{}, edgeProfile{};
};

void setPasses(Plan &plan, std::string_view arg);
void configurePipeline(const Plan &plan, Command &command,
                       std::string_view self);
std::filesystem::path driverDirectory(std::string_view self);
void validateTarget(const Plan &plan);
Command makeCommand(Plan &plan, std::string_view self);
std::filesystem::path resolveTool(const char *key, std::string_view fallback,
                                  std::string_view self,
                                  std::string_view overrideName = {});
std::filesystem::path resolveCompiler(Language language, std::string_view self);
std::string render(const Command &command);
int execute(const Command &command);
int runJob(const Plan &plan, Command command);

} // namespace veyk
