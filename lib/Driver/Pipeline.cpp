#include "veyk/Driver.h"
#include "veyk/Passes.h"
#include <algorithm>
#include <stdexcept>

namespace veyk {
namespace fs = std::filesystem;

void setPasses(Plan &plan, std::string_view arg) {
  const bool reset = arg.starts_with("--passes=");
  const bool disable = arg.starts_with("--disable=");
  if (reset) {
    plan.enabled.clear();
    plan.observe = false;
  }
  arg.remove_prefix(arg.find('=') + 1);
  if (reset && arg == "none")
    return;
  if (reset && arg == "observe") {
    plan.observe = true;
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
  cmd.report = plan.report;
#else
  (void)cmd;
  (void)self;
  throw std::invalid_argument(
      "this build has no pass plugin (configure -DVEYK_ENABLE_LLVM=ON)");
#endif
}
} // namespace veyk
