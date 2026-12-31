# V4.5 software policies, F5 proofs and H3.1 routed feedback

[Guide](../../../docs/v4.5.md) · [Docker](../../../docker/README.md) · [Baseline](../v44-linux-aarch64/search/feedback.json) · [Physical decisions](result.json) · [Software results](software/summary.json)

## Routed results

These runs share the V4.4 XLS dot8 RTL, Nangate45 typical Liberty, 2 ns clock, 0.8 ns input and output delays, 0.05 ns input transition and 5 fF output load. OpenROAD performed placement, clock tree synthesis, detailed routing, RC extraction and STA with SPEF readback. All rows have an empty detailed-route violation report. Area is the rounded design area printed after routing. Latency assumes continuous readiness. All variants have initiation interval 1.

| Cut and enable | Cycles | Area (µm²) | Setup (ns) | Hold (ns) |
|---|---:|---:|---:|---:|
| [Original](../v44-linux-aarch64/search/base/s1/route.log) | 2 | 5035 | +0.0989 | +0.1098 |
| [Products, shared](loop/mul/route.log) | 3 | 5753 | +0.0520 | +0.1089 |
| [Pair sums, shared](loop/pair/route.log) | 3 | 5605 | +0.0337 | +0.1090 |
| [Products, isolated](isolated/mul/route.log) | 3 | 5849 | +0.2549 | +0.1094 |
| [Pair sums, isolated](isolated/pair/route.log) | 3 | 5457 | +0.2452 | +0.1092 |
| [No cut, isolated](enable/off/route.log) | 2 | 5007 | +0.1317 | +0.1077 |

The starting path connects node 18 to result 154. Both initial cuts moved the worst path to reset → input ready. Both lost setup margin. The retry separates the data enable from reset while clearing validity on reset. Under the default 20% area and three-cycle limits the product cut won by setup slack. A 10% ceiling selects the pair cut. The enable-only result was measured separately with `CUTS=off ISOLATE=1`. The experiment measures margin at fixed frequency. It provides no signoff, power or maximum frequency estimate.

The [combined ranking](result.json) uses the measured shared and isolated sweeps. A separate [automatic pair run](auto/result.json) triggered the retry from its own routed report. It reproduced RTL, mapped hashes and gate results for both pair entries. The first isolated sweep preceded the abstract stream check. The replay checks that theorem and regenerates the data statements for all five designs. The [pinned ORFS image](images.txt) ran on Linux amd64. The [export digests](images.sha256) identify the four local compressed images outside Git.

## Formal and functional checks

Each candidate directory contains RTL, a Yosys data graph, a Lean statement, hashes, SAT output, RTL and Liberty gate test results, mapped netlist, timing, route log and compressed SPEF. The [reference graph](ref.json.gz) is shared. The [replay](../../../tests/feedback/check.py) checks the regenerated RTL and theorem, runs Lean 4.19.0, requires two erroneous arithmetic histories to fail and tests malformed interfaces and budget fallbacks. It also checks the recorded routing and software data. Full physical runs are separate from CI.

Lean checks the arithmetic cone on arbitrary histories of enabled advances. The [stream proof](../../../tools/feedback/Stream.lean) relates an abstract three-slot pipeline to a queue over arbitrary finite sequences of stalls, bubbles and resets. The RTL protocol assertions cover three symbolic steps. All five RTL and zero-delay mapped designs retired the same [10,225 cases](../v44-linux-aarch64/vectors.txt.gz) against [independent results](../v44-linux-aarch64/opt.txt.gz). Yosys and the graph translator are trusted. The abstract control proof does not establish unbounded sequential equivalence of the full RTL.

## SQLite and fmt on Linux AArch64

[Build revision](software/commit.txt) · [Tests](software/ctest.log) · [Sizes and ELF hashes](software/sizes.csv) · [First samples](software/primary.csv) · [Repeat samples](software/repeat.csv)

The V4.2 instrumentation profiles, unchanged client objects and reference signatures are shared across variants. The baseline enables hotinline and hotlayout with both new policies off. The two runs reuse each binary, with one warmup and 30 paired rounds per project per run. Six shuffled Latin squares balance position, using seeds 4501 and 4502. Values are medians of baseline CPU time divided by variant CPU time. Higher than 1 means faster than the baseline.

| Variant | SQLite first | SQLite repeat | fmt first | fmt repeat |
|---|---:|---:|---:|---:|
| Clang 18 PGO | 0.99735 | 0.99714 | 0.95745 | 0.95487 |
| Baseline | 1 | 1 | 1 | 1 |
| Inline affinity | 0.99425 | 1.00296 | 0.99552 | 0.99520 |
| Call chain | 0.99817 | 1.00714 | 0.99851 | 1.00212 |
| Both | 0.98485 | 0.99400 | 0.99930 | 0.99985 |

SQLite gained one inline and followed four layout edges with chains alone or three with both policies. The chain-only run won three of six blocks and then five of six. Its median changed direction. For fmt, the chain policy found no followers and produced identical binaries with and without that switch. Affinity added one inline without changing text size. Neither new policy has a repeatable speedup here. The existing fmt baseline performed well against Clang on this client. This shared host and these two consumers cannot establish general performance.

~~~sh
python3 -B benchmarks/v45/summary.py benchmarks/reference/v45-linux-aarch64/software
docker run --rm --network none --user "$(id -u):$(id -g)" \
  -v "$PWD:/src:ro" veyk-f5:4.19.0 python3 -B /src/tests/feedback/check.py
~~~
