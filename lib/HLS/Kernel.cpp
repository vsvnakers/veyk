#include "Kernel.h"
#include "llvm/Support/raw_ostream.h"
#include <iostream>

namespace veyk {
uint64_t Kernel::evaluate(const std::vector<uint64_t> &inputs) const {
  if (inputs.size() != args)
    throw std::runtime_error("incorrect input count");
  std::vector<uint64_t> values;
  for (const auto &n : nodes) {
    auto get = [&](unsigned i) { return values.at(i); };
    uint64_t v = 0;
    if (n.op == "arg")
      v = inputs.at(values.size());
    else if (n.op == "const")
      v = n.value;
    else if (n.op == "cast")
      v = get(n.lhs);
    else {
      auto a = get(n.lhs), b = get(n.rhs);
      if (n.op == "add")
        v = a + b;
      else if (n.op == "sub")
        v = a - b;
      else if (n.op == "mul")
        v = a * b;
      else if (n.op == "and")
        v = a & b;
      else if (n.op == "or")
        v = a | b;
      else if (n.op == "xor")
        v = a ^ b;
      else if (n.op == "shl")
        v = a << b;
      else if (n.op == "lshr")
        v = a >> b;
      else
        throw std::runtime_error("unknown operation");
    }
    values.push_back(v & mask(n.bits));
  }
  return values.at(result);
}

llvm::json::Object Kernel::json() const {
  llvm::json::Array list;
  for (auto &n : nodes)
    list.push_back(
        llvm::json::Object{{"op", n.op},
                           {"bits", n.bits},
                           {"upper", std::to_string(n.upper)},
                           {"required", n.required ? n.required : n.bits},
                           {"lhs", n.lhs},
                           {"rhs", n.rhs},
                           {"value", std::to_string(n.value)},
                           {"line", n.line}});
  return llvm::json::Object{{"schema", 1},
                            {"name", name},
                            {"args", args},
                            {"result", result},
                            {"nodes", std::move(list)}};
}
} // namespace veyk

int main(int argc, char **argv) {
  try {
    if (argc < 3 || argc > 5)
      throw std::runtime_error("expected ir FILE or cpp FILE TOP [eval|tree]");
    if (argc == 4 &&
        (std::string(argv[1]) == "signed" || std::string(argv[1]) == "dag")) {
      llvm::outs() << llvm::json::Value(veyk::parseSigned(
                          argv[2], argv[3], std::string(argv[1]) == "dag"))
                   << "\n";
      return 0;
    }
    const bool ir = std::string(argv[1]) == "ir";
    if (ir ? argc != 3 : argc < 4 || std::string(argv[1]) != "cpp")
      throw std::runtime_error("invalid model command");
    auto kernel =
        ir ? veyk::parseIR(argv[2]) : veyk::parseCpp(argv[2], argv[3]);
    if (argc == 5 && std::string(argv[4]) != "tree") {
      if (!kernel.args || std::string(argv[4]) != "eval")
        throw std::runtime_error("invalid evaluator invocation");
      std::vector<uint64_t> x(kernel.args);
      while (std::cin >> std::hex >> x[0]) {
        for (unsigned i = 1; i < kernel.args; ++i)
          if (!(std::cin >> x[i]))
            throw std::runtime_error("short input");
        std::cout << std::hex << kernel.evaluate(x) << '\n';
      }
      if (!std::cin.eof())
        throw std::runtime_error("bad input");
    } else {
      if (argc == 5)
        kernel.balance();
      kernel.analyze();
      llvm::outs() << llvm::json::Value(kernel.json()) << "\n";
    }
  } catch (const std::exception &e) {
    std::cerr << "veyk-model: " << e.what() << "\n";
    return 1;
  }
}
