#include "Kernel.h"
#include <algorithm>
#include <bit>

namespace veyk {
// Only reassociate a terminal sum in the same unsigned modular ring.
// Keep shared subexpressions intact and never cross a cast.
void Kernel::balance() {
  const auto root = nodes[result];
  if (root.op != "add")
    return;
  std::vector<unsigned> uses(nodes.size());
  for (const auto &n : nodes) {
    if (n.op == "arg" || n.op == "const")
      continue;
    ++uses[n.lhs];
    if (n.op != "cast")
      ++uses[n.rhs];
  }
  std::vector<unsigned> work{result}, terms;
  while (!work.empty()) {
    auto id = work.back();
    work.pop_back();
    const auto &n = nodes[id];
    if (n.op == "add" && n.bits == root.bits && uses[id] <= 1) {
      work.push_back(n.rhs);
      work.push_back(n.lhs);
    } else if (n.op != "const" || n.value) {
      terms.push_back(id);
    }
  }
  if (terms.size() < 3)
    return;
  while (terms.size() > 1) {
    std::vector<unsigned> level;
    for (size_t i = 0; i < terms.size(); i += 2) {
      auto id = terms[i];
      if (i + 1 < terms.size())
        id = add({"add", root.bits, id, terms[i + 1], 0, root.line});
      level.push_back(id);
    }
    terms.swap(level);
  }
  result = terms.front();
}

// Conservative unsigned upper bounds. Unknown or wrapping arithmetic resets
// to the full type. Never narrow an operand based on its value in a test.
void Kernel::analyze() {
  for (auto &n : nodes) {
    uint64_t limit = mask(n.bits);
    n.upper = limit;
    if (n.op == "arg")
      continue;
    if (n.op == "const") {
      n.upper = n.value;
      continue;
    }
    auto a = nodes[n.lhs].upper;
    if (n.op == "cast") {
      n.upper = std::min(a, limit);
      continue;
    }
    auto b = nodes[n.rhs].upper;
    if (n.op == "and")
      n.upper = std::min(a, b);
    if (n.op == "shl" && a <= (limit >> b))
      n.upper = a << b;
    if (n.op == "or" || n.op == "xor")
      n.upper = (a | b) ? mask(std::bit_width(a | b)) : 0;
    if (n.op == "lshr")
      n.upper = a >> b;
    if (n.op == "add" && a <= limit - b)
      n.upper = a + b;
    if (n.op == "mul" && (!b || a <= limit / b))
      n.upper = a * b;
    if (n.op == "add" || n.op == "mul" || n.op == "or" || n.op == "xor")
      n.required = std::max<unsigned>(1, std::bit_width(n.upper));
  }
}
} // namespace veyk
