# V5.0, F10 and H4.0 reference run

[Design notes](../../../docs/v5.0.md) · [Docker guide](../../../docker/README.md) · [Offline replay](../../v50/replay.py)

## Signed arithmetic

The [full](full) and [narrow](narrow) trees contain four extracted C++ graphs each. Each directory preserves the source, node widths and ranges, DSLX, raw and optimized XLS IRs, standalone Lean file, Verilog, SAT miter, results and proof hashes. Gzip preserves the original bytes of larger files. The [shared difference example](narrow/filter/Dag.lean) shows both the integer range argument and the separate bit-vector comparisons. Lean checks the ranges with the standard axioms. The equivalence proof also trusts native Boolean reduction.

## Physical exploration

The [filter](narrow/filter) folder contains [20 trials](narrow/filter/trials.json) with 484 induction checks and [three finalists](narrow/filter/selection.json) routed in IHP SG13G2. Replay reconstructs each schedule and SMT query. Use `--z3` to solve again and `--lean` to recheck arithmetic and combinational RTL. CI regenerates proofs and reruns SMT checks. The reference physical reports come from local OpenROAD runs.

| Candidate | Cycles | Area µm² | Minimum MHz | Maximum mW | Worst setup ns | Decision |
|---|---:|---:|---:|---:|---:|---|
| p0000 | 2 | 10460 | 114.85 | 1.2012 | −0.70735 | Rejected |
| p0002 | 3 | 12935 | 141.77 | 1.9147 | 0.94652 | Selected |
| p0014 | 4 | 14876 | 176.23 | 2.2846 | 2.32554 | Eligible |

All three layouts use nominal extracted interconnect and three Liberty corners. Vectorless power assumes a common 125 MHz clock. The minimum frequency estimate and maximum power can occur at different corners. The selected design has 77 register bits, a one-cycle initiation interval and positive hold slack. The gate and routed netlists passed simulation. Formal sequential equivalence covers the scheduled RTL.

## Linux AArch64 cross-module measurements

[Protocol and instructions](../../v50/README.md). Ratios divide linked baseline CPU time by candidate time. The same-binary control is labeled base. The two sets show medians of position-balanced blocks. Paired results show 48 alternating ABBA and BAAB blocks with 95% bootstrap intervals and win counts. Raw CSVs include a separate-compilation control. All policy variants returned the expected client signatures.

* [Pilot](pilot/sizes.csv) records the initial exclusion of the fmt exception-handling callee.
* [Initial](initial/software) uses no extra cost filter. SQLite inlines five sites. The separate fmt inline trial has a positive paired interval.
* [Concurrent](concurrent/software) adds the cost filter, reducing SQLite growth from 1648 to 128 bytes. Physical jobs were active. The SQLite same-binary median fell to 0.9329, so timing variation can exceed the observed policy changes.
* [Retest](retest/software) reuses the same ten executables after this project's physical jobs finished. The Docker host is shared. No policy passed the full repeatability criteria in both sets.
* [Alternate](alternate) trains and measures a row-at-a-time query and a padded decimal format. All paired policy intervals include parity.

Neither library has a demonstrated stable improvement across these workloads. The new driver policies remain opt-in.

| Project | Trial | Policy | Set 1 | Set 2 | Paired | Interval | Wins |
|---|---|---|---:|---:|---:|---|---:|
| sqlite | initial | base | 1.0000 | 1.0000 | 1.0018 | 0.9757 to 1.0259 | 24 |
| sqlite | initial | edges | 0.9763 | 0.9950 | 0.9906 | 0.9713 to 1.0071 | 21 |
| sqlite | initial | layout | 0.9937 | 1.0025 | 0.9759 | 0.9515 to 1.0044 | 19 |
| sqlite | initial | both | 0.9745 | 0.9887 | 1.0035 | 0.9877 to 1.0300 | 26 |
| sqlite | concurrent | base | 1.0000 | 1.0000 | 0.9329 | 0.9141 to 1.0038 | 18 |
| sqlite | concurrent | edges | 1.0058 | 1.0217 | 0.9462 | 0.8646 to 1.0424 | 20 |
| sqlite | concurrent | layout | 1.0210 | 1.0014 | 0.9809 | 0.9217 to 1.0334 | 22 |
| sqlite | concurrent | both | 1.0166 | 1.0079 | 0.9799 | 0.9260 to 1.1005 | 21 |
| sqlite | retest | base | 1.0000 | 1.0000 | 1.0497 | 0.9658 to 1.1373 | 29 |
| sqlite | retest | edges | 1.0062 | 1.0239 | 0.9877 | 0.9305 to 1.0453 | 23 |
| sqlite | retest | layout | 0.9666 | 1.0211 | 0.9722 | 0.9340 to 1.0152 | 19 |
| sqlite | retest | both | 1.0038 | 1.0103 | 0.9803 | 0.9475 to 1.0320 | 22 |
| sqlite | alternate | base | – | – | 0.9753 | 0.8752 to 1.1152 | 24 |
| sqlite | alternate | edges | – | – | 1.0098 | 0.8714 to 1.0984 | 25 |
| sqlite | alternate | layout | – | – | 0.9845 | 0.9256 to 1.1034 | 23 |
| sqlite | alternate | both | – | – | 1.0104 | 0.9276 to 1.1195 | 24 |
| fmt | initial | base | 1.0000 | 1.0000 | 1.0029 | 0.9851 to 1.0217 | 26 |
| fmt | initial | edges | 1.0275 | 1.0362 | 1.0202 | 1.0070 to 1.0431 | 33 |
| fmt | initial | layout | 1.0029 | 1.0091 | 1.0140 | 0.9966 to 1.0282 | 30 |
| fmt | initial | both | 1.0156 | 1.0194 | 1.0080 | 0.9881 to 1.0192 | 25 |
| fmt | concurrent | base | 1.0000 | 1.0000 | 1.0207 | 0.9836 to 1.0721 | 27 |
| fmt | concurrent | edges | 1.0032 | 1.0261 | 1.0325 | 0.9937 to 1.1118 | 29 |
| fmt | concurrent | layout | 0.9980 | 1.0105 | 0.9394 | 0.9061 to 1.0176 | 20 |
| fmt | concurrent | both | 0.9960 | 1.0153 | 0.9854 | 0.9505 to 1.0692 | 21 |
| fmt | retest | base | 1.0000 | 1.0000 | 1.0087 | 0.9751 to 1.0559 | 25 |
| fmt | retest | edges | 1.0658 | 0.9816 | 1.0299 | 0.9633 to 1.0731 | 28 |
| fmt | retest | layout | 1.0170 | 0.9803 | 1.0140 | 0.9599 to 1.0558 | 25 |
| fmt | retest | both | 1.0397 | 0.9927 | 0.9801 | 0.9507 to 1.0133 | 20 |
| fmt | alternate | base | – | – | 1.0392 | 0.9618 to 1.0810 | 28 |
| fmt | alternate | edges | – | – | 0.9819 | 0.9322 to 1.0419 | 23 |
| fmt | alternate | layout | – | – | 1.0451 | 0.9775 to 1.1149 | 27 |
| fmt | alternate | both | – | – | 0.9986 | 0.9460 to 1.0443 | 24 |

[Image IDs](images.txt), [local archive checksums](images.sha256), [packages](packages.tsv) and [CTest log](ctest.log) identify the native toolchain and test environment. Docker layers stay in the local build directory.
