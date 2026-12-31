# CI critical-path qualification: post-cycle-25 candidate

## Scope and gate decisions

Accelerate the actual required verification, not the simulated player or its gameplay. Keep all mandatory jobs and checks, the 48 exact certified roots, 32 actual certified/fallback transitions, native profile isolation, package/game/receipt binding, generated-only assets, negative controls and every original test. No production code, package publication, required scheduling or existing acceptance threshold is changed in this preparation. The optional experiments must wait for the in-flight integrated final qualification to finish. Do not claim a hosted speedup without matched hosted evidence.

## Observed actual CI bottlenecks

Exact C17 corrected candidate `038dac0d7c6d930b8ad0295042f908f22312a55a`, full run 53045685233, and C18 candidate `8480d1d10e5607c9f671c2a257a599253a32a0ee`, full run 53049103209, both 24/24 success. All 23 worker timestamped runner logs and aggregate logs were fetched per run; each worker shell group mapped exactly to the non-skipped step list. Values below are observed runner-log durations, not API queue time or billed minutes. Sum represents combined worker execution intervals, not serial wall time; start offsets use each full workflow's first observed worker start. A runner starting late is not proof of GitHub scheduling policy.

| Full workflow | Worker first-to-last | Summed worker execution | Average observed active workers | Checkout/editor/import interval total |
|---|---:|---:|---:|---:|
| C17 53045685233 | 1,059.17 s | 9,050.62 s | 8.55 | 684.95 s (7.57%) |
| C18 53049103209 | 857.74 s | 8,136.82 s | 9.49 | 643.90 s (7.91%) |

| Run / worker | Start offset | Execution | Largest independent or chained group |
|---|---:|---:|---|
| C17 full campaign (164255622662), last | 388 s | 671 s | S19c 638.82 s: contiguous actual four-mode proof; do not split |
| C17 Colony (164255622567) | 486 s | 530 s | S18 499.36 s: actual contiguous six-sector Expert Bullet proof |
| C18 Modes (164266833351), last | 465 s | 393 s | R36 116.44 s (genuinely dependent R32/R36/R37 chain); R30 independent 96.07 s |
| C18 Armada (164266833283), next last | 406 s | 437 s | Independent S15a/b/c 103.14/104.26/103.96 s (each own complete actual route) |
| C18 full campaign (164266833116) | 345 s | 422 s | S19c 397.74 s |

The observed last full worker changed from C17 to C18; C18 itself had a later critical **required native certification** workflow, not the full Windows worker tail. Other exact workflow logs were inspected:

| Exact workflow/job | C17 duration | C18 duration |
|---|---:|---:|
| Full Windows first-to-aggregate complete relative to first observed supplementary/full worker | 1,066.79 s | 877.82 s |
| Exported menu UI (53045685224/53049103454; 164255621050/164266832308) | 353.22 s | 346.70 s |
| Native lifecycle Normal | 743.90 s | 592.37 s |
| Native certified entry (53045685182/53049103530; 164255621059/164266833009) | 822.39 s | 1,031.54 s |
| Native certified package measured certified-source generation only | 308.17 s | 426.87 s |
| Native certified package total reported | 368.82 s | 510.38 s |
| Native actual four-mode entry/fallback step | 416.95 s | 477.44 s |
| Exported menu roadmap/fitting step intervals combined | 99.43 s | 97.89 s |

The native certified worker started within ~1 s of the first observed C18 supplementary/full worker. C18 therefore ended after ~1,032 s on that worker versus ~878 s for the full Windows aggregate. Both raw native logs show 48 actual roots, same 1,769,608 graph bytes, 16 genuine certified and 16 genuine fallback transitions; native builds independently generated exact artifacts on their own commit. Four logical CPUs were reported; the C18 certified generation 426.87 s accounts for 83.64% of package time. The actual graphical entry/fallback comparisons remain serial with counterbalanced pair order, unchanged. Do **not** parallelize them on a shared graphical display: renderer contention would invalidate latency evidence. Checkout/editor/import caching cannot plausibly explain the many-minute tail and could violate source binding; do not cache imported projects or reuse a package merely because its game filename matches.

## Preparation and ordered hosted qualification

1. **First:** existing optional `RC7 certified worker benchmark` (`rc7-certified-worker-benchmark.yml`): run on matching Windows four-CPU runner after final batch merge. It independently generates the 48 roots from one exact base pack with 2 and 4 workers. Every generated index and graph byte must match; only consider promoting four workers if both counterbalanced arms meet the existing >15% speed criterion. Otherwise retain 2. Compare the next exact full and native-certified workflow; distinguish package generation improvement from whole gate and runner variation. Do not run this while final integrated gate is waiting.
2. **Next:** prepared manual-only Windows `RC7 optional Modes-chain scheduling benchmark` (`rc7-modes-chain-benchmark.yml`, existing locally demonstrated comparator) and existing optional `RC7 Armada three-check` benchmark. Neither new manual workflow responds to PR events. Modes must keep R32→R36→R37 genuine same-profile chain, with independent S01/S03/R43/R30 in separate lane. Armada tests retain three full same-source independent actual Normal campaigns and all existing V23 tests. Require unchanged complete original log/receipt proofs and both matched gains ≥10%; no mode/sector split, fixture replacement, or job-name/aggregate changes. Apply only the qualified scheduler; record no gain for rejection.
3. **Exported menu:** prior local C24 A/B/B/A measured serial 106.6906s → 53.4146s and 105.7384s → 52.1637s, all 384 actual case records and raw outputs identical (49.94–50.67%). The new manual-only `rc7-menu-scale-benchmark.yml` provides the same hosted **Ubuntu** environment as its actual required menu gate, no PR label/event fanout. It creates one fresh matching source pack and runs A/B/B/A with one versus two workers; no game archive, save profile, or PCK is uploaded. The optional tool now also requires byte-identical complete raw process output across arms, verifies both 96-case inventories, rejects malformed worker/order/count/raw-output receipts and preserves the original stage barrier. Both paired gains must be ≥10% to recommend promotion. No native Windows or end-to-end gain is inferred. If a hosted environment runs slower or raw output diverges, retain the original loops.

The prepared `run_rc7_menu_scale_stage.py` is the candidate for the existing two original exported-menu script steps, not an activated required gate. After hosted ABBA acceptance, each original named workflow step can invoke `python tools/run_rc7_menu_scale_stage.py --godot "$GODOT_EXACT" --pack "$RUNNER_TEMP/menu-pack/ProjectStarfall.pck" --fixture "$RUNNER_TEMP/menu-history.save" --output "$RUNNER_TEMP/roadmap-stage" --expected-head "$HEAD_SHA" --kind roadmap --workers 2` (second invocation uses distinct `fit-source-stage` and `--kind fit-source`). The helper executes exactly the original four scales/script args on the verified pack and fixture, isolates all per-process app data, preserves each original marker/error/row-count check, and emits every raw log and exactly the original per-scale inventory marker in original order after the barrier. A failed subprocess, checksum, duplicate/missing proof, or nonzero marker aborts the stage; do not fall back silently. Keep the existing workflow's static source/marker guard, and add proof that its new command invokes the same verifier before proposing a required scheduling change. No required workflow is changed now.

A mature optimization has two distinct measurements: same-runner controlled A/B worker execution, then actual exact integrated checkpoint observed first-to-last. Summed worker time and start offsets are reported independently. If a later run shows a different last worker, reprioritize actual measurements rather than optimizing an arbitrary job. No claim is made that any of these optional experiments can produce 50 PRs per hour.

## Additional observed preflights and implementation evidence

All C17/C18 actual worker start/end intervals also show observed peak overlap 17 and 15 and last start offset 485.90s / 474.59s. These are counts/timestamps from supplied runner logs, not capacity or queue durations. The six native certified-generation route shard times all increased C18 vs C17 by 36.0–40.5%, despite the exact same root count and graph byte total; summed route times were 596.04s and 824.72s over the two-worker generation interval, measured worker-slot occupancy 96.72% and 96.61% (not CPU utilization). This is consistent with different runner throughput and is not a causal code-regression diagnosis. The next controlled two/four-worker test remains valuable but a fourth worker may contend, so require exact matched receipts before adopting it.

New actual native console preflight across C17/C18 compared the complete S15a/b/c original process output, normalized only by removing runner timestamp prefixes and CRLF line endings; all three sequences match exactly, with 8/8/7 actual stage observations (21 full clears and two intentional partials per set). Six fixed original Modes-chain console sequences R32, R37, S01, S03, R43, R30 match exactly, including the deferred S01 marker. R36 has exactly five varying lines: two real first-stage Retry rows, their two matching actual duration labels, and calculated minimum aggregate; the remaining lines are byte-identical across both checkpoints, four distinct genuine Retry roots and 12 actual clear stages plus two replays per run. This confirms compatibility with the earlier comparator's allowed variability, not any concurrent speedup. The new Windows manual workflow uses that existing comparator and its three passing unit tests; the existing Armada/worker workflows may run directly after final consolidation, whereas the new manual workflows must first be present on the default branch. None was launched in the ongoing backlog.

### New actual local matched candidate measurement

The prepared benchmark and both stage entrypoints ran from local committed checkout `1a4ea3a23766e04773c96ba390f9a2f0dba76723`, complete tree `28668c6c764eeae4d47c6b45ac587808db4ffd2e`, same exact cumulative C25 game tree `5897e2180acefe8c4491aa557a865d309faa361f`, official Godot `4.7.2.stable.official.ed1daf0bf`, shared Linux environment reporting nine logical CPUs. Fresh pack-only export's actual isolated Normal entry and Retry verified; PCK SHA-256 `23013e18d187979195735677bc5e8d00ef92af00f48febd56ee51085c6a67eba`. This is not a native Windows build. The generated historical profile SHA-256 is `183aeaf6c3b7c8edd3bbfd0b718fa1324ca622dfab71092e4c4d51277fc5a25b`.

| Arm | Worker count | Wall seconds | Actual original successful cases |
|---|---:|---:|---:|
| A1 | 1 | 104.695 | 96 |
| B1 | 2 | 52.515 | 96 |
| B2 | 2 | 52.060 | 96 |
| A2 | 1 | 104.584 | 96 |

Paired local reduction 49.840% and 50.222%; all 32 actual subprocess logs and 384 original cases matched complete raw bytes and validated exact per-scale witnesses despite counterbalanced scheduling. `recommend_two=true` is a local helper result, not a hosted recommendation. Full numeric receipt: [Menu-Scale-ABBA-Receipt.json](../prototype/CI-Next/Menu-Scale-ABBA-Receipt.json), SHA-256 `296bb7b53946cf4b936d9119696b5cde5831d788b946e273804e3e2114d24629`. Exact standalone candidate workflow entrypoints also passed [Roadmap stage](../prototype/CI-Next/Roadmap-Stage-Receipt.json) (32 cases; 39.527s) and [Fitting-source stage](../prototype/CI-Next/Fit-Source-Stage-Receipt.json) (64 cases; 12.559s), all eight subprocess complete raw log digests identical to original serial arm. The subsequent repository evidence additions are test/documentation only; benchmark and stage code bytes remain those actually run. All three invocations exited zero. Seven actual negative pack admission checks rejected wrong commit, tree, game tree, pack SHA, unverified pack, modified pack bytes, and wrong exact HEAD. Both optional workflows statically parse as `workflow_dispatch` only, contents read-only, exact checkout ref, same platform as the required job, guarded Python invocations and log/receipt-only artifacts. The fast selector self-test retained its 9,538 comparisons, all pass; actual change plan requires Godot, nine focused checks, and `full_required=true`. No existing required job has been changed or omitted.
