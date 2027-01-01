# Measurable cycle 10 — native certified-entry evidence

Status: locally verified preparation against C9 unqualified cumulative parent
`334c6a0d1e10fd8cab1910d7b96d60da5b978bc8` (tree
`9d7e044e2647fda3c07a532705311cd3ff538641`, game
`d9e7211fc23a9e1ba411221d01476455a02081af`). No workflow scheduling or
gameplay changes, no new hosted jobs, and no new native performance claim.

## Actual independent artifact replay

Both downloaded, authorized CI evidence archives have verified original
SHA-256 and 43 log/numeric members each. They contain no executable or game
pack. All members' strong hashes, the index reconstruction and marker
projections are in [the receipt directory](../design/evidence/rc7-measurable-c10-ci).
The exact historical Build identities are:

| PR | Workflow run/artifact ID | Commit | Tree | ZIP SHA-256 |
| --- | --- | --- | --- | --- |
| #602 | 53071566211 / 18373323823 | `79a76fc1ab0455929116027d6bb440d5f0467613` | `dbb0ed30c8282a134f123bf0d2b68e3131c62cd9` | `550fbeb63b4f24d65bd8cde4df144b2227f68689ef6ebcf273f201357d2e6666` |
| #603 | 53074170768 / 18374734589 | `a8bea87103d4b988209cc147e8fa5251232284ad` | `e00cecfc0103eeb55db2062ee981a2829b2c3995` | `9e65151c8b8a0568b03aaf4e9df4c1ed14e8fde71512c0380ee1727b8e1e7e79` |

Both game trees are `9603c620880fcefcf998a6c32e22f8cbf8f869f4`. Replay
validated all 96 actual generator rows, the original exact canonical
per-build index hashes, 48 roots and 1,769,608 graph bytes per build, all
previous phase-report fields, source/binding markers, 16 actual graphical
process-result/raw-log pairs, 64 actual transition rows and 18 native
boot logs. Canonical index rows agree across the two builds
(`56654bc73fdc9650c9bf06527fca657acbfc51f36ec1ad4717e3d2a2d65495a5`).
The source authority uses the committed bank and accepted exact LF/CRLF
identity; the prior game tree is not silently relabelled as C9.

## Critical-path diagnosis

These are separate hosted observations on identical game/engine and index
rows, not matched runner performance or causal speedup:

| Observed seconds (unless stated) | #602 | #603 |
| --- | ---: | ---: |
| Root generation | 240.906 | 382.859 |
| Decoded-check sum | 130.156 | 211.900 |
| Original-check sum | 78.376 | 125.924 |
| Strategy-compile sum | 96.316 | 156.501 |
| Route residual outside root parent spans | 23.248 | 35.004 |
| Actual graphical transition elapsed sum (32) | 123.479 | 196.869 |
| Fresh graphical boot median (ms) | 3453 | 5329 |
| Populated graphical boot median (ms) | 3421 | 5297 |

Nested phase sums overlap; they are not added into a wall-clock total.
All major generation phases change by roughly 60%, suggesting broad
runner variation rather than an isolated new regression. The headless
boot median remains unavailable in both artifacts because not every
readiness observation was live. No claim is made about physical player
hardware or a sub-second launch.

## Verified changes

The required native entry runner now binds each result to the exact
committed source root, Q and signature rather than pair equality alone,
and checks the exact raw result/source/frame markers. The generic
lifecycle verifier checks strict typed identities, finite frame/callback
statistics, coherent elapsed partition and acknowledgement sequence,
strict profile flags and consistency of top-level summary values with the
actual transition rows. Strict JSON rejects duplicate keys. Actual four
modes, two variants, four transitions per process, all source/rank/receipt,
ordinary-profile and raw result checks remain. No worker/sampling change.

The [actual counterexamples](../design/evidence/rc7-measurable-c10-ci/PR603-Actual-Transition-Controls.json)
are 17 independently mutated receipt controls against the same observed
#603 rows and logs. Exact old predicate accepted them; the strengthened
checks reject them. This is detached malformed-evidence proof, not an
allegation that the real prior gameplay run skipped any check.

On current exact C9 fallback isolated export (matching Godot
4.7.2-stable engine, SHA-256
`daa5b0be8e9784980a33e421ec17f2f9f582deeb5c3be8710d9ae7be6410f968`),
all four Final Armada mode processes completed their actual four
headless lifecycle transitions. All 16 current source, rank, receipt,
profile and frame checks passed. The pinned real fixture and isolated
save identity are recorded in the local receipt; two diagnostic workers
were used only locally, not proposed as hosted scheduling. This is not a
fresh current certified native graphical replay.

Focused units: five new actual-receipt tests, 21 existing certificate
tests, and the complete fast-selector self-test (9538 label comparisons,
9 positive and 5 negative exact certificate paths). No failures.
Previous historical archives and the current exact local fallback
receipt satisfy stronger validators. Full exact candidate native
Windows CI remains mandatory before integration qualification.

## Offline replay commands

Download evidence archives through the authorized GitHub Actions artifact
access for the recorded IDs. No credential, signed URL or archive
executable is needed in the repository. From repository root:

```sh
python tools/rc7_measured_c10_certified_artifact_replay.py /path/to/rc7-certified-entry-602-evidence.zip --sha 550fbeb63b4f24d65bd8cde4df144b2227f68689ef6ebcf273f201357d2e6666 --commit 79a76fc1ab0455929116027d6bb440d5f0467613 --tree dbb0ed30c8282a134f123bf0d2b68e3131c62cd9 --game-tree 9603c620880fcefcf998a6c32e22f8cbf8f869f4 --output /tmp/pr602-replay.json --markers-output /tmp/pr602-markers.json
python tools/rc7_measured_c10_certified_artifact_replay.py /path/to/rc7-certified-entry-603-evidence.zip --sha 9e65151c8b8a0568b03aaf4e9df4c1ed14e8fde71512c0380ee1727b8e1e7e79 --commit a8bea87103d4b988209cc147e8fa5251232284ad --tree e00cecfc0103eeb55db2062ee981a2829b2c3995 --game-tree 9603c620880fcefcf998a6c32e22f8cbf8f869f4 --output /tmp/pr603-replay.json --markers-output /tmp/pr603-markers.json
python -m unittest discover -s tools -p 'test_rc7_transition_evidence.py'
python -m unittest discover -s tools -p 'test_rc7_cert*.py'
python tools/ci_fast_checks.py --self-test
```

The optional artifact replay validates recorded evidence and reconstructs
the index; it cannot re-certify omitted game-pack bytes, re-observe
historical process scheduling, or replace the actual mandatory native gate.
