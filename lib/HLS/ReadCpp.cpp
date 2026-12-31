#include "Kernel.h"
#include "clang/AST/ASTContext.h"
#include "clang/AST/ExprCXX.h"
#include "clang/Tooling/Tooling.h"
#include "llvm/Support/MemoryBuffer.h"

using namespace clang;
namespace veyk {
namespace {
class Extract {
  ASTContext &ctx;
  Kernel k;
  llvm::DenseMap<const ValueDecl *, unsigned> locals;
  const VarDecl *induction = nullptr;

  unsigned line(SourceLocation loc) const {
    return ctx.getSourceManager().getExpansionLineNumber(loc);
  }
  [[noreturn]] void reject(SourceLocation loc, std::string why) const {
    throw std::runtime_error("line " + std::to_string(line(loc)) + ": " + why);
  }
  unsigned width(QualType type, SourceLocation loc) {
    if (type.isVolatileQualified() || !type->isUnsignedIntegerType() ||
        type->isBooleanType() || type->isEnumeralType() ||
        ctx.getTypeSize(type) > 64)
      reject(loc, "expected an unsigned scalar of at most 64 bits");
    return ctx.getTypeSize(type);
  }
  unsigned expr(const Expr *e) {
    e = e->IgnoreParens();
    auto loc = e->getExprLoc();
    auto ln = line(loc);
    if (auto *c = dyn_cast<IntegerLiteral>(e)) {
      if (c->getValue().getBitWidth() > 64)
        reject(loc, "oversized literal");
      return k.add({"const", c->getValue().getBitWidth(), 0, 0,
                    c->getValue().getZExtValue(), ln});
    }
    auto bits = width(e->getType(), loc);
    if (auto *r = dyn_cast<DeclRefExpr>(e)) {
      auto it = locals.find(r->getDecl());
      if (it == locals.end())
        reject(loc, "nonlocal or uninitialized read");
      return it->second;
    }
    if (auto *c = dyn_cast<CastExpr>(e)) {
      if (c->getCastKind() != CK_LValueToRValue &&
          c->getCastKind() != CK_IntegralCast && c->getCastKind() != CK_NoOp)
        reject(loc, "unsupported cast");
      auto id = expr(c->getSubExpr());
      auto n = k.nodes.at(id);
      if (n.bits == bits)
        return id;
      if (n.op == "const")
        return k.add({"const", bits, 0, 0, n.value & Kernel::mask(bits), ln});
      return k.add({"cast", bits, id, 0, 0, ln});
    }
    auto *b = dyn_cast<BinaryOperator>(e);
    if (!b)
      reject(loc, "unsupported expression or call");
    std::string op;
    switch (b->getOpcode()) {
    case BO_Add:
      op = "add";
      break;
    case BO_Sub:
      op = "sub";
      break;
    case BO_Mul:
      op = "mul";
      break;
    case BO_And:
      op = "and";
      break;
    case BO_Or:
      op = "or";
      break;
    case BO_Xor:
      op = "xor";
      break;
    case BO_Shl:
      op = "shl";
      break;
    case BO_Shr:
      op = "lshr";
      break;
    default:
      reject(loc, "unsupported binary operator");
    }
    unsigned a = expr(b->getLHS()), d = expr(b->getRHS());
    auto left = k.nodes[a], right = k.nodes[d];
    if (op == "lshr" || op == "shl") {
      if (right.op != "const" || right.value >= bits)
        reject(loc, "shift must be a known in-range value");
      d = k.add({"const", bits, 0, 0, right.value, ln});
    }
    if (left.bits != bits || k.nodes[d].bits != bits)
      reject(loc, "mixed width operation");
    if (op == "mul" && left.op == "const" && right.op == "const")
      return k.add({"const", bits, 0, 0,
                    (left.value * right.value) & Kernel::mask(bits), ln});
    return k.add({op, bits, a, d, 0, ln});
  }

  const VarDecl *variable(const DeclStmt *decl) {
    if (!decl || !decl->isSingleDecl())
      throw std::runtime_error("expected a single local declaration");
    auto *v = dyn_cast<VarDecl>(decl->getSingleDecl());
    if (!v || !v->hasLocalStorage() || !v->hasInit() || v->hasAttrs())
      reject(decl->getBeginLoc(), "expected initialized automatic variable");
    width(v->getType(), v->getLocation());
    return v;
  }
  void statement(const Stmt *s) {
    auto loc = s->getBeginLoc();
    if (auto *d = dyn_cast<DeclStmt>(s)) {
      auto *v = variable(d);
      locals.erase(v);
      locals[v] = expr(v->getInit());
      return;
    }
    if (auto *a = dyn_cast<CompoundAssignOperator>(s)) {
      auto *ref = dyn_cast<DeclRefExpr>(a->getLHS()->IgnoreParens());
      if (!ref || !locals.count(ref->getDecl()) ||
          ref->getDecl() == induction || a->getOpcode() != BO_AddAssign)
        reject(loc, "expected local += reduction");
      auto bits = width(a->getComputationResultType(), loc);
      auto lhs = locals.lookup(ref->getDecl()), rhs = expr(a->getRHS());
      if (k.nodes[lhs].bits != bits || k.nodes[rhs].bits != bits)
        reject(loc, "mixed-width reduction");
      locals[ref->getDecl()] = k.add({"add", bits, lhs, rhs, 0, line(loc)});
      return;
    }
    if (auto *f = dyn_cast<ForStmt>(s)) {
      auto *cmp = dyn_cast_or_null<BinaryOperator>(f->getCond());
      auto *step = dyn_cast_or_null<UnaryOperator>(f->getInc());
      auto *body = dyn_cast<CompoundStmt>(f->getBody());
      if (induction || !cmp || cmp->getOpcode() != BO_LT || !step ||
          !step->isIncrementOp() || !body ||
          !isa_and_nonnull<DeclStmt>(f->getInit()))
        reject(loc, "expected one fixed counted loop");
      auto *v = variable(cast<DeclStmt>(f->getInit()));
      auto same = [&](const Expr *x) {
        auto *r = dyn_cast<DeclRefExpr>(x->IgnoreParenImpCasts());
        return r && r->getDecl() == v;
      };
      auto *limit =
          dyn_cast<IntegerLiteral>(cmp->getRHS()->IgnoreParenImpCasts());
      auto *start =
          dyn_cast<IntegerLiteral>(v->getInit()->IgnoreParenImpCasts());
      if (!same(cmp->getLHS()) || !same(step->getSubExpr()) ||
          width(v->getType(), loc) != 32 || !start ||
          !start->getValue().isZero() || !limit || limit->getValue().isZero() ||
          limit->getValue().ugt(64))
        reject(loc, "expected unsigned i=0, i<N, ++i with literal N in 1..64");
      induction = v;
      for (unsigned i = 0; i < limit->getValue().getZExtValue(); ++i) {
        locals[v] = k.add({"const", 32, 0, 0, i, line(loc)});
        for (auto *item : body->body())
          statement(item);
      }
      locals.erase(v);
      induction = nullptr;
      return;
    }
    reject(loc, "unsupported statement");
  }

public:
  explicit Extract(ASTContext &ctx) : ctx(ctx) {}
  Kernel run(const FunctionDecl &fn) {
    auto loc = fn.getLocation();
    if (!fn.isExternC() || fn.isVariadic() || !fn.getNumParams() ||
        fn.getNumParams() > 8)
      reject(loc, "expected extern C function with 1..8 unsigned parameters");
    k.name = fn.getNameAsString();
    for (auto *p : fn.parameters()) {
      locals[p] = k.add({"arg", width(p->getType(), p->getLocation()), 0, 0, 0,
                         line(p->getLocation())});
      ++k.args;
    }
    auto *body = dyn_cast<CompoundStmt>(fn.getBody());
    if (!body || body->body_empty())
      reject(loc, "missing body");
    for (auto *s : body->body()) {
      if (s != body->body_back())
        statement(s);
      else {
        auto *ret = dyn_cast<ReturnStmt>(s);
        if (!ret || !ret->getRetValue())
          reject(loc, "expected final return");
        k.result = expr(ret->getRetValue());
        if (k.nodes[k.result].bits != width(fn.getReturnType(), loc))
          reject(loc, "invalid return type");
      }
    }
    return std::move(k);
  }
};
} // namespace
Kernel parseCpp(const std::string &source, const std::string &top) {
  auto file = llvm::MemoryBuffer::getFile(source);
  if (!file)
    throw std::runtime_error("cannot read source");
  auto ast = tooling::buildASTFromCodeWithArgs(
      (*file)->getBuffer(), {"-std=c++20", "-xc++", "-Werror"}, source,
      VEYK_CLANG);
  if (!ast || ast->getDiagnostics().hasErrorOccurred())
    throw std::runtime_error("invalid C++ kernel");
  auto &ctx = ast->getASTContext();
  for (auto *d : ctx.getTranslationUnitDecl()->decls()) {
    if (auto *link = dyn_cast<LinkageSpecDecl>(d))
      for (auto *member : link->decls())
        if (auto *f = dyn_cast<FunctionDecl>(member);
            f && f->isThisDeclarationADefinition() &&
            f->getNameAsString() == top &&
            ctx.getSourceManager().isWrittenInMainFile(f->getLocation()))
          return Extract(ctx).run(*f);
  }
  throw std::runtime_error("missing top-level extern C definition for " + top);
}
} // namespace veyk
