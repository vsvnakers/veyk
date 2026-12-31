# V4.1 measurements on Linux AArch64

[Implementation](../../../docs/v4.1.md) | [Raw batches](v41/paired.csv) | [Function and program sizes](v41/sizes.csv) | [Training profiles](v41/profile.csv) | [Pass results](results.csv) | [Raw matrix](samples.csv)

The primary run used [this clean code revision](commit.txt) in the [offline image](image.txt), with Clang 18.1.3 and GCC 13.3 at -O2. The additional stencil lengths and per-symbol reports were collected separately with the installed compiler and measured library objects. The [Docker workflow](../../../docker/README.md) now runs these checks together. This is one shared AArch64 host. Background load and code layout can affect the timings.

**The three-tap kernel shrank 22.8% with similar measured throughput.** The four-way index walk improved gather against V4 in both runs. A consistent lead over GCC remains open. On the two libraries the additional coldsize policy saved 7.19% and 8.88% of linked code relative to the same profiled build with just that pass disabled. It did not establish a runtime gain. All passes remain opt-in.

## Circular stencil and indirect reads

| Kernel | Candidate | Bytes before → after | ms per call | vs V4 | 95% interval vs V4 | vs Clang | vs GCC | 95% interval vs GCC |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| stencil | all | 632 → 488 | 0.1926 | 0.989 | 0.783–1.200 | 4.841 | 4.267 | 3.954–4.644 |
| gather | all | 112 → 108 | 9.3286 | 1.199 | 1.004–1.285 | 1.099 | 0.944 | 0.882–1.074 |
| gather | compact | 92 → 88 | 8.7408 | 1.135 | 1.050–1.223 | 1.199 | 0.989 | 0.862–1.191 |

The compact row compares against V4 with the same compact reduction policy. The two all-pass rows compare against the 19-pass V4 pipeline.

The [stencil assembly](v41/stencil/) shows two vector accumulators on interior spans and one scalar boundary step. The [coverage data](v4/coverage.csv) come from a separate instrumented build. The [additional lengths](v41/scales.csv) use 1,048,576 total inner iterations per call, one warmup and 11 measured rounds of 32 calls per variant. Array initialization is included, so the total work changes with array size.

| Array length | V4 bytes | V4.1 bytes | Speedup vs V4 |
|---:|---:|---:|---:|
| 256 | 632 | 488 | 1.0505 |
| 512 | 632 | 488 | 1.0282 |
| 2048 | 632 | 488 | 1.0398 |
| 4096 | 672 | 536 | 0.9996 |
| 16384 | 672 | 536 | 0.9831 |

The [gather assembly](v41/gather/) shows two paired index loads followed by a 16-byte pointer advance. The full pipeline retains the existing auto reduction policy. The compact variant explicitly selects the single-accumulator policy in addition to the pointer walk. The [working-set experiment](probes/worksets.csv) compares `walk` (reduce plus gather) with `auto` (reduce alone) on unmasked indices. [Pass decisions](probes/decision.jsonl) record whether the new transform ran.

## SQLite and fmt

Only the library was instrumented for training. SQLite used 4,096 rows and 64 queries for training, then 10,000 rows and 256 queries for evaluation. fmt formatted 25,000 values for training, then 100,000 with a different integer multiplier. Python recomputed the expected signatures for both datasets. The four PGO variants for each project consumed the same merged [SQLite](v41/sqlite/train.profdata) or [fmt](v41/fmt/train.profdata) profile. No counters were linked into the timed applications.

| Library | Variant | .text bytes | ms per call | vs same library with Clang -O2 |
|---|---|---:|---:|---:|
| sqlite | gcc | 783,812 | 11.7834 | 0.840 |
| sqlite | clang | 917,188 | 10.7046 | 1.000 |
| sqlite | all | 918,484 | 11.2274 | 0.869 |
| sqlite | clang-pgo | 711,572 | 10.1010 | 1.050 |
| sqlite | cold-pgo | 660,196 | 10.8384 | 0.922 |
| sqlite | without-cold-pgo | 711,716 | 9.7956 | 1.111 |
| sqlite | all-pgo | 660,516 | 9.6955 | 1.132 |
| fmt | gcc | 93,268 | 5.1603 | 0.982 |
| fmt | clang | 85,272 | 5.3293 | 1.000 |
| fmt | all | 85,548 | 4.8726 | 1.085 |
| fmt | clang-pgo | 73,376 | 4.7544 | 1.049 |
| fmt | cold-pgo | 68,080 | 4.3401 | 1.207 |
| fmt | without-cold-pgo | 73,760 | 4.5127 | 1.150 |
| fmt | all-pgo | 67,208 | 4.7281 | 1.040 |

The following comparisons hold the training data and all other Veyk passes fixed. The size reduction is measured against without-cold-pgo.

| Library | .text reduction | all-pgo vs without-cold-pgo | 95% interval | all-pgo vs Clang PGO | 95% interval |
|---|---:|---:|---:|---:|---:|
| sqlite | 7.19% | 0.982 | 0.911–1.208 | 0.990 | 0.718–1.111 |
| fmt | 8.88% | 0.926 | 0.835–1.110 | 0.953 | 0.923–1.019 |

All library variants use a fixed Clang client and batch harness, including the GCC library. Program sizes are linked .text bytes with this harness. The separate [whole-project comparison](projects/projects.csv) builds each client with its corresponding compiler and has no batch harness. Only one clean build per configuration was timed. The diagnostic cold-only build also runs with optimization reports enabled.

The [zero-entry selection](v41/cold.csv) comes from the isolated coldsize pass. It covers functions with an explicit instrumentation count of zero and a minimum of 16 IR instructions. The [SQLite](v41/sqlite-symbols.csv) and [fmt](v41/fmt-symbols.csv) tables pair training entries with object symbol sizes. Empty cells indicate no matching symbol or counter. Inlining, cloning and aliases can change the correspondence. Entry counts measure calls, not CPU time. Paths missed in training can be hot in production.

| Library function | Entries | Veyk plain bytes | All with PGO | PGO without coldsize |
|---|---:|---:|---:|---:|
| SQLite vdbeSorterCompareInt | 43415 | 380 | 268 | 268 |
| SQLite sqlite3GetVarint | 41893 | 384 | 364 | 364 |
| SQLite sqlite3VdbeExec | 74 | 41064 | 35032 | 34740 |
| fmt vformat_to (char) | 25000 | 864 | 884 | 888 |
| fmt write_int_noinline (unsigned) | 25000 | 2200 | 1368 | 1368 |

## Repeat run

The [replay](v41/replay.csv) used a second shuffle seed and the exact same 26 linked executables, checked against the recorded SHA-256 values before execution. Each study contains 572 batches including warmups. The following results use only the second run.

| Candidate | Baseline | Speedup | 95% interval |
|---|---|---:|---:|
| stencil all | V4 | 1.000 | 0.953–1.041 |
| gather all | V4 | 1.177 | 1.093–1.270 |
| gather all | GCC | 0.984 | 0.943–1.047 |
| gather compact | V4 compact | 1.072 | 1.015–1.188 |
| gather compact | GCC | 0.977 | 0.919–1.062 |
| SQLite all-pgo | without-cold-pgo | 0.977 | 0.866–1.147 |
| fmt all-pgo | without-cold-pgo | 0.933 | 0.825–1.153 |

The single gather pass without reduction restructuring trailed GCC in the replay (0.907×). The compact combination brings the kernel to 88 bytes, compared with 96 for GCC. The four-way version remains available for throughput experiments. Neither combination consistently beats GCC. Without feedback, both whole-project binaries matched the earlier V4 builds. The coldsize-only reports selected 1,282 SQLite functions and 457 fmt functions, all with zero recorded training entries. Both paired studies suggest a possible runtime cost on fmt. Use coldsize when code size matters and check a representative workload before adoption.

## Method and checks

- The [paired runner](../../v41/paired.py) shuffles variants within each round and checks every printed signature. It records one warmup and 21 measured rounds, with 128 calls for stencil, 16 for gather, 6 for SQLite and 12 for fmt per batch. Timing includes initialization, the workload and signature output. Process startup is excluded.
- Every speedup in this report uses the median of baseline wall time divided by candidate wall time within each round. Above 1 favors the candidate. The 95% bootstrap intervals resample whole paired rounds 10,000 times. They describe within-run variability and cannot capture systematic changes between hosts or runs.
- The [manifest](manifest.json) lists tool hashes, input hashes and variant flags. The primary matrix checks six kernels on two targets, each with 47 variants and four executions including warmup. The [pass reports](reports.jsonl.gz), [CTest log](ctest.log), [package inventory](packages.tsv), [RV64 UART](uart.txt), [shared UART results](probes/isolation.csv) and [feedback checks](feedback/feedback.csv) are archived. RV64 QEMU results cover correctness and size only.
- The older [V4 paired experiment](v4/paired.csv) runs with V3 as its historical baseline and a different batch size. The original [V4 snapshot](../v4-linux-aarch64/README.md) remains separate. The [image archive checksum](veyk-v3-linux-arm64.tar.gz.sha256) identifies the local offline export. Rebuilding from the Dockerfile may change package revisions.

Run the following from the repository root to verify archived data without rebuilding.

~~~sh
data=benchmarks/reference/v41-linux-aarch64
python3 -B benchmarks/audit.py "$data"
python3 -B benchmarks/v3/verify.py "$data"
python3 -B benchmarks/v4/verify.py "$data"
python3 -B benchmarks/v41/verify.py "$data"
python3 -B benchmarks/v41/verify.py "$data" --replay
python3 -B benchmarks/v41/scales.py "$data"
~~~

To rerun the full suite, use `./docker/v4.sh build` followed by `VEYK_OFFLINE=1 VEYK_REPEAT=3 ./docker/v4.sh all`.
