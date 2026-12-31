#include "veyk/Driver.h"

#include <iostream>
#include <stdexcept>

using namespace std::literals;

int main() {
  // Keep assertions active in release builds.
  int errors = 0;
  const auto check = [&](bool ok, const char *message) {
    if (!ok) {
      std::cerr << message << '\n';
      ++errors;
    }
  };

  const std::string_view cArgs[]{"-###",    "-O2", "-I",     "includes.cpp",
                                 "input.c", "-o",  "out.cpp"};
  const auto c = veyk::planCompilation(cArgs);
  check(c.dryRun && c.language == veyk::Language::C,
        "option values affected language selection");
  check(c.arguments == std::vector<std::string>{"-O2", "-I", "includes.cpp",
                                                "input.c", "-o", "out.cpp"},
        "the driver should remove -### and preserve all other argument "
        "boundaries");

  for (auto file : {"a.cpp"sv, "b.cc"sv, "c.cxx"sv, "d.C"sv}) {
    const std::string_view args[]{"-c", file};
    const auto plan = veyk::planCompilation(args);
    check(plan.language == veyk::Language::Cxx && !plan.dryRun,
          "incorrect C++ driver");
  }

  const std::string_view objects[]{"--cxx", "main.o", "libexample.a"};
  const auto link = veyk::planCompilation(objects);
  check(link.language == veyk::Language::Cxx &&
            link.arguments.front() == "main.o",
        "incorrect object link plan");

  const std::string_view positional[]{"--", "-source.c", "@other.c"};
  check(veyk::planCompilation(positional).arguments ==
            std::vector<std::string>{"./-source.c", "./@other.c"},
        "positional paths must not become host options");
  const std::string_view passes[]{"-O2",
                                  "--enable=cse,load",
                                  "--passes=fold,dce",
                                  "--disable=fold",
                                  "--enable=ssa",
                                  "f.c"};
  const auto optimized = veyk::planCompilation(passes);
  check(optimized.optimizing &&
            optimized.enabled == std::set<std::string_view>{"dce", "ssa"} &&
            optimized.arguments == std::vector<std::string>{"-O2", "f.c"},
        "pass selection must honor resets, independent switches and option "
        "order");
  return errors != 0;
}
