# RC7 certified source packaging integration

The approved native Windows candidate package must generate the 48 exact
certified campaign source graphs for its own committed source and exact Godot
4.7.2 build. The optional `--pack-only` diagnostic path keeps its prior behavior
unless `--certified-pack` is explicitly supplied. This is not a reduction in
required independent source, native, asset provenance, or full-release checks.

## Build sequence

1. Extract the committed `HEAD:game` tree into an empty temporary stage, set the
   isolated cyclic candidate identity, and import/export a base PCK without the
   certified feature or any certified graph data. Native builds use the release
   export mode for both base and final PCK; the interim EXE is temporary. Use the actual committed
   generator script. The packaging tools must match committed contents. The existing
   narrowly scoped staged-import recovery remains in effect.
2. Start six independent route shards, one per current sector, with isolated
   generated profiles, independent engine processes, and new graph directories.
   `--certified-workers 1..6` controls parallelism (default 2); each shard must
   independently derive and verify its eight exact roots and verify its decoded
   graph. No previous generation, approval, or artifact is reused. Keep these
   steps in the full native/package path, not in unrelated menu-only diagnostics.
3. Independently parse the committed cyclic bank in Python. Require exactly two
   roots for each sector/director pair, 48 globally unique roots, exact source
   signature and receipt Q, expected mode and recipe, exact SHA-derived enemy
   and recovery seeds, exact codec, path, byte size and payload SHA-256. Require
   one completion and timing receipt per expected root and no missing, duplicate,
   unknown or stale files. Do not copy any failed shard into the stage.
4. Copy only those 48 checked graph bytes into `res://rc/certified_sources/`.
   Write a deterministic, sorted `index.json` binding full commit/root/game tree,
   exact engine/features, bank DATA SHA, source bank SHA, generator SHA, base PCK
   SHA, and per-source content, receipt, topology and graph digests. Enemy and
   recovery seeds are decimal strings so JSON parsing cannot lose 60-bit
   precision. Timing evidence remains detached rather than introducing unstable
   completion order/wall time into the runtime index.
5. Bind the staged project settings (`starfall_certified/index_sha256`, `commit`,
   `tree`, `game_tree`, `engine`, `bank_sha256`, `feature`, `schema`, `codec`,
   `pressure_revision`) to the generated index SHA and exact source identity.
   Add the cyclic certified feature and explicit raw graph/index export filters.
6. Export final PCK/EXE. Independently parse the **actual final PCK**, checking
   precisely 49 certificate payloads (all 48 graph files and the index), exact
   sizes, SHA-256 and exact canonical index bytes. Compare the complete prior
   generator PCK path/payload set to the final PCK: all prior program and resource
   data, remaps, and import metadata must be byte-identical except
   `project.binary` (the intentionally changed bound settings and features).
   No unexpected differences are allowed. In a separate disposable
   profile, the matching Godot engine checks the actual exported feature flags,
   bound project settings and packed index digest. Then run the existing actual
   extracted native entry checks and existing full qualification.
7. Write detached `Build.json` with the **actual final PCK SHA-256** (and native
   EXE SHA-256 where required), generation/source binding, root count, timing,
   graph byte count, verified payload count and actual export binding status.
   The PCK hash is not embedded in itself. Detached diagnostic JSON and logs
   contain only proof/timing metadata; the intermediate PCK/graph folders are
   temporary. No new public release is authorized by this build step.

## Interpreting matched package comparisons

The strict base-to-final payload comparison in step 6 is an exact same-stage check. Independently importing the same source into a fresh stage can generate different scene-local node IDs. Cycle 2's preparatory matching-engine audit (source `4a87ae86a04e05f486d9c02f7431a9eb97d4a413`) found 72 scene payloads and 376 engine-read `PackedScene._bundled.node_ids` values that varied between unchanged cold exports. Every other scene byte matched; same-stage A/A and rollback exports were byte-identical. See the [integrated cycle register](Starfall-25-Integrated-Cycle-Register.md).

Do not treat that cold-export variation as permission to normalize or ignore differences in step 6. A separate cross-build maintenance comparison must demonstrate actual generated-field scope (or use matched same-stage A/B/A evidence), keep both raw identities, and retain every independent source, package and native verification requirement.

## Failure policy and trust boundary

A native package must fail if any required independent generation, source
identity, graph, raw export, binding or actual-entry verification fails. It must
not produce a package that silently lacks the promised certification. At
runtime, only the artifact authenticated by the bound index and exact source
identity may use prebuilt source expectations; mismatch must use the existing
independently verified compiler path. Build identity is tied to the reviewed
commit and final PCK/EXE digests; this is not a digital signature against a
maliciously replaced whole package.

The generator/proof runtime never uses user profile files. Its one-time native
build cost is measurable from six per-route log files and detached
`certified-source-proof.json`. The index is identical for the same source payloads
regardless of worker completion order. Unrelated pack-only benchmarks need not
repeat all 48 proof generations. The native entry smoke, full campaign, source
qualification and generated-only asset provenance rules are retained.

## Automated checks

`python -m unittest discover -s tools -p test_rc7_certified_sources_package.py -v`
checks exact seed derivation, completeness, duplicate/malformed/missing/stale
receipts, graph digest/size rejection, deterministic output across serial and
parallel fixtures, and final-pack verification. Synthetic payloads used by
these unit tests are not source graphs, never used for gameplay, and are not
qualification evidence. The actual all-48 graph generation and independent
round-trip checks remain required as part of package creation.
