# V4.2 on Linux AArch64

[Compiler revision](commit.txt) · [Image ID](image.txt) · [Packages](packages.tsv) · [Test log](ctest.log) · [Docker instructions](../../../docker/README.md) · [Implementation](../../../docs/v4.2.md)

The reference uses Clang 18.1.3 and GCC 13.3 with `-O2` in an offline container on one shared AArch64 host. These timings describe this host and these inputs. RV64IMC runs check signatures and size under QEMU.

## Repeated gathers

**The repeated window beat GCC in all 42 measured rounds.** The independent window test was close to parity. The measurements below are paired speedups for the full pipeline. Brackets give 95% bootstrap intervals.

| Baseline | First run | Replay |
|---|---:|---:|
| GCC | 61.11× [55.63, 65.74] | 59.24× [54.93, 60.61] |
| Clang | 78.58× [68.20, 85.20] | 74.34× [72.67, 76.36] |
| V4.1 | 59.27× [53.78, 67.38] | 58.37× [54.26, 60.43] |
| All except prefix | 61.56× [57.18, 66.85] | 57.53× [55.07, 59.85] |

Median time per call was 0.1105 ms and 0.0928 ms across the two runs. Linked `.text` increased from 948 to 1,024 bytes versus V4.1. The caller grew from 228 to 304 bytes while the window stayed at 108 bytes.

The original [source](../../reduction.c) performs 32,768 sequential queries. The start of each query depends on the last result. The prefix pass replaces repeated sums with a table built once per call to main, including its setup in the measured time. The transformation needs 8,192 bytes of stack for this input. The standalone window remains in the binary. See the [caller and window assembly](v41/gather/) and [linked code sizes](v41/gather-size.csv). The older [kernel study](v4/paired.csv) uses the current all-pass group even for the compact reduction policy, so that row also permits prefix construction.

[Additional widths](v41/gather-scales.csv) use 8,192 queries with a different seed for each width. The 64, 256 and 512 element windows gave 5.11×, 15.76× and 29.11× vs GCC, respectively. Each led in 11 of 11 rounds.

### Independent windows

The [original workset probe](probes/worksets.csv) measured each policy in a separate process with three timed samples per input. The V4.2 geometric mean relative to GCC using the ratio of medians was 0.837×. The previous walk and V4.2 produced [identical ELF hashes](probes/decision.jsonl), yet one 4 KiB linear scan took 0.593 ms for walk and 1.127 ms for V4.2 at the median. That spread makes these short measurements difficult to interpret.

The [shared-process probe](probes/windows.csv) rotates the three compiled kernels on identical arrays. It checks the code bytes before and after renaming each symbol for linking. Each function starts first seven times in 21 measured rounds per input. The geometric mean of paired speedups over 16 inputs was **1.0006× vs GCC**. Five inputs had a median above one. No stable advantage was established for isolated calls.

## Library consumers

The IR profile plus hotlayout sped up both primary workloads over unprofiled Veyk. It also increased linked code size relative to V4.1 with front-end feedback. The data do not establish a consistent incremental gain over Clang with the identical IR profile.

| Candidate / baseline | SQLite first | SQLite replay | fmt first | fmt replay |
|---|---:|---:|---:|---:|
| layout-ir / all | 1.223× | 1.338× | 1.107× | 1.162× |
| layout-ir / GCC | 1.208× | 1.222× | 1.272× | 1.328× |
| layout-ir / Clang | 1.414× | 1.295× | 1.157× | 1.127× |
| layout-ir / v41-pgo | 0.969× | 1.058× | 1.050× | 1.202× |
| layout-ir / clang-ir | 0.949× | 1.016× | 0.973× | 0.994× |
| all-pgo / v41-pgo | 1.030× | 0.977× | 0.985× | 1.131× |

All four intervals for layout-ir vs all exclude one. All four intervals vs clang-ir include one. On the second clients, layout-ir vs all reached 1.279× for SQL grouping and 1.092× for aligned formatting, winning 19 and 13 of 21 rounds. The all-pgo combination regressed to 0.880× on aligned formatting. Use representative workloads when choosing a profile.

| Linked text in bytes | SQLite | fmt |
|---|---:|---:|
| all | 918,484 | 85,548 |
| v41-pgo | 660,516 | 67,208 |
| all-pgo | 662,084 | 71,176 |
| clang-ir | 848,692 | 78,360 |
| layout-ir | 848,756 | 78,424 |

With front-end profiles, hotinline inlined 44 calls across 27 SQLite callers and 158 calls across 71 fmt callers. Hotlayout changed 44 and 16 functions respectively. With IR profiles, hotlayout changed five functions in each library. The linked text grew 64 bytes over clang-ir for each library.

SQLite 3.45.3 builds an in-memory table and an index and executes 256 prepared range sums. fmt 10.2.1 formats 100,000 integer pairs. Only the upstream library is instrumented. The separate [training consumers](../../v41/library.py) use 4,096 rows and 64 narrower queries or 25,000 format calls with a different multiplier. Each evaluation uses the same uninstrumented Clang client across all variants of that library. The [second clients](../../v42/) reuse the library objects without retraining. They perform grouped aggregation with sorting and signed decimal, alignment and octal formatting.

- `all` uses the full pipeline without a profile. `v41-pgo` and `all-pgo` share the front-end profile. `without-inline-pgo` disables only hotinline and `without-layout-pgo` disables only hotlayout. The older inline pass is still enabled in both.
- `clang-ir` and `layout-ir` use the same LLVM IR instrumentation profile. Only the latter adds Veyk hotlayout. Changing from a front-end profile to an IR profile changes the underlying LLVM optimizations. Only a comparison with `clang-ir` isolates the effect of hotlayout in this configuration.
- [Profiles and object hashes](v41/profile.csv) · [Hot decisions](v41/hot.csv) · [Cold selections](v41/cold.csv) · [SQLite functions](v41/sqlite-symbols.csv) · [fmt functions](v41/fmt-symbols.csv). Symbol reports use front-end entry counts. Compile times include diagnostics for configurations that record decisions.

## Reproduction and checks

Run `VEYK_REPEAT=3 ./docker/v4.sh all` from the checkout. The [matrix](results.csv) contains 53 variants, six kernels and two targets. Its [2,544 samples](samples.csv) include one warmup per configuration. The [pass reports](reports.jsonl.gz) record which transformations fired. See also [stencil lengths](v41/scales.csv), [standalone gather worksets](probes/worksets.csv), [feedback and ThinLTO](feedback/feedback.csv) and [separate client build times](projects/projects.csv).

The [primary study](v41/paired.csv) and [replay](v41/replay.csv) each contain 39 variants across four cases, with one warmup and 21 measured rounds per variant. Replay verifies [ELF hashes](v41/sizes.csv) and changes the shuffle seed. Each timed batch calls the original program 16 times for gather, 128 for stencil, six for SQLite or 12 for fmt. The [additional consumer study](v41/holdout.csv) uses four calls per batch and one shuffle. It was collected separately from the same archived run's library objects in the same offline image. The shared-process study also used objects from that run. Both supplementary checks were added in `6547c72` and are part of the Docker workflow.

Speedups use the median of paired baseline time divided by candidate time, excluding warmups. Ratios over one favor the candidate. The verifier resamples entire paired rounds 10,000 times for percentile intervals. Process CPU time is available via `--cpu`. Run these checks without a compiler or Docker from the repository root.

~~~sh
data=benchmarks/reference/v42-linux-aarch64
python3 -B benchmarks/audit.py "$data"
python3 -B benchmarks/v3/verify.py "$data"
python3 -B benchmarks/v4/verify.py "$data"
python3 -B benchmarks/v41/verify.py "$data"
python3 -B benchmarks/v41/verify.py "$data" --replay
python3 -B benchmarks/v41/verify.py "$data" --cpu
python3 -B benchmarks/v41/scales.py "$data"
python3 -B benchmarks/v41/scales.py "$data" --gather
python3 -B benchmarks/v42/holdout.py "$data"
python3 -B benchmarks/v42/windows.py "$data"
~~~
