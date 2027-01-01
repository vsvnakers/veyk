#include "veyk/Driver.h"

#include <algorithm>
#include <initializer_list>
#include <stdexcept>

namespace veyk {
namespace {

bool isOneOf(std::string_view value,
             std::initializer_list<std::string_view> choices) {
  return std::find(choices.begin(), choices.end(), value) != choices.end();
}

bool isFlag(std::string_view arg) {
  for (auto prefix : {"-std=", "-mmacosx-version-min=", "-stdlib=", "-Wl,",
                      "-fvisibility="}) {
    if (arg.starts_with(prefix) && arg != prefix)
      return true;
  }
  if (arg.size() > 2 &&
      isOneOf(arg.substr(0, 2), {"-I", "-D", "-U", "-L", "-l"}))
    return true;
  return isOneOf(arg, {"-O",
                       "-O0",
                       "-O1",
                       "-O2",
                       "-O3",
                       "-Os",
                       "-Oz",
                       "-Og",
                       "-g",
                       "-g0",
                       "-g1",
                       "-g2",
                       "-g3",
                       "-Wall",
                       "-Wextra",
                       "-Werror",
                       "-Wpedantic",
                       "-pedantic",
                       "-v",
                       "-pthread",
                       "-MD",
                       "-MMD",
                       "-MP",
                       "-fPIC",
                       "-fpic",
                       "-fPIE",
                       "-fpie",
                       "-fno-omit-frame-pointer",
                       "-fno-exceptions",
                       "-fno-rtti"});
}

} // namespace

std::string_view actionName(Action action) {
  switch (action) {
  case Action::Preprocess:
    return "preprocess";
  case Action::Check:
    return "syntax";
  case Action::Assembly:
    return "assembly";
  case Action::Object:
    return "compile";
  case Action::CompileAndLink:
    return "compile+link";
  case Action::Link:
    return "link";
  }
  throw std::logic_error("unknown driver action");
}

Plan planCompilation(std::span<const std::string_view> args) {
  Plan plan;
  bool c = false, cxx = false, hasObject = false;
  std::string_view mode;
  bool positional = false, hasSource = false;

  // CMake requests a linker depfile independently of -MD/-MF. Keep the
  // original spelling and remember just the filename for output staging.
  bool expectLinkDep = false;
  auto linkerArg = [&](std::string_view value, size_t offset) {
    constexpr std::string_view prefix = "--dependency-file=";
    if (!expectLinkDep) {
      if (value == "--dependency-file") {
        expectLinkDep = true;
        return;
      }
      if (!value.starts_with(prefix))
        return;
      value.remove_prefix(prefix.size());
      offset += prefix.size();
    }
    if (value.empty() || plan.linkDep)
      throw std::invalid_argument("empty or duplicate linker dependency file");
    plan.linkDep = LinkDepFile{plan.arguments.size(), offset, value.size()};
    expectLinkDep = false;
  };

  for (size_t i = 0; i < args.size(); ++i) {
    const auto arg = args[i];
    if (!positional && arg == "--") {
      positional = true;
      continue;
    }
    if (!positional && arg.starts_with('-')) {
      if (arg.starts_with("--passes=") || arg.starts_with("--enable=") ||
          arg.starts_with("--disable=")) {
        setPasses(plan, arg);
        continue;
      }
      if (arg == "--opt-report") {
        plan.report = true;
        continue;
      }
      if (arg == "-emit-llvm") {
        plan.emitIR = true;
        plan.arguments.emplace_back(arg);
        continue;
      }
      if (arg.starts_with("-O"))
        plan.optimizing = arg != "-O0";
      auto option = [&](std::string_view prefix, std::string &value) {
        if (!arg.starts_with(prefix))
          return false;
        if (arg.size() == prefix.size() || !value.empty())
          throw std::invalid_argument("empty or duplicate " +
                                      std::string(prefix));
        value = arg.substr(prefix.size());
        return true;
      };
      if (option("--edge-profile=", plan.edgeProfile))
        continue;
      if (option("--edge-record=", plan.edgeRecord) ||
          option("--edge-inline=", plan.edgeInline) ||
          option("--edge-layout=", plan.edgeLayout)) {
        for (const auto *v :
             {&plan.edgeRecord, &plan.edgeInline, &plan.edgeLayout})
          if (!v->empty() && !isOneOf(*v, {"on", "off"}))
            throw std::invalid_argument("expected on or off for edge policy");
        continue;
      }
      if (option("--dispatch-inline=", plan.dispatchInline) ||
          option("--scratch-inline=", plan.scratchInline)) {
        if ((!plan.dispatchInline.empty() &&
             !isOneOf(plan.dispatchInline, {"on", "off"})) ||
            (!plan.scratchInline.empty() &&
             !isOneOf(plan.scratchInline, {"on", "off"})))
          throw std::invalid_argument("expected on or off for helper policy");
        continue;
      }
      if (option("--loop-dispatch=", plan.loopDispatch) ||
          option("--case-chain=", plan.caseChain)) {
        if ((!plan.loopDispatch.empty() &&
             !isOneOf(plan.loopDispatch, {"on", "off"})) ||
            (!plan.caseChain.empty() &&
             !isOneOf(plan.caseChain, {"on", "off"})))
          throw std::invalid_argument("expected on or off for dispatch policy");
        continue;
      }
      if (option("--inline-revisit=", plan.revisit) ||
          option("--switch-peel=", plan.peel)) {
        if ((!plan.revisit.empty() && !isOneOf(plan.revisit, {"on", "off"})) ||
            (!plan.peel.empty() && !isOneOf(plan.peel, {"on", "off"})))
          throw std::invalid_argument("expected on or off for PGO policy");
        continue;
      }
      if (option("--inline-affinity=", plan.affinity)) {
        if (!isOneOf(plan.affinity, {"on", "off"}))
          throw std::invalid_argument("expected --inline-affinity=on|off");
        continue;
      }
      if (option("--call-chain=", plan.chains)) {
        if (!isOneOf(plan.chains, {"on", "off"}))
          throw std::invalid_argument("expected --call-chain=on|off");
        continue;
      }
      if (option("--hot-path=", plan.hotPath)) {
        if (!isOneOf(plan.hotPath, {"on", "off"}))
          throw std::invalid_argument("expected --hot-path=on|off");
        continue;
      }
      if (option("--pressure=", plan.pressure)) {
        if (!isOneOf(plan.pressure, {"on", "off"}))
          throw std::invalid_argument("expected --pressure=on|off");
        continue;
      }
      if (option("--gather=", plan.gather)) {
        if (!isOneOf(plan.gather, {"walk", "wide"}))
          throw std::invalid_argument("unknown gather policy: " + plan.gather);
        continue;
      }
      if (option("--cost=", plan.cost)) {
        if (!isOneOf(plan.cost, {"balanced", "speed", "size"}))
          throw std::invalid_argument("unknown cost policy: " + plan.cost);
        continue;
      }
      if (option("--reduction=", plan.reduction)) {
        if (!isOneOf(plan.reduction, {"auto", "keep", "late", "pair", "full",
                                      "legacy", "report", "compact"}))
          throw std::invalid_argument("unknown reduction policy: " +
                                      plan.reduction);
        continue;
      }
      if (arg == "-flto=thin") {
        plan.thin = true;
        plan.arguments.emplace_back(arg);
        continue;
      }
      if (arg == "-fprofile-instr-generate" || arg == "-fprofile-generate") {
        if (plan.generate)
          throw std::invalid_argument("multiple profile generation modes");
        plan.generate = true;
        plan.arguments.emplace_back(arg);
        continue;
      }
      if (arg.starts_with("--pgo-optional="))
        plan.optionalProfile = true;
      if (option("-fprofile-instr-use=", plan.profile) ||
          option("--pgo-optional=", plan.profile) ||
          option("--thin-cache=", plan.cache))
        continue;
      auto &target = plan.target;
      if (option("--target=", target.triple) ||
          option("-march=", target.arch) || option("-mabi=", target.abi) ||
          option("--sysroot=", target.sysroot) ||
          option("--ld-path=", target.linker))
        continue;
      if (arg == "-arch" || arg == "-isysroot" || arg == "-framework" ||
          arg.starts_with("-mmacosx-version-min="))
        target.hostOnly = true;
      if (arg == "-###") {
        plan.dryRun = true;
        continue;
      }
      if (arg == "--trace") {
        plan.trace = true;
        continue;
      }
      if (arg == "--cxx") {
        cxx = true;
        continue;
      }
      if (isOneOf(arg, {"-o", "-I", "-D", "-U", "-L", "-l", "-arch",
                        "-isysroot", "-isystem", "-include", "-MT", "-MQ",
                        "-MF", "-framework", "-T", "-Xlinker"})) {
        // -Xlinker consumes exactly one opaque token, including leading dashes.
        if (i + 1 == args.size() || args[i + 1].empty() ||
            (arg != "-Xlinker" && args[i + 1].starts_with('-') &&
             args[i + 1] != "-"))
          throw std::invalid_argument("missing value after " +
                                      std::string(arg));
        if (args[i + 1].starts_with('@'))
          throw std::invalid_argument(
              "response files are unsupported (use ./ for a literal path)");
        if (arg == "-T" || arg == "-include")
          plan.auxiliaryInputs.emplace_back(args[i + 1]);
        if (arg == "-T") {
          if (target.hasScript)
            throw std::invalid_argument("multiple -T options");
          target.hasScript = true;
        }
        if (arg == "-o") {
          if (plan.outputIndex)
            throw std::invalid_argument("multiple -o options");
          plan.outputIndex = plan.arguments.size() + 1;
        } else if (arg == "-MF") {
          if (plan.depIndex)
            throw std::invalid_argument("multiple -MF options");
          plan.depIndex = plan.arguments.size() + 1;
        } else if (arg == "-MT" || arg == "-MQ") {
          plan.namedDependencyTarget = true;
        }
        plan.arguments.emplace_back(arg);
        if (arg == "-Xlinker")
          linkerArg(args[i + 1], 0);
        plan.arguments.emplace_back(args[++i]);
        continue;
      }
      if (arg.starts_with("-Wl,")) {
        for (size_t start = 4; start < arg.size();) {
          const auto end = arg.find(',', start);
          linkerArg(arg.substr(start, end - start), start);
          if (end == std::string_view::npos)
            break;
          start = end + 1;
        }
      }
      if (arg == "-MD" || arg == "-MMD")
        plan.dependencies = true;
      if (isOneOf(arg, {"-E", "-S", "-c", "-fsyntax-only"})) {
        if (!mode.empty() && mode != arg)
          throw std::invalid_argument(
              "conflicting actions: " + std::string(mode) + " and " +
              std::string(arg));
        mode = arg;
      } else if (!isFlag(arg)) {
        throw std::invalid_argument("unsupported option '" + std::string(arg) +
                                    "' (see --help)");
      }
      plan.arguments.emplace_back(arg);
      continue;
    }

    const auto suffix = std::filesystem::path(arg).extension().string();
    if (suffix == ".c")
      c = true;
    else if (isOneOf(suffix, {".cc", ".cpp", ".cxx", ".C"}))
      cxx = true;
    else if (isOneOf(suffix, {".s", ".S"}))
      hasSource = true;
    else if (isOneOf(suffix, {".o", ".a"}))
      hasObject = true;
    else
      throw std::invalid_argument("unsupported input '" + std::string(arg) +
                                  "'");
    hasSource |= !isOneOf(suffix, {".o", ".a"});
    plan.inputIndices.push_back(plan.arguments.size());
    plan.inputs.emplace_back(arg);
    // Keep positional files from becoming options or response files in Clang.
    if (arg.starts_with('-') || arg.starts_with('@'))
      plan.arguments.push_back("./" + std::string(arg));
    else
      plan.arguments.emplace_back(arg);
  }

  if (expectLinkDep)
    throw std::invalid_argument("missing value after --dependency-file");
  if (plan.inputs.empty())
    throw std::invalid_argument("no input files (see --help)");
  if (c && cxx)
    throw std::invalid_argument(
        "compile C and C++ separately with -c, then link with --cxx");
  if (!mode.empty() && hasObject)
    throw std::invalid_argument(
        "objects and archives are only valid when linking");
  if (!mode.empty() && plan.inputs.size() > 1 && plan.outputIndex)
    throw std::invalid_argument(
        "cannot use one -o for multiple compile-only inputs");
  if (mode == "-fsyntax-only" && plan.outputIndex)
    throw std::invalid_argument(
        "-fsyntax-only does not produce an output file");

  if (plan.depIndex && !plan.dependencies)
    throw std::invalid_argument("-MF requires -MD or -MMD");
  if (plan.dependencies && plan.inputs.size() > 1)
    throw std::invalid_argument(
        "dependency generation requires a single input");
  if (plan.emitIR && mode != "-S" && mode != "-c")
    throw std::invalid_argument("-emit-llvm requires -S or -c");
  if (mode == "-E")
    plan.action = Action::Preprocess;
  else if (mode == "-fsyntax-only")
    plan.action = Action::Check;
  else if (mode == "-S")
    plan.action = Action::Assembly;
  else if (mode == "-c")
    plan.action = Action::Object;
  else
    plan.action = hasSource ? Action::CompileAndLink : Action::Link;
  plan.language = cxx ? Language::Cxx : Language::C;
  if (plan.generate && !plan.profile.empty())
    throw std::invalid_argument(
        "cannot generate and consume a profile together");
  if (plan.target.cross() &&
      (plan.generate || !plan.profile.empty() || plan.thin))
    throw std::invalid_argument(
        "PGO and ThinLTO currently require a native target");
  if (!plan.cache.empty() &&
      (!plan.thin || plan.cache.find(',') != std::string::npos))
    throw std::invalid_argument(
        "--thin-cache requires -flto=thin and a path without commas");
  const bool consume = plan.edgeInline == "on" || plan.edgeLayout == "on";
  if (consume != !plan.edgeProfile.empty() ||
      (plan.edgeRecord == "on" && consume))
    throw std::invalid_argument("use --edge-record=on separately or supply "
                                "--edge-profile with an edge policy");
  if ((consume || plan.edgeRecord == "on") &&
      (plan.inputs.size() != 1 || !hasSource || plan.target.cross() ||
       plan.thin || !plan.enabled.contains("hotinline") ||
       plan.profile.empty() ||
       (plan.edgeLayout == "on" && !plan.enabled.contains("hotlayout"))))
    throw std::invalid_argument(
        "edge profiling needs one native PGO source and hotinline (also "
        "hotlayout for edge layout)");
  if ((plan.dispatchInline == "on" || plan.scratchInline == "on") &&
      !plan.enabled.contains("hotinline") && hasSource)
    throw std::invalid_argument("helper policy requires --enable=hotinline");
  if ((plan.loopDispatch == "on" || plan.caseChain == "on") &&
      !plan.enabled.contains("hotlayout") && hasSource)
    throw std::invalid_argument("dispatch policy requires --enable=hotlayout");
  if (plan.peel == "on" && !plan.enabled.contains("hotlayout") && hasSource)
    throw std::invalid_argument("--switch-peel requires --enable=hotlayout");
  if (plan.chains == "on" && !plan.enabled.contains("hotlayout") && hasSource)
    throw std::invalid_argument("--call-chain requires --enable=hotlayout");
  if ((plan.hotPath == "on" || plan.pressure == "on" || plan.affinity == "on" ||
       plan.revisit == "on") &&
      !plan.enabled.contains("hotinline") && hasSource)
    throw std::invalid_argument("inlining policy requires --enable=hotinline");
  if (!plan.gather.empty() && !plan.enabled.contains("gather") && hasSource)
    throw std::invalid_argument("--gather requires --enable=gather");
  if (!plan.reduction.empty() && !plan.enabled.contains("reduce") && hasSource)
    throw std::invalid_argument("--reduction requires --enable=reduce");
  if (!plan.profile.empty())
    plan.auxiliaryInputs.emplace_back(plan.profile);
  validateTarget(plan);
  return plan;
}

} // namespace veyk
