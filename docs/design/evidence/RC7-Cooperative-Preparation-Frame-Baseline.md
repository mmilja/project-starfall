# RC7 cooperative preparation: delivered frame baseline

**Status: measurement only; no production change or performance gate.** Companion evidence for the [cooperative preparation proposal](../../low-level/RC7-Cooperative-Sector-Preparation-Plan.md). This shows whether the acknowledgement fix makes the actual transition responsive, not whether the game is release-qualified.

## Method

- Exact source `04eb349a49da22a2b65947a691413a742311b208` (design-only child of #511), unchanged game tree `7980e5d7ecbf592c441d96e558c23987aa030f5b`. Official Godot `4.7.2.stable.official.ed1daf0bf`, matching editor opening an isolated exported PCK (`c45ade4fe8c957611975399d130eacea256969467a31964cb40c727bca76ef99`). Local Linux headless, Dummy audio, 120 FPS cap; concurrent workloads mean these are observed gaps, **not** controlled comparative speed or native Windows results.
- The existing [lifecycle probe](../../../tools/rc7_lifecycle_probe.gd) follows the actual title → Campaign → real fitting page → enabled Launch button. It invokes the same public `scene.retry()` method used for retrying the sortie (not a synthetic compile, nor a literal visible results-button click). Retry timing includes the real synchronous reset/restart and two delivered frames; Launch timing includes scene transition and two delivered frames after the new scene is observed. No artificial defeat or bank is introduced.
- Optional `--transition-frames` attaches one `process_frame` observer before the transition starts. It captures the actual wall-clock delta between consecutive delivered main-thread process-frame signals, including the frame spanning the action. It also measures action-to-first-process-frame, immediate acknowledgement control state, first process frame on which that disabled Preparing control is visible, callback-return time and total ready time. It does **not** measure input hardware, compositor presentation, display photons, GPU time, or individual proof phase CPU. No production hooks or source changes. The observer stops before reading source evidence.
- Fresh process: one cold-to-process Launch (menu/profile work may already have warmed shared facts), first Retry selects the other admitted root, then two warm Retries repeat those exact roots in the same process, with identical source signature, complete ledger digest, total debit and entry rank. The generated fixture and isolated save bytes and in-memory profile remain unchanged. The two-root proof is rechecked on every transition; no assertion of a cache hit is required or inferred.
- p50/p95/p99 use nearest rank. With only 2–5 delivered frames, the large p95 and p99 are the same observed maximum, not reliable population percentiles. The [raw evidence](rc7-cooperative-frame-baseline.json) preserves every interval and exact root/receipt identity. `-1` acknowledgement means no observed Preparing control; it is not a measured zero.

## Final Armada result (actual transitions, milliseconds)

| Mode | Transition | Frames | p50 | p95 / p99 / max | Elapsed | Preparing ack at process frame |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| normal | launch_fresh_process | 5 | 8.23 | 6407.00 | 6429.70 | 8.15 |
| normal | retry_other_root | 2 | 1.16 | 7572.62 | 7573.78 | Not observed |
| normal | retry_warm_root_1 | 2 | 1.04 | 6861.94 | 6862.98 | Not observed |
| normal | retry_warm_root_2 | 2 | 1.73 | 7357.85 | 7359.53 | Not observed |
| expert | launch_fresh_process | 5 | 8.18 | 8310.58 | 8331.30 | 8.09 |
| expert | retry_other_root | 2 | 0.75 | 8040.66 | 8041.42 | Not observed |
| expert | retry_warm_root_1 | 2 | 1.08 | 6741.65 | 6742.72 | Not observed |
| expert | retry_warm_root_2 | 2 | 1.50 | 7510.44 | 7511.94 | Not observed |
| bullet_campaign | launch_fresh_process | 5 | 8.30 | 11974.67 | 11996.30 | 8.23 |
| bullet_campaign | retry_other_root | 2 | 2.72 | 12468.94 | 12471.66 | Not observed |
| bullet_campaign | retry_warm_root_1 | 2 | 0.94 | 12859.60 | 12860.55 | Not observed |
| bullet_campaign | retry_warm_root_2 | 2 | 1.23 | 12544.11 | 12545.34 | Not observed |
| expert_bullet_campaign | launch_fresh_process | 5 | 8.25 | 16853.43 | 16873.28 | 7.46 |
| expert_bullet_campaign | retry_other_root | 2 | 1.01 | 15836.33 | 15837.34 | Not observed |
| expert_bullet_campaign | retry_warm_root_1 | 2 | 3.52 | 16883.37 | 16886.89 | Not observed |
| expert_bullet_campaign | retry_warm_root_2 | 2 | 2.10 | 17613.43 | 17615.70 | Not observed |

All sixteen transitions reproduced their exact bank root, source signature and runtime ledger. The Launch control acknowledged within approximately one delivered frame (7.5–8.3 ms), but the main thread then failed to deliver frames for 6.4–16.9 seconds. Retry delivered just two intervals each; its callback was responsible for essentially the whole wait, and it had no Preparing acknowledgement. Reusing the same roots still froze 6.7–17.6 seconds. Therefore further pure CPU optimization is useful but cannot by itself promise responsive preparation; the cooperative design remains justified by actual behavior.

The same-pack Normal Orbital baseline/candidate runner check completed eight transitions, exact paired and warm roots/receipts, and profile unchanged; no speed claim from comparing a pack to itself. Optional flag disabled also completed the original Normal Orbital launch/retry/return without transition output. The Python data validator accepted all 24 instrumented transitions and rejected deliberate changes to maximum, sample count, warm-root identity and fixture hash. Existing output fields/default behavior remain; only the manual optional native benchmark gains a false-by-default `transition_frames` input. No required workflow is changed, and no new timing threshold determines pass/fail.

## Reproduction and follow-up

Use the exact editor, locally built reviewed packs and generated historical fixture. The existing runner can be called for each mode, passing `--transition-frames` and optionally `--headless`; omit `--headless` on a graphical Windows runner. For the existing manual native lifecycle workflow, enable `transition_frames` and select the reviewed branch/commit. No unpublished playable pack is uploaded. Reports contain only generated-fixture roots, signatures and timing/capture evidence.

Native Windows repeat measurements, before/after any future cooperative implementation, are still necessary. Measure process frames plus rendering/presentation where available and explicitly distinguish acknowledgement, cancellation latency and actual ready time. This instrumentation does not implement cancellation, chunked source verification or transactional admission, nor prove safe cancellation; those remain the separate design task.
