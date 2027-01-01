#include "veyk/Driver.h"
#include "veyk/Passes.h"
#include <algorithm>
#include <iostream>
#include <stdexcept>

namespace veyk {
namespace fs = std::filesystem;

void setPasses(Plan &plan, std::string_view arg) {
  const bool reset = arg.starts_with("--passes=");
  const bool disable = arg.starts_with("--disable=");
  if (reset) {
    plan.enabled.clear();
    plan.observe = false;
    plan.legacy = false;
    plan.originalStencil = false;
  }
  arg.remove_prefix(arg.find('=') + 1);
  if (reset && arg == "none")
    return;
  if (reset && arg == "observe") {
    plan.observe = true;
    return;
  }
  if (reset && arg == "v2") {
    plan.legacy = true;
    plan.enabled.insert(passes.begin(), passes.begin() + v2Count);
    return;
  }
  if (reset && arg == "v3") {
    plan.enabled.insert(passes.begin(), passes.begin() + v3Count);
    return;
  }
  if (reset && arg == "v4") {
    plan.enabled.insert(passes.begin(), passes.begin() + v4Count);
    plan.originalStencil = true;
    return;
  }
  if (reset && arg == "v4.1") {
    plan.enabled.insert(passes.begin(), passes.begin() + v41Count);
    return;
  }
  if (reset && arg == "all") {
    plan.enabled.insert(passes.begin(), passes.end());
    return;
  }
  while (true) {
    auto end = arg.find(',');
    auto name = arg.substr(0, end);
    auto it = std::find(passes.begin(), passes.end(), name);
    if (it == passes.end())
      throw std::invalid_argument("unknown Veyk pass '" + std::string(name) +
                                  "'");
    if (disable)
      plan.enabled.erase(*it);
    else
      plan.enabled.insert(*it);
    if (end == std::string_view::npos)
      return;
    arg.remove_prefix(end + 1);
  }
}

void configurePipeline(const Plan &plan, Command &cmd, std::string_view self) {
  const bool linking =
      plan.action == Action::Link || plan.action == Action::CompileAndLink;
  if (plan.thin && linking) {
    auto linker = resolveTool("VEYK_LD", "ld.lld", self);
    cmd.arguments.push_back("--ld-path=" + linker.string());
    if (!plan.cache.empty())
      cmd.arguments.push_back("-Wl,--thinlto-cache-dir=" +
                              fs::absolute(plan.cache).string());
  }
  if (!plan.profile.empty() && plan.action != Action::Link) {
    if (fs::is_regular_file(plan.profile)) {
      cmd.arguments.push_back("-fprofile-instr-use=" +
                              fs::absolute(plan.profile).string());
      if (!plan.optionalProfile) {
        cmd.arguments.push_back("-Werror=profile-instr-out-of-date");
        cmd.arguments.push_back("-Werror=profile-instr-unprofiled");
      }
    } else if (plan.optionalProfile && !fs::exists(plan.profile)) {
      std::cerr
          << "veyk: warning: missing optional profile, compiling without PGO: "
          << plan.profile << '\n';
    } else {
      throw std::invalid_argument("missing or invalid profile: " +
                                  plan.profile);
    }
  }
  if (plan.action == Action::Link || (plan.enabled.empty() && !plan.observe))
    return;
  if (plan.action == Action::Check || plan.action == Action::Preprocess ||
      !plan.optimizing)
    throw std::invalid_argument(
        "Veyk passes require code generation with -O1 or higher");
  for (const auto &input : plan.inputs)
    if (input.extension() == ".s" || input.extension() == ".S")
      throw std::invalid_argument(
          "compile assembly separately without Veyk passes");

#ifdef VEYK_LLVM_BIN
  // Avoid loading LLVM C++ objects into a compiler with a different ABI.
  const fs::path clang = fs::path(VEYK_LLVM_BIN) / "clang";
  std::error_code ec;
  if (!fs::equivalent(clang, cmd.program, ec))
    throw std::invalid_argument(
        "Veyk passes need the matching clang/clang++ in " VEYK_LLVM_BIN);
  auto location = driverDirectory(self);
  auto plugin = location / "VeykPasses.so";
  if (!fs::is_regular_file(plugin))
    plugin = location.parent_path() / "lib/veyk/VeykPasses.so";
  if (!fs::is_regular_file(plugin))
    throw std::runtime_error(
        "VeykPasses.so missing from build or installation");
  cmd.arguments.push_back("-fpass-plugin=" + plugin.string());
  for (auto name : passes) {
    if (!plan.enabled.contains(name))
      continue;
    if (!cmd.pipeline.empty())
      cmd.pipeline += ",";
    cmd.pipeline += name;
  }
  if (cmd.pipeline.empty())
    cmd.pipeline = "observe";
  if (plan.originalStencil && plan.enabled.contains("stencil"))
    cmd.pipeline += ",original-stencil";
  if (!plan.cost.empty() && plan.cost != "balanced")
    cmd.pipeline += ",cost-" + plan.cost;
  if (plan.edgeRecord == "on")
    cmd.pipeline += ",edge-record";
  if (!plan.edgeProfile.empty()) {
    if (!fs::is_regular_file(plan.edgeProfile))
      throw std::invalid_argument("missing call edge profile");
    cmd.edgeProfile = fs::absolute(plan.edgeProfile).string();
    cmd.pipeline += ",edge-use";
  }
  if (plan.edgeInline == "on")
    cmd.pipeline += ",edge-inline";
  if (plan.edgeLayout == "on")
    cmd.pipeline += ",edge-layout";
  if (plan.dispatchInline == "on")
    cmd.pipeline += ",dispatch-inline";
  if (plan.scratchInline == "on")
    cmd.pipeline += ",scratch-inline";
  if (plan.loopDispatch == "on")
    cmd.pipeline += ",loop-dispatch";
  if (plan.caseChain == "on")
    cmd.pipeline += ",case-chain";
  if (plan.revisit == "on")
    cmd.pipeline += ",inline-revisit";
  if (plan.peel == "on")
    cmd.pipeline += ",switch-peel";
  if (plan.affinity == "on")
    cmd.pipeline += ",inline-affinity";
  if (plan.chains == "on")
    cmd.pipeline += ",call-chain";
  if (plan.hotPath == "on")
    cmd.pipeline += ",hot-path";
  if (plan.pressure == "on")
    cmd.pipeline += ",pressure";
  if (plan.gather == "wide")
    cmd.pipeline += ",gather-wide";
  cmd.reduction = !plan.reduction.empty() ? plan.reduction
                  : plan.legacy           ? "legacy"
                                          : "auto";
  cmd.report = plan.report || cmd.reduction == "report";
#else
  (void)cmd;
  (void)self;
  throw std::invalid_argument(
      "this build has no pass plugin (configure -DVEYK_ENABLE_LLVM=ON)");
#endif
}
} // namespace veyk
