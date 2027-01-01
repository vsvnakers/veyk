# V4.9, F9 and H3.5 reference run

[Reproduction](../../../docker/README.md) · [Design notes](../../../docs/v4.9.md) · [Offline audit](../../v49/replay.py)

## Software on Linux AArch64

The [build table](software/sizes.csv) records ten ELF hashes, profile hashes, policy hits and text bytes. The measured clients use the earlier frozen PGO profiles. Separate training clients produced [SQLite](software/sqlite.edges) and [fmt](software/fmt.edges) call counts. A fresh build reproduced the profiles, [sites](software/sites.jsonl) and all ten hashes. The [pilot](pilot/sizes.csv) retained a smaller per-site limit and inlined no additional calls.

Ratios divide baseline CPU time by candidate CPU time. The baseline enables hotinline, hotlayout and inline revisit. The [first](software/summary.json) and [second](confirmation/summary.json) sets each use three runs with six position-balanced blocks per run. [Additional measurements](software/pairs.csv) alternate ABBA and BAAB for 48 blocks per policy. The [paired summary](software/pairs.json) includes the same-binary control and 95% bootstrap intervals.

| Project | Policy | Set 1 | Set 2 | Paired median | Paired interval | Wins | Text delta |
|---|---|---:|---:|---:|---|---:|---:|
| SQLite | Inline and layout | 1.01870 | 1.01945 | 1.01379 | 1.00061 to 1.03599 | 31/48 | −448 B |
| fmt | Inline | 1.02268 | 1.02706 | 1.03022 | 1.01188 to 1.06906 | 40/48 | −256 B |

These two configurations passed both repeatability checks and the separate paired interval test on these inputs. The SQLite lower bound is close to parity. Layout alone was inconclusive. SQLite inline alone missed the second repeatability check. The paired interval for fmt with both policies includes parity. No adjustment was made for selecting among policies. Keep both policies opt-in.

## Signed translation

The [full](full) and [narrow](narrow) trees retain C++ source, extracted expression, DSLX, both XLS IRs, generated Verilog, proof input manifests, standalone Lean proofs and SAT miters. See the [saturation certificate](narrow/saturate/Bridge.lean) and [overflow check](narrow/overflowed/check.v). The proof boundary includes the trusted Clang extractor and IR interpretation.

## Physical search

[Selection](search/selection.json) contains 72 reports across eight layouts, three process, voltage and temperature corners and three RC scenarios. The four reference implementations use the [previous physical inputs and sequential proofs](../v48-linux-aarch64/mac16). Four compact implementations rerun placement and routing. The saved [Sobel inputs](search/sobel.hex) drive a zero-delay simulation of each routed design. Each directory retains the VCD, functional log and all nine reports. Gzip preserves the original bytes. Replay regenerates SPEF views from the extracted net parasitics.

The equal-weight choice is `ref/s1i1`, with two cycles of latency, 9388 µm² cell area, minimum estimated frequency 164.34 MHz and maximum estimated power 1.005269 mW at 125 MHz. The frequency and power extrema come from different corners. The RC bounds are sensitivity estimates. Power excludes delay-induced glitches and depends on this image workload. The [image IDs](images.txt) and [local archive checksums](images.sha256) identify the environment. No machine-specific paths or Docker image layers are required in Git.
