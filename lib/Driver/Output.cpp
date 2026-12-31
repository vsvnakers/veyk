#include "veyk/Driver.h"

#include <cerrno>
#include <cstdlib>
#include <fstream>
#include <set>
#include <stdexcept>
#include <system_error>
#include <unistd.h>

namespace veyk {
namespace fs = std::filesystem;
namespace {

// Each output is prepared beside its destination so rename stays on one
// filesystem. No previous artifact needs to be moved out of a user's way.
struct Output {
  fs::path finalPath;
  fs::path directory;
  fs::path staged;

  Output() = default;
  Output(const Output &) = delete;
  Output &operator=(const Output &) = delete;
  ~Output() {
    std::error_code ignored;
    if (!directory.empty())
      fs::remove_all(directory, ignored);
  }

  void prepare(std::string &arg, const Plan &plan) {
    if (arg == "-" || arg == "/dev/null")
      return;
    finalPath = arg;
    if (fs::is_symlink(finalPath) ||
        (fs::exists(finalPath) && !fs::is_regular_file(finalPath)))
      throw std::invalid_argument("expected a regular output file: " + arg);
    for (const auto *files : {&plan.inputs, &plan.auxiliaryInputs})
      for (const auto &input : *files) {
        std::error_code error;
        if (fs::equivalent(input, finalPath, error))
          throw std::invalid_argument("output would overwrite an input: " +
                                      arg);
      }

    auto pattern = (finalPath.parent_path() / ".veyk-XXXXXX").string();
    if (!::mkdtemp(pattern.data()))
      throw std::system_error(errno, std::generic_category(),
                              "cannot stage " + arg);
    directory = pattern;
    staged = directory / finalPath.filename();
    arg = staged.string();
  }

  void check() const {
    if (!staged.empty() && !fs::is_regular_file(staged))
      throw std::runtime_error("compiler produced no output for " +
                               finalPath.string());
  }

  void publish() const {
    if (staged.empty())
      return;
    // Darwin compilers may create a companion debug bundle for a one-step link.
    const fs::path symbols = staged.string() + ".dSYM";
    if (fs::is_directory(symbols)) {
      const fs::path bundle = finalPath.string() + ".dSYM";
      // An existing dSYM is a nonempty directory. Replace generated entries
      // individually, keeping unrelated files and never following symlinks.
      for (const auto &entry : fs::recursive_directory_iterator(symbols)) {
        auto dest = bundle / entry.path().lexically_relative(symbols);
        if (fs::is_symlink(bundle) || fs::is_symlink(dest))
          throw std::invalid_argument("refusing symlink in " + bundle.string());
        if (entry.is_directory())
          fs::create_directories(dest);
        else
          fs::rename(entry.path(), dest);
      }
    }
    fs::rename(staged, finalPath);
  }
};

// GNU ld and LLD take the Make rule target from -o. Only replace that
// leading target, leaving the prerequisites and any phony rules untouched.
void fixLinkTarget(const Output &dep, const Output &primary) {
  if (dep.staged.empty() || primary.staged.empty())
    return;
  std::ifstream in(dep.staged, std::ios::binary);
  in.exceptions(std::ios::badbit | std::ios::failbit);
  std::string text(fs::file_size(dep.staged), '\0');
  in.read(text.data(), text.size());
  in.close();
  const auto staged = primary.staged.string();
  if (!text.starts_with(staged + ":"))
    return;
  text.replace(0, staged.size(), primary.finalPath.string());
  std::ofstream out(dep.staged, std::ios::binary);
  out.exceptions(std::ios::badbit | std::ios::failbit);
  out << text;
  out.close();
}

const char *outputSuffix(const Plan &plan) {
  if (plan.emitIR)
    return plan.action == Action::Object ? ".bc" : ".ll";
  return plan.action == Action::Object ? ".o" : ".s";
}

// The native driver otherwise writes some .o files before discovering a
// failure in another source. Publish only once every translation unit passes.
int compileMany(const Plan &plan, const Command &command) {
  const auto count = plan.inputs.size();
  std::vector<Output> outputs(count);
  std::set<fs::path> names;
  for (size_t i = 0; i < count; ++i) {
    auto name = plan.inputs[i]
                    .filename()
                    .replace_extension(outputSuffix(plan))
                    .string();
    if (!names.insert(name).second)
      throw std::invalid_argument("duplicate implicit output: " + name);
    outputs[i].prepare(name, plan);
    auto job = command;
    for (size_t j = count; j-- > 0;) {
      if (j != i)
        job.arguments.erase(job.arguments.begin() + plan.inputIndices[j]);
    }
    job.arguments.insert(job.arguments.end(), {"-o", name});
    if (const int code = execute(job))
      return code;
    outputs[i].check();
  }
  for (const auto &output : outputs)
    output.publish();
  return 0;
}

} // namespace

int runJob(const Plan &plan, Command command) {
  if (plan.inputs.size() > 1 &&
      (plan.action == Action::Object || plan.action == Action::Assembly))
    return compileMany(plan, command);
  auto &args = command.arguments;
  auto output = plan.outputIndex;
  if (!output) {
    fs::path name;
    if (plan.action == Action::Link || plan.action == Action::CompileAndLink)
      name = "a.out";
    else if (plan.inputs.size() == 1 &&
             (plan.action == Action::Object || plan.action == Action::Assembly))
      name =
          plan.inputs.front().filename().replace_extension(outputSuffix(plan));
    if (!name.empty()) {
      args.insert(args.end(), {"-o", name.string()});
      output = args.size() - 1;
    }
  }

  Output primary, dep, linkDep;
  if (plan.dependencies) {
    const auto target =
        output ? fs::path(args[*output])
               : plan.inputs.front().filename().replace_extension(".o");
    auto index = plan.depIndex;
    if (!index) {
      args.insert(args.end(),
                  {"-MF", fs::path(target).replace_extension(".d").string()});
      index = args.size() - 1;
    }
    if (output && fs::absolute(args[*index]).lexically_normal() ==
                      fs::absolute(target).lexically_normal())
      throw std::invalid_argument("dependency file and output must differ");
    dep.prepare(args[*index], plan);
    if (!plan.namedDependencyTarget)
      args.insert(args.end(), {"-MQ", target.string()});
  }
  if (plan.linkDep &&
      (plan.action == Action::Link || plan.action == Action::CompileAndLink)) {
    const auto [index, offset, length] = *plan.linkDep;
    auto path = args[index].substr(offset, length);
    const auto absolute = fs::absolute(path).lexically_normal();
    if (absolute == fs::absolute(args[*output]).lexically_normal() ||
        (!dep.finalPath.empty() &&
         absolute == fs::absolute(dep.finalPath).lexically_normal()))
      throw std::invalid_argument(
          "linker dependency file conflicts with another output");
    linkDep.prepare(path, plan);
    args[index].replace(offset, length, path);
  }
  if (output)
    primary.prepare(args[*output], plan);

  const int status = execute(command);
  if (status != 0)
    return status;
  primary.check();
  dep.check();
  linkDep.check();
  fixLinkTarget(linkDep, primary);
  linkDep.publish();
  dep.publish();
  primary.publish();
  return 0;
}

} // namespace veyk
