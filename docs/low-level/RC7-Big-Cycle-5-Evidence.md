# RC7 big cycle 5: unused resource residency, feedback and practice

## Baseline and scope

The preceding candidate uses game tree `67b121277ef6a66c3c549bf0a658dde346d94dd3`, from `a438948e5959b10b2b085cba8c0c8a9642fa9358` (#543). Development of independent fixes can proceed during prior CI; count only verified/merged integrated cycles. No gameplay, progression, balance, authority, required proof or release changes are intended.

## Runtime: unused legacy backdrop

Every current Ceramic title, fitting, settings, Extras and Lab screen uses the current artwork. The console script previously preloaded the unused legacy 720×960 image at script load. Resolve only the requested backdrop branch. Actual packaged current title static memory was 49,838,032→47,070,248 bytes (2,767,784 bytes / 2.64 MiB / 5.55% less), resources 454→453. No work is deferred into a later current screen; prior full current UI checks verified the legacy image stayed unloaded throughout all four modes/scales and practice/Lab transitions. Both actual branches retain exact decoded RGBA SHA-256, width/height, anchors, expand/stretch behavior, and pointer passthrough. New isolated dual-branch check and actual whole-current-UI residency assertion preserve that contract.

Nine alternating fresh packaged starts: title-ready median 578.761→563.128ms, CPU 613.368→599.883ms, full process wall 731.159→741.036ms. These are inconclusive for startup speed; only resident resource/memory reduction is established. Actual Hangar spinner/comparison work across 450 repeated owned-tier callbacks had median .121–.172ms and p95 1.2–1.4ms; exact models/profile unchanged. Further caching is unwarranted.

## UI

- Unavailable specialization paths show their existing exact incompatibility reason visibly (not solely hover tooltip). Selection/disabled state, validation and draft semantics remain unchanged.
- Settings save failure feedback stays in the fixed header at large scale, or inline on the active binding capture row. Successful retry clears the previous message; capture cancellation restores the fixed feedback slot. Deferred ensure-visible checks its actual ancestor, so immediate keyboard response cannot invoke a stale scroll request. Real injected failure restores value/audio/disk; a later successful retry clears the message.
- Practice AIM teaches actual live Hold / Toggle firing and current primary binding; completion explicitly names the current remapped Pause binding. Real all-nine lesson proof, actual setting switch and restored profile, physical flight/rail/score/no-bank assertions preserved. No new controls or game state.
- Compare with equipped / Hide comparison consistently indicates disclosure state in Normal, Expert, Bullet Hell and Expert Bullet Hell. Uses the same existing toggle and statistics; no changes to fitting or authority.

The local isolated current export passes the full nine-beat actual practice script, settings drag (zero failures), both exact backdrop branches (2/2), and 4,240 current UI assertions (zero failures). Native graphical verification including actual unavailable path and save-failure states remains required. No new text is added where gameplay and existing icons already communicate sufficiently.

## CI: next optional measured pair

Actual independent paced Expert tests R38/S16 observed ~401–421 seconds sequentially across three full runs. R38 is nonbanking matched Lab pressure/pacing; S16 is independent actual Expert campaign/cold-save/progression proof. Both already use separate source profiles. Extend the existing optional benchmark with a separate label `rc7-headless-paced-expert` and optional manual group; original Hive/Lab behavior remains, the mandatory pair table/runner/selector retain their exact mappings. Two counterbalanced serial/concurrent trials, exact source argv/markers/errors/status, fresh isolated roots and raw log hashes. Eight local benchmark helper tests pass, including the optional input/label/matrix/ignored-queue contract, plus the 2,030 original required workflow label comparisons. Do not adopt mandatory concurrency until both measured repeats preserve exact test results and yield meaningful improvement. The full campaign critical path retains real sequential mode unlock and save proof.


## Exact Windows outcome and measured CI adoption

PR #544 merged at `42f92d981fc64bbead456f83ff6820c5aa30de4c`; exact candidate db293506, all seven gates passed. Full 24/24 (first job to aggregate about 17 minutes, hosted scheduling varies), native UI 4,288/0 and all 40 screenshots reviewed, 48 roots / 32 transitions / nine title markers. Native lifecycle startup medians 3.734→3.765s fresh and 3.766→3.750s populated vs the older pinned baseline; no demonstrated latency reduction.

Exact optional R38/S16 run 52658299808, same four-logical-CPU Windows runner and same source. Counterbalanced repetitions: serial 424.789s→parallel 241.285s (43.2% less), serial 419.486s→parallel 237.337s (43.4% less). All eight processes succeeded; the actual R38 and S16 markers exactly match across four respective runs. Recomputed SHA-256 of every raw log, identical for each case; evidence archive 18202903736 SHA-256 e3f28f3806915de956c15f240e2d297908653ef4239f48567720a0121abda0d6. R38 paired Expert/Expert Bullet counts=12, minimum160.117s, maximum delta0.092, six entry checks, one pressure hit. S16 six clears, two defense cycles, six lateral routes. The adoption retains both exact GDScript cases and output/error/exit assertions, changes only their execution scheduling, maintains the 24-job gate and fail-closed focused selector registration. R38 stays native-only, S16 stays independently eligible. Total CI improvement is not guaranteed by the isolated 182s pair saving because hosted queues and critical workers vary.
