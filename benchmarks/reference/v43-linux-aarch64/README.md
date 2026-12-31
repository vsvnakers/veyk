# V4.3 independent gathers and compiler lab

[Source revision](commit.txt) · [Implementation](../../../docs/v4.3.md) · [Docker](../../../docker/README.md) · [Packages](packages.tsv) · [Images](images.txt) · [56 tests](ctest.log)

The native tests used Linux AArch64, Clang 18 and GCC 13. XLS and the optional mapping tools ran in separate x86-64 containers. CPU timings exclude these emulated tools. This archive contains a clean build of the recorded compiler revision and the follow-up mapping comparison from the same run.

## Independent gathers

Each kernel consumes 1,024 indices per call without access to the caller's arrays at compile time. Four separately compiled functions rotate on the same arrays in a single process. The [primary run](gather/primary.csv) and [replay](gather/replay.csv) each cover 16 working sets with one warmup and 24 measured rounds. Each variant goes first six times per measured set. Replay shuffles the working sets and checks the program hash. Each round visits 2²² elements per variant. The ratios below are geometric means of per-set median paired speedups over the listed baseline.

| Eight reads per step vs | Primary | Replay | Sets ahead out of 16 |
|---|---:|---:|---:|
| GCC | 0.9911× | 1.0183× | 7 / 11 |
| Clang | 1.0498× | 1.0615× | 9 / 13 |
| Four reads per step | 1.0024× | 1.0078× | 8 / 11 |

The [wide function](gather/wide.asm) grew from [84 bytes](gather/walk.asm) to 124 bytes. Its lead over GCC did not persist. The four-read policy remains the default. The [earlier repeated-query study](../v42-linux-aarch64/README.md) measures a different transformation.

## Verification

- [Input](proof/before.ll) → [candidate](proof/candidate.ll) replaces multiplication by eight and addition of zero with a shift. Z3 found no differing integer output. [Alive2](proof/alive.txt) checked the LLVM refinement. Only a successful pair of checks produced [verified.ll](proof/verified.ll).
- The [negative control](negative/candidate.ll) multiplies by nine. [Z3's counterexample](negative/counterexample.txt) gives a concrete input. That comparison returned FAILED and produced no verified output.
- The [dot8 graph](dot/kernel.json) contains upper bounds and widths. The [width query](dot/query.smt2) compares its full-width and narrowed results on all input bit patterns. Its solver result was unsat. The separate [XLS check](dot/xls-check.txt) compares the original and optimized XLS IR.

## Hardware

[DSLX](dot/kernel.x) · [Raw IR](dot/raw.ir) · [Optimized IR](dot/opt.ir) · [Verilog](dot/kernel.v) · [Ports](dot/signature.textproto) · [Simulation](dot/simulation.json)

There were 225 boundary pairs and 10,000 seeded random pairs. The independent byte reference, original C++, kernel interpreter, two XLS interpreters and RTL simulation agreed. The [inputs](vectors.txt.gz) and [outputs](outputs.txt.gz) are stored once after checking the duplicate streams. These are differential tests. The two solver checks above cover specific intermediate representations and do not prove the full C++ to RTL path.

| Pre-layout result | [Plain](plain/) | [Narrowed](dot/) |
|---|---:|---:|
| Mapped cells | 3,233 | 3,233 |
| Nangate45 library area in µm² | 3,668.14 | 3,668.14 |
| Maximum path slack in ns | +0.5145 | +0.5145 |

[Mapping script](../../../docker/lab/map-native.sh) · [Constraints](../../../docker/lab/timing.tcl) · [Tools and results](mapping.txt) · [Plain timing](plain/timing.log) · [Narrowed timing](dot/timing.log)

Yosys and ABC used the Nangate45 typical library. OpenROAD's OpenSTA engine applied a 4 ns virtual clock, 0.8 ns input and output delays, 0.05 ns input slew and a 5 fF output load. This is a combinational path without placement, routing, extracted parasitics or a registered interface. Both versions reached a 19-bit sum. Explicit narrowing delivered no additional area or timing gain for this example.

## Recheck

~~~sh
data=benchmarks/reference/v43-linux-aarch64
python3 -B benchmarks/v43/check.py "$data"
python3 -B benchmarks/v43/gather.py "$data/gather"
# Run with the pinned lab image to replay solver checks.
docker run --rm --network none -v "$PWD/$data:/evidence:ro" -w /evidence veyk-lab:llvm18 \
  sh -ec 'z3 -T:30 proof/query.smt2 && alive-tv proof/before.ll proof/candidate.ll && z3 -T:30 dot/query.smt2 && z3 -T:30 negative/query.smt2'
~~~

Expect unsat, one successful refinement, unsat, then sat and a model. Solver versions can return different counterexamples or time out. The Python archive checks recompute signatures and timing summaries. They do not replace solver replay.
