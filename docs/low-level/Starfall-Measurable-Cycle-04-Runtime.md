# Measurable cycle 04: reject two insufficient cosmetic fast paths

## Scope and evidence status

Exact unqualified cumulative C3 parent `cac2dd6bdae824bb4031c7fc158d66c645e9683d`, tree `a91ba1c3049339a33c0151352a8608098f8e6726`, game tree `51f8d24cda88cee140f92db1a1adc21fe2ca9d77`. Fresh matching fallback pack SHA-256 `1d0258407f733453a708fdb8884da32b3e5c067e465a3296f145f8e7e204c504`, Godot 4.7.2 stable official ed1daf0bf; actual exported Normal launch + distinct retry passed. Cloud workspace reconnect required reacquiring the exact source, engine and profile; no stale measurement used.

Fresh runtime review: menu/entry/Retry residency and previous certified signature evidence, per-frame cosmetic actor-role lookups, backdrop composition/redraw and invariant particle coordinates. Prior rejected signature alternatives are not repeated. Two new candidate comparisons did not justify runtime mutation. No production source, art, gameplay, authority, gates, packaging or Windows release change. Game tree is unchanged.

## 1. Role texture lookup: rejected

Existing `EnemyPresentation.role_hull_by_key` checks role-key admission before the warm dictionary. Diagnostic alternative reverses those checks for already resident art. Both paths use the same finite admitted roles and identical resource path. Replay uses a real historical fixture (SHA-256 `183aeaf6c3b7c8edd3bbfd0b718fa1324ca622dfab71092e4c4d51277fc5a25b`) and opens actual Normal user route selection/Hangar/Launch/Return for six sectors. Observe first 1,200 fixed steps per sector without injecting any actors, applying actual renderer eligibility conditions to visible enemy hulls and arrival traces. This is a source-derived sequence of eligible lookup opportunities, not a counted graphical frame trace.

| Actual route | Eligible calls | Seed suffix | Entry tier | Q |
| --- | ---: | --- | ---: | ---: |
| Orbital | 3,793 | 05dd | 3 | 2,236 |
| Dead Colony | 3,075 | 05de | 6 | 3,648 |
| Crimson | 2,125 | 05df | 8 | 4,654 |
| Hive | 3,670 | 05e0 | 8 | 4,898 |
| Horizon | 1,694 | 05e1 | 9 | 5,559 |
| Armada | 4,240 | 05e2 | 9 | 6,712 |

Total 18,597 opportunities, 11 distinct role keys. All six exact bank roots/source signatures and live receipts verified; fixture, save bytes and in-memory profile unchanged. 78 additional checks across all 24 admitted roles and two unknown inputs verify cold/warm shared resource identity, decoded byte equality, and unknown cache rejection. Exact trace JSON SHA-256 `b99289f9b82373513496c915f90fd3cb1f68a3bd20cb7f3e8f26a15b459b748d`. Each timed arm replays that sequence 30x, 557,910 eligible lookups with equal non-null results.

| Order | Existing path (ms) | Proposed fast path (ms) | Mean change |
| --- | --- | --- | --- |
| A B B A | 250.054 / 249.848 | 293.825 / 298.184 | 18.4% slower |
| B A A B | 281.140 / 274.070 | 325.218 / 290.892 | 11.0% slower |

Negative result: reject; do not modify enemy presentation source.

## 2. Backdrop particle precompute: rejected

A temporary candidate precomputes per-route/extent invariant x-wrap, original base-Y and depth bit. Remaining y-wrap uses identical arithmetic and clock. Under 6 routes, three extents (including fractional), six clock samples (including negative and large), all 48 positions: 5,184 exact Vector2 comparisons, zero mismatches; identical accumulated vector in all timing arms. Isolated 345,600 position calls/arm showed 27.96% and 23.95% CPU reduction across ABBA/BAAB; tempting but not sufficient.

Measure actual `CanvasItem._draw` callback with the same six route detail painters, textures, all 48 stars, and 600 successive moving-background phases per route. Headless rendering did invoke actual callbacks: initial check observed 10/10; both arms had 3,600 complete draw callbacks each.

| Order | Original draw callbacks (ms) | Cached callback (ms) | Mean change |
| --- | --- | --- | --- |
| A B B A | 510.073 / 546.492 | 506.310 / 532.231 | 1.7% faster |
| B A A B | 530.427 / 542.505 | 562.965 / 539.591 | 2.8% slower |

No reproducible improvement across order groups: reject. Actual graphical pixel comparison and native Windows GPU/FPS were not possible in this headless local run; do not infer them from these results. No visual or source changes to qualify.

## Optional diagnostics

Not required CI or production. Use matching exported PCK and isolated HOME/XDG directories with the pinned fixture unpacked from the existing repository test archive. Set PERF_FIXTURE to that file and ROLE_TRACE to a disposable output path for the first script.

```sh
godot --headless --fixed-fps 60 --main-pack /path/ProjectStarfall.pck --script /path/tools/rc7_measured_c04_role_path_benchmark.gd
godot --headless --main-pack /path/ProjectStarfall.pck --script /path/tools/rc7_measured_c04_backdrop_geometry_benchmark.gd
godot --headless --fixed-fps 60 --main-pack /path/ProjectStarfall.pck --script /path/tools/rc7_measured_c04_backdrop_callback_benchmark.gd
```

These measure local CPU callback/sample work only, not Windows startup, user input-to-display latency or human experience. Continue searching for measured meaningful improvements rather than adding speculative caches.
