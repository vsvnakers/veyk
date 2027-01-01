# Reproducible Docker builds for Veyk V5.1, V3, V2 and V1

[Home](../README.md) | [V4.2 guide](../docs/v4.2.md) | [V4.1 guide](../docs/v4.1.md) | [V3 guide](../docs/v3.md) | [V2 guide](../docs/v2.md) | [V1 guide](../docs/v1.md) | [Benchmark methods](../benchmarks/README.md)

Run the commands from the repository root. The host needs Git, Docker and a POSIX shell. The first build downloads Ubuntu and the toolchain. Veyk source stays in your checkout. At runtime the container has no network access, runs with your UID and GID, mounts the checkout read-only, builds in a temporary directory and saves reports in a separate output directory.

~~~sh
git clone --branch dev https://github.com/vsvnakers/veyk.git
cd veyk
./docker/v4.sh build
VEYK_OFFLINE=1 VEYK_REPEAT=3 ./docker/v4.sh all
~~~

## V5.1, F11 and H4.1

Use the V5.0 image build sequence below through the compiler installation step. Keep the same lab, XLS and graph images. Use a fresh lab directory for the timing runs. Choose a logical CPU available to the container.

~~~sh
set -eo pipefail
./docker/lab/bounded.sh "$lab" | tee build/lab/bounded.log
out=$(sed -n '1s/^Veyk output: //p' build/lab/bounded.log)
docker run --rm --network none --user "$(id -u):$(id -g)" -e HOME=/tmp \
  -v "$PWD:/src:ro" -v "$out:/out:ro" veyk-graph:50 \
  python3 -B /src/tests/graph/bounded.py /out
docker run --rm --network none --user "$(id -u):$(id -g)" -e HOME=/tmp \
  -v "$PWD:/src:ro" veyk-graph:50 python3 -B /src/benchmarks/v51/replay.py --lean --cec
CPU=0 ./docker/lab/v51.sh "$lab" all
CPU=0 ./docker/lab/v51.sh "$lab" alternate
CPU=0 ./docker/lab/v51.sh "$lab" recheck
~~~

Set `SATURATE=0` or `OVERFLOW=0` to skip a result kind. Set `NARROW=0` for 32-bit operations or `NARROW=1` for reduced widths. The mutation test expects the full default matrix. These kernels use combinational XLS output. Each contract is part of the C++ source.

The replay above checks the original H4 routes, including the internal state transition, without running the router. To generate new physical candidates, pull the pinned ORFS image below and run the following command.

~~~sh
NARROW=1 NET_EQ=1 ROUTE=1 ./docker/lab/dag.sh "$lab" examples/hls/graphs.cpp filter
~~~

`NET_EQ=1` requires routing. If any netlist fails the check, selection stops. With the default `NET_EQ=0`, H4 still requires induction and trace checks. The [V5.1 protocol](../benchmarks/v51/README.md) describes the software switches and model provenance.

## V5.0, F10 and H4.0

Use Bash from the root of a dev checkout. The first build requires the network. Arm64 hosts need amd64 emulation for XLS and OpenROAD. The graph extension adds Std and CaDiCaL from the same verified Lean 4.19.0 archive. The existing V4.6 image remains available.

~~~sh
set -eo pipefail
./docker/lab/build.sh
./docker/lab/lean.sh
docker build -t veyk-graph:46 -f docker/lab/graph.Dockerfile docker/lab
./docker/lab/lean.sh dag
VEYK_OFFLINE=1 ./docker/lab/run.sh | tee build/lab/compiler50.log
lab=$(sed -n '1s/^Veyk output: //p' build/lab/compiler50.log)
docker run --rm --network none --user "$(id -u):$(id -g)" -e HOME=/tmp \
  -v "$PWD:/src:ro" -v "$lab/install:/install:ro" veyk-lab:llvm18 \
  python3 -B /src/tests/graph/cross.py /install/bin/veyk
EXPLORE=0 ./docker/lab/dag.sh "$lab"
NARROW=1 ./docker/lab/dag.sh "$lab" examples/hls/graphs.cpp filter | tee build/lab/filter50.log
out=$(sed -n '1s/^Veyk output: //p' build/lab/filter50.log)
docker run --rm --network none --user "$(id -u):$(id -g)" -e HOME=/tmp \
  -v "$PWD:/src:ro" -v "$out:/out:ro" veyk-graph:50 \
  python3 -B /src/tests/graph/dag_checks.py /out/narrow/filter
docker run --rm --network none --user "$(id -u):$(id -g)" -e HOME=/tmp \
  -v "$PWD:/src:ro" veyk-graph:50 python3 -B /src/benchmarks/v50/replay.py --lean --z3

# Optional physical search
docker pull --platform linux/amd64 openroad/orfs@sha256:4910de467a12326a2d78e0d8b8960fd75ffe5515f94bb51903cbeabf6c30da1b
NARROW=1 ROUTE=1 ./docker/lab/dag.sh "$lab" examples/hls/graphs.cpp filter

# Run timing trials separately from routing on a permitted CPU.
CPU=0 ./docker/lab/v50.sh "$lab"
CPU=0 ./docker/lab/v50.sh "$lab" alternate
~~~

Use `veyk hls examples/hls/graphs.cpp --top=filter --signed-graph --narrow --emit=dslx --out=filter` for extraction alone. The [DAG script](lab/dag.sh) generates certificates even with exploration disabled. Its optional source must be a path inside the checkout. The optional third argument is a quoted list of top names.

| Setting | Effect |
|---|---|
| `NARROW=0 / 1 / both` | Use promoted 32-bit arithmetic, per-node widths or both |
| `EXPLORE=0 / 1`, `ROUTE=0 / 1` | Enable scheduling and optional routing separately. Routing requires scheduling |
| `DEPTH=1..6`, `ISOLATE=0 / 1 / both` | Limit arithmetic stages and choose shared or separate register enables |
| `WEIGHTED=0 / 1`, `CAP=1..1024` | Choose unit or operator costs and bound the number of trials per top |
| `MAX_BITS=0`, `ROUTES=1..32` | Set register budget, with zero for unlimited, and number of finalists |
| `COMPACT=0 / 1`, `LATENCY=2..7` | Select the floorplan and constrain total latency, default four cycles |
| `AREA_WEIGHT`, `POWER_WEIGHT`, `SPEED_WEIGHT` | Weights default to one. Zero drops a goal. At least one must remain active |
| `MAX_AREA`, `MAX_MW`, `MIN_MHZ` | Hard limits, disabled by zero |

The [V5 software protocol](../benchmarks/v50/README.md) documents all policy switches and the alternate input. Use a fresh lab directory for each complete campaign. See the [reference archive](../benchmarks/reference/v50-linux-aarch64/README.md) for the scope of these measurements.

## V4.9, F9 and H3.5

From the repository root in Bash, enable amd64 emulation on an arm64 host. The first three commands build the native and separately pinned XLS and proof environments. The lab writes new directories under `build/lab` and records image IDs. [Saved evidence](../benchmarks/reference/v49-linux-aarch64/README.md) includes local Docker archive checksums. Rebuilds can have different image IDs.

~~~sh
set -eo pipefail
./docker/lab/build.sh
./docker/lab/lean.sh
docker build -t veyk-graph:46 -f docker/lab/graph.Dockerfile docker/lab
mkdir -p build/lab
VEYK_OFFLINE=1 ./docker/lab/run.sh | tee build/lab/compiler49.log
lab=$(sed -n '1s/^Veyk output: //p' build/lab/compiler49.log)
./docker/lab/signed.sh "$lab" | tee build/lab/signed49.log
signed=$(sed -n '1s/^Veyk output: //p' build/lab/signed49.log)
docker run --rm --network none --user "$(id -u):$(id -g)" -e HOME=/tmp \
  -v "$PWD:/src:ro" -v "$signed:/out:ro" veyk-graph:46 \
  python3 -B /src/tests/graph/signed_cpp.py /out
docker run --rm --network none --user "$(id -u):$(id -g)" -e HOME=/tmp \
  -v "$PWD:/src:ro" veyk-graph:46 python3 -B /src/benchmarks/v49/replay.py --prove

# Optional physical run
docker pull --platform linux/amd64 openroad/orfs@sha256:4910de467a12326a2d78e0d8b8960fd75ffe5515f94bb51903cbeabf6c30da1b
./docker/lab/pareto.sh "$signed"
COMPACT=0 MULTI_RC=0 VCD=0 SEARCH=0 ./docker/lab/pareto.sh "$signed"

# Software trials, run on an idle CPU allowed by the host
CPU=0 ./docker/lab/v49.sh "$lab"
~~~

* Use `veyk hls examples/hls/signed.cpp --top=saturate --signed-mac --narrow --emit=dslx --out=sat` in a lab installation for translation alone. The signed script uses `NARROW=both|0|1`, with `WRAP`, `SATURATE` and `OVERFLOW` individually set to 1 or 0. Leave at least one contract enabled.
* Physical search requires the narrow wrap proof. `COMPACT=0` omits the extra four routes. `MULTI_RC=0` keeps nominal SPEF. `VCD=0` uses vectorless power and keeps functional simulation. `SEARCH=0` pins the reference two-cycle shared-enable design while retaining the measurement matrix. Use `DEPTH=1|2|both` and `ISOLATE=0|1|both` to filter the search. Set `AREA_WEIGHT`, `POWER_WEIGHT` and `SPEED_WEIGHT` independently, with at least one positive weight. Hard limits are `MAX_AREA` in µm², `MAX_MW`, `MIN_MHZ` and `LATENCY=2|3`. A zero physical budget disables that limit. The output contains `selection.json`, `selected.v` and `selected-routed.v` when feasible.
* The software script accepts `build`, `measure` or `pairs` as its second argument. Use a fresh compiler directory for each new build. The four Veyk settings share `--passes=hotinline,hotlayout --inline-revisit=on` and an instrumentation profile. Add `--edge-record=on` only for training, link the [C runtime](../benchmarks/v49/edges.c) and supply a fresh `VEYK_EDGE_OUT` path. Use `--edge-profile=FILE` with either or both of `--edge-inline=on` and `--edge-layout=on` when optimizing. Reuse the same source paths and flags. The timed clients omit the training runtime.

## V4.8, F8 and H3.4

Reuse the V4.6 graph, lab and XLS images. The ORFS digest pinned in `mac.sh` includes IHP SG13G2. On an arm64 host enable x86-64 emulation. From the root of a dev checkout in Bash, build the images once and keep the lab output for software measurements.

~~~sh
set -eo pipefail
./docker/lab/build.sh
./docker/lab/lean.sh
docker build -t veyk-graph:46 -f docker/lab/graph.Dockerfile docker/lab
mkdir -p build/lab
VEYK_OFFLINE=1 ./docker/lab/run.sh | tee build/lab/compiler48.log
lab=$(sed -n '1s/^Veyk output: //p' build/lab/compiler48.log)
./docker/lab/mac.sh | tee build/lab/mac48.log
out=$(sed -n '1s/^Veyk output: //p' build/lab/mac48.log)
MODE=wide ./docker/lab/mac.sh
docker run --rm --network none --user "$(id -u):$(id -g)" -e HOME=/tmp \
  -v "$PWD:/src:ro" -v "$out:/out:ro" veyk-graph:46 \
  python3 -B /src/tests/graph/signed.py /out/mac16
docker run --rm --network none --user "$(id -u):$(id -g)" -e HOME=/tmp \
  -v "$PWD:/src:ro" veyk-graph:46 python3 -B /src/benchmarks/v48/replay.py --lean --z3

# Optional physical search. Pull once with network access.
docker pull --platform linux/amd64 openroad/orfs@sha256:4910de467a12326a2d78e0d8b8960fd75ffe5515f94bb51903cbeabf6c30da1b
ROUTE=1 ./docker/lab/mac.sh
ROUTE=1 MIN_MHZ=175 ./docker/lab/mac.sh

# Run separately on an idle machine, choosing an available guest CPU.
CPU=0 ./docker/lab/v48.sh "$lab"
~~~

| Option | Meaning |
|---|---|
| `MODE=wrap` or `wide` | Return a wrapped 16-bit or exact 17-bit signed result |
| `DEPTH=1`, `2` or `both` | One or two arithmetic stages, default both |
| `ISOLATE=0`, `1` or `both` | Share the valid enable or give data a separate enable, default both |
| `TIMING=0` | Skip the Lean timing model only. Signed arithmetic and RTL induction are always checked |
| `ROUTE=1` | Enable mapping, detailed routing, power analysis and physical selection |
| `CORNERS=all` or `typ` | Use all three corners or only typical for selection. Always record all three |
| `AREA_WEIGHT`, `POWER_WEIGHT`, `SPEED_WEIGHT` | Nonnegative weights, each defaults to 1. Zero disables that objective. Keep at least one positive |
| `MAX_AREA`, `MAX_MW`, `MIN_MHZ` | Hard limits in square micrometers, mW and MHz. Zero removes the corresponding limit |
| `LATENCY=2` or `3` | Maximum unstalled latency, default three cycles |

`mac.sh` is a separate signed DSLX experiment. It leaves the unsigned graph flow unchanged. Each call uses a new directory. A failed search publishes no selected design. Use the [offline replay](../benchmarks/v48/replay.py) to test archived budgets without routing again. Run `v48.sh` once per fresh software output, or use its second argument `build`, `measure`, then `pairs` in that order. The software scripts still use the upstream source checksums and frozen training profiles.

## V4.7, F7 and H3.3

Build the same images as in the V4.6 section below. Run the setup through the assignment of `lab` in Bash. Keep the repository root as the working directory. Use an unused lab output directory for each software build.

~~~sh
# Recheck both Lean statements per example and four negative tests.
docker run --rm --network none --user "$(id -u):$(id -g)" -e HOME=/tmp \
  -v "$PWD:/src:ro" veyk-graph:46 python3 -B /src/tests/graph/certificates.py
python3 -B benchmarks/v47/replay.py
# Add --z3 inside the graph image to solve all archived induction queries.
docker run --rm --network none -v "$PWD:/src:ro" veyk-graph:46 \
  python3 -B /src/benchmarks/v47/replay.py --z3

# Regenerate Lean proofs, synthesize pipelines and check the actual RTL.
CERTIFY=lean ./docker/lab/graph.sh "$lab" examples/hls/dot8.cpp dot8
CERTIFY=lean ./docker/lab/graph.sh "$lab" \
  benchmarks/reference/v46-linux-aarch64/limits/xls6/cascade6.cpp cascade

# Reproduce the two joint post-route runs.
CERTIFY=lean ROUTE=1 JOINT=1 ALTERNATE=1 LATENCY=5 REPAIR_PASSES=2 \
  ./docker/lab/graph.sh "$lab" benchmarks/v46/cascade.cpp cascade
ROUTE=1 JOINT=1 ALTERNATE=1 LATENCY=4 REPAIR_PASSES=2 \
  ./docker/lab/graph.sh "$lab" examples/hls/accumulate.cpp accumulate

# Choose an available guest CPU. The archived measurements used CPU 8.
CPU=0 ./docker/lab/v47.sh "$lab"
~~~

`CERTIFY=xls` uses the existing XLS checker. `CERTIFY=lean` selects the unsigned arithmetic subset and requires both Lean proofs. Unsupported forms or failed proofs stop the run. `JOINT=0` keeps the V4.6 selection flow. `JOINT=1` requires routing and a generated seed such as `SEED=s2`. It uses `PATH_COUNT=32` by default. Set it to 1 to use only the worst endpoint. `ALTERNATE=1` adds reverse cuts to the default forward search. `CONTROL=0` removes ordinary same-depth controls. Joint mode defaults to `GUARD=0.20` ns, `LATENCY=5` cycles and `GROWTH=0.30` relative to the seed area. Keep the same repair budget when comparing paths. Full routing requires the pinned ORFS image. CI replays stored physical results.

The optional second argument to `v47.sh` can be `build` or `measure` to split compilation and timing. It checks hashes and output signatures and writes `v47/` and `confirm47/` under the lab output. Use an idle machine for timings. The [archive](../benchmarks/reference/v47-linux-aarch64/README.md) records tool identities, proof limits and measurement noise.

## V4.6 arithmetic graphs and profile policies

Use a fresh checkout on `dev`. The lab requires curl, shasum, tar and zstd. Enable Docker amd64 emulation on arm64 hosts for XLS and optional ORFS routing. The graph image extends the Lean image with Yosys 0.33. Run these commands in Bash from the repository root.

~~~sh
set -eo pipefail
./docker/lab/build.sh
./docker/lab/lean.sh
docker build -t veyk-graph:46 -f docker/lab/graph.Dockerfile docker/lab
VEYK_OFFLINE=1 ./docker/lab/run.sh | tee build/lab/compiler.log
lab=$(sed -n '1s/^Veyk output: //p' build/lab/compiler.log)
./docker/lab/graph.sh "$lab" | tee build/lab/graph.log
out=$(sed -n '1s/^Veyk output: //p' build/lab/graph.log)
docker run --rm --network none --user "$(id -u):$(id -g)" -e HOME=/tmp \
  -v "$PWD:/src:ro" -v "$out:/out" veyk-graph:46 python3 -B /src/tests/graph/check.py /out
~~~

The default graph check compiles four C++ kernels. It runs XLS equivalence, generates pipelines, proves the reset and inductive step using Yosys and Z3 and simulates the RTL. The final test command checks a Lean induction rule, three switch configurations and four invalid designs. Run it once per fresh output directory. Supply a repository-relative C++ path and a top name to test another supported function.

~~~sh
ROUTE=1 GUARD=0.27 ./docker/lab/graph.sh "$lab" examples/hls/blend.cpp blend
for name in blend delta dot8; do
  ROUTE=1 CUTS=sweep ./docker/lab/graph.sh "$lab" "examples/hls/$name.cpp" "$name"
done
ROUTE=1 CUTS=sweep REPAIR_PASSES=2 ./docker/lab/graph.sh "$lab" examples/hls/accumulate.cpp accumulate
~~~

`ROUTE=1` enables Nangate45 detailed routing and extracted timing at 2 ns. `CUTS=off|auto|sweep` selects the baseline, feedback mode or a full sweep. Use `WEIGHTED=0` for unit delays, `LATE=1` for reverse placement and `ISOLATE=0` for shared data and handshake enables. `LATENCY` includes both endpoint registers and defaults to five cycles. `GROWTH` defaults to 0.60, a 60% area allowance. The optional `REPAIR_PASSES` bounds timing repair. Keep it fixed across the candidates you compare. Each experiment creates its own directory and only publishes selected RTL after all checks succeed.

Run software measurements on an idle host after the physical experiments. The reference used Linux AArch64 virtual CPU 8. Choose an allowed CPU on your machine. The default is 0.

~~~sh
CPU=8 ./docker/lab/v46.sh "$lab"
./docker/lab/v46-confirm.sh "$lab"
python3 -B benchmarks/v46/evaluate.py "$lab/v46"
docker save veyk-graph:46 | gzip -1n > build/docker/veyk-graph-46.tar.gz
~~~

See [the design and proof limits](../docs/v4.6.md) and [reference evidence](../benchmarks/reference/v46-linux-aarch64/README.md).

## V4.5 software, Lean 4 and physical feedback

Run from the repository root with curl, shasum, tar and zstd installed. The native lab supports Linux arm64 and amd64. The XLS and pinned ORFS images require Linux amd64 support, including emulation on ARM. The Lean build checks the architecture-specific 4.19.0 release digest. Keep the lab output directory printed by `run.sh` for the software experiment.

~~~sh
./docker/lab/build.sh
./docker/lab/lean.sh
docker run --rm --network none --user "$(id -u):$(id -g)" \
  -v "$PWD:/src:ro" veyk-f5:4.19.0 python3 -B /src/tests/feedback/check.py

VEYK_OFFLINE=1 ./docker/lab/run.sh
# Set out to the fresh directory printed by run.sh
./docker/lab/software.sh "$out"
~~~

Run the physical experiment separately from CPU measurements. The first invocation can pull the pinned ORFS image. Pass a complete V4.4 search directory's parent to use a fresh baseline, or omit it to use the archived path. Each run creates a new directory under `build/lab` with the decisions, proofs, routed results and selected RTL.

~~~sh
./docker/lab/feedback.sh
CUTS=pair ISOLATE=auto GROWTH=0.10 ./docker/lab/feedback.sh
CUTS=off ISOLATE=1 LATENCY=2 ./docker/lab/feedback.sh
~~~

`CUTS=mul,pair|mul|pair|off` controls pipeline boundaries. `ISOLATE=auto|0|1` controls the data enable. Use `GUARD` for the trigger in ns, `GROWTH` for fractional area growth and `LATENCY` for maximum cycles. See [the guide](../docs/v4.5.md) and [archived results](../benchmarks/reference/v45-linux-aarch64/README.md). To preserve the Lean installation alongside the other images, use `docker save veyk-f5:4.19.0 | gzip -n > build/docker/veyk-f5.tar.gz`.

## Optional V4.3 and V4.4 lab

The [lab](../docs/v4.3.md) uses a native Linux LLVM 18 image for compilation and a separate Linux x86-64 image for the pinned upstream XLS release. ARM64 hosts need Docker x86-64 emulation for XLS. The build script requires curl. It downloads the two archives into `build/lab/download` and the Dockerfiles check both SHA-256 digests. If the matching V3 image is already available, set `VEYK_REUSE_BASE=1` when building. APT dependencies can change, so keep the images to reproduce the same installation.

~~~sh
./docker/lab/build.sh
VEYK_OFFLINE=1 ./docker/lab/run.sh
~~~

The runner prints its fresh output directory under `build/lab`. It builds and installs the optional commands, checks a successful rewrite and a counterexample, and compares C++, the kernel interpreter, both XLS IR stages and Verilog on the same 10,225 inputs. The native gather measurement runs only on AArch64. The `veyk-lab:llvm18` image builds standalone alive-tv from revision `2547695358b01758a01f4bdab2ced70178189074`. The build recipe sets the tool's revision explicitly and enables exceptions for its executable against Ubuntu's prebuilt LLVM. It does not build the in-process translation validation plugin. The `veyk-xls:193fab4` image retains the license and notices from the official release.

To run the optional pre-layout mapping experiment, pull the ORFS image once, then pass the successful run directory to the mapping script. The script writes a new `plain` directory next to `dot` and compares their mapped designs. Each run directory is intended for a single comparison.

~~~sh
docker pull --platform linux/amd64 openroad/orfs@sha256:4910de467a12326a2d78e0d8b8960fd75ffe5515f94bb51903cbeabf6c30da1b
./docker/lab/map.sh build/lab/run-XXXXXXXX
~~~

### V4.4 pipeline search and software replay

The lab runner also checks a prefix instance and a two-stage XLS schedule with backpressure. The full sweep and physical recheck use the ORFS digest above. Replace the example run directory with the one printed by the runner. Start each search in a fresh lab output. Keep the checkout at the revision recorded in `commit.txt`.

~~~sh
out="$PWD/build/lab/run-XXXXXXXX"
PERIOD=2.0 LIMIT=4 OBJECTIVE=area BUFFER=1 ./docker/lab/explore.sh "$out"
./docker/lab/finalist.sh "$out"
docker run --rm --network none --user "$(id -u):$(id -g)" -e HOME=/tmp \
  -v "$PWD:/src:ro" -v "$out:/out" veyk-lab:llvm18 \
  python3 -B /src/benchmarks/v44/pgo.py /out/install/bin/veyk /out/pgo
~~~

The sweep checks all mapped designs with zero-delay cell models derived from the same Liberty file. It varies narrowing, tree balancing and one to three scheduled stages. `LIMIT` counts actual cycles. `PERIOD` is in ns. `OBJECTIVE=slack` maximizes setup margin instead of minimizing mapped area. `BUFFER=0` omits ABC drive and load constraints. The finalist script repeats mapping under the other ABC policy, requires a counterexample on an injected stall error and rechecks the selected netlist after physical routing. It fails on routing violations or negative extracted setup or hold slack. The CPU replay uses the archived AArch64 FE profiles, the same library source paths and the pinned V3 inputs. See [the experiment](../docs/v4.4.md) for assumptions and limits.

To transfer the lab offline, save and restore the two images separately. Save the pinned ORFS image as well for mapping and routing. Run `docker image inspect` on its digest after loading to verify availability. The [reference archive](../benchmarks/reference/v44-linux-aarch64/README.md) contains checksums for the local image exports. They identify those particular archives, not arbitrary rebuilds.

~~~sh
mkdir -p build/docker
for tag in veyk-lab:llvm18 veyk-xls:193fab4; do
  file="${tag%:*}-linux-$(docker image inspect "$tag" --format '{{.Architecture}}').tar.gz"
  docker image save "$tag" | gzip -1 > "build/docker/$file"
  (cd build/docker && shasum -a 256 "$file" > "$file.sha256")
done
# On the matching host, from the directory containing those four files
for file in veyk-lab-linux-*.tar.gz veyk-xls-linux-amd64.tar.gz; do
  shasum -a 256 -c "$file.sha256" && docker image load -i "$file"
done
~~~

## V4.2 kernels and library profiles

Run `./docker/v4.sh test` for the plugin and regression suite. Use `./docker/v4.sh all` for the [full comparison](../benchmarks/reference/v42-linux-aarch64/README.md). The matrix tests all 24 switches separately and removes each one from the full pipeline in turn. Two targets and six kernels give 636 configurations. The native studies add five stencil lengths, three gather widths, 16 independent index workloads and two consumers each for SQLite and fmt.

The runtime keeps profiles on the container filesystem during training and merging to avoid short writes on shared mounts. The `bench/v41/` directory contains both front-end and IR profiles, nine profiled configurations per library, function counts, pass decisions, code sizes and paired timings. Each study uses a shared Clang client across library variants. The second pair of clients is linked to the same library objects after training. The shared-process window test checks that symbol renaming preserves the kernel code and writes its samples to `bench/probes/windows.csv`. With `VEYK_REPEAT` above 1, the primary paired study also runs a second time after checking executable hashes and reshuffling the order.

The archive instructions below apply to the same `veyk-v3:llvm18` image. Run `VEYK_OFFLINE=1 ./docker/v4.sh test` after restoring it. For the earlier V4.1 suite see [the frozen reference](../benchmarks/reference/v41-linux-aarch64/README.md).

## V4 circular loops

For the original 19-pass suite use commit `519ea3e` and run `./docker/v4.sh all`. It uses the same pinned image as V3. That matrix has 516 configurations. It also runs the V3 project and feedback checks with the current pipeline, and adds a separate V3 configuration to the project builds. The [V4 probes](../benchmarks/v4/) record paired timings, symbol sizes and scalar and vector element counts under `bench/v4/`. Counters only run in a separate build. The paired study always uses 21 measured rounds per case, including when CI sets `VEYK_REPEAT=1` for the main matrix.

## V3 plugin, library builds and profile feedback

Run `./docker/v3.sh` with `build`, `test`, `bench` or `all`. The default is `all`. The `veyk-v3:llvm18` image extends the LLVM 18 environment with the instrumentation runtime and SHA-256-pinned source archives for SQLite 3.45.3 and fmt 10.2.1. Building the [Dockerfile](Dockerfile) requires BuildKit with `ADD --checksum` support. APT updates can change package versions between builds. Save the image separately to reproduce the exact environment.

- `test` builds and installs Veyk, runs CTest and checks the IR and RV64 signature. `bench` covers 468 microbenchmark configurations, two third-party libraries, 18 shared UART builds, 16 working sets and eight PGO and ThinLTO configurations. `all` runs both suites.
- `VEYK_REPEAT` defaults to 5. The reference run uses 3 and CI uses 1. Setting it to 1 skips the extra process and batch measurements. Each run creates a fresh output directory with object files, ELF files, command logs and benchmark data under `bench/`. When Git metadata is available, it also saves `commit.txt` and `worktree.txt`. The read-only mount reflects live changes to the host checkout. Leave the measured files unchanged during a run.
- The [reference results and verification guide](../benchmarks/reference/v3-linux-aarch64/README.md) include the image ID, package list, measurements and image archive checksum. The binary image stays local. For offline use, copy the checkout, image archive and matching checksum file to a host with the same architecture.

~~~sh
mkdir -p build/docker
arch=$(docker image inspect veyk-v3:llvm18 --format '{{.Architecture}}')
file="veyk-v3-linux-$arch.tar.gz"
docker image save veyk-v3:llvm18 | gzip -1 > "build/docker/$file"
(cd build/docker && shasum -a 256 "$file" > "$file.sha256")

# Restore the exported image on another arm64 host
file=veyk-v3-linux-arm64.tar.gz
(cd build/docker && shasum -a 256 -c "$file.sha256")
docker image load -i "build/docker/$file"
VEYK_OFFLINE=1 ./docker/v3.sh test
~~~

## V2 plugin and comparisons

The `./docker/v2.sh` script accepts `build`, `test`, `bench` or `all` and defaults to `all`. It selects the `v2` stage and tags the image `veyk-v2:llvm18`. V1 has its own stage and tag. Both versions share the [runner](run.sh) and [container checks](check.sh). V2 installs `llvm-18-dev` and `llvm-18-tools` and builds the plugin with the matching Clang 18. See the [package list](../benchmarks/reference/v2-linux-aarch64/packages.tsv) for the versions used in the reference run. APT patch versions can change over time.

~~~sh
./docker/v2.sh build
VEYK_OFFLINE=1 ./docker/v2.sh test
VEYK_OFFLINE=1 VEYK_REPEAT=5 ./docker/v2.sh bench
~~~

The `test` mode loads the installed plugin, verifies IR, runs CTest and checks the RV64 firmware signature. Outputs include `branches.ll`, `branches.log`, `gather.txt` and `install/lib/veyk/VeykPasses.so`. The `bench` mode runs 276 configurations on the current code using `--passes=v2` and the legacy reduction policy. To reproduce the historical implementation, check out `38755fc`. The runner saves commands, raw samples, reports, ELF files and disassembly. The default is five measured rounds, 51 process replay rounds and 21 batch rounds. A single measured round runs only the basic comparisons and checks.

### Save and restore the V2 image

~~~sh
mkdir -p build/docker
arch=$(docker image inspect veyk-v2:llvm18 --format '{{.Architecture}}')
file="veyk-v2-linux-$arch.tar.gz"
docker image save veyk-v2:llvm18 | gzip -1 > "build/docker/$file"
(cd build/docker && shasum -a 256 "$file" > "$file.sha256")
~~~

Copy the archive and checksum file into `build/docker/` in a checkout on another machine with the same architecture. The example below uses arm64. The archive stays local. The repository contains the build recipe and reference results. Each checksum applies to the exact archive produced by that export.

~~~sh
(cd build/docker && shasum -a 256 -c veyk-v2-linux-arm64.tar.gz.sha256)
docker image load -i build/docker/veyk-v2-linux-arm64.tar.gz
VEYK_OFFLINE=1 ./docker/v2.sh all
~~~

## V1 commands and shared outputs

| Command | Action |
|---|---|
| `./docker/run.sh build` | Build the image only, using the default tag `veyk-v1:ubuntu24` |
| `./docker/run.sh test` | Build in Release mode, install, check the driver, run CTest and execute and disassemble the RV64 example |
| `./docker/run.sh bench` | Build, install, run the RV64 example and compare all three compilers, skipping CTest |
| `./docker/run.sh all` | Run the full suite. This is the default with no arguments |
| `VEYK_OFFLINE=1 ./docker/run.sh all` | Use a local image without rebuilding or downloading it |

Each test or benchmark run creates a fresh `build/docker/run-XXXXXXXX/` directory and prints its absolute path. Set `VEYK_IMAGE` to select another image tag. The default for `VEYK_REPEAT` is five measured rounds. CI uses one round for functional checks.

- `commit.txt` and `worktree.txt` record the commit and uncommitted changes when Git metadata is available. Check that the working tree is clean before a repeat run.
- `image.txt`, `packages.tsv` and `doctor.txt` record the image ID, full package list and compiler diagnostics, respectively.
- `install/bin/` contains **Linux** executables. Build separately on macOS to run Veyk natively.
- `ctest.log` and `ctest.xml` contain the test results. Inspect `signature.elf`, `signature.asm` and `uart.txt` to check startup and UART output. The expected signature is `dc39d867`.
- `bench/` contains objects, executables, raw commands, timings, signatures, input hashes and CSV files for each target and case. If a run fails, start with the last command and its standard error.

## Toolchain versions and offline storage

The [Dockerfile](Dockerfile) pins the multi-architecture Ubuntu 24.04 image by digest and uses Clang/LLD 18, GCC 13, the cross GCC toolchain and QEMU. The file `reference-packages.tsv` lists key packages from the Linux arm64 validation run. APT patch versions can change. To reuse the exact user space, export the tested image and record the Git commit and CPU architecture. Build natively for each architecture where possible.

~~~sh
# Run on the machine that built the image
mkdir -p build/docker
arch=$(docker image inspect veyk-v1:ubuntu24 --format '{{.Architecture}}')
file="veyk-v1-linux-$arch.tar.gz"
docker image save veyk-v1:ubuntu24 | gzip -1 > "build/docker/$file"
(cd build/docker && shasum -a 256 "$file" > "$file.sha256")
~~~

Copy the archive and checksum file into `build/docker/` on a machine with the same architecture. The example uses arm64. On Linux, `sha256sum -c` also works for verification.

~~~sh
(cd build/docker && shasum -a 256 -c veyk-v1-linux-arm64.tar.gz.sha256)
docker image load -i build/docker/veyk-v1-linux-arm64.tar.gz
VEYK_OFFLINE=1 ./docker/run.sh all
~~~

Local image archives and run outputs live under the Git-ignored `build/` directory. The repository tracks the build recipes, scripts, version lists and compact reference data. Use the [V0 environment](../ci/linux.Dockerfile) only to reproduce historical runs.
