#pragma once
#include "llvm/Support/JSON.h"
#include <cstdint>
#include <stdexcept>
#include <string>
#include <vector>

namespace veyk {
// Unsigned scalar dataflow. IDs are topologically ordered. Casts are
// truncation or zero extension. Shifts have an in-range literal RHS.
struct Node {
  std::string op;
  unsigned bits;
  unsigned lhs = 0, rhs = 0;
  uint64_t value = 0;
  unsigned line = 0;
  uint64_t upper = 0;
  unsigned required = 0;
};
struct Kernel {
  std::string name;
  std::vector<Node> nodes;
  unsigned args = 0, result = 0;
  unsigned add(Node node) {
    if (!node.bits || node.bits > 64 || nodes.size() >= 4096)
      throw std::runtime_error("unsupported width or kernel size");
    nodes.push_back(std::move(node));
    return nodes.size() - 1;
  }
  static uint64_t mask(unsigned bits) { return UINT64_MAX >> (64 - bits); }
  uint64_t evaluate(const std::vector<uint64_t> &inputs) const;
  void balance();
  void analyze();
  llvm::json::Object json() const;
};
llvm::json::Object parseSigned(const std::string &path, const std::string &top,
                               bool graph);
Kernel parseCpp(const std::string &source, const std::string &top);
Kernel parseIR(const std::string &source);
} // namespace veyk
