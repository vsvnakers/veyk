#pragma once

#include <filesystem>
#include <span>
#include <string>
#include <string_view>
#include <vector>

namespace veyk {

enum class Language { C, Cxx };

struct Plan {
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
};

std::filesystem::path resolveCompiler(Language language, std::string_view self);
std::string render(const Command &command);
int execute(const Command &command);

} // namespace veyk
