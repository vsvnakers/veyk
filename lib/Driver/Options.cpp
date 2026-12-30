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
  bool c = false, cxx = false, hasOutput = false, hasObject = false;
  std::string_view mode;
  size_t inputs = 0;
  bool positional = false, hasSource = false;

  for (size_t i = 0; i < args.size(); ++i) {
    const auto arg = args[i];
    if (!positional && arg == "--") {
      positional = true;
      continue;
    }
    if (!positional && arg.starts_with('-')) {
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
                        "-MF", "-framework"})) {
        if (i + 1 == args.size() || args[i + 1].empty() ||
            (args[i + 1].starts_with('-') && args[i + 1] != "-"))
          throw std::invalid_argument("missing value after " +
                                      std::string(arg));
        if (args[i + 1].starts_with('@'))
          throw std::invalid_argument(
              "response files are unsupported (use ./ for a literal path)");
        if (arg == "-o") {
          if (hasOutput)
            throw std::invalid_argument("multiple -o options");
          hasOutput = true;
        }
        plan.arguments.emplace_back(arg);
        plan.arguments.emplace_back(args[++i]);
        continue;
      }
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
    else if (isOneOf(suffix, {".o", ".a"}))
      hasObject = true;
    else
      throw std::invalid_argument("unsupported input '" + std::string(arg) +
                                  "'");
    hasSource |= !isOneOf(suffix, {".o", ".a"});
    ++inputs;
    // Keep positional files from becoming options or response files in Clang.
    if (arg.starts_with('-') || arg.starts_with('@'))
      plan.arguments.push_back("./" + std::string(arg));
    else
      plan.arguments.emplace_back(arg);
  }

  if (!inputs)
    throw std::invalid_argument("no input files (see --help)");
  if (c && cxx)
    throw std::invalid_argument(
        "compile C and C++ separately with -c, then link with --cxx");
  if (!mode.empty() && hasObject)
    throw std::invalid_argument(
        "objects and archives are only valid when linking");
  if (!mode.empty() && inputs > 1 && hasOutput)
    throw std::invalid_argument(
        "cannot use one -o for multiple compile-only inputs");
  if (mode == "-fsyntax-only" && hasOutput)
    throw std::invalid_argument(
        "-fsyntax-only does not produce an output file");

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
  return plan;
}

} // namespace veyk
