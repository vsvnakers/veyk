# Veyk

Veyk is an independent C++20 compiler project for native C/C++ and bare-metal RV64IMC. **V5.1 includes a context-sensitive cross-module optimizer and 24 opt-in LLVM 18 passes** covering scalar simplification, SSA, memory accesses, loop restructuring and interprocedural optimization. Native builds can use instrumentation PGO and ThinLTO. Clang handles the frontend and LLVM provides the standard pipeline and code generation. The default driver keeps all Veyk passes off.

## Use context profiles and check routed hardware

The [V5.1 lab](benchmarks/v51/README.md) distinguishes calls inside the same library function by the client call site. Constant specialization and inner inlining have separate switches. [F11](docs/v5.1.md) proves saturation and overflow for signed arithmetic graphs. H4.1 checks a pipeline against both mapped and routed gates before physical selection. See the [replay instructions](docker/README.md) and [evidence](benchmarks/reference/v51-linux-aarch64/README.md).

## Verify a rewrite or generate a hardware kernel

The [optional lab](docs/v4.4.md) adds two commands. `veyk verify` checks supported scalar rewrites with Z3 and Alive2. Its prefix mode checks a conditional loop and memory model. `veyk hls` extracts a restricted unsigned C++ function and emits DSLX or Verilog through XLS. Choose a combinational output or a stallable pipeline. The [Docker workflow](docker/README.md) checks candidate RTL before comparing mapped area and timing. Ordinary C/C++ builds need none of these tools.

~~~sh
./docker/lab/run.sh
# In a lab-enabled installation with the matching tools on PATH
veyk verify examples/formal/scale.ll --pass=algebra --out=proof
veyk hls examples/hls/dot8.cpp --top=dot8 --narrow --emit=dslx --out=dot
veyk verify examples/formal/window.ll --pass=prefix --out=window
veyk hls examples/hls/dot8.cpp --top=dot8 --tree --stages=2 --out=stream
~~~

The [V4.3 reference run](benchmarks/reference/v43-linux-aarch64/README.md) includes a rejected rewrite, a width proof, generated RTL and tests across five representations. Each check has a specific scope. The project does not claim a verified compiler or end-to-end proof.

## Prove and schedule a signed C++ graph

The [F10 and H4 guide](docs/v5.0.md) covers signed additions, subtractions, products and shared subexpressions. The compiler bounds each intermediate before narrowing. Lean checks the ranges and compares C++ arithmetic with both XLS IRs. A separate SAT check validates generated Verilog. The scheduler explores cuts and register enables, verifies stallable RTL and selects under post-route constraints.

See [four C++ examples](examples/hls/graphs.cpp), the [proofs and physical results](benchmarks/reference/v50-linux-aarch64/README.md) and [Docker commands](docker/README.md).

## Verify signed arithmetic and compare physical designs

The [F9 lab](docs/v4.9.md) starts from a restricted [signed C++20 multiply-accumulate](examples/hls/signed.cpp). Choose wraparound, saturation or an overflow flag. Lean checks the extracted expression and both XLS IRs against the same contract. Yosys checks the generated combinational Verilog. [F8](docs/v4.8.md) covers the stallable wraparound pipeline and exact 17-bit variant.

[H3.5](benchmarks/reference/v49-linux-aarch64/README.md) uses an image filter to collect routed gate activity and searches a Pareto frontier across pipeline schedules and placement densities. Three IHP SG13G2 Liberty corners and three RC sensitivity scenarios bound the estimates. [Docker instructions](docker/README.md) cover proof replay, fresh builds and optional routing.

## Check a multiplication chain with Lean

The [F7 certificates](benchmarks/reference/v47-linux-aarch64/certificates) prove two equalities for each supported example. One compares the original and optimized XLS IR. The other compares the original IR and the arithmetic graph extracted from combinational Verilog. Each Lean file can be checked on its own with Lean 4.19.0. The translation into Lean remains trusted.

The [H3.3 workflow](docs/v4.7.md) considers up to 32 post-route setup paths together. It checks new pipeline cuts against ordinary schedules at the same depth, then selects a routed implementation within timing, area and latency limits. See the [Docker commands](docker/README.md) for independent switches.

## Schedule and prove an arithmetic pipeline

The [V4.6 graph lab](docs/v4.6.md) reads combinational XLS Verilog through Yosys, schedules unsigned arithmetic DAGs and inserts shared delay registers across unequal paths. Each candidate must satisfy a reset and induction check against the original combinational RTL and a reference transaction queue. Optional OpenROAD feedback decides whether to route another depth. [Reproduce the experiments](docker/README.md) or inspect the [V4.6 evidence](benchmarks/reference/v46-linux-aarch64/README.md).

## Close the timing loop on dot8

The [F5 and H3.1 experiment](docs/v4.5.md) reads an extracted OpenROAD path, inserts a register bank at a supported XLS arithmetic boundary and checks data alignment with Lean 4. A new route can trigger a second attempt with a separate data enable. The flow keeps the original RTL if no candidate improves routed setup slack within the hold, routing, area and latency limits. See the [measurements and replay instructions](benchmarks/reference/v45-linux-aarch64/README.md) for the single-corner results and proof scope.

## Try the V5.0 optimizer

A lab-enabled build supports `veyk cross library.bc client.bc --out=linked`. Mark each LLVM 18 module before linking to distinguish direct calls across translation units. Record those calls with `--edge-record=on`, then use `--edge-profile=FILE` and choose inlining, an optional cost filter or layout. [Training and measurement](benchmarks/v50/README.md) use separate inputs and matched controls. All new policies default to off.

## Single-module policies

With a native instrumentation PGO build, use `--edge-record=on` to collect exact direct call-site counts. Supply `--edge-profile=FILE` and independently enable `--edge-inline=on` or `--edge-layout=on`. See the [training runtime](benchmarks/v49/README.md) and [measurement limits](benchmarks/reference/v49-linux-aarch64/README.md).

With instrumentation PGO and `--passes=hotinline`, use `--dispatch-inline=on` for helpers in switch loops and `--scratch-inline=on` for calls using local stack objects. Both are experimental and default to off. [The SQLite and fmt trials](benchmarks/reference/v48-linux-aarch64/README.md) found no reliable speedup.

With an instrumentation profile and `--passes=hotlayout`, enable `--loop-dispatch=on` to isolate a frequent case inside a hot loop or `--case-chain=on` to test up to three frequent values before a switch. Both default to off. The [two measurement sets](benchmarks/reference/v47-linux-aarch64/README.md) did not establish a repeatable speedup.

For instrumented builds with `--passes=hotinline,hotlayout`, try `--inline-revisit=on` to reconsider direct calls after interprocedural optimization and `--switch-peel=on` to split a frequent switch case into a conditional branch. Each policy defaults to off and has its own optimization report.

With instrumentation PGO, use `--passes=hotinline,hotlayout` and independently enable `--inline-affinity=on` to prioritize dominant callers or `--call-chain=on` to cluster hot callees. Both default to off. The first two SQLite and fmt runs showed no consistent speedup from the new policies.

For a build with a Clang instrumentation profile, add `--passes=hotinline`. Toggle `--hot-path=on|off` and `--pressure=on|off` independently. Both filters default to off. See the [V4.4 experiments](benchmarks/reference/v44-linux-aarch64/README.md) for per-project results and hardware evidence.

For independent AArch64 gathers, compare `--passes=reduce,gather --gather=wide` with the default `--gather=walk`. Wide pairs two steps when the trip count and loop structure allow it. It increases code size, so it remains opt-in. The [V4.2 guide](docs/v4.2.md) describes the rest of the pipeline.

On 64-bit Linux, `--passes=prefix` can replace repeated sums over overlapping indirect reads with a bounded prefix table. The compiler checks the reduction, data bounds and reuse before allocating the table. Independent calls still use the regular reduction pipeline. For profiled builds, `hotinline` prioritizes frequent direct calls and `hotlayout` groups or aligns hot functions. Each pass is independently selectable. Use `--passes=v4.1` to reproduce the previous 21-pass group.

[Implementation and limitations](docs/v4.2.md) | [Measurements and raw data](benchmarks/reference/v42-linux-aarch64/README.md)

~~~sh
git clone --branch dev https://github.com/vsvnakers/veyk.git
cd veyk
./docker/v4.sh test
VEYK_OFFLINE=1 VEYK_REPEAT=3 ./docker/v4.sh all
~~~

The Docker workflow builds the plugin, runs IR and runtime checks, and compares GCC, Clang and Veyk on native Linux and RV64 QEMU. It also builds SQLite and fmt, checks profile and ThinLTO combinations and measures reduction policies across 16 input distributions and sizes. Results stay under `build/docker/`. See [switches and examples](docs/v4.2.md), [reproduction instructions](docker/README.md) and [measurements and limitations](benchmarks/reference/v42-linux-aarch64/README.md).

~~~sh
# In a build configured with -DVEYK_ENABLE_LLVM=ON and matching Clang 18
veyk -O2 --passes=prefix --opt-report -DGATHER benchmarks/reduction.c -o gather
veyk -O2 --passes=all --disable=prefix --cost=balanced -DGATHER benchmarks/reduction.c -o baseline
veyk -O2 --passes=reduce --reduction=report -DGATHER -S -emit-llvm benchmarks/reduction.c
~~~

## Build the standalone driver on macOS or Linux

Use a C++20 toolchain, CMake 3.20+, Ninja, Python 3.9+ for tests and Clang with the host SDK or development libraries. No LLVM source checkout or hardware tools are required.

~~~sh
git clone --branch dev https://github.com/vsvnakers/veyk.git
cd veyk
cmake --preset dev
cmake --build --preset dev
ctest --preset dev
./build/dev/veyk doctor
./build/dev/veyk -std=c++20 -O2 examples/hello.cpp -o build/hello
./build/hello
~~~

Expected output is `Hello from Veyk! 42`.

~~~sh
# Print the command without compiling
./build/dev/veyk '-###' -std=c17 -c examples/answer.c -o build/answer.o

# Generate assembly using the host compiler
./build/dev/veyk -std=c17 -O2 -S examples/answer.c -o build/answer.s
~~~

Run `./build/dev/veyk --help` for the supported options. Set `VEYK_CC` and `VEYK_CXX` to select executables other than `clang` and `clang++`. Use `veyk++` when linking C++ objects.

## Build an external CMake project

~~~sh
cmake -S examples/consumer -B build/consumer -G Ninja \
  -DCMAKE_C_COMPILER="$PWD/build/dev/veyk" \
  -DCMAKE_CXX_COMPILER="$PWD/build/dev/veyk++"
cmake --build build/consumer
./build/consumer/consumer
~~~

The example links a C library into a C++ program and prints `42`. The driver accepts both `-Wl,` and `-Xlinker` options. Repeat `-Xlinker` for each linker argument. On Linux, CMake can request a link dependency file with `-Xlinker --dependency-file=link.d`. Veyk records the final executable name in that file so incremental builds can track the correct target.

## Reproduce the full V1 suite with Docker

From the checkout, run `./docker/run.sh all`. This builds an Ubuntu image and runs the tests, a QEMU virt firmware example and 18 GCC/Clang/Veyk comparisons. The runtime container has no network access. Reports go into a fresh directory under `build/docker/`. See the [Docker guide](docker/README.md) for offline use and the [benchmark notes](benchmarks/README.md) for the measurement limits.

## Documentation

- [V4.3 independent gather, verification and hardware synthesis](docs/v4.3.md)
- [V4.2 repeated gathers, hot calls and growth limits](docs/v4.2.md)
- [V4.1 stencil, gather and profile-based code size](docs/v4.1.md)
- [V4 circular loops and reduction policies](docs/v4.md)
- [V3.0-V3.9 optimizations, PGO and ThinLTO](docs/v3.md)
- [V3 benchmarks, regressions and limitations](benchmarks/reference/v3-linux-aarch64/README.md)
- [V2.0-V2.5 optimizations and diagnostics](docs/v2.md)
- [V2 benchmarks and pass ablations](benchmarks/reference/v2-linux-aarch64/README.md)
- [V1 usage and validation](docs/v1.md)
- [V0 development history](docs/v0.md)
- [Architecture and compiler interfaces](docs/architecture.md)
- [Development roadmap and milestones](docs/roadmap.md)
- [Optional hardware synthesis and physical evaluation](docs/hardware.md)

Development and pull requests target `dev`. The `main` branch contains a separate snapshot. Benchmark comparisons stay on `dev`.
