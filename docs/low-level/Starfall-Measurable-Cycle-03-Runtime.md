# Measurable cycle 03: bounded cosmetic rank samples

## Scope and evidence status

Local matching-editor performance evidence, not a qualified Windows release. Exact cumulative C2 parent `52d522953c04faf5e25a423bda962cd91b6ce0ea`, tree `5151130fa6457436a8cf8567d708e3d5139a2ca1`, game tree `5826961014e4581aa51a78e8446dd16284524cac`. Godot 4.7.2 stable official ed1daf0bf; baseline pack SHA-256 `a5dcbfbcb17d177d7fbaed84857aa4462e8c7217ab681720c6037905e4efe5dd`. Candidate game tree `ac845000b65120ed3637bf53109c992cbc45cfad`; candidate pack SHA-256 `8b9ca5fd315e7312753ee0e29a07b003b5f145e6bf5963cf545500f897f480c0`.

Reviewed boot/entry resource residency and certified-source processing, UI representative weapon-rank samples and repeated cosmetic configuration. Prior signature alternatives were rejected; do not repeat or weaken source authority. This change only touches the representative cosmetic model in `game/art/vanguard/tier_visual.gd`; no actual weapon/volley, damage, gameplay, state, art, source protocol or route calculations change.

## Measured result

An isolated instrument-only exported baseline recorded every representative-model call in the real campaign tabs smoke. Fresh and populated profiles, 4 UI scales: 7,936 checks, zero failures. 2,297 calls; 2,212/2,297 (96.30%) would hit an eight-entry FIFO. Trace SHA-256 `cbbde1b0850c5b9ade6ab4c9818e20b6baa04e1fa17f320f45749a5809953e03`. Instrumentation was local only, not included in the candidate.

The actual compiled candidate replayed that exact order 30 times per measurement (68,910 calls), resetting cache before every trajectory, alternating both measurement orders:

| Order | Uncached times (ms) | Cached times (ms) | Reduction in paired mean |
| --- | --- | --- | --- |
| A B B A | 494.045 / 500.693 | 367.397 / 357.816 | 27.1% |
| B A A B | 482.190 / 548.602 | 348.181 / 343.795 | 32.9% |

All 2,297 models byte-identical to the unchanged reference, 262,890 summed event rows in every arm. This is measured CPU time for the observed rank model call sequence, not whole UI elapsed time or FPS. The observed trajectory itself saves only several milliseconds, not a second; cache remains intentionally small.

Negative control: preliminary exact baseline replay of uniformly cold model ranks (3,600 calls per arm) was slower, pooled baseline 49.373ms versus cached 80.396ms (+62.8%). With four repeats per rank (14,400 calls/arm), 197.667ms vs 163.695ms; with eight (28,800 calls/arm) 392.458ms vs 270.230ms. This is why the real observed 96.30% hit ratio, not a synthetic best case, is the admission criterion.

## Safety and verification

Cache only six known primary modules and clamped rank, maximum eight model snapshots FIFO. Unknown keys continue directly through the original exact representative function. Store a detached deep copy on cache insertion and return a detached deep copy on hit; caller-owned dictionaries, typed event arrays and nested beam dictionaries remain isolated. The original implementation remains unchanged, moved to a private named function. No loadout, fit or progress state is cached.

Optional focused regression `tools/rc7_tier_visual_cache_smoke.gd` ran from the matching candidate PCK: 924 checks, zero failures, including six known weapons plus unknown fallback across ranks -1..31, mutable cold/warm returns, nested mutation, cap and unknown-cache checks. Actual candidate exported Normal launch + distinct retry passed (revision 20, q=2236, rank3 Classic, isolated). Actual uninstrumented full campaign tabs smoke passed 7,936/0, matching instrumented baseline. Neither the local fallback pack nor this check qualifies certified Windows startup, full sector cadence, actual Windows FPS or any human experience judgement; full mandatory gates remain unchanged.

To rerun the model regression against a matching export: `godot --headless --main-pack /path/ProjectStarfall.pck --script /path/tools/rc7_tier_visual_cache_smoke.gd`. Use isolated profile directories as in standard exported tests.

## Integrated qualification registration

The established cumulative selector requires any newly added `_smoke.gd` to have an actual full-workflow invocation. Keep the original test path and exact script; the full Windows workflow now runs this 924-check smoke in an isolated profile, rejects nonzero exit, script/error and leak markers, and requires the complete exact success marker including cap=8. This adds coverage; no existing job, smoke, selector or gate is removed or changed. The previous optional description refers to the scoped prototype, not the integrated qualification policy.
