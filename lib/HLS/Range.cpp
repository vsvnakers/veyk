#include "Kernel.h"
#include <algorithm>
#include <bit>

namespace veyk {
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
    if (n.op == "lshr")
      n.upper = a >> b;
    if (n.op == "add" && a <= limit - b)
      n.upper = a + b;
    if (n.op == "mul" && (!b || a <= limit / b))
      n.upper = a * b;
    if (n.op == "add" || n.op == "mul")
      n.required = std::max<unsigned>(1, std::bit_width(n.upper));
  }
}
} // namespace veyk
