# V4.4 software, formal checks and hardware feedback

[Guide](../../../docs/v4.4.md) · [Docker](../../../docker/README.md) · [Compiler revision](commit.txt) · [Tests](ctest.log) · [Image exports](images.sha256)

The compiler and Z3 ran on Linux AArch64. XLS and ORFS ran in Linux x86-64 containers. The initial clean build used the revision in `commit.txt`. The first sweep used its mapped outputs with the variable-width Yosys table parser fixed in `d4f9fac`, followed by zero-delay gate simulation and a second ranking using `292b9cf`. The tight sweep reproduced all twelve RTL and mapped netlist hashes. It ran directly from `292b9cf`. The path report was derived from the 2 ns run with `2b80e18`. All four revisions use the same compiler. Reproduce the full pipeline with the current scripts.

~~~sh
python3 -B benchmarks/v44/replay.py
docker run --rm --network none --user "$(id -u):$(id -g)" \
  -v "$PWD:/src:ro" veyk-lab:llvm18 python3 -B /src/benchmarks/v44/replay.py --z3
~~~

CI runs a fresh lab build, simulation and a replay of the saved queries and report checks. Full synthesis and physical routing are separate Docker experiments. `images.sha256` identifies the local compressed image exports. The ORFS digest is in [config.txt](search/config.txt). The large Docker images stay outside Git.

## Proof boundaries

- [Prefix](window/report.json) records the actual transformation and four unsatisfiable queries. The induction uses modular i32 addition, stable input arrays and separate prefix storage. It does not model LLVM concurrency, poison or all memory behavior. The [31-entry mutation](counterexamples/table31/counterexample.txt) permits slot 31 and fails the table bound.
- [Tree](search/tree/tree.smt2) checks the result after reassociation. [Bounds](search/slim/bounds.smt2) and [node equivalence](search/slim/query.smt2) justify narrowing by induction in graph order. An [18-bit mutation](counterexamples/width18/counterexample.txt) fails. The emitted DSLX, XLS equivalence output and kernel graph accompany each form.
- Each RTL design has three symbolic SAT steps for protocol and register transitions, including reset, bubbles and stalls. Removing the synchronous enable produced a [counterexample](search/control/bug.vcd). The [compressed log](search/control/negative.log.gz) contains the failing model. An additional exploratory full-data sequential comparison hit its solver timeout. Arithmetic and protocol checks have separate scopes.
- [Inputs](vectors.txt.gz) and [expected outputs](opt.txt.gz) contain 225 boundary cases and 10,000 seeded random cases. Each design retired all 10,225 after a midstream reset. RTL and zero-delay gates produced identical counts, stalls and cycle totals. The testbench compares each transfer with the independent byte reference checked upstream.

## Search and physical recheck

[All candidates](search/results.json) use the same 2 ns clock, 0.8 ns input and output delays, 0.05 ns input transition, 5 fF output load and Nangate45 typical library. Actual latency includes XLS endpoint registers. Each entry below gives mapped area in µm² and worst setup slack in ns. The unmodified arithmetic, balanced tree and combined variants tied at each depth.

| Scheduled stages | Latency | Base / tree / both | Narrow only |
|---:|---:|---:|---:|
| 1 | 2 | 4935.364 / +0.2066 | 4935.630 / +0.2066 |
| 2 | 3 | 5572.168 / +0.1585 | 5471.354 / +0.1693 |
| 3 | 4 | 5810.238 / +0.1327 | 5976.222 / +0.1786 |

The area objective chose [base/s1](search/base/s1/). Ties use slack, latency and then the candidate name. Explicit narrowing saved 1.81% area at two stages but increased area at three. A separate [tight sweep](tight/results.json) set `PERIOD=1.82 LIMIT=3 OBJECTIVE=slack`. Four designs survived, four failed setup and four exceeded latency. Latency is checked first. That tighter constraint was evaluated before placement only. [First sweep times](search/config.txt) split the original mapping and gate replay. [Tight sweep time](tight/config.txt) includes gate simulation. Neither includes the separate finalist run.

| Same RTL, 2 ns | Area (µm²) | Setup (ns) | Hold (ns) |
|---|---:|---:|---:|
| [Without ABC constraints](search/control/timing.log) | 4656.064 | −1.2889 | — |
| [ABC drive and load constraints](search/base/s1/timing.log) | 4935.364 | +0.2066 | — |
| [Detailed route with extracted RC](search/base/s1/route.log) | 5035 | +0.0989 | +0.1098 |

The ABC policy added 6.00% mapped area. The [critical path](search/feedback.json) changed from reset to input ready before placement to a register path from the first byte of the second operand to bit 17 of the sum after routing. Source hints depend on surviving XLS names. The [mapped netlist](search/base/s1/mapped.v.gz), [SPEF](search/base/s1/routed.spef.gz) and [empty DRC report size](search/base/s1/drc.txt) document the recheck. This is a single-corner research flow without full power distribution, signoff or a power estimate.

## Software measurements

[Original samples](pgo/paired.csv) and [repeat samples](replay/paired.csv) use the archived V4.2 Clang instrumentation profiles and independent consumers. One warmup precedes 21 shuffled rounds with 6 SQLite or 12 fmt calls per batch. The first run overlapped other backend work. The repeat started after these Veyk hardware runs. The CPU environment was shared. Ratios are medians of paired baseline CPU time divided by variant CPU time. The baseline is Veyk hotinline with both filters off.

[Code sizes and hashes](pgo/sizes.csv) show 43 to 42 inlines for SQLite and 157 to 154 for fmt with path filtering. SQLite text stayed at 713172 bytes and fmt grew from 77088 to 77216. Pressure alone left both executables byte-identical to the baseline. The 24-argument regression exercises pressure rejection. Timing variation between identical binaries cautions against inferring gains from a small difference. Both policies remain opt-in.

| Policy relative to hotinline | SQLite first | SQLite repeat | fmt first | fmt repeat |
|---|---:|---:|---:|---:|
| Path | 0.9307× | 1.0671× | 0.9775× | 1.1672× |
| Pressure | 1.0035× | 1.0946× | 1.0646× | 1.0253× |
| Both | 0.8947× | 0.9676× | 1.0299× | 1.1117× |

Both builds reproduced the same hashes. Path alone also produced identical binaries to both filters together. The different ratios for the same executables are a measure of noise. Collect isolated measurements before using these results to change defaults.
