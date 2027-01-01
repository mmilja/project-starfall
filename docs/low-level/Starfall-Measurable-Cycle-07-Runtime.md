# Measurable cycle 07: actual fixed-step frame-budget investigation

## Decision and scope

Continue to prioritize measured responsiveness, but do not infer a production optimization from a small isolated allocation. The exact unqualified C6 cumulative parent is `cd4ebdb2131f147835b5f76fc7245227694b9a7c`, tree `4491f11faa40c552f8752ff7d9e0fafa97edb090`, game tree `9603c620880fcefcf998a6c32e22f8cbf8f869f4`. Matched Godot 4.7.2 stable official `ed1daf0bf`; pack checksum `123f4006f2ce5af053d0114e2c3ebf1f448aa2ab56b44e6721acdc8fcda61909`. Actual exported Normal launch and distinct Retry confirmed revision=20, q=2236, rank=3, Classic, isolated=true, retry=true. No native Windows qualification.

Fresh audit targeted actual continuous frame work, not the previously rejected signature memo, title, wrap, role lookup or backdrop micro-optimizations. Reviewed current physics sequence from WaveDirector admission and movement, shot/contact processing, recovery, feedback and labels, ship motion and fitting timers. Reviewed real enemy/range drawing, including relay/jammer enumeration, shields, arrivals, recovery and local effects. Current hypothesis: continuous game-side GDScript callbacks or repeated range draw allocations might explain sluggishness. The observations below bound that hypothesis on sampled ordinary Normal encounters rather than speculate from source size.

## Method and limitations

Run a production-export diagnostic pilot through actual title → Campaign → Hangar → Launch for all six real Normal routes (the same six pinned current source roots and Q numbers as earlier runtime evidence). The existing capture helper uses the exact generated historical profile and checks source, immutable receipts, root and physical pickup authority. It disables autonomous ship/sortie physics and audio playback for deterministic fixed stepping; the diagnostic pilot explicitly calls the original ship physics, original full sortie physics and original fitting timer methods. Measure each only around its actual invocation (pilot decision workload, trajectory snapshots, diagnostics and entry/return not included). This is **not** a profiler of whole-frame rendering, audio, platform IO, process scheduling, or native game performance. Each route is sampled for 7,200 steps (120 simulated seconds), no constructed/artificial enemies or artificially intensified encounters. This is not a full campaign, boss or Bullet Hell validation.

Second independent process repeats the same source, fixture and trajectory and additionally samples the real `WeaponRange.draw` function from a real Node2D's headless draw callback every 120 steps, once each with Standard and High Contrast presentation on the same frozen scene state, alternating order. Explicit callback counts and before/after source state checks, not estimated draw command counts. This includes actual range presentation preparation and submitted draw calls, but not the entire Sortie draw, physical GPU work or render-thread costs. No style is changed in user profile. The separate probe does not modify actual simulation, and no experimental production code is required. Fixture/current profiles and save bytes checked unchanged, nonbanking return removes each real sortie. Sampled authoritative state hashes include time, run values, pending unlocks, actual actors, pickups, capsules, debit, receipt digest and source signature, sampled once each simulated second.

## Observations

Two independent runs: **86,400 actual fixed steps**, 43,200 each. All six 120-second trajectories match every route's recorded state hash, all root and source receipts, same observed enemy and hostile-shot peaks and wave indices, with unchanged profiles and zero failures. All pilots remain alive at the sample cutoff; neither reaches a boss. The combined timing is the sum of the three method durations, not an engine frame-time measurement. Units are microseconds.

| Sector | Enemy / hostile bolt peaks | Last wave index | Step mean A/B | Step p95 A/B | Step p99 A/B | Step max A/B | Standard / contrast range-draw p95 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| orbital_defense | 9 / 5 | 10 | 182.9 / 195.5 | 348 / 358 | 482 / 493 | 6082 / 49756 | 155 / 135 |
| dead_colony | 8 / 6 | 7 | 260.9 / 224.7 | 454 / 381 | 617 / 494 | 25896 / 3197 | 142 / 134 |
| crimson_nebula | 8 / 6 | 9 | 237.9 / 264.5 | 368 / 429 | 570 / 595 | 21318 / 7575 | 175 / 147 |
| the_hive | 6 / 4 | 12 | 240.8 / 241.0 | 418 / 378 | 564 / 503 | 8481 / 8476 | 145 / 144 |
| event_horizon | 6 / 4 | 11 | 232.4 / 230.7 | 369 / 324 | 544 / 451 | 4635 / 67050 | 121 / 138 |
| final_armada | 8 / 6 | 11 | 261.4 / 289.3 | 425 / 493 | 552 / 662 | 28988 / 34068 | 184 / 171 |

The recorded combined CPU time was 10.198s and 10.410s respectively for 720 simulated seconds per run. Per-step p95 is 0.324–0.493ms and p99 is 0.451–0.662ms across both runs. For context, a 60Hz frame budget is 16.67ms, but these sampled method durations are only part of that budget. The second run records 18 individual steps over 4ms (0.042%), including two adjacent long steps in Event Horizon and Orbital. Whole-route maxima vary materially despite matching state, e.g. Colony 25.896→3.197ms, Horizon 4.635→67.050ms. These tails are real observed elapsed times, but existing instrumentation does not isolate OS scheduling, background contention, engine calls or an individual in-sortie method. Do not ignore the tails, and do not manufacture a deterministic source-level cause. The detailed row evidence includes every second-run >4ms step's zero-based tick, individual method timings and wave index.

The actual range callback paired witness provides 360 identical-state pairs, **720 actual draw callbacks** and identical before/after authority snapshots. Standard total 28.477ms across 360 callbacks; contrast total 26.704ms. Per-route p95 121–184µs Standard and 134–171µs High Contrast; observed single maximum 1.504ms Standard, 0.391ms contrast. These are headless CPU timings of actual range draw calls and do not include the entire render pipeline, boss art, full Sortie warning/projectile drawing, native windows, physical frame scheduling or actual GPU fill/batching. No visual equivalence claim is needed because no production presentation code was changed.

## Decision and next measurement

This sampled steady ordinary game-side work is relatively inexpensive. The actual enemy range draw subset likewise provides little evidence for speculative allocation changes as a path to materially better player responsiveness. Prior standalone signature/entry work and renderer initialization observations remain distinct. The next meaningful measurement is a full native frame trace (including frame pacing and render/GPU workload in dense Bullet Hell and bosses), or profiling specific repeated native transition phases. If repeated tail spikes are found under matched controlled conditions, isolate the exact event and compare the actual source path before changing code. No production edits or gate changes are justified by this diagnostic; do not conclude the user's slowdown is solved.

## Reproduction

Use the existing generated profile fixture from `tools/fixtures/rc7-l42-historical-progression.zip` (`historical-profile.save`, SHA-256 `183aeaf6c3b7c8edd3bbfd0b718fa1324ca622dfab71092e4c4d51277fc5a25b`), set PERF_FIXTURE, and isolate HOME/XDG directories for both processes. Use the existing pack-only exporter and matching engine. The optional CLI harness is not a mandatory test or qualification substitute.

```sh
godot --headless --fixed-fps 60 --main-pack BASE.pck --script tools/rc7_measured_c07_actual_frame_budget.gd
godot --headless --fixed-fps 60 --main-pack BASE.pck --script tools/rc7_measured_c07_actual_frame_budget.gd -- --draw-samples
```

Machine-readable receipt: [Starfall-Measurable-Cycle-07-Runtime-Evidence.json](Starfall-Measurable-Cycle-07-Runtime-Evidence.json). The first run used the same fixed-step measurement/trajectory without the added 4ms tail recording. The finished harness records it in both modes. Raw evidence JSON includes each exact route state hash, source roots/Q, scope statistics and second-run timing arms.
