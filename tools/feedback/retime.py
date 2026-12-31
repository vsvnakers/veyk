"""Path-directed, one-register cuts in the pinned XLS dot8 pipeline."""
import gzip
import hashlib
import json
from pathlib import Path
import re
import runpy

ROOT = Path(__file__).resolve().parents[2]
SEARCH = runpy.run_path(str(ROOT / "docker/lab/search.py"))
BASE = ROOT / "benchmarks/reference/v44-linux-aarch64"
read, write = SEARCH["read"], SEARCH["write"]


def sha(data):
    return hashlib.sha256(data).hexdigest()


def require(ok, reason):
    if not ok:
        raise ValueError(reason)


def baseline(root):
    search = root / "search"
    name = (search / "winner.txt").read_text().strip()
    require(name == "base/s1", "only the pinned two-cycle dot8 input is supported")
    d = search / name
    kernel = read(d.parent / "kernel.json")
    rtl = (d / "kernel.v").read_bytes()
    require(sha(rtl) == (d / "rtl.sha256").read_text().strip() ==
            (BASE / "search/base/s1/rtl.sha256").read_text().strip(), "unexpected baseline RTL")
    net = d / "mapped.v"
    mapped = net.read_bytes() if net.exists() else gzip.decompress((d / "mapped.v.gz").read_bytes())
    require(sha(mapped) == (d / "mapped.sha256").read_text().split()[0], "mapped design mismatch")
    log = (d / "route.log").read_text()
    before, after = log.split("ROUTED_TIMING\n")
    path = SEARCH["trace"](kernel, mapped.decode(), after)
    saved = read(search / "feedback.json")
    require(sha((d.parent / "kernel.json").read_bytes()) ==
            sha((BASE / "search/base/kernel.json").read_bytes()), "kernel graph mismatch")
    require(saved["area_um2"] == int(SEARCH["scalar"](r"^Design area (\d+) um\^2", after))
            and saved["hold_ns"] == float(SEARCH["scalar"](r"^worst slack min ([-0-9.]+)$", after)),
            "stale physical metrics")
    require(saved["winner"] == name and saved["routed"] == path and
            saved["mapped"] == SEARCH["trace"](kernel, mapped.decode(), before) and
            not saved["drc_bytes"] and saved["hold_ns"] >= 0 and
            read(search / "results.json")["period"] == 2, "unbound feedback")
    return kernel, rtl.decode(), saved, sha(log.encode())


def proposals(kernel, feedback, cuts, guard):
    """Walk back from the timed sink to the source and look for a MAC chain."""
    path = feedback["routed"]
    start, end = path["start"].get("node"), path["end"].get("node")
    if path["setup_ns"] >= guard or start is None or end != kernel["result"]:
        return []
    todo, seen = [(end, False)], set()
    while todo:
        i, has_mul = todo.pop()
        if (i, has_mul) in seen:
            continue
        seen.add((i, has_mul))
        if i == start and has_mul:
            return list(cuts)
        n = kernel["nodes"][i]
        if n["op"] == "add" or n["op"] == "mul":
            todo.extend((n[side], has_mul or n["op"] == "mul") for side in ("lhs", "rhs"))
        elif n["op"] == "cast":
            todo.append((n["lhs"], has_mul))
    return []


def split(rtl, kind, isolate):
    """Cut all parallel branches at the same arithmetic level."""
    require(kind in ("mul", "pair", "off"), "unsupported split")
    if kind != "off":
        bits, op, count = (16, "umul", 8) if kind == "mul" else (17, "add", 4)
        wires = re.findall(rf"wire \[{bits-1}:0\] (p1_{op}_\d+_comb);", rtl)
        require(len(wires) == count, "unrecognized XLS arithmetic layer")
        pivot = max(rtl.index(";", rtl.index("assign " + w + " =")) for w in wires) + 1
        head, tail = rtl[:pivot], rtl[pivot:]
        bank = [f"  reg [{bits-1}:0] cut_{w};" for w in wires]
        bank.append("  always @ (posedge clk) if (advance) begin")
        for w in wires:
            tail, uses = re.subn(rf"\b{w}\b", "cut_" + w, tail)
            require(uses == 1, "expected a complete single-use frontier")
            bank.append(f"    cut_{w} <= {w};")
        bank.append("  end")
        rtl = head + "\n" + "\n".join(bank) + tail
        rtl = rtl.replace("reg [1:0] valid;", "reg [2:0] valid;").replace("valid[1]", "valid[2]")
        for signal in ("hold", "load"):
            anchor = "      assert(out__output_flop == $past(" + (
                "p1_v154_comb" if signal == "load" else "out__output_flop") + "));"
            require(rtl.count(anchor) == 1, "missing proof site")
            prefix = "" if signal == "load" else "cut_"
            rtl = rtl.replace(anchor, anchor + "".join(
                f"\n      assert(cut_{w} == $past({prefix}{w}));" for w in wires))
    if isolate:
        # Reset invalidates all data, so the data bank can advance on reset.
        last = 1 if kind == "off" else 2
        rtl = rtl.replace("  veyk_data data(", f"  wire data_enable = !valid[{last}] || out_ready;\n  veyk_data data(")
        rtl = rtl.replace(".advance(in_ready)", ".advance(data_enable)")
        rtl = rtl.replace("    assert(out_valid ==", "    if (!rst) assert(data_enable == in_ready);\n    assert(out_valid ==")
    return rtl


def prepare(root, out, cuts, isolate, guard):
    require(len(set(cuts)) == len(cuts) and all(c in ("mul", "pair") for c in cuts), "bad cuts")
    require(0 <= guard <= 2, "invalid slack target")
    kernel, rtl, evidence, log = baseline(root)
    out.mkdir()
    selected = proposals(kernel, evidence, cuts, guard)
    if not cuts and isolate:
        selected = ["off"]
    plan = dict(baseline=evidence, report_sha256=log, source_sha256=sha(rtl.encode()),
                guard_ns=guard, cuts=selected, isolate=isolate)
    write(out / "plan.json", plan)
    (out / "reference.v").write_text(rtl)
    for cut in selected:
        d = out / cut
        d.mkdir()
        data = split(rtl, cut, isolate)
        (d / "kernel.v").write_text(data)
        (d / "rtl.sha256").write_text(sha(data.encode()) + "\n")
        write(d / "xls.json", dict(latency=2 + int(cut != "off"), ii=1))
        for ref, target in (("vectors.txt", "vectors.txt"), ("opt.txt", "expected.txt")):
            (d / target).write_bytes(gzip.decompress((BASE / (ref + ".gz")).read_bytes()))
    return plan
