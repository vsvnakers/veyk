# Cross-module trials

[Results](../reference/v50-linux-aarch64/README.md) · [Lab commands](../../docker/README.md) · [Data audit](replay.py)

## Use the driver

In a lab installation with LLVM 18, compile each translation unit to native LLVM bitcode for the same target. The output of `cross` is a relocatable object for a final executable. Supply all bitcode inputs in the same order to both steps. Use a fresh output directory for each invocation.

~~~sh
clang-18 -O2 -emit-llvm -c library.c -o library.bc
clang-18 -O2 -emit-llvm -c client.c -o client.bc
veyk cross library.bc client.bc --edge-record=on --out=record
clang-18 record/result.o benchmarks/v49/edges.c -o train
VEYK_EDGE_OUT=counts.tsv ./train
veyk cross library.bc client.bc --edge-profile=counts.tsv --edge-inline=on --edge-cost=on --edge-layout=on --out=optimized
clang-18 optimized/result.o -o app
~~~

Use the matching C++ linker for C++ inputs. The training runtime expects one instrumented linked object, a normal exit after workers finish and a new file. Direct call sites with definitions from different input units receive counters. Indirect calls and LLVM invoke instructions are outside the profile. The profile binds to the full linked IR. Recollect after changing modules, flags or order.

| Switch | Purpose |
|---|---|
| `--edge-record=on` | Record counts before either transformation |
| `--edge-inline=on` | Inline eligible direct calls executed at least 32 times |
| `--edge-cost=on` | Additionally require at least two calls per callee IR instruction. Requires inline |
| `--edge-layout=on` | Group hot caller and callee functions before any inlining |
| All off | Link marked bitcode and emit an object with the same backend |

## Measurement protocol

[The builder](build.py) uses SQLite 3.45.3 and fmt 10.2.1 from the pinned archives in the native image. It regenerates the V4.9 library edge data and keeps the earlier recommended per-library settings. The V5 input modules are the optimized library and client. A separate link-time data object supplies the training or measurement parameters. Two training processes must return the expected answers and identical counts.

`separate` compiles each bitcode file separately. `base` links bitcode with all cross-module policies off. `edges`, `layout` and `both` enable inlining, layout or their combination. Each executable uses the same batch harness. The reported ratio is base CPU time divided by candidate CPU time. Use the separate control to inspect the effect of joining modules.

Run `CPU=8 ./docker/lab/v50.sh "$lab"` on a host where CPU 8 is allowed. Use `COST=off` on a separate fresh build for the ungated trial. The optional second argument selects `build`, `measure`, `pairs` or `alternate`. The [alternate client](alternate.py) sums individual SQLite rows and pads the decimal fmt field to ten characters. It has its own training and order-balanced measurements.

Each complete measurement set has three shuffled runs, six balanced five-position blocks per run and a discarded warmup. Two sets reuse the same binaries. The additional paired check alternates ABBA and BAAB over 48 blocks per policy with a same-binary control. Ratios above unity favor the candidate. The [repeatability test](../v46/evaluate.py) requires a lower bootstrap bound above one, positive medians and at least four winning blocks in each run. Retain all raw observations, including unstable controls. The scripts do not enable a policy based on a single run.
