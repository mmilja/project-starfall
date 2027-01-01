# Measurable cycle 2 runtime: legacy terminal component residency

## Scope and actual cold-path finding

Independent runtime track on cumulative C1 candidate `c9bbfba273de0a6d246beeffec163c80386bb7d9`, tree `fe4c5caa0bff625b323b970417bddeb89f2c39f1`, game `1e70518d0776b8d5fac5f7d94f263caa7a9589a8`. C1 itself is not yet a qualified release. The actual cold title → Campaign → Normal Hangar inventory observed 38 resident art/scene assets at title (44 in Campaign and 52 in Hangar). Seven obsolete component textures across two terminal scripts were present at title despite belonging only to the actual mounted Iron Warden and Foundry Sentinel. They are **not** the six modern flagship textures already deferred in earlier cycles. No additional eager dependency is removed merely because it was in the inventory.

Load these seven exact original imported assets with their owning terminal onready state instead of the eager script dependency; keep the same asset choice, geometry, exposure/tint, art, gameplay and collision behavior for both current and historical branches. Existing modern art remains unchanged. This moves a small load to actual mount and reduces resident art before and after the fight; it is not a reduction in texture resolution or amount of art when mounted. No balance, gameplay rules, source verification, profile authority or required workflow changes.

Local candidate commit `2ee136f2a63b53d1e6dbfc0f9a3a0d9b076891c2`, tested game `b0cd77edb23ec9879541f7b119cb53554e457b9e`, tree `b4c451e8bb860185fb819e74e98929ae8e11865b`. Official matching Godot `4.7.2.stable.official.ed1daf0bf`, headless Linux matching-editor export (not a standalone native Windows EXE). Candidate PCK SHA-256 `c82437c6f5a9d741708b77704eb6497080b35577ab92862ad99d66361e4d8b09`; actual package entry and distinct Retry passed `revision=20 q=2236 rank=3 Classic isolated=true retry=true`. Pinned generated history SHA-256 `183aeaf6c3b7c8edd3bbfd0b718fa1324ca622dfab71092e4c4d51277fc5a25b`.

## Matched real entries and departures

Repeat four actual paired Normal boss-only Lab entries (Orbital and Colony, current and historical), eight runs with alternate arm order, each fresh isolated HOME/data/config/cache. The final baseline is independently exported **exact durable C1 commit** PCK SHA-256 `81d4c942bfd7e02ea8cd72504b3f48c181873d03853925c89cc8c53e557797a4`. First separate full study used an identically sourced exact C1 local tree/game PCK SHA-256 `b960fb6e24e3dd78633e6ae4d6fb2aa5628809d06978d282f05af2a71cb7504b` (local commit `f06d9c7f4af3aeb3e99f7fb51884678fdb5b4d7a` differs only in commit identity). All **180/180** checks in each set passed, and eight independent changed-receipt rejection controls per final pair (32/32) passed. This is actual nonbanking mount, not an isolated invented sprite node or simulated earned progress. Three timed natural phases per arm, exact seed, source/receipt digests, mounted clock, rank, contacts, hp, centers, radii, exposure, movement/phase, and profile/save/fixture bytes match. Current and historical visual branch choices stayed distinct. The scene and terminal weak references retire on actual title return. All seven texture paths, dimensions and decoded RGBA digests match baseline; the all-path sum is 461,344 decoded RGBA bytes.

| Exact durable C1 baseline → candidate | Lower title monitored static bytes | Lower returned-title static bytes | Checks both arms |
| --- | ---: | ---: | ---: |
| Orbital current | 470,147 | 457,135 | 42 |
| Orbital historical | 470,155 | 423,059 | 42 |
| Colony current | 470,147 | 456,543 | 48 |
| Colony historical | 470,155 | 456,551 | 48 |

All title resource counts 453→446; all object counts 2,073→2,059. About 0.448 MiB (~1.03%) lower actual monitored static title memory; the separate same-tree study observed 470,559–470,567 bytes lower title and 400,239–469,131 bytes lower returned title. All seven are absent at title and after entry before mount, only the selected real terminal's two or five are resident at mount, all absent on title return. These are Godot static memory monitors, not total process RSS or GPU VRAM. Existing actual title/settings/accessibility/Hangar residency probe passed 22/22 (original warning/hull/mount asset digests unchanged).

| Original part | Dimensions | Exact decoded RGBA SHA-256 |
| --- | --- | --- |
| plasma_cannon.png | 256×256 | `f8117b722c09e4eb8f3877ef031a8d9c0b6d27c7a4bad3857589d3ac71225272` |
| mount_wreck.svg | 128×128 | `2416b6795dcebfb2605a6a0025c51b100ff964e0cf565204abfb125a84df1dad` |
| closed.svg | 48×48 | `e048925b0954c47e684aa22cdcf4f70e6035e51082539ae656e91c78f7ec1e20` |
| controller.svg | 48×48 | `4e4185246f5f256a31acb3c1ad5171b56fc290ec762111175d000912c94c293f` |
| coil.svg | 48×48 | `f96a2eb6eb9cef259fffec595a6c9865403b8dce7a3ef06c104b04fa57105055` |
| chassis.svg | 200×121 | `e94c99515d89dcd7f5d191a535752cd88695678d0d420aba44687f644c50d7ef` |
| open.svg | 48×48 | `7dc78a63eb436a44307e2d2cb835ce2f10c1533d861591b51f3aeb9bb02ec53b` |

Replay the [actual logs archive](../design/evidence/rc7-measured-c02-legacy-art.zip) with `python tools/verify_rc7_measured_c02_legacy_art.py --evidence <extracted-dir>`. The optional probe `tools/rc7_measured_c02_legacy_art_probe.gd` is run with matching `--headless --fixed-fps 60 --main-pack <PCK> --script <probe> -- <route> [--baseline] [--legacy]` and `PERF_FIXTURE` set to the pinned generated fixture. Record each log as `<route>-<current|legacy>-<b|c>/run.log`, with fresh isolated profile/temp dirs. Neither candidate nor baseline writes other profiles. The optional receipt comparator explicitly distinguishes decoded textures and headless geometry from graphical raster witnesses, rejects changed art, state, residency, missing checks, source, arm identity and unsupported graphical claims. No native raster/Windows performance claim; preserve prior mandatory native asset and source validation before integration.

## Broader observed lifecycle (not a causal speed result)

Existing `run_rc7_lifecycle_benchmark.py --headless --transition-frames` compared same-tree baseline pack `b960fb...` and candidate `c82437...` on actual Normal Orbital and Expert Bullet Hell Final Armada. Both pairs completed real title → Campaign/mode → Hangar → Launch, pause/resume, distinct Retry, both repeated Retry roots, return. Four transitions per arm match complete source/receipt/seed/tier/q identities and profiles. Normal roots `...05dd`/`...2ced` with q2236/rank3; EBH roots `...06a9`/`...2db9` with q9754/rank14. Existing title/sector 120/240-frame monitors run unchanged, title static bytes both modes 479,231 lower and 7 fewer resources; actual preboss sector static bytes both modes 456,523 lower, 7 fewer resources.

| Observed matching-editor diagnostic | Normal B → C | Expert Bullet Hell B → C |
| --- | --- | --- |
| Title creation ms | 106.052 → 111.896 | 126.081 → 99.706 |
| Campaign ready ms | 28.728 → 33.458 | 45.022 → 35.216 |
| Hangar ready ms | 75.613 → 76.052 | 208.291 → 176.582 |
| Actual Launch ready ms | 3335.265 → 3617.022 | 10591.493 → 9591.611 |
| Actual first Retry ms | 2920.425 → 2992.399 | 10473.239 → 9519.426 |
| Return ready ms | 47.346 → 39.995 | 78.868 → 59.687 |
| Title 120-frame p95 ms | 8.472 → 8.509 | 8.446 → 8.531 |
| Early sector 240-frame p95 ms | 9.112 → 9.312 | 9.608 → 9.183 |

Three fresh boot markers each: B 746.4/520.4/786.2 ms, C 550.1/548.5/547.0; populated B 568.4/665.0/581.5, C 632.5/627.6/530.7. Timings are local headless capped 120FPS observations on a shared host with other development work and mixed direction, not a causal startup, launch, render or overall FPS improvement. No physical native <1s claim; actual cold native first pixel and mount draw time still to measure. The exact stable resource saving is independently established.

## Rejected distinct canonical sorting alternative

Runtime source costs remain significant based on prior native diagnostics. Use the CI sibling's stock independently rederived exact C1 48-root graph corpus on the exact durable baseline PCK. Generator SHA `6e7a98a7d90f5cc04f4ed5cb84017ba942b1deda9a7190c8368773376aaa1b74`, index SHA `3530befb8727350f9e32ae0c9ff7ca783b33da87df36b7db1a560bf90ec663d3` from independent proof. Decode 16 authentic Orbital/Armada roots with each real digest; original generic byte snapshot and current explicit schema snapshot match all indexed manifest signatures. Evaluate whole graph, dynamic, encounter, receipts, strategy, encounter, receipts, and density with encounter/receipts when present. New diagnostic-only variant: traverse `Sig._facts(value,true)` recursively, construct plain dictionary copies by lexical `str(key)` sort (preserving all key types and current values), preserve array order and leaves, then `JSON.stringify(...,"",false)`. Compare raw bytes/digest to existing native sorted JSON; if exact, time complete facts/sort/JSON/SHA alternately B/C/C/B. No change to authority or historical snapshot path.

Of 136 scopes, **56 fail raw exact byte parity** and are rejected outright (first genuine root `...070d`, both have 2,122,103 characters but differ in ordering). 80 exact scopes over 320 measured calls (9,085,500 canonical bytes one pass) still take 1,731,061 vs 870,687 µs aggregate (~98.8% slower). Baseline-first 436,891 vs 867,112 µs, reverse 433,796 vs 863,949 µs. The alternative is conclusively rejected; production signature, exact live proof, graph, aliases, topology, verification and all required CI stay untouched. Do not retry this manual lexical sort as an acceleration. The source optimization remains a research target, not achieved this cycle.
