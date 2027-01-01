#include "Kernel.h"
#include "clang/AST/ASTContext.h"
#include "clang/AST/ExprCXX.h"
#include "clang/Tooling/Tooling.h"
#include "llvm/Support/MemoryBuffer.h"

using namespace clang;
namespace veyk {
namespace {
using A = llvm::json::Array;
using V = llvm::json::Value;

void require(bool ok) {
  if (!ok)
    throw std::runtime_error(
        "unsupported signed arithmetic expression or signature");
}

bool ref(const Expr *e, const ValueDecl *target) {
  while (auto *cast = dyn_cast<ImplicitCastExpr>(e->IgnoreParens())) {
    if (cast->getCastKind() != CK_LValueToRValue &&
        cast->getCastKind() != CK_IntegralCast)
      return false;
    e = cast->getSubExpr();
  }
  auto *r = dyn_cast<DeclRefExpr>(e->IgnoreParens());
  return r && r->getDecl() == target;
}

// Return expressions are pure selections over the promoted int result.
// Never strip explicit casts inside a comparison or allow unsigned promotion.
V result(const Expr *e, const VarDecl *z, ASTContext &ctx) {
  e = e->IgnoreParens();
  require(ctx.hasSameUnqualifiedType(e->getType(), ctx.IntTy) ||
          e->getType()->isBooleanType());
  if (ref(e, z))
    return A{"z"};
  if (auto *b = dyn_cast<BinaryOperator>(e)) {
    auto op = b->getOpcode();
    require(op == BO_LT || op == BO_GT || op == BO_LOr);
    return A{b->getOpcodeStr().str(), result(b->getLHS(), z, ctx),
             result(b->getRHS(), z, ctx)};
  }
  if (auto *c = dyn_cast<ConditionalOperator>(e))
    return A{"if", result(c->getCond(), z, ctx),
             result(c->getTrueExpr(), z, ctx),
             result(c->getFalseExpr(), z, ctx)};
  int sign = 1;
  if (auto *u = dyn_cast<UnaryOperator>(e)) {
    require(u->getOpcode() == UO_Minus);
    e = u->getSubExpr()->IgnoreParens();
    sign = -1;
  }
  auto *lit = dyn_cast<IntegerLiteral>(e);
  require(lit && lit->getValue().ule(32768));
  return A{"int", sign * static_cast<int>(lit->getValue().getZExtValue())};
}

llvm::json::Object extract(const FunctionDecl &fn, ASTContext &ctx) {
  require(fn.isExternC() && !fn.isVariadic() && fn.getNumParams() == 3 &&
          ctx.getTypeSize(ctx.SignedCharTy) == 8 &&
          ctx.getTypeSize(ctx.ShortTy) == 16 &&
          ctx.getTypeSize(ctx.IntTy) == 32);
  auto *a = fn.getParamDecl(0), *b = fn.getParamDecl(1),
       *c = fn.getParamDecl(2);
  require(ctx.hasSameType(a->getType(), ctx.SignedCharTy) &&
          ctx.hasSameType(b->getType(), ctx.SignedCharTy) &&
          ctx.hasSameType(c->getType(), ctx.ShortTy));
  auto *body = dyn_cast<CompoundStmt>(fn.getBody());
  require(body && body->size() == 2);
  auto *ds = dyn_cast<DeclStmt>(body->body_front());
  auto *ret = dyn_cast<ReturnStmt>(body->body_back());
  require(ds && ds->isSingleDecl() && ret && ret->getRetValue());
  auto *z = dyn_cast<VarDecl>(ds->getSingleDecl());
  require(z && z->hasLocalStorage() && !z->hasAttrs() && z->hasInit() &&
          ctx.hasSameType(z->getType(), ctx.IntTy.withConst()));
  auto *sum = dyn_cast<BinaryOperator>(z->getInit()->IgnoreParens());
  require(sum && sum->getOpcode() == BO_Add &&
          ctx.hasSameType(sum->getType(), ctx.IntTy));
  auto *mul = dyn_cast<BinaryOperator>(sum->getLHS()->IgnoreParens());
  require(mul && mul->getOpcode() == BO_Mul &&
          ctx.hasSameType(mul->getType(), ctx.IntTy));
  require(ref(mul->getLHS(), a) && ref(mul->getRHS(), b) &&
          ref(sum->getRHS(), c));
  auto *e = ret->getRetValue()->IgnoreParens();
  bool flag = ctx.hasSameType(fn.getReturnType(), ctx.BoolTy);
  if (!flag) {
    auto *cast = dyn_cast<CXXStaticCastExpr>(e);
    require(ctx.hasSameType(fn.getReturnType(), ctx.ShortTy) && cast &&
            ctx.hasSameType(cast->getType(), ctx.ShortTy));
    e = cast->getSubExprAsWritten();
    require(ctx.hasSameUnqualifiedType(e->getType(), ctx.IntTy));
  }
  return llvm::json::Object{{"name", fn.getNameAsString()},
                            {"inputs", A{8, 8, 16}},
                            {"promoted", 32},
                            {"sum", A{"+", A{"*", 0, 1}, 2}},
                            {"return", flag ? "bool" : "short"},
                            {"expr", result(e, z, ctx)}};
}
// Serialize a topologically ordered DAG. Keep the C++ promotion width
// explicit and reject conversions other than the final short cast.
llvm::json::Object arithmetic(const FunctionDecl &fn, ASTContext &ctx) {
  require(fn.isExternC() && !fn.isVariadic() && fn.getNumParams() &&
          fn.getNumParams() <= 8 && ctx.getTypeSize(ctx.IntTy) == 32 &&
          ctx.getTypeSize(ctx.ShortTy) == 16 &&
          ctx.getTypeSize(ctx.SignedCharTy) == 8 &&
          (ctx.hasSameType(fn.getReturnType(), ctx.ShortTy) ||
           fn.getReturnType()->isBooleanType()));
  llvm::DenseMap<const ValueDecl *, int> ids;
  A inputs, nodes;
  for (auto *p : fn.parameters()) {
    require(ctx.hasSameType(p->getType(), ctx.SignedCharTy) ||
            ctx.hasSameType(p->getType(), ctx.ShortTy));
    ids[p] = inputs.size();
    inputs.emplace_back(static_cast<int>(ctx.getTypeSize(p->getType())));
  }
  auto add = [&](A node) {
    require(nodes.size() < 128);
    int id = inputs.size() + nodes.size();
    nodes.emplace_back(std::move(node));
    return id;
  };
  auto visit = [&](auto &self, const Expr *e) -> int {
    e = e->IgnoreParens();
    if (auto *i = dyn_cast<ImplicitCastExpr>(e)) {
      require(i->getCastKind() == CK_LValueToRValue ||
              (i->getCastKind() == CK_IntegralCast &&
               ctx.hasSameType(e->getType(), ctx.IntTy)));
      return self(self, i->getSubExpr());
    }
    if (auto *r = dyn_cast<DeclRefExpr>(e)) {
      require(ids.count(r->getDecl()));
      return ids.lookup(r->getDecl());
    }
    require(ctx.hasSameType(e->getType(), ctx.IntTy));
    if (auto *lit = dyn_cast<IntegerLiteral>(e))
      return add(A{"const", static_cast<int>(lit->getValue().getZExtValue())});
    if (auto *u = dyn_cast<UnaryOperator>(e)) {
      require(u->getOpcode() == UO_Minus);
      int zero = add(A{"const", 0});
      return add(A{"-", zero, self(self, u->getSubExpr())});
    }
    auto *b = dyn_cast<BinaryOperator>(e);
    require(b && (b->getOpcode() == BO_Mul || b->getOpcode() == BO_Add ||
                  b->getOpcode() == BO_Sub));
    int left = self(self, b->getLHS());
    int right = self(self, b->getRHS());
    return add(A{b->getOpcodeStr().str(), left, right});
  };
  auto *body = dyn_cast<CompoundStmt>(fn.getBody());
  require(body && !body->body_empty());
  const VarDecl *last = nullptr;
  for (auto *s : body->body()) {
    if (s == body->body_back())
      break;
    auto *ds = dyn_cast<DeclStmt>(s);
    require(ds && ds->isSingleDecl());
    auto *v = dyn_cast<VarDecl>(ds->getSingleDecl());
    require(v && v->hasLocalStorage() && !v->hasAttrs() && v->hasInit() &&
            ctx.hasSameType(v->getType(), ctx.IntTy.withConst()));
    int id = visit(visit, v->getInit());
    ids[v] = id;
    last = v;
  }
  auto *ret = dyn_cast<ReturnStmt>(body->body_back());
  require(ret && ret->getRetValue());
  auto *cast = dyn_cast<CXXStaticCastExpr>(ret->getRetValue()->IgnoreParens());
  bool flag = fn.getReturnType()->isBooleanType();
  require(flag || (cast && ctx.hasSameType(cast->getType(), ctx.ShortTy)));
  auto *e = flag ? ret->getRetValue() : cast->getSubExprAsWritten();
  llvm::json::Object graph{{"name", fn.getNameAsString()}};
  if (flag || isa<ConditionalOperator>(e->IgnoreParens())) {
    require(last);
    V lo = A{"int", -32768}, hi = A{"int", 32767}, z = A{"z"};
    V under = A{"<", z, lo}, over = A{">", z, hi};
    V expected =
        flag ? A{"||", under, over} : A{"if", under, lo, A{"if", over, hi, z}};
    require(result(e, last, ctx) == expected);
    graph["contract"] = flag ? "flag" : "sat";
    graph["result"] = ids.lookup(last);
  } else {
    graph["result"] = visit(visit, e);
  }
  graph["inputs"] = std::move(inputs);
  graph["nodes"] = std::move(nodes);
  return graph;
}
} // namespace

llvm::json::Object parseSigned(const std::string &path, const std::string &top,
                               bool graph) {
  auto file = llvm::MemoryBuffer::getFile(path);
  require(bool(file));
  auto ast = tooling::buildASTFromCodeWithArgs(
      (*file)->getBuffer(), {"-std=c++20", "-xc++", "-Werror"}, path,
      VEYK_CLANG);
  require(ast && !ast->getDiagnostics().hasErrorOccurred());
  auto &ctx = ast->getASTContext();
  for (auto *d : ctx.getTranslationUnitDecl()->decls())
    if (auto *link = dyn_cast<LinkageSpecDecl>(d))
      for (auto *member : link->decls())
        if (auto *f = dyn_cast<FunctionDecl>(member);
            f && f->isThisDeclarationADefinition() &&
            f->getNameAsString() == top &&
            ctx.getSourceManager().isWrittenInMainFile(f->getLocation()))
          return graph ? arithmetic(*f, ctx) : extract(*f, ctx);
  throw std::runtime_error("missing signed top");
}
} // namespace veyk
