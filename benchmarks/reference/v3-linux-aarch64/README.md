# V3.9 benchmark results and pass ablations

[Usage guide](../../../docs/v3.md) | [Main results](results.csv) | [Raw samples](samples.csv) | [Loop decisions](plans.jsonl) | [Per-function reports](reports.jsonl.gz) | [Clean checkout](repeat/) | [Library builds](projects/projects.csv) | [PGO and ThinLTO](feedback/feedback.csv)

**Keep the experimental passes opt-in.** On AArch64, the `gather` reduction with indirect loads consistently ran faster than Clang in this batch and added 20 bytes of code. GCC was faster on this case. The remaining kernels, two libraries and 16 working sets give insufficient evidence to enable the passes by default. RV64 tests cover correctness and size only.

## Main run and clean checkout

The main run used [b081924](https://github.com/vsvnakers/veyk/commit/b081924d74e0b3bcc92374ae99350ed5a56f9ac6). The repeat run used a clean checkout of [03383f5](https://github.com/vsvnakers/veyk/commit/03383f5233397ead36254f5289ef55ca19c95bb7). Both ran in the same Linux arm64 Docker environment on one development machine with Clang/LLD 18.1.3, native GCC 13.3 and bare-metal GCC 13.2. See the [manifest and input hashes](manifest.json), [package versions](packages.tsv), [image ID](image.txt), [image archive checksum](veyk-v3-linux-arm64.tar.gz.sha256), [test log](ctest.log) and [repeat test log](repeat/ctest.log).

- Each of six C17 kernels ran on two targets with 39 configurations. The runner compared GCC, Clang, Veyk with passes disabled, the plugin loaded without passes, all passes enabled, each of the 17 passes alone and each removed from the full pipeline. It used `-O2`, shuffled the order each round and kept the linker fixed for each target. The main run included one warmup and three measured rounds per configuration for 1,872 executions. The repeat run included one warmup and one measured round for 936 executions.
- Both builds passed all 47 CTest tests. Object and ELF SHA-256 hashes, code sizes and signatures matched across all 468 configurations. The plugin hashes also matched. The `none` and `observe` configurations produced objects and ELF files identical to stock Clang in every case. A separate compilation with diagnostics enabled verified that reporting preserved the timed object hashes.
- With all passes enabled, only `weighted_diff` and `gather` produced different ELF files from Clang on AArch64. On RV64, only `weighted_diff` and `stencil` differed. In the single-pass and removal experiments, only `ssa` and `reduce` changed at least one ELF across these six cases. The other passes have dedicated IR tests. Their impact on typical applications remains open.

## AArch64 runtime

The [51 process replay rounds](replay.csv) include process startup. The table uses a separate [in-process batch test](batch.csv). Each round called `main` in the original object 32 times, including initialization and output. Two cases, four compiler configurations, one warmup and 21 measured rounds yielded 5,632 calls. The harness checked every output. The first four numeric columns give median wall time per call in milliseconds. The last two give the median of the ratios computed within each round. Values below 1 favor Veyk with all passes enabled.

| Case | GCC | Clang | None | All | All / Clang | All / GCC |
|---|---:|---:|---:|---:|---:|---:|
| gather | 4.9035 | 6.6469 | 6.5288 | 5.6068 | 0.8695 | 1.1314 |
| weighted_diff | 0.7332 | 0.4152 | 0.4476 | 0.4253 | 1.0289 | 0.5809 |

A paired bootstrap resampled whole rounds 10,000 times with seed 390. For `gather`, the median ratios and descriptive 95% intervals were 0.8695 [0.8143, 0.8936] against Clang, 0.8807 [0.8397, 0.8975] against `none` and 1.1314 [1.1109, 1.1801] against GCC. Veyk beat Clang in all 21 rounds. For `weighted_diff`, the interval against Clang was [0.8949, 1.0873], leaving the direction uncertain. These intervals describe this batch only. Container scheduling, clock frequency and shared host load were uncontrolled. No measurements of cycles or IPC on RV64 hardware were available.

The [disassembly of the original gather kernel](probes/gather-window.asm) shows how each compiler handles `window`. GCC uses 96 bytes and merges the incoming accumulator at the end. Clang uses 92 bytes and reads it in the first addition. With all passes enabled, Veyk uses 112 bytes and retains the four independent accumulation chains chosen by the cost model, merging them at loop exit. A useful next step is to schedule the loads, partial sums and final merge with fewer registers and instructions.

## Code size and two revisions

Sizes are in bytes. The last two columns show the geometric mean of whole-program `.text` size ratios against Clang across the six cases for each target.

| Build | AArch64 dot | AArch64 gather | RV64 gather | AArch64 ratio | RV64 ratio |
|---|---:|---:|---:|---:|---:|
| Stock Clang | 636 | 600 | 574 | 1.000 | 1.000 |
| [Pilot](pilot/results.csv) | 620 | 716 | 604 | 1.017 | 1.078 |
| [Intermediate](intermediate/results.csv) | 760 | 620 | 574 | 1.036 | 1.000 |
| [Main](results.csv) | 636 | 620 | 574 | 1.005 | 1.000 |

In the pilot, disabling unrolling reduced `gather` from 716 to 620 bytes. The first revision skipped store-only initialization loops, limited nested unrolling on scalar RISC-V and restricted reduction splitting under load pressure. In the intermediate build, disabling either unrolling or interchange brought `dot` back to 636 bytes. The final policy leaves inner loops intact for the vectorizer on every target. The pilot and intermediate results can be audited separately. An edit to the running script interrupted the final verification command after the intermediate measurements finished. The supplementary data passed a separate check, and both final runs completed from start to finish.

With all passes enabled, all six RV64 code sections matched Clang in size. The geometric mean size ratio against GCC was 1.688. All [18 builds using a shared UART object](probes/isolation.csv) produced the expected QEMU signatures. With that shared object, the whole-program ratio against GCC was 1.048. Counting only `main` and `window` gave 1.155. The three measurements include different code. In `gather`, the `window` function used 94 bytes with Veyk, 88 with GCC and 94 with Clang.

## Reduction policies and working sets

The [standalone kernel](../../v3/window.c) used a common external timing harness, tables from 4 KiB to 16 MiB, an equally sized index array and four access patterns. These were sequential, permuted, random and concentrated on a small set of hot entries. Each input traversed 4,194,304 indices. The seven configurations accounted for [448 runs](probes/worksets.csv). Medians exclude warmups. Timing excludes memory allocation, table construction and printing.

The [decisions and hashes](probes/decision.jsonl) and [kernel disassembly](probes/worksets-window.asm) show function sizes of 68, 68, 72 and 88 bytes for `keep`, `late`, `pair` and `full`, respectively. The static `auto` policy selected `full` for every input, producing identical ELF files. For each input, the experiment divided the median time for `auto` by the lowest median among the four explicit policies. The geometric mean of these ratios was 1.072. With only three measured rounds, timings vary even for the same ELF. Choosing the minimum amplifies that noise, so the 7.2% gap overstates what the data can establish about potential gains.

## Compilation overhead and library builds

The microbenchmarks measured compilation from driver startup through object generation. With all passes enabled, the geometric mean time ratios against Clang were 1.024 on AArch64 and 1.125 on RV64. Against `none`, the corresponding ratios were 0.991 and 1.065. Each configuration had only three measured compilations. The RV64 overhead in particular warrants further testing.

The [SQLite and fmt tests](projects/projects.csv) compiled the library and its client separately with GCC, Clang, Veyk `none` and Veyk `all`. All variants used the same Clang or Clang++ driver for linking. SQLite ran indexed queries in memory and produced `bdfa2cdd`. The fmt client formatted 100,000 values and produced `a0bb61c7`. All eight ELF files matched their counterparts in the repeat run. The table reports the main run in milliseconds. Build timings use one sample. Runtime is the median of seven fresh processes. Rebuilds recompile the client and relink. The experiment did not run either project's full upstream test suite.

| Project | Metric | GCC | Clang | None | All |
|---|---|---:|---:|---:|---:|
| SQLite | Build | 9661.77 | 7489.17 | 7427.64 | 7451.13 |
| SQLite | Rebuild | 26.83 | 28.49 | 29.67 | 30.54 |
| SQLite | Run | 4.625 | 4.990 | 4.981 | 5.074 |
| fmt | Build | 1659.35 | 1156.56 | 1268.89 | 1247.19 |
| fmt | Rebuild | 276.84 | 272.76 | 256.31 | 230.16 |
| fmt | Run | 4.078 | 3.299 | 3.819 | 3.375 |

The [PGO and ThinLTO results](feedback/feedback.csv) use revised inputs from the clean checkout. The two original seeds converged during the loop. The [first measurements](feedback/first.csv) remain available. The revised training workload makes 262,144 calls and produces `abaaae98`. Evaluation makes 1,048,576 calls and produces `ee99db22`. Clang and Veyk shared a single profile. Both passed all four modes, covering a plain build, PGO alone, ThinLTO alone and both together. Each ThinLTO cache held two files whose names and modification times stayed unchanged after relinking. All eight configurations retained the `lookup` symbol. The test did not establish a benefit from cross-module inlining.

## Measuring SSA in isolation

The [comparison script](../../v3/ssa.py) loads the installed [V2](https://github.com/vsvnakers/veyk/commit/39bce4305ca3cfdab3d2bfc714cb8d15e93d4315) and V3 plugins in separate processes using the same LLVM 18 `opt` binary and identical bitcode. Each module has 48 functions with one or eight successive branch joins. Each function has 1, 8, 32, 64 or 65 stack slots. Roughly half are overwritten before the first read. The script verifies the IR, generates objects with Clang 18 at `-O2` and compares their hashes. The objects matched across both versions for all ten cases.

The [isolated run](ssa.csv) reports the median pass wall time from `-time-passes` over seven rounds after one warmup, with 0.1 ms resolution. With 64 stack slots and eight joins, the PHI count fell from 24,576 to 12,288 and SSA time fell from 11.1 ms to 4.4 ms. With one slot and eight joins, both versions took 0.2 ms. Both rejected 65 slots under the promotion budget. A [run with concurrent load](ssa-concurrent.csv) is also available. These measurements exclude the driver, parsing, code generation and linking.

## Reproduction and verification

Run the following commands from the repository root. The two verification steps require only Python 3.9 or later. Each archived `reports.jsonl.gz` contains the losslessly compressed reports. Fresh output directories use `reports.jsonl`. The `plans.jsonl` file contains loop decisions extracted from standard error during reporting builds. Binaries, whole-program disassembly and full command logs stay in the local output directory.

~~~sh
d=benchmarks/reference/v3-linux-aarch64
for run in "$d" "$d/repeat" "$d/pilot" "$d/intermediate"
do
  python3 -B benchmarks/audit.py "$run"
done
python3 -B benchmarks/v3/verify.py "$d"
python3 -B benchmarks/v3/verify.py "$d/repeat"

# Rebuild and collect fresh samples
VEYK_REPEAT=3 ./docker/v3.sh all
~~~

To measure SSA separately, extract the V2 sources into a temporary directory and build both plugins in the same V3 image. Run the following commands from the repository root after building the image.

~~~sh
mkdir -p build
scratch=$(mktemp -d "$PWD/build/ssa-XXXXXXXX")
git archive 39bce43 | tar -xf - -C "$scratch"
docker run --rm --network none -u "$(id -u):$(id -g)" -e HOME=/tmp \
  -v "$PWD:/src:ro" -v "$scratch:/old" veyk-v3:llvm18 sh -ec '
  for v in old src
  do
    cmake -S "/$v" -B "/tmp/$v" -G Ninja -DCMAKE_BUILD_TYPE=Release -DVEYK_ENABLE_LLVM=ON
    cmake --build "/tmp/$v" --target VeykPasses --parallel 4
  done
  python3 -B benchmarks/v3/ssa.py /tmp/old/VeykPasses.so /tmp/src/VeykPasses.so /old/ssa.csv'
echo "$scratch/ssa.csv"
~~~
