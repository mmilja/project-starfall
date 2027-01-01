# Measurable cycle 08: real dense Final Armada and boss frame-budget evidence

## Decision and scope

Continue the C7 fixed-step investigation on the exact unqualified C7 integrated parent `6a341e8b70974b12c8392befec3a07606a1e1c79` (tree `c04395aee40274bdbcb688a2b894726fc4b133e3`, game tree `9603c620880fcefcf998a6c32e22f8cbf8f869f4`). Exact matching Godot engine 4.7.2 stable official `ed1daf0bf`, local pack SHA-256 `de133578c60408ec80b037976e8c783007582dc90861c58636d465ffb2a24bea`. Actual exported Normal launch and distinct Retry verified revision 20, Q 2236, rank 3, Classic, isolated=true, retry=true. No native Windows qualification, game release or human balance claim.

C7 ordinary Normal timings did not establish a sustained CPU bottleneck. This cycle deliberately follows with actual late Bullet Hell and Expert Bullet Hell traffic, authentic separate final-boss practice fixtures, primary projectile and enemy/range drawing, and a self-only scheduler-accounting diagnostic to determine whether observed elapsed tails are attributable at this instrumentation's resolution. It does not substitute cosmetic reductions or disable required presentation, collision, receipts or source checks.

## Workload and exact-source method

Actual current title → Campaign → matching mode tab → Final Armada replay → fitting → launch, using the existing immutable generated historical profile fixture. Correct mode-specific replay names were verified. One preliminary selector mistake attempted the other tab's button and was rejected by the ordinary enabled/visible guard; the run is excluded from successful complete-pair claims. No eligibility bypass or extra unlock. Both actual modes are admitted physical campaign sources whose encounter and immutable budget receipts match their source and exact bank root. They both reach the end of the 14,400-tick (240 simulated seconds) observation horizon without encountering the terminal. **These are full dense mode route prefixes, not boss clears or complete sectors.** No injected enemies or increased pressure.

For the additional boss study, use the existing public-in-game nonbanking Test Lab's authored current boss-only mount API, the same Normal/Expert rank fixture approach used by the prior flagship-art diagnostic. The separate authored Normal and Expert Final Armada boss source mounts naturally, with the original warning and original fixture. Exact deterministic diagnostic seed, encounter and receipt digests and actual visible mounted terminal path checked. No full Bullet Hell boss-pressure claim: the boss-only Lab source is intentionally distinct. Normal sampled for 3,600 steps (60 simulated seconds, 3,480 terminal steps); Expert completed the sample at 633 steps (10.55 seconds, 513 terminal steps) upon its actual terminal outcome. Both remained alive at sample end, and no campaign rewards are banked. The diagnostic pilot is the same held-fire and physical movement pilot as C7; neither artificial damage nor direct state edits.

The existing actual capture helper disables autonomous ship/sortie physics and audio playback for deterministic fixed stepping. The optional harness times three actual methods (ship physics, full sortie physics, fitting timers). Pilot computation is outside measured method duration; a fixed-step elapsed duration is not a native frame time. Every two simulated seconds, keep the full actual source-owned sampled state: ship/run values, actor IDs/serials/positions/health, friendly and hostile trajectories with source IDs/serials/anchors, recovery pickup and pending facts, real boss parts and exposure, immutable receipt digest and settled debit. Raw per-route state digests are retained, no post-hoc identity normalization. All admitted route profiles and original generated fixture/save bytes unchanged. The nonbanking Lab profile and save are separately protected. All sampled exact source facts and route digests match across successful arms.

The second successful arm calls the exact original `WeaponRange.draw` and primary `_cannon.draw` from a real Node2D's headless draw callback at the same frozen game state; alternates Standard and High Contrast order and checks both actual callback counts and exact before/after state. No changes to player settings or game render code. This measures actual CPU preparation and draw submission for these two subsets only, not GPU, full hostile/boss rendering, compositor or native frame pacing.

## Results: three independent successful exact trajectories

Each four-workload arm contains 33,033 real fixed steps: **99,099 matched steps in total**, with all four sampled-state SHA-256 digests and complete source results equal in all three processes. Zero failures; profiles unchanged. Both dense route prefixes reached 47 simultaneous friendly+hostile projectiles (not all individual peak counts co-occur).

| Actual workload | Enemy / friendly / hostile peaks | Steps | Step p95 baseline / draw / scheduler (µs) | Step p99 baseline / draw / scheduler (µs) | Step max baseline / draw / scheduler (µs) |
| --- | ---: | ---: | ---: | ---: | ---: |
| BulletCampaign | 9 / 42 / 6 | 14400 | 494 / 487 / 452 | 728 / 628 / 686 | 28288 / 5991 / 3908 |
| ExpertBulletCampaign | 10 / 42 / 8 | 14400 | 503 / 490 / 530 | 897 / 661 / 847 | 41412 / 4000 / 33475 |
| Normal boss-only Lab | 0 / 41 / 1 | 3600 | 4230 / 286 / 309 | 4482 / 465 / 432 | 58021 / 11090 / 5152 |
| Expert boss-only Lab | 0 / 42 / 4 | 633 | 4245 / 300 / 319 | 6360 / 452 / 476 | 16723 / 5952 / 5729 |

No persistent ~4ms boss cost is established: the baseline Normal and Expert boss p95 is 4.230/4.245ms, while the two exact repeats are approximately 0.286–0.319ms. Both dense prefixes' p95 remains 0.452–0.530ms. Timing variability is material despite identical trajectory evidence; avoid attributing the large outliers to a code path on a single elapsed observation.

| Actual workload | Frozen pairs | Range draw p95 Standard / Contrast (µs) | Primary draw p95 Standard / Contrast (µs) |
| --- | ---: | ---: | ---: |
| BulletCampaign | 120 | 171 / 177 | 230 / 238 |
| ExpertBulletCampaign | 120 | 204 / 222 | 197 / 199 |
| Normal boss-only Lab | 30 | 13 / 20 | 184 / 187 |
| Expert boss-only Lab | 5 | 12 / 14 | 184 / 150 |

275 paired actual callbacks (550 callbacks, 1,100 measured original range/primary calls) with exact same-state parity. Range/primary callback p95 stays below 0.24ms. Boss-only range draw contains no ordinary enemy actors; neither its low range draw time nor the primary draw time includes the actual boss sprite/warning draw itself. A few isolated elapsed callback maxima are higher, including 14.740ms range draw and 6.142ms primary draw in the first dense workload. No GPU or pixel-parity claim; no render mutation proposed.

## Tail investigation: actual repeated event vs coarse accounting

Across the three complete arms, baseline / draw / self-scheduler counts of >4ms-or-equal method totals were 290 / 9 / 16 respectively, with source states equal. Exact repeated event observations from the raw rows:
- Normal boss-only Lab: zero-based tick 120 (actual terminal mount) crosses 4ms in all successful arms (8.531 / 4.342 / 5.152ms; preliminary same-state partial-run witness also 4.304ms).
- Expert boss-only Lab: actual terminal mount tick 120 (14.222 / 5.952 / 5.729ms), and final tick 632 (actual terminal outcome, 8.919 / 5.674 / 5.681ms). Preliminary same-state partial-run witness 5.294 / 4.656ms respectively.
- Dense prefixes: no >4ms tick repeated across all three complete arms. Two Expert Bullet Hell ticks coincide between baseline and self-scheduler arm only (5596, 13631). Do not assign their cause solely from the observed wave or projectile count.

A third independent optional Linux diagnostic accesses only its *own main thread* `/proc/thread-self/schedstat` counters, not any other process. A 20ms positive busy-loop control verified that the runtime counter advances by >10ms before each scope. It records before/after each pilot+actual measured fixed step. All 33,033 samples had valid monotonic counters. However, the observed on-CPU delta median is **zero** in every workload and p95 is approximately **4,000,000ns**, revealing quantized accounting at this host resolution. Individual timing deltas may exceed the measured elapsed span; e.g., one Expert dense 32.751ms method total has 52.001ms CPU delta including pilot/clock accounting. Both scheduler wait counter and individual deltas are inadequate to causally decompose these individual slow calls. All sixteen detected slow-step self-scheduler samples retained measured counter deltas, with wait delta zero; this does not prove that the process never waited or that all observed elapsed time was CPU. The raw nested scheduler statistic field names inherited from the microsecond helper use suffix `_us` although the entire scheduler `cpu_ns` / `wait_ns` values (including those nested fields) are nanoseconds; slow-array accounting values likewise ns.

This narrows a useful follow-up: isolate the repeatable natural boss mount/outcome transition (asset resident load/setup, terminal settlement/feedback/render handoff) individually using a finer native profiler. Unrelated elapsed spikes at other ticks need controlled native profiling before attribution. Do not tune a game-side function as a proxy for OS scheduling. The measured recurring transition cost is small and not continuous; no change to boss asset timing, progression, visual readability or source authorization was proven appropriate here.

## Decision and reproduction

No production change justified. Same original game tree, all CI gates unchanged, no native hardware/Windows or full dense-boss frame qualification. The existing <1s startup and real-user responsiveness goals remain open. Next high-value measurement is native end-to-end graphical trace with dense projectiles and actual boss art/hostile draw, plus event-specific profiling of repeated mount/outcome steps. Use the existing generated profile fixture from `tools/fixtures/rc7-l42-historical-progression.zip` (`historical-profile.save`, SHA-256 `183aeaf6c3b7c8edd3bbfd0b718fa1324ca622dfab71092e4c4d51277fc5a25b`), set PERF_FIXTURE, and isolate HOME/XDG directories for each process. Use matching existing pack-only exporter/engine; never reuse production profile paths. Scheduler option is Linux-only and nonrequired.

```sh
godot --headless --fixed-fps 60 --main-pack BASE.pck --script tools/rc7_measured_c08_dense_frame_budget.gd
godot --headless --fixed-fps 60 --main-pack BASE.pck --script tools/rc7_measured_c08_dense_frame_budget.gd -- --draw-samples
godot --headless --fixed-fps 60 --main-pack BASE.pck --script tools/rc7_measured_c08_dense_frame_budget.gd -- --scheduler-sample
```

[Machine-readable exact observations](Starfall-Measurable-Cycle-08-Runtime-Evidence.json) retain each successful arm and the three source/trajectory comparisons. Optional diagnostic only, never a mandatory qualification replacement.
