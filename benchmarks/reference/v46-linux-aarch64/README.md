# V4.6, F6 and H3.2 reference runs

[Design](../../../docs/v4.6.md) · [Docker workflow](../../../docker/README.md) · [Compiler revision](commit.txt) · [Tests](software/ctest.log) · [Image IDs](images.txt) · [Compressed image digests](images.sha256)

The compiler, induction and CPU experiments used Linux AArch64. XLS and ORFS used Linux amd64 containers. The fresh lab run from `934a8b5` passed 56 tests. The initial physical sweep used development builds. A fresh compile reproduced each measured pipeline, testbench, monitor, schedule and proof hash. A separate automatic run used [this revision](auto/commit.txt). Keep the large Docker image exports outside Git.

## Arithmetic graphs and routing

Nangate45 typical, 2 ns, 0.8 ns input and output delays, 0.05 ns input transition and 5 fF load were held fixed. Placement, clock tree synthesis, timing repair, detailed routing, OpenRCX extraction and SPEF readback precede each timing report. The last column is rounded design area. All entries have an empty detailed-route violation report. The values describe a single corner. There is no signoff, power estimate or maximum-frequency measurement.

| Graph | Compute stages | Latency | Setup (ns) | Hold (ns) | Area (µm²) |
|---|---:|---:|---:|---:|---:|
| [accumulate](accumulate/s1/route.log) | 1 | 2 | -0.6241 | +0.1106 | 2890 |
| [accumulate](accumulate/s2/route.log) | 2 | 3 | +0.0321 | +0.1088 | 3665 |
| **[accumulate](accumulate/s3/route.log)** | 3 | 4 | +0.2468 | +0.1060 | 4159 |
| [accumulate](accumulate/s4/route.log) | 4 | 5 | +0.2300 | +0.1065 | 4813 |
| [blend](blend/s1/route.log) | 1 | 2 | +0.2634 | +0.1088 | 1426 |
| **[blend](blend/s2/route.log)** | 2 | 3 | +0.2639 | +0.1095 | 1557 |
| [blend](blend/s3/route.log) | 3 | 4 | +0.2480 | +0.1036 | 1965 |
| **[delta](delta/s1/route.log)** | 1 | 2 | +0.2792 | +0.1085 | 1336 |
| [delta](delta/s2/route.log) | 2 | 3 | +0.2623 | +0.1087 | 1772 |
| [delta](delta/s4/route.log) | 4 | 5 | +0.2226 | +0.1059 | 2977 |
| [dot8](dot8/s1/route.log) | 1 | 2 | +0.1332 | +0.1103 | 5024 |
| **[dot8](dot8/s2/route.log)** | 2 | 3 | +0.2564 | +0.1101 | 5731 |
| [dot8](dot8/s3/route.log) | 3 | 4 | +0.2401 | +0.1090 | 6008 |

The suffix in a directory such as `s4` specifies an upper bound. The scheduler can use fewer stages. The sweeps used weighted forward scheduling and a separate data enable, deduplicating identical results. Latency includes both endpoint registers. All candidates accept one transaction per cycle under continuous readiness. The selector permits up to five cycles and 60% area growth from the corresponding single-stage baseline.

- [Accumulate](accumulate/result.json) has five additions, unequal bypasses and reconverging operands. The single-stage path starts on input bit 2 and ends on output bit 31. At two stages it ends on the first cut. At three it moves to reset → input ready. Four stages exceed the area budget. All four used `REPAIR_PASSES=2` after stopping an exploratory uncapped repair. With a 30% budget only the two-stage candidate meets timing and area.
- [Blend](blend/result.json) has two dependent products. The [independent automatic run](auto/result.json) used `GUARD=0.27` and stopped on the ready path after two stages. Its 0.0005 ns improvement over one stage is too small to interpret as a reliable physical benefit. The default guard of 0.20 ns stops at the baseline for this graph.
- [Delta](delta/result.json) includes subtraction, shifts and logic. Additional stages reduced margin, so the original implementation won.
- [Dot8](dot8/result.json) uses the new combinational XLS input and graph scheduler. Its baseline differs from the old XLS pipeline in H3.1.

The full sweep combines separate physical batches and reruns the selector. Edits to the shell wrapper during development caused a trailing shell error after the requested timing reports had been written. The audit checks per-design completion independently using the extracted reports, proof and netlist hashes, DRC sizes and successful gate simulations. The clean automatic run completed directly through the driver.

## F6 evidence

Each graph retains the DSLX and XLS IR files, XLS check, original combinational RTL, Yosys graph and distinct schedules. Each variant includes RTL, a reference monitor, a deterministic simulation testbench, the actual SMT transition system, base and step queries, proof manifest, mapped gates, simulation results, synthesis log, route log and extracted parasitics. Decompress files ending in `.gz` before checking the manifest digests. A valid output is compared directly to the combinational XLS module applied to queued raw operands. The proof starts after a synchronous reset and includes arbitrary later stalls, resets and bubbles.

[Lean](../../../tools/graph/Induction.lean) checks the induction rule without axioms. The premises are separate Yosys and Z3 obligations. The RTL frontend, monitor and solver remain trusted. The reference is a transaction queue with matching latency. The proof does not establish cycle-identical handshakes between different depths or equivalence of mapped gates. Gate simulation uses the same testbench as RTL with 4,096 randomized cycles, three resets and a drain.

- [Control runs](controls/) exercise unit operation costs, reverse scheduling and shared enables independently on blend. Their reference module is [blend/kernel.v](blend/kernel.v).
- [Negative tests](mutants/) retain the modified pipelines, failing SMT batches and satisfying assignments. Reset corruption fails initialization. Stall, bypass and result corruption fail induction. The state symbols correspond to the fields of the Yosys state datatype.
- The [eight-bit cascade](../../v46/cascade.cpp) and [six-bit version](limits/xls6/cascade6.cpp) exceeded the 60-second XLS IR equivalence timeout in the emulated environment. The [separate narrowing test](limits/narrow8/report.json) established bounds but returned UNKNOWN for the equality check. Neither design entered selection. These outcomes leave equivalence unresolved.

~~~sh
python3 -B benchmarks/v46/replay.py
docker run --rm --network none --user "$(id -u):$(id -g)" \
  -v "$PWD:/src:ro" veyk-graph:46 python3 -B /src/benchmarks/v46/replay.py --z3
~~~

CI regenerates the RTL and induction checks, rejects four mutations and audits the recorded routes and paired timings. Full physical routing and performance measurements run separately.

## Library policies

[Builds and ELF digests](software/sizes.csv) · [Primary](software/primary.csv) · [Repeat](software/repeat.csv) · [Confirmation](software/confirm.csv) · [Statistics](software/summary.json)

SQLite 3.45.3 and fmt 10.2.1 use the original V4.2 training profiles. All variants of each library link against the same separately built client and batch harness. The baseline enables hotinline and hotlayout with the new controls off. Revisit adds one inline to SQLite and four to fmt. Peeling splits two switches in SQLite and five in fmt. A previous [qualification threshold](pilot/initial/sizes.csv) admitted no additional SQLite calls. A [pilot run](pilot/pilot.csv) shared the host with active Veyk routing and is excluded from the three measurement runs.

Each run uses a warmup and six position-balanced blocks of five rounds with seeds 4601, 4602 and 4603. Each process uses virtual CPU 8 on a shared host. All ten ELF digests matched across two compiler builds. Raw records include CPU time, elapsed time, order and checked signatures. Ratios are paired baseline CPU time divided by variant CPU time. Values above 1 favor the variant.

| Library | Policy | Primary | Repeat | Confirmation | Block median | 95% interval |
|---|---|---:|---:|---:|---:|---:|
| sqlite | clang | 1.02716 | 0.88776 | 0.97784 | 0.90546 | 0.83796–0.99388 |
| sqlite | revisit | 1.02863 | 1.06189 | 0.95927 | 0.95233 | 0.90485–1.01982 |
| sqlite | peel | 1.04290 | 0.95589 | 0.93168 | 0.98083 | 0.91514–1.02463 |
| sqlite | both | 0.89932 | 0.97869 | 1.03417 | 0.95158 | 0.87046–1.05085 |
| fmt | clang | 0.91728 | 1.13901 | 0.95845 | 0.98801 | 0.90392–1.03992 |
| fmt | revisit | 1.03987 | 1.08306 | 1.05012 | 1.05268 | 1.00595–1.10495 |
| fmt | peel | 0.90540 | 1.03929 | 1.01810 | 0.96787 | 0.94112–0.99549 |
| fmt | both | 0.96174 | 1.01985 | 1.01230 | 1.01534 | 0.97345–1.05247 |

The interval resamples 18 whole-block ratios 10,000 times with seed 46. The repeatability rule requires a lower bound above 1, all three paired medians above 1, at least four winning blocks out of six per run and an ELF different from the baseline. The interval is exploratory and covers only the measured runs on this host.

### Independent order check

A [second set](confirmation/summary.json) repeated the benchmark on the same virtual CPU and identical ELF files with seeds 4611, 4612 and 4613. The shared host was busy during the initial measurements. Both sample sets are retained.

| Library | Policy | Primary | Repeat | Confirmation | Block median | 95% interval |
|---|---|---:|---:|---:|---:|---:|
| sqlite | clang | 1.09207 | 0.95101 | 0.99772 | 1.02998 | 1.00664–1.05429 |
| sqlite | revisit | 1.01853 | 1.05546 | 0.99902 | 1.01899 | 0.95388–1.03959 |
| sqlite | peel | 1.13762 | 1.02970 | 0.99346 | 1.02845 | 0.99282–1.06477 |
| sqlite | both | 0.97569 | 1.02504 | 0.99623 | 0.99604 | 0.97624–1.02917 |
| fmt | clang | 1.04957 | 0.96191 | 0.96983 | 0.98191 | 0.95661–1.02081 |
| fmt | revisit | 1.03139 | 1.03085 | 1.03146 | 1.03302 | 1.01039–1.06319 |
| fmt | peel | 1.08031 | 0.99422 | 0.99560 | 0.98935 | 0.97352–1.02433 |
| fmt | both | 1.04192 | 1.02387 | 1.02004 | 1.02926 | 1.01721–1.04209 |

Only revisit alone on fmt met the repeatability rule in both sets. The second set gave 1.03139×, 1.03085× and 1.03146× relative to Veyk hotinline plus hotlayout. Text grew by 192 bytes to 77,472. These are client-specific CPU ratios on one virtualized system. Both policies together passed only in the second fmt set. SQLite showed no consistent win. Both controls remain off by default.
