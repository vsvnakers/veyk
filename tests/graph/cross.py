"""Check unit identity, stale profiles, exceptional control flow and independent policies."""
import os
from pathlib import Path
import subprocess
import sys
import tempfile

driver = Path(sys.argv[1]).resolve()
repo = Path(__file__).resolve().parents[2]


def run(*args, ok=True, **kwargs):
    p = subprocess.run(args, cwd=work, text=True, capture_output=True, timeout=45, **kwargs)
    assert (p.returncode == 0) == ok, (args, p.stderr[-1000:])
    return p.stdout


def cross(label, *flags, ok=True):
    return run(driver, "cross", "lib.bc", "client.bc", *flags, "--out=" + label, ok=ok)


with tempfile.TemporaryDirectory() as path:
    work = Path(path)
    lib = work / "lib.cpp"
    lib.write_text("""
__attribute__((noinline)) int cold(int x) {
  if (x == 7) throw x;
  return x+1;
}
extern "C" int helper(int x) {
  try { return cold(x); }
  catch (int i) { return -i; }
}
""")
    (work / "client.cpp").write_text("""
extern "C" int helper(int);
int main() {
  int r = 0;
  for (int i=0; i<100; ++i) r += helper(i);
  return r != 5035;
}
""")
    for f in ("lib", "client"):
        run("clang++-18", "-O2", "-emit-llvm", "-c", f + ".cpp", "-o", f + ".bc")
    run("clang-18", "-c", repo / "benchmarks/v49/edges.c", "-o", "counter.o")
    cross("record", "--edge-record=on")
    run("clang++-18", "record/result.o", "counter.o", "-o", "train")
    run("./train", env={**os.environ, "VEYK_EDGE_OUT": "counts"})
    data = (work / "counts").read_text()
    assert data.splitlines()[1:] == ["main\thelper\t0\t100"], data
    profile = "--edge-profile=counts"
    for inline in ("off", "on"):
        for layout in ("off", "on"):
            label = inline + layout
            flags = [profile] if "on" in (inline, layout) else []
            cross(label, *flags, "--edge-inline=" + inline, "--edge-layout=" + layout)
            run("clang++-18", label + "/result.o", "-o", "app")
            run("./app")
            ir = run("llvm-dis-18", label + "/result.bc", "-o", "-")
            assert ("call i32 @helper(" in ir or "call noundef i32 @helper(" in ir) == (inline == "off")
            assert "__veyk_flush_edges" not in ir
    cross("exceptions", "--context-record=on")
    run("clang++-18", "exceptions/result.o", "counter.o", "-o", "eh")
    run("./eh", env={**os.environ, "VEYK_EDGE_OUT": "eh.tsv"})
    assert any(".veyk.ctx." in row and "cold" in row and row.endswith("\t100")
               for row in (work / "eh.tsv").read_text().splitlines())
    cross("eh-use", "--edge-profile=eh.tsv", "--context-inline=on")
    run("clang++-18", "eh-use/result.o", "-o", "eh-use-app")
    run("./eh-use-app")
    cross("filtered", profile, "--edge-cost=on", "--edge-inline=on")
    run("clang++-18", "filtered/result.o", "-o", "filtered-app")
    run("./filtered-app")
    cross("bad", profile, "--edge-record=on", "--edge-inline=on", ok=False)
    cross("missing", "--edge-layout=on", ok=False)
    cross("cost", "--edge-cost=on", ok=False)
    run(driver, "cross", "client.bc", "client.bc", "--out=duplicate", ok=False)
    lib.write_text(lib.read_text().replace("x+1", "x+2"))
    run("clang++-18", "-O2", "-emit-llvm", "-c", "lib.cpp", "-o", "lib.bc")
    cross("stale", profile, "--edge-inline=on", ok=False)
    assert not (work / "stale/result.o").exists()

    for i, expr in enumerate(("a * a * a", "a / b", "a + static_cast<unsigned>(b)", "a++")):
        lib.write_text('extern "C" short bad(short a, short b) { return static_cast<short>(' + expr + '); }')
        run(driver, "hls", "lib.cpp", "--signed-graph", "--top=bad", "--narrow", "--emit=dslx",
            "--out=unsafe" + str(i), ok=False)

    lib.write_text("""
extern "C" int left(int x) { return x*2; }
extern "C" int right(int x) { return x+1; }
extern "C" int route(int tag, int x) { return tag ? left(x) : right(x); }
""")
    (work / "client.cpp").write_text("""
extern "C" int route(int, int);
int main() {
  int s = 0;
  for (int i=0; i<100; ++i) s += route(0, i) + route(1, i);
  return s + route(1, 2) != 14954;
}
""")
    for f in ("lib", "client"):
        run("clang++-18", "-O1", "-Xclang", "-disable-llvm-passes", "-emit-llvm",
            "-c", f + ".cpp", "-o", f + ".bc")
    cross("training", "--context-record=on")
    run("clang++-18", "training/result.o", "counter.o", "-o", "ct")
    run("./ct", env={**os.environ, "VEYK_EDGE_OUT": "ctx"})
    ctx = (work / "ctx").read_text()
    assert ctx.startswith("VEYKC1 ")
    for i, (a, b) in enumerate(((0, 100), (100, 0), (1, 0))):
        assert f"route.veyk.ctx.{i}\tleft\t0\t{a}\n" in ctx
        assert f"route.veyk.ctx.{i}\tright\t1\t{b}\n" in ctx
    flags = ["--context-inline=on", "--context-specialize=on"]
    for i, opts in enumerate((flags[:1], flags[1:], flags, flags + ["--edge-inline=on", "--edge-layout=on", "--edge-cost=on"])):
        label = "use" + str(i)
        cross(label, "--edge-profile=ctx", *opts)
        run("clang++-18", label + "/result.o", "-o", "test")
        run("./test")
        code = run("llvm-dis-18", label + "/result.bc", "-o", "-")
        assert "route.veyk.ctx.2" not in code and "__veyk_flush_edges" not in code
        if i == 0:
            # Identical wrapper bodies had opposite hot paths.
            for j, remaining in enumerate(("left", "right")):
                body = code.split("define internal")[j+1].split("\n}")[0]
                assert f"@route.veyk.ctx.{j}(" in body and f"@{remaining}(" in body
                assert body.count("call i32") + body.count("call noundef i32") == 1
    cross("wrong", "--edge-profile=ctx", "--edge-inline=on", ok=False)
    cross("mix", "--edge-record=on", "--context-record=on", ok=False)
    (work / "ctx").write_text(ctx.replace("ctx.0\tleft", "ctx.1\tleft"))
    cross("swapped", "--edge-profile=ctx", *flags, ok=False)
    for i, change in enumerate(("z > 32766", "z > 32768", "z > (unsigned)32767")):
        lib.write_text((repo / "examples/hls/bounded.cpp").read_text().replace("z > 32767", change))
        for top in ("satprod", "flagmix"):
            run(driver, "hls", "lib.cpp", "--signed-graph", "--top=" + top, "--emit=dslx",
                "--out=bad" + top + str(i), ok=False)
print("Cross-module contexts, exception handling and signed DAG rejection passed")
