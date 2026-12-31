# V4 circular reads and reduction measurements

[Implementation](../../../docs/v4.md) | [Matrix](results.csv) | [Samples](samples.csv) | [Pass reports](reports.jsonl.gz) | [Paired timings](v4/paired.csv) | [Symbol sizes](v4/sizes.csv) | [Disassembly](v4/functions.asm) | [Element counts](v4/coverage.csv)

**The three related circular kernels ran faster at the cost of larger functions.** All use the same 1,024-element arrays and dynamic offsets. Results cover one Linux AArch64 Docker host. They do not establish a speedup for arbitrary C/C++ programs or other CPUs. The experimental passes remain off by default.

## Paired native measurements

The primary run used a clean checkout of [519ea3e](commit.txt) with LLVM 18.1.3 and GCC 13.3. V3 selects the previous 17 passes in the same driver. The candidate uses all 19 passes at -O2 for the first three rows. The last row additionally requests `--reduction=compact`. Each speedup is the median of baseline wall time divided by candidate wall time within each round. Higher than 1 favors the candidate. The interval resamples 21 complete paired rounds 10,000 times with replacement and reports the 2.5th and 97.5th percentiles. It describes variation within this run only.

| Case | vs V3 | 95% interval vs V3 | vs Clang -O2 | vs GCC -O2 | vs Clang -O3 | vs GCC -O3 | V3 → candidate bytes |
|---|---:|---:|---:|---:|---:|---:|---:|
| dot | 2.796 | 2.736–2.854 | 2.956 | 2.837 | 2.727 | 1.996 | 356 → 464 |
| weighted_diff | 3.695 | 3.301–3.967 | 3.528 | 6.422 | 3.655 | 6.422 | 416 → 524 |
| stencil | 4.224 | 3.983–4.390 | 4.143 | 4.034 | 4.179 | 4.725 | 308 → 632 |
| gather (compact) | 1.010 | 0.949–1.045 | 1.175 | 0.895 | 1.172 | 0.888 | 112 → 92 |

- The [measurement script](../../v4/measure.py) reuses original objects from the matrix where available. All eight configurations per case use a common linker and [batch harness](../../batch.c). Each round shuffles execution order. One warmup and 21 measured rounds give 704 batches of 32 calls each, or 22,528 checked calls. Timing includes the original initialization and signature output inside main. Process startup is excluded. Wall and CPU times are both archived. Function sizes refer to main for the first three rows and window for gather.
- Each circular kernel beat V3 in 21 of 21 rounds. A separate [exploratory run](exploratory/paired.csv) from the development tree showed 3.697×, 4.530× and 4.247× respectively. The [32 object hashes and sizes](exploratory/sizes.csv) matched the primary run. Absolute timing and effect size vary on this shared host. The table uses only the clean checkout.
- The compact gather policy saved 20 bytes but won only 12 of 21 rounds against V3 and 2 of 21 against GCC -O2. The exploratory median against V3 was 0.999× with 10 wins. The evidence supports a size saving here. The speed difference against V3 is inconclusive.
- [Separate instrumentation](../../v4/coverage.cpp) counted scalar and fixed-vector loads of the linear input array in optimized IR. Each kernel reads exactly 1,048,576 elements from this array. Clang -O2 and V3 had zero vector elements for all three cases. V4 reached 99.22%, 99.22% and 99.00%. This measures IR element coverage on these inputs. Timed binaries contain no counters.

## Broader checks

The [manifest](manifest.json) records inputs, flags and tool versions. Each of six kernels ran in 43 configurations on native AArch64 and bare-metal RV64IMC. The 516 configurations yielded 2,064 executions with one warmup and three measured rounds. All signatures matched. Compared with the [archived V3 results](../v3-linux-aarch64/results.csv), the all-pass ELF hashes changed only for the three native circular kernels. QEMU checks correctness and code size only. The [shared UART study](probes/isolation.csv) separates runtime support from kernel code.

Both [SQLite and fmt](projects/projects.csv) passed in all five configurations. The V3 and V4 applications were byte-identical for each project. Runtime differences between these builds reflect measurement noise. Each clean build was timed once, so compile times need additional trials. The [eight feedback and ThinLTO configurations](feedback/feedback.csv) and [16 reduction workloads](probes/worksets.csv) passed their output checks. The latter test exercises the previous reduction policies. Compact was measured separately on gather only.

The older [process replay](replay.csv) and [two-case batch study](batch.csv) retain the V3 reporting conventions. Their analysis prints candidate time divided by baseline time, the reciprocal convention to the table above.

## Reproduce

From the repository root, use the [Docker instructions](../../../docker/README.md) to obtain the image and run the complete suite. The archive includes the [image ID](image.txt), [package list](packages.tsv), [driver details](doctor.txt), [test log](ctest.log) and [RV64 signature](uart.txt). Rebuilding the image can change system packages.

~~~sh
./docker/v4.sh build
VEYK_OFFLINE=1 VEYK_REPEAT=3 ./docker/v4.sh all
~~~

Check the archived data locally with Python 3. The V4 verifier also checks matching object hashes between the two paired runs.

~~~sh
data=benchmarks/reference/v4-linux-aarch64
python3 -B benchmarks/audit.py "$data"
python3 -B benchmarks/v3/verify.py "$data"
python3 -B benchmarks/v4/verify.py "$data"
~~~
