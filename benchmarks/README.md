# Compiler benchmarks and correctness checks

## V5.1, F11 and H4.1

The [archive](reference/v51-linux-aarch64/README.md) contains context profiles, timing controls and retests, eight saturation and overflow certificates, and transition checks for three routed pipelines. See the [protocol](v51/README.md). Run `python3 -B benchmarks/v51/replay.py` to audit the evidence offline.

## V5.0, F10 and H4.0

The [archive](reference/v50-linux-aarch64/README.md) includes cross-module training counts, two client shapes, eight signed graph certificates, 20 inductive pipeline proofs and three physical implementations. Use `python3 -B benchmarks/v50/replay.py` for an offline audit. See the [protocol](v50/README.md) and [Docker commands](../docker/README.md).

## V4.9, F9 and H3.5

The [archive](reference/v49-linux-aarch64/README.md) includes exact direct call counts, independent timing sets, six C++ to XLS proofs, eight gate traces and 72 physical reports. Use `python3 -B benchmarks/v49/replay.py` for an offline audit. See the [input provenance](v49/README.md) and [Docker instructions](../docker/README.md).

## V4.8, F8 and H3.4

The [reference data](reference/v48-linux-aarch64/README.md) include signed MAC arithmetic and timing proofs, twelve post-route corner reports, two full CPU timing sets and a separate order-balanced trial. Run `python3 -B benchmarks/v48/replay.py` to reconstruct the decisions. See [Docker instructions](../docker/README.md) to rerun Lean and Z3.

## V4.7 dispatch policies, Lean certificates and joint routing

[The V4.7 archive](reference/v47-linux-aarch64/README.md) includes six standalone Lean theorems, extracted critical paths, alternative schedules, same-depth controls and two sets of paired SQLite and fmt results. Run `python3 -B benchmarks/v47/replay.py` to reconstruct the decisions. The shared V4.5 driver uses these policies with `--v47`.

## V4.6 arithmetic pipelines and hot code

The [V4.6 archive](reference/v46-linux-aarch64/README.md) contains arithmetic graphs, schedules, pipeline RTL, induction queries, failing mutations, physical results and two sets of three software measurement runs. Use [the graph and software workflows](../docker/README.md) to rerun them. The shared V4.5 measurement driver selects the new policy pair only with `--v46`.

## V4.5 routed feedback and profile policies

[The V4.5 archive](reference/v45-linux-aarch64/README.md) includes five physical candidates, regenerated Lean statements, a separate automatic retry, paired SQLite and fmt samples and Docker image identifiers. Follow the [lab instructions](../docker/README.md) to replay proofs or rerun routing.

## V4.4 verification and backend feedback

[The V4.4 archive](reference/v44-linux-aarch64/README.md) includes profile-based inlining measurements, loop and width proof queries, pipeline control counterexamples, gate simulation and routed timing. Run `python3 -B benchmarks/v44/replay.py` to audit it. Add `--z3` to replay the SMT queries.

## V4.3 independent gather and optional lab

The [V4.3 archive](reference/v43-linux-aarch64/README.md) includes two paired AArch64 sweeps, proof inputs and outcomes, and the first C++ to Verilog example. Run `./docker/lab/run.sh` for this experiment. Use `./docker/v4.sh all` for the existing 24-pass matrix.

## V4.2 repeated gathers and hot library code

Run `VEYK_REPEAT=3 ./docker/v4.sh all` for the [V4.2 measurements and verification steps](reference/v42-linux-aarch64/README.md). The [paired runner](v41/) distinguishes standalone windows from repeated sums. The [additional clients](v42/) run grouped SQL and aligned text formatting against the same library objects. Each optimization is optional. Use `--passes=v4.1` for the previous pipeline. The [V4.1 matrix](reference/v41-linux-aarch64/matrix.py.txt) remains available for the archived hash checks.

## V4.1 stencil, gather and library profiles

The [results and verification guide](reference/v41-linux-aarch64/README.md) cover 21 switches, 564 configurations, five additional stencil sizes, four index distributions, and separate training and evaluation of SQLite and fmt. The [scripts](v41/) use the same offline image as V4. The [earlier matrix](reference/v4-linux-aarch64/matrix.py.txt) remains available for verifying the old input hashes.

## V4 loop and reduction experiments

Run `VEYK_REPEAT=3 ./docker/v4.sh all` for the current suite. See [V4 results](reference/v4-linux-aarch64/README.md) for measurement details, including code growth. Use `./docker/v3.sh all` for the earlier 17-pass group. The original V3 [matrix script](reference/v3-linux-aarch64/matrix.py.txt) is archived so the V3 manifest hashes remain verifiable.

## V3.9 comparisons for 17 optimization passes

[Results and regressions](reference/v3-linux-aarch64/README.md) | [Pass options and decisions](../docs/v3.md) | [Docker setup](../docker/README.md)

~~~sh
data=benchmarks/reference/v3-linux-aarch64
python3 -B benchmarks/audit.py "$data"
python3 -B benchmarks/v3/verify.py "$data"
VEYK_REPEAT=3 ./docker/v3.sh all
~~~

[matrix.py](matrix.py) reuses the V2 inputs and runner. Each case has 39 configurations. Five cover GCC, Clang and Veyk with no passes, an idle plugin or all passes. Another 17 enable one pass at a time, and 17 remove one pass at a time from the full pipeline. The [V3 experiments](v3/) also cover third-party libraries, a shared UART implementation, working sets, PGO and ThinLTO. Separate compilations collect per-function reports and check object hashes, keeping reporting overhead out of the timed samples. The verification scripts require only Python 3.9 or later.

## V2.5 comparisons for nine optimization passes

[Results and limitations](reference/v2-linux-aarch64/README.md) | [Results by configuration](reference/v2-linux-aarch64/results.csv) | [Docker setup](../docker/README.md)

~~~sh
# Inspect and verify the archived data
python3 -B benchmarks/audit.py
python3 -B benchmarks/audit.py benchmarks/reference/v2-linux-aarch64/repeat
# Rerun the benchmarks in a fresh container
./docker/v2.sh bench
~~~

The [V2 runner](v2.py) retains the three V1 kernels and adds [reductions with sequential and indirect loads](reduction.c) and a [scalar optimization case](branches.c). Each reduction reads 1,024 elements per window for 32,768 windows. An independent prefix sum model computes the expected result for each window. The scalar case runs 1,048,576 iterations with constant conditions, repeated computations, dead expressions, rotations and data-dependent branches.

Each target and case has 23 configurations. The runner shuffles their order for each round and disables diagnostics for the timed builds. It then recompiles each optimization configuration with reporting enabled and verifies the selected passes and object hashes. With more than one measured round, [replay.py](replay.py) reruns the verified native ELF files. For two timing-sensitive cases, [batch.py](batch.py) links the original objects with a shared [main wrapper](batch.c) to exclude process startup. The suite runs the [audit](audit.py) automatically and records native runtime and QEMU wall time separately.

## V1.4 historical baseline

[Docker setup](../docker/README.md) | [Reference results](reference/linux-aarch64/results.csv) | [Tools and inputs](reference/linux-aarch64/manifest.json)

### Measurement method

GCC, Clang and Veyk compile three unsigned integer kernels from [kernels.c](kernels.c) with the same C17 inputs and `-O2` on each target. The kernels compute a dot product with an offset, a conditional weighted difference and a three-point stencil with periodic boundaries. Each uses seed 17 and runs 1,024 rounds over 1,024 elements. Every warmup and measured run must match the 32-bit result from an independent [Python model](compare.py).

| Target | Compilation | Linking and execution |
|---|---|---|
| Native Linux | GCC 13, Clang 18 and Veyk using the same Clang 18 | Link with a shared Clang driver and run the ELF file directly |
| RV64IMC LP64 | Bare-metal GCC, Clang and Veyk with the medany code model and freestanding mode | Share the startup object, linker script and LLD, then run on the QEMU virt machine |

The comparison varies only the compilation step. CTest and the Docker RV64 example exercise Veyk's full compile and link path separately. Each configuration gets one warmup and five measured rounds of compilation, linking and execution. The runner reports the median for each step. Each execution starts a new process and includes startup time. The V1 runner uses a fixed order, with no controls for host load, clock frequency or temperature. Noise can account for differences of a few milliseconds.

~~~sh
./docker/run.sh bench
# Optionally collect more samples with the same image
VEYK_OFFLINE=1 VEYK_REPEAT=11 ./docker/run.sh bench
~~~

Each run saves tool paths, versions, SHA-256 hashes, inputs and expected outputs in `bench/manifest.json`. The `commands.jsonl` log records arguments, working directories, exit codes, standard output, diagnostics and elapsed time. The `results.csv` file lists `.text` and `.rodata` sizes in bytes, signatures, object and ELF hashes, and median timings. Native and emulated runtimes have separate columns. The `qemu_ms` column measures wall time on the host running QEMU. It cannot establish target CPU cycles, IPC or hardware speed.

### Initial results

The baseline used commit `1aeb8f9` on Linux AArch64 with Clang 18.1.3, native GCC 13.3.0, bare-metal GCC 13.2.0, LLD 18.1.3 and QEMU 8.2.2. All 108 runs across 18 configurations passed the signature checks. The table gives RV64 ELF `.text` sizes in bytes, including startup and output code.

| Case | Signature | GCC | Clang | Veyk |
|---|---|---:|---:|---:|
| dot | `108d2eba` | 292 | 542 | 542 |
| weighted_diff | `8c1f9605` | 322 | 560 | 560 |
| stencil | `4ebbbc6b` | 332 | 576 | 576 |

Across both targets, all six Clang and Veyk object pairs and their corresponding ELF files were byte-for-byte identical. V1 established the baseline for correctness and cost. GCC produced smaller code sections in all three RV64 cases. Explaining the difference requires a closer look at disassembly and code layout. V2 uses the same toolchain, inputs and linking setup to compare stock Clang with Veyk passes disabled and enabled.
