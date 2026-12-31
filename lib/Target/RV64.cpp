#include "veyk/Driver.h"

#include <stdexcept>
#include <utility>

namespace veyk {

static bool links(Action action) {
  return action == Action::Link || action == Action::CompileAndLink;
}

void validateTarget(const Plan &plan) {
  const auto &target = plan.target;
  if (!target.cross()) {
    if (!target.abi.empty() || !target.arch.empty() ||
        !target.sysroot.empty() || !target.linker.empty() || target.hasScript)
      throw std::invalid_argument(
          "target options require --target=riscv64-unknown-elf");
    return;
  }
  if (target.triple != "riscv64-unknown-elf")
    throw std::invalid_argument("unsupported target: " + target.triple);
  if (target.hostOnly)
    throw std::invalid_argument("host SDK options cannot be used for RV64");
  if ((!target.arch.empty() && target.arch != "rv64imc") ||
      (!target.abi.empty() && target.abi != "lp64"))
    throw std::invalid_argument("V1 supports only -march=rv64imc -mabi=lp64");
  if (links(plan.action) && !target.hasScript)
    throw std::invalid_argument("bare-metal link requires -T <linker-script>");
  if (!links(plan.action) && (target.hasScript || !target.linker.empty()))
    throw std::invalid_argument("linker options require a link action");
}

Command makeCommand(Plan &plan, std::string_view self) {
  const auto &target = plan.target;
  if (!target.cross())
    return {resolveCompiler(plan.language, self), std::move(plan.arguments)};

  const bool cxx = plan.language == Language::Cxx;
  auto compiler = resolveTool(cxx ? "VEYK_RV64_CXX" : "VEYK_RV64_CC",
                              cxx ? "clang++" : "clang", self);
  auto args = std::move(plan.arguments);
  args.insert(args.end(), {"--no-default-config", "--target=" + target.triple,
                           "-march=rv64imc", "-mabi=lp64", "-mcmodel=medany",
                           "-ffreestanding", "-nostdlibinc"});
  if (cxx)
    args.insert(args.end(), {"-nostdinc++", "-fno-exceptions", "-fno-rtti"});
  if (!target.sysroot.empty()) {
    auto root = std::filesystem::absolute(target.sysroot);
    if (!std::filesystem::is_directory(root))
      throw std::invalid_argument("missing target sysroot: " + root.string());
    args.insert(args.end(), {"--sysroot=" + root.string(), "-isystem",
                             (root / "include").string()});
  }
  if (links(plan.action)) {
    auto linker = resolveTool("VEYK_LD", "ld.lld", self, target.linker);
    args.insert(args.end(), {"-nostdlib", "--ld-path=" + linker.string()});
  }
  return {compiler, std::move(args), true};
}

} // namespace veyk
