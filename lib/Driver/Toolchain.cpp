#include "veyk/Driver.h"

#include <cerrno>
#include <cstdlib>
#include <iostream>
#include <spawn.h>
#include <stdexcept>
#include <sys/wait.h>
#include <system_error>
#include <unistd.h>

extern char **environ;

namespace veyk {
namespace fs = std::filesystem;
namespace {

bool executable(const fs::path &path) {
  std::error_code error;
  return fs::is_regular_file(path, error) && ::access(path.c_str(), X_OK) == 0;
}

fs::path findProgram(std::string_view name) {
  if (name.empty())
    return {};
  if (name.find('/') != std::string_view::npos)
    return executable(name) ? fs::absolute(name) : fs::path{};

  const char *env = std::getenv("PATH");
  if (!env)
    return {};
  std::string_view path(env);
  while (true) {
    const auto end = path.find(':');
    auto dir = path.substr(0, end);
    const auto candidate = fs::path(dir.empty() ? "." : dir) / name;
    // Do not canonicalize clang++: Clang selects its mode from argv[0].
    if (executable(candidate))
      return fs::absolute(candidate);
    if (end == std::string_view::npos)
      return {};
    path.remove_prefix(end + 1);
  }
}

std::string quote(std::string_view value) {
  std::string text = "'";
  for (char ch : value) {
    if (ch == '\'')
      text += "'\\''";
    else
      text += ch;
  }
  return text + "'";
}

} // namespace

fs::path resolveCompiler(Language language, std::string_view self) {
  const bool cxx = language == Language::Cxx;
  const char *key = cxx ? "VEYK_CXX" : "VEYK_CC";
  const char *configured = std::getenv(key);
  const std::string name =
      configured ? configured : (cxx ? "clang++" : "clang");
  auto compiler = findProgram(name);
  if (compiler.empty())
    throw std::runtime_error("cannot find executable '" + name + "' for " +
                             key + " (set " + key + " to a compiler path)");
  auto driver = findProgram(self);
  if (!driver.empty() && fs::equivalent(driver, compiler))
    throw std::runtime_error(std::string(key) + " points to Veyk itself");
  return compiler;
}

std::string render(const Command &command) {
  std::string line = quote(command.program.string());
  for (const auto &arg : command.arguments) {
    line += " ";
    line += quote(arg);
  }
  return line;
}

int execute(const Command &command) {
  // Pass argument boundaries directly to the child. render() is display-only.
  std::vector<char *> argv;
  argv.reserve(command.arguments.size() + 2);
  argv.push_back(const_cast<char *>(command.program.c_str()));
  for (const auto &arg : command.arguments)
    argv.push_back(const_cast<char *>(arg.c_str()));
  argv.push_back(nullptr);

  pid_t pid;
  const int error =
      ::posix_spawn(&pid, argv[0], nullptr, nullptr, argv.data(), environ);
  if (error)
    throw std::system_error(error, std::generic_category(),
                            "cannot launch " + command.program.string());

  int status = 0;
  while (::waitpid(pid, &status, 0) < 0) {
    if (errno != EINTR)
      throw std::system_error(errno, std::generic_category(), "waitpid");
  }
  if (WIFSIGNALED(status)) {
    std::cerr << "veyk: error: " << command.program << " terminated by signal "
              << WTERMSIG(status) << '\n';
    return 128 + WTERMSIG(status);
  }
  return WEXITSTATUS(status);
}

} // namespace veyk
