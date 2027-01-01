#include "veyk/Driver.h"

#include <iostream>
#include <stdexcept>
#include <utility>

namespace {

constexpr std::string_view help = R"(Usage: veyk [options] file...
       veyk cross A.bc B.bc [--edge-record=on | --edge-profile=FILE] --out=DIR
       veyk verify INPUT.ll --pass=algebra --out=DIR   (optional lab)
       veyk hls INPUT.cpp --top=NAME --out=DIR        (optional lab)
       veyk doctor | --version | --help

C/C++ driver (V4)
  doctor              Check compiler paths, versions and language modes
  -E, -S, -c          Preprocess, emit assembly, or emit an object
  -fsyntax-only       Check syntax without producing output
  -o <path>           Set output path (default action: compile and link)
  -std=<standard>     Select the host compiler language standard
  -O0..3, -Os, -Oz    Select host optimization level
  -g                  Include debug information
  -I, -D, -U, -L, -l  Headers, macros, library paths and libraries
  -Wall -Wextra -Werror -Wpedantic -pedantic
  -Xlinker <arg>      Pass one argument to the linker (repeat for each token)
  --cxx               Use the C++ driver when linking object files
  -MD -MMD -MP -MF -MT -MQ  Generate and name dependency files
  --trace             Label and print the requested action before executing it
  -###                Print the planned host command without running it
  --                  Treat remaining arguments as file names

Optional LLVM 18 optimizations (-O1 or higher)
  --passes=none|observe|v2|v3|v4|v4.1|all|LIST  Reset pipeline (default: none)
  --enable=LIST --disable=LIST    Modify from left to right
  LIST: ssa,fold,algebra,cfg,cse,load,dce,licm,reduce,
        mem,loadlicm,unroll,fuse,interchange,tile,inline,specialize,ring,stencil,
        gather,coldsize,prefix,hotinline,hotlayout
  --edge-record=on|off            Count direct calls for the edge training runtime
  --edge-profile=FILE             Read matching call-site counts
  --edge-inline=on|off            Rank hot inline sites by measured calls
  --edge-layout=on|off            Place connected hot functions together
  --dispatch-inline=on|off        Inline hot helpers in switch loops
  --scratch-inline=on|off         Expose local scratch buffers to scalarization
  --loop-dispatch=on|off          Prioritize hot cases inside profiled loops
  --case-chain=on|off             Split two or three frequent switch cases
  --inline-revisit=on|off         Revisit remaining direct calls after IPO
  --switch-peel=on|off            Split dominant hotlayout switch cases
  --inline-affinity=on|off        Prioritize dominant hotinline sites
  --call-chain=on|off             Cluster frequent hotlayout call edges
  --hot-path=on|off               Filter infrequent hotinline paths
  --pressure=on|off               Limit estimated live values at hotinline sites
  --gather=walk|wide              Four or eight index reads per step
  --cost=balanced|speed|size      Growth budget for V4.2 passes
  --reduction=auto|keep|late|pair|full|legacy|report|compact  Policy for reduce
  -fprofile-instr-generate        Native instrumentation (set LLVM_PROFILE_FILE)
  -fprofile-generate              Native IR instrumentation for PGO
  -fprofile-instr-use=FILE        Require a merged Clang profile
  --pgo-optional=FILE             Warn and skip if the profile is missing
  -flto=thin [--thin-cache=DIR]   Native ThinLTO with LLD
  --opt-report                    Emit per-function JSON diagnostics on stderr
  -emit-llvm -S|-c                Write text IR or bitcode

RV64 bare metal (Clang + LLD)
  --target=riscv64-unknown-elf   Default ISA/ABI: rv64imc/lp64
  -march=rv64imc -mabi=lp64    Explicit target profile
  --sysroot=<path>              Optional target headers under include/
  -T <script> --ld-path=<path>  Linker script (required) and optional linker
  Environment: VEYK_RV64_CC, VEYK_RV64_CXX, VEYK_LD

Inputs: .c, .cc, .cpp, .cxx, .C, .s, .S, .o, .a
Invoke as veyk++ for object-only C++ links.
Set VEYK_CC and VEYK_CXX to override clang and clang++.
)";

void version() { std::cout << "veyk " VEYK_VERSION " (" VEYK_BUILD ")\n"; }

int doctor(std::string_view self) {
  version();
  bool ok = true;
  for (auto lang : {veyk::Language::C, veyk::Language::Cxx}) {
    try {
      auto compiler = veyk::resolveCompiler(lang, self);
      std::cout << (lang == veyk::Language::C ? "VEYK_CC" : "VEYK_CXX") << " = "
                << compiler.string() << std::endl;
      const int code = veyk::execute({compiler, {"--version"}});
      if (code != 0) {
        std::cerr << "veyk: error: " << compiler << " --version exited with "
                  << code << '\n';
        ok = false;
        continue;
      }
      const bool cxx = lang == veyk::Language::Cxx;
      const char *standard = cxx ? "-std=c++20" : "-std=c17";
      const int probe = veyk::execute(
          {compiler,
           {"-x", cxx ? "c++" : "c", standard, "-fsyntax-only", "/dev/null"}});
      if (probe != 0) {
        std::cerr << "veyk: error: " << compiler << " failed " << standard
                  << " probe (exit " << probe << ")\n";
        ok = false;
      }
    } catch (const std::exception &e) {
      std::cerr << "veyk: error: " << e.what() << '\n';
      ok = false;
    }
  }
  std::cout << "Host drivers: " << (ok ? "OK" : "FAILED") << '\n';
  return ok ? 0 : 1;
}

} // namespace

int main(int argc, char **argv) {
  try {
    std::vector<std::string_view> args(argv + 1, argv + argc);
    if (!args.empty() && (args.front() == "cross" || args.front() == "verify" || args.front() == "hls")) {
#ifdef VEYK_LAB
      auto script = veyk::driverDirectory(argv[0]) / "veyk-lab.py";
      veyk::Command cmd{veyk::resolveTool("VEYK_PYTHON", "python3", argv[0]),
                        {"-B", script.string()}};
      cmd.arguments.insert(cmd.arguments.end(), argv + 1, argv + argc);
      return veyk::execute(cmd);
#else
      throw std::invalid_argument(
          "configure with VEYK_ENABLE_LLVM and VEYK_ENABLE_LAB");
#endif
    }
    if (args.size() == 1) {
      if (args[0] == "--help" || args[0] == "-h") {
        std::cout << help;
        return 0;
      }
      if (args[0] == "--version") {
        version();
        return 0;
      }
      if (args[0] == "doctor")
        return doctor(argv[0]);
    }

    auto plan = veyk::planCompilation(args);
    if (std::filesystem::path(argv[0]).filename() == "veyk++")
      plan.language = veyk::Language::Cxx;
    auto command = veyk::makeCommand(plan, argv[0]);
    veyk::configurePipeline(plan, command, argv[0]);
    if (plan.dryRun) {
      std::cerr << veyk::render(command) << '\n';
      return 0;
    }
    if (plan.trace)
      std::cerr << "veyk [" << veyk::actionName(plan.action) << "] "
                << veyk::render(command) << '\n';
    return veyk::runJob(plan, std::move(command));
  } catch (const std::invalid_argument &error) {
    std::cerr << "veyk: error: " << error.what() << '\n';
    return 2;
  } catch (const std::system_error &error) {
    std::cerr << "veyk: error: " << error.what() << '\n';
    return 126;
  } catch (const std::exception &error) {
    std::cerr << "veyk: error: " << error.what() << '\n';
    return 127;
  }
}
