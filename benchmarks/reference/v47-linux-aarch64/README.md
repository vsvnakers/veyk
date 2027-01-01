# V4.7, F7 and H3.3 reference data

[Reproduction](../../../docker/README.md) · [Design notes](../../../docs/v4.7.md) · [Offline audit](../../v47/replay.py)

## Independent proofs

Each [certificate directory](certificates) contains the raw and optimized XLS IR, combinational Verilog, Yosys graph and two complete Lean 4.19.0 sources. In a directory such as [xls8](certificates/xls8), run each file separately.

~~~sh
lean -DwarningAsError=true Equivalent.lean
lean -DwarningAsError=true RTL.lean
~~~

The first equality compares XLS expressions. The second compares raw IR with unsigned arithmetic decoded from actual RTL. Both cover all inputs of the indicated widths. The proof files need only Lean's Init. The extractor, Yosys and translation to Lean remain trusted. Hashes bind the generated files to the archived inputs. The [six-bit](../v46-linux-aarch64/limits/xls6/cascade6.cpp) and [eight-bit](../../v46/cascade.cpp) chains reproduce the prior IR inputs that timed out. [dot8](../../../examples/hls/dot8.cpp) covers parallel multiplication and reassociation.

## Routed designs

Each variant contains a plan, pipeline, monitor, induction queries and answers, simulation records, mapped netlist, STA path report, extracted SPEF and route log. Files with a gzip suffix are hashed after decompression. The reference clock is 2 ns at the Nangate45 typical corner with two repair passes allowed. The search considers up to 32 distinct endpoints. The target slack is 0.20 ns and the area cap is 30% above s2. The deficit sums shortfalls relative to that target over the sampled endpoints.

| Design | Cycle limit | Selected | Setup slack (ns) | Hold slack (ns) | Area (µm²) | Endpoints below target |
|---|---:|---|---:|---:|---:|---:|
| [cascade](cascade/joint-result.json) | 5 | j3f | 0.2493 | 0.1087 | 2447 | 0 |
| [accumulate](accumulate/joint-result.json) | 4 | s3 | 0.2468 | 0.1060 | 4159 | 0 |

Both results take four unstalled cycles with an initiation interval of one. At equal latency the cascade uses 4.82% less area than s3. A single-path search also proposes j3f. The ordinary s3 schedule wins for accumulate. Sequential proofs use Yosys and Z3 with the F6 reset and handshake assumptions. Gate simulation uses zero-delay Liberty models. These measurements cover one routing run per design and corner.

## Software

[First set](software/summary.json) and [confirmation](confirmation/summary.json) use the same binaries on guest CPU 8, with order seeds 4701–4703 and 4711–4713. Each run uses a warmup then six balanced blocks of five rounds. Each ratio divides baseline CPU time by candidate CPU time. The baseline uses V4.6 hotinline, hotlayout and inline-revisit with the existing profiles. The two new options are independent. Each set includes the unchanged Clang PGO build.

Neither SQLite nor fmt passed the repeatability criteria. The shared host was busy. SQLite loop, cases and both have identical ELF hashes. The fmt cases and both builds also match. Variation between identical builds illustrates the noise floor. See [sizes and hashes](software/sizes.csv) and the raw CSV files before interpreting any single median.

## Environment and checks

The [image digests](images.txt), [saved Docker archive checksums](images.sha256), [compiler image](software/images.txt) and [installed packages](software/packages.tsv) identify the existing V4.6 environment. Image archives stay outside Git. The compiler revision in [commit.txt](software/commit.txt) identifies the software build. Graph and lab tooling is in this branch. See the [local compiler test log](software/ctest.log).

Run `python3 -B benchmarks/v47/replay.py` from the repository root to reconstruct the statements, schedules, proof queries, path samples, selections and timing summaries. Add `--z3` inside the graph image to solve the queries again. The Docker instructions include the separate Lean checks and negative cases.
