# V2.5 benchmark results and pass ablations

[Usage guide](../../../docs/v2.md) | [Results by configuration](results.csv) | [Raw timings](samples.csv) | [Process replay](replay.csv) | [In-process timings](batch.csv) | [Repeat run](repeat/) | [Per-function reports](reports.jsonl) | [Manifest](manifest.json)

**Keep the passes opt-in and prioritize further testing of indirect-load reductions.** On AArch64, enabling all passes changed the final ELF in two cases. The other four matched stock Clang byte for byte. In two sets of in-process measurements, `gather` took about 8% less time than Clang and remained slower than GCC. Individual process timings varied considerably between runs. These results do not establish a general advantage over Clang or GCC.

## Test setup

- The measurements used a clean checkout of [0820c05](https://github.com/vsvnakers/veyk/commit/0820c05ceb5c0399b89b13b916e459b5d28f6c17). The replay and verification scripts from [39bce43](https://github.com/vsvnakers/veyk/commit/39bce43) checked the same ELF files. The Linux AArch64 Docker VM used Clang/LLD 18.1.3, native GCC 13.3.0, bare-metal GCC 13.2.0 and QEMU 8.2.2. See the [image ID](image.txt), [package list](packages.tsv), [test log](ctest.log) and [offline archive checksum](veyk-v2-linux-arm64.tar.gz.sha256).
- All compilers used the same C17 sources and `-O2` on each platform. The 23 configurations covered stock GCC, stock Clang, Veyk with `none`, `observe` or `all`, nine individual passes and nine runs with one pass removed from `all`. The runner shuffled the order each round and used a common linker per target. RV64IMC LP64 builds shared the startup object, medany code model, linker script and virtual bare-metal board. These tests used no LTO, PGO or additional ISA extensions.
- Two targets, six cases and 23 configurations yielded 276 combinations. Each had one warmup and five measured rounds of compilation, linking and execution. All 1,656 signatures matched the independent Python model. For all 12 target and case pairs, the objects and ELF files from both `none` and `observe` matched stock Clang byte for byte. Recompiling with reports enabled produced identical objects.
- The replay script verified the native ELF hashes, copied the files into a temporary container directory and ran them without interleaving compilation. It shuffled six variants per case in each round, discarded the first round for timing and kept 51 measured rounds. All 1,872 signatures matched, including warmups. Timings include process startup and output. Core affinity, clock frequency and temperature were uncontrolled. Short programs are sensitive to scheduling noise. The archive retains all samples.

## Native execution

The table shows median process replay times in milliseconds. The paired ratio is the median of `all / clang` calculated within each round. Values below 1 favor Veyk. Dividing the two timing medians can give a different result. The last column compares the ELF files from `all` and stock Clang.

| Case | GCC | Clang | None | All | Paired ratio | Rounds faster than Clang | ELF |
|---|---:|---:|---:|---:|---:|---:|---|
| dot | 0.918 | 0.722 | 0.715 | 0.820 | 1.092 | 18/51 | Identical |
| weighted_diff | 1.400 | 1.162 | 1.037 | 0.968 | 0.969 | 28/51 | Different |
| stencil | 1.276 | 1.314 | 1.162 | 1.383 | 1.060 | 24/51 | Identical |
| window | 5.342 | 2.799 | 2.909 | 2.839 | 1.019 | 25/51 | Identical |
| gather | 7.588 | 9.317 | 9.158 | 8.002 | 0.901 | 36/51 | Different |
| branches | 2.647 | 2.992 | 3.005 | 2.998 | 0.996 | 27/51 | Identical |

- **Indirect loads in `gather`.** Enabling only `reduce` produced the same ELF as `all`. Removing it reproduced Clang's ELF. The paired ratios for `all` were 0.893 against the pipeline without `reduce`, 0.913 against `none` and 1.065 against GCC. Runtime fell by about 9.9% relative to Clang at a cost of 20 extra bytes of code. It remained about 6.5% higher than GCC. This test used one input size. More CPUs and independent inputs are needed to establish how broadly the result applies.
- **Conditional differences in `weighted_diff`.** The ELF changed because of `ssa`. The paired ratio for `all` against `none` was 1.005, with `all` faster in 24 of 51 rounds. Even identical ELF files showed timing differences, so the measurements give no clear evidence of a runtime benefit from SSA.
- **Sequential loads in `window`.** In an exploratory build, splitting the reduction increased AArch64 `.text` from 536 to 584 bytes. The disassembly showed more vector accumulators. The V2 cost model returns `prefer-vector` for regular strides on vector-capable targets. The measured build returned to 536 bytes and matched Clang's ELF. The statistics exclude the exploratory build.

## Repeat run and in-process timing

A second build used [39bce43](https://github.com/vsvnakers/veyk/commit/39bce43) and reduced compilation sampling to two rounds. The remaining steps stayed the same. Only reports and documentation awaiting archival were untracked. Both runs produced the same object hashes, ELF hashes and per-function transformation reports across all 276 combinations. In the [second process replay](repeat/replay.csv), the paired ratio for `gather` with `all` against Clang was 1.012. Veyk was faster in 23 of 51 rounds. The first run's 9.9% reduction in process time did not repeat.

To exclude process startup, both builds used the [batch method from 830c071](https://github.com/vsvnakers/veyk/commit/830c071). The same Clang and GNU linker linked each verified `kernel.o` with a common timer using `--wrap=main`. Each batch called the original `main` 32 times in one process, including initialization, computation and formatted output. A monotonic clock and a process CPU clock measured the batch. Every output had to match. The runner shuffled four variants for one warmup and 21 measured rounds. The table reports the median wall time per call in milliseconds, calculated by dividing each batch time by 32. Paired ratios use times from the same round. The [first run](batch.csv) and [second run](repeat/batch.csv) also include CPU time.

| Case and run | GCC | Clang | None | All | Paired all / Clang | Rounds faster than Clang | Paired all / GCC |
|---|---:|---:|---:|---:|---:|---:|---:|
| weighted_diff 1 | 0.915 | 0.739 | 0.744 | 0.775 | 0.927 | 12/21 | 0.810 |
| weighted_diff 2 | 0.897 | 0.678 | 0.667 | 0.647 | 0.954 | 12/21 | 0.734 |
| gather 1 | 7.339 | 8.522 | 8.539 | 7.833 | 0.921 | 19/21 | 1.095 |
| gather 2 | 6.875 | 8.497 | 8.427 | 7.929 | 0.925 | 16/21 | 1.138 |

In the two batch runs, `gather` took 7.9% and 7.5% less time than Clang, 9.5% and 13.8% more time than GCC, and 9.6% and 4.7% less time than `none`. The ratios for `weighted_diff` against `none` were 0.997 and 0.980, close to the observed noise. These figures apply to one Docker host, fixed inputs, warm caches and the layout produced by relinking. The archive keeps process and batch measurements separate.

## Compilation cost and code size

The table gives the geometric mean of ratios calculated from per-case medians across six cases. Compile time includes driver startup, plugin loading, compilation and assembly. Linking is timed separately. Comparing `all` with `none` helps isolate the cost of the added pipeline. Both compile time and runtime varied across short measurements.

| Target | Metric | All / GCC | All / Clang | All / none | Highest ratio to Clang |
|---|---|---:|---:|---:|---|
| Linux AArch64 | Compile time | 1.336 | 1.127 | 1.055 | 1.220 gather |
| Linux AArch64 | .text | 1.021 | 1.005 | 1.005 | 1.033 gather |
| RV64IMC | Compile time | 1.434 | 1.102 | 1.002 | 1.423 branches |
| RV64IMC | .text | 1.705 | 1.010 | 1.010 | 1.033 window |

The following sizes cover the entire ELF `.text` section in bytes, including startup and output code. The `qemu_ms` column in the raw data records emulator wall time for diagnostics. This experiment did not measure speed, cycles or IPC on RV64 hardware.

| Case | Signature | AArch64 GCC / Clang / all | RV64 GCC / Clang / all |
|---|---|---|---|
| dot | `108d2eba` | 600 / 636 / 636 | 292 / 542 / 542 |
| weighted_diff | `8c1f9605` | 600 / 696 / 696 | 322 / 560 / 560 |
| stencil | `4ebbbc6b` | 600 / 588 / 588 | 332 / 576 / 576 |
| window | `b3100011` | 524 / 536 / 536 | 284 / 480 / 496 |
| gather | `a3100011` | 640 / 600 / 620 | 382 / 574 / 590 |
| branches | `4c1b94e3` | 412 / 392 / 392 | 258 / 420 / 420 |

## Nine independent pass switches

The first two numeric columns count IR changes across both targets and six inputs. The last two count how many of the 12 target and case pairs produced a different ELF. A single translation unit can contain changes to several instructions or stack slots. The counts alone cannot establish a performance benefit.

| Pass | Changes alone | Changes in all | ELF differs from none when run alone | ELF differs from all when removed |
|---|---:|---:|---:|---:|
| ssa | 118 | 118 | 3 | 3 |
| fold | 0 | 2 | 0 | 0 |
| algebra | 4 | 4 | 0 | 0 |
| cfg | 0 | 2 | 0 | 0 |
| cse | 0 | 4 | 0 | 0 |
| load | 52 | 0 | 0 | 0 |
| dce | 2 | 32 | 0 | 0 |
| licm | 6 | 4 | 0 | 0 |
| reduce | 3 | 3 | 3 | 3 |

In `branches`, SSA exposed comparisons that could fold, constant branches and common expressions. Running `fold`, `cfg` or `cse` individually did not expose those opportunities. Promoting stack slots also eliminated the memory accesses that `load` could otherwise reuse. Later LLVM passes sometimes produced identical programs from different IR. Further work should examine compilation overhead, RV64 code size and indirect loads across platforms.

## Verification

~~~sh
# Verify the archived results from the repository root without Docker
python3 -B benchmarks/audit.py
python3 -B benchmarks/audit.py benchmarks/reference/v2-linux-aarch64/repeat
# Rebuild, run, replay and verify the full suite
./docker/v2.sh all
~~~

The `manifest.json` file records hashes for inputs, tools, the plugin and the startup object. The local `bench/` directory holds the complete commands, ELF files, disassembly and diagnostics for each configuration. Every rerun creates a fresh output directory and preserves the reference data.
