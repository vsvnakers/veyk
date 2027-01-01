# V4.8, F8 and H3.4 reference data

[Reproduce the experiments](../../../docker/README.md) · [Design notes](../../../docs/v4.8.md) · [Audit script](../../v48/replay.py)

## Signed MAC and transaction timing

The [16-bit](mac16) and [17-bit](mac17) experiments start at DSLX. Both multiply signed 8-bit operands and add a signed 16-bit accumulator. The narrow result wraps in two's complement. The wider result is exact. In each directory, run the standalone files with Lean 4.19.0.

~~~sh
lean -DwarningAsError=true Signed.lean
lean -DwarningAsError=true Timing.lean
~~~

The first certificate compares raw and optimized XLS expressions with a model of the combinational Yosys graph. The second proves the history invariant, stall, reset, delivery and register-model refinement. The translation to Lean is trusted. The actual pipeline uses a separate Yosys and Z3 induction check with reset and unconstrained backpressure. Each directory contains four candidates. The digit after s counts arithmetic stages. The digit after i indicates whether the data enable is separate.

## Physical selection

[The 16-bit selection](mac16/selection.json) uses IHP SG13G2. All four candidates ran through mapping, placement, CTS, detailed routing and extraction. Each uses the same routed design and SPEF at its slow, typical and fast Liberty corners. This variation covers cell libraries only. Reports include setup and hold slack, a minimum-period estimate including IO, and vectorless power at 125 MHz. Power assumes 0.10 input transitions per cycle, 50% duty and inactive reset. It is an estimate at the reference frequency.

The default choice is s1i1 with 9388 µm², 1.0613 mW worst-case estimated power and 167.77 MHz minimum estimated frequency. A 175 MHz floor selects s2i0. Adding a 1.2 mW reference power cap leaves no feasible choice. The 17-bit experiment stops after RTL verification.

The empty DRC reports record zero reported violations. Mapped and routed simulations use zero-delay Liberty models. Hashes refer to uncompressed bytes. Run `python3 -B benchmarks/v48/replay.py` from the repository root to regenerate schedules, certificate sources, SMT queries, corner choices and CPU summaries. Add `--lean --z3` in the graph container to recheck the theorems and queries.

## Compiler experiments

The [pilot](pilot/sizes.csv) required at least 4096 estimated site executions and changed no calls. The final policy ranks live sites by callee profile and size. See the [actual callers](software/sites.jsonl), [ELF hashes](software/sizes.csv), [first set](software/summary.json), [second set](confirmation/summary.json) and [additional pairs](software/pairs.json).

The reference is Veyk hotinline and hotlayout with inline-revisit enabled. Measurements use Linux AArch64, guest CPU 8 and the frozen training profiles. Seeds 4801–4803 and 4811–4813 each give a warmup and six balanced blocks of five rounds. The supplemental trial uses 48 alternating ABBA and BAAB blocks per policy with a same-binary control. Ratios divide baseline CPU time by candidate CPU time. Neither new policy established reliable speedups. The supplemental trial flagged regressions for SQLite with both enabled and fmt with scratch inlining.

[Tool images](images.txt), [offline archive checksums](images.sha256), [compiler image](software/images.txt), [packages](software/packages.tsv), [compiler commit](software/commit.txt) and [test results](software/ctest.log) identify the environment. Docker image archives stay outside Git.
