# V5.1, F11 and H4.1 on Linux AArch64

[Protocol](../../v51/README.md) · [Docker](../../../docker/README.md) · [Design](../../../docs/v5.1.md) · [Audit](../../v51/replay.py)

## What was measured

The native lab used logical CPU 8 under Docker. Other host work was possible. CPU affinity does not guarantee exclusive hardware. All speedups divide the linked baseline CPU time by the candidate CPU time. Values above one favor the candidate. A/A runs the same baseline on both sides. The intervals are 95% block bootstrap estimates. Keep policies disabled by default unless the primary and confirmation sets both pass the repeatability check and the paired trials and controls support the gain.

The [pilot](pilot/sizes.csv) found no nested sites with the initial size filter and direct call instrumentation. Its profiles precede invoke support. The final [SQLite profile](software/sqlite.edges) distinguishes the two parameter bindings. The [fmt profile](software/fmt.edges) records the formatting invoke 25,000 times. The [site log](software/sites.jsonl) counts actual transformations. Nested inlining adds 1,088 text bytes for aggregate SQLite and 5,248 for ordinary fmt. [Builds](software/sizes.csv) include executable hashes.

## Balanced sets

The first set completed before a bad confirmation symlink stopped the script. It is retained separately. After repairing the path, both planned sets reran from the same binaries. Each set contains three runs of thirty rounds plus warmups. The first and primary sets reuse the same order seeds. Only ordinary fmt with nested inlining passed the primary consistency test. Its confirmation interval includes one.

| Project | Set | Specialize | Nested | Both |
|---|---|---:|---:|---:|
| sqlite | [first](first/summary.json) | 0.9938 | 1.0068 | 1.0048 |
| fmt | [first](first/summary.json) | 0.9913 | 1.0126 | 1.0071 |
| sqlite | [software](software/summary.json) | 0.9925 | 1.0011 | 0.9890 |
| fmt | [software](software/summary.json) | 1.0087 | 1.0198 | 1.0175 |
| sqlite | [confirmation](confirmation/summary.json) | 1.0119 | 1.0050 | 1.0248 |
| fmt | [confirmation](confirmation/summary.json) | 0.9937 | 1.0018 | 1.0047 |

## Paired trials

Each cell shows the median over 48 ABBA or BAAB blocks and its interval. The second order changes the shuffle seed without rebuilding. The alternate clients read individual rows or use decimal padding. All four directories include raw CPU samples. Timing conclusions apply only to these inputs and binaries.

| Workload | Order | A/A | Specialize | Nested | Both |
|---|---|---:|---:|---:|---:|
| sqlite aggregate | [4820](software/pairs.json) | 1.0283 [1.0042, 1.0485] | 1.0058 [0.9735, 1.0287] | 1.0068 [0.9784, 1.0283] | 1.0166 [0.9912, 1.0277] |
| fmt ordinary | [4820](software/pairs.json) | 1.0042 [0.9828, 1.0227] | 0.9972 [0.9808, 1.0120] | 1.0149 [1.0028, 1.0274] | 1.0036 [0.9936, 1.0182] |
| sqlite aggregate | [5107](recheck-software/pairs.json) | 1.0290 [0.9541, 1.0708] | 1.0047 [0.9360, 1.0981] | 1.0132 [0.9770, 1.1115] | 0.9912 [0.9241, 1.0917] |
| fmt ordinary | [5107](recheck-software/pairs.json) | 0.9951 [0.9433, 1.0411] | 1.0284 [0.9652, 1.0624] | 1.0268 [0.9647, 1.0799] | 0.9682 [0.9434, 1.0351] |
| sqlite rows | [4820](alternate/pairs.json) | 0.9969 [0.9880, 1.0121] | 1.0144 [0.9901, 1.0233] | 1.0155 [1.0009, 1.0352] | 1.0014 [0.9834, 1.0360] |
| fmt padded | [4820](alternate/pairs.json) | 1.0103 [0.9988, 1.0190] | 0.9890 [0.9780, 1.0102] | 1.0245 [1.0069, 1.0422] | 1.0127 [1.0040, 1.0268] |
| sqlite rows | [5107](recheck-alternate/pairs.json) | 1.0040 [0.9654, 1.0440] | 1.0372 [0.9771, 1.0774] | 1.0156 [0.9751, 1.0591] | 1.0152 [0.9844, 1.0750] |
| fmt padded | [5107](recheck-alternate/pairs.json) | 1.0256 [1.0034, 1.0589] | 1.0007 [0.9732, 1.0376] | 1.0207 [0.9949, 1.0667] | 1.0298 [0.9913, 1.0605] |

The A/A interval excludes one for aggregate SQLite in the first order and padded fmt in the second order. The ordinary fmt nested result is positive in that order, with a wider interval spanning one in the second. No policy cleared the complete promotion criteria.

## Formal and physical evidence

Each [narrow](narrow) and [full](full) directory contains four self-contained Lean certificates, the extracted C++ graph, DSLX, both XLS IRs, generated Verilog and SAT evidence. The [cell model](../../v51/cells.v) is pinned separately. See its [license and conversion notes](../../v51/README.md).

The original [H4 filter archive](../v50-linux-aarch64/narrow/filter) supplies the proven pipeline RTL, mapped and routed Verilog and physical measurements. This run adds six ABC equivalence checks over three implementations and retains the [selection](cec/selection.json). Replay regenerates the state transition systems and exercises clock and D-input mutations. The [50-bit](cec/p0000/equivalence.json), [77-bit](cec/p0002/equivalence.json) and [103-bit](cec/p0014/equivalence.json) manifests bind the AIG inputs, output order, register mapping and proof logs. The selected schedule is p0002.

[Image identities](images.txt), [offline image archive hashes](images.sha256), [native packages](packages.tsv) and [CTest results](ctest.log) preserve the environment. The Docker archives stay outside the repository.
