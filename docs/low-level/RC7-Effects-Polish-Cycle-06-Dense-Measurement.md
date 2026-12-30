# RC7 effects polish cycle 06 — actual dense projectile evidence plan

Status: independent read-only audit / optional native measurement candidate, based on C05 candidate 3bdea86219ddb6e0245998d5a7c3157b4d67800d (no VFX production change). No new visual source change is claimed. C04 exact 35-image native evidence verified localized accepted kill/recovery/shield feedback and side warning. C03 package's 18 nonbanking Lab scene captures showed real boss warnings but not sustained mixed projectile density. No proof supported changing current warning or collision geometry.

## Why measure first

Sparse accepted event screenshots cannot establish whether primary and hostile projectile silhouettes remain distinct when their real flight paths are near each other in Bullet Hell, whether reduced settings still preserve important information, or what actual dense draw-call workload is. Comparing different simulation frames or adding fake projectiles would misrepresent the result. A dense threshold is an evidence criterion only, never a game balance target.

## Standalone optional native witness

The proposed tools/rc7_dense_effects_readability_probe.gd inherits the already verified real-entry C04 feedback capture helpers. It opens actual Normal and Bullet Hell Final Armada with the pinned generated historical profile and unchanged current Pulse fitting. It uses real campaign UI, source/receipt admission, pilot movement/firing and no secondary actions. No fake shots, synthetic enemies, target edits, source mutation, game setting persistence, damage changes or production hooks.

Observe actual projectiles every six physics ticks for a witness search horizon of 14,400 ticks. Stop before a terminal or defeat, not by altering encounter duration. Save the first co-present witness (at least three visible friendly and one hostile) and first dense witness (at least eight visible friendly and six hostile) if reached. A missing threshold is reported honestly with sampled peaks and no dense-proof claim. Threshold selection is deliberately observational; never increase spawn or fire rates to pass it.

At each qualifying real frame:
- Freeze physics through existing test helper and pause fitting presentation processing; record exact source root/signature/budget/rank, actual receipt SHA, actual actors/run/pickups and every live projectile's position, launch tier/branch or hostile serial/source/velocity/radius. Count visible friendly and hostile bodies, minimum center separation and pairs within 24 pixels (visual proximity only, not a hit radius); record any absent/invalid hostile source as an audit finding, not a fabricated owner.
- Capture actual Standard, High Contrast, Reduced Flash and Low from the frozen real frame. Restore Standard after each alternative and require exact full-frame pixel hash equality. Save seven images per qualifying frame (four styles and three restored-Standard). Measure 30 native frames per style with redraw requested and report draw-call p50/p95/max. This is native rendering workload, not physical GPU timing or player-perceived latency.
- Report summed per-shot 16-pixel presentation ROI pixel differences between styles; regions may overlap. This is not a unique-screen occupancy or safety/readability score. Human review of actual projectile/concealment/telegraph distinction is still needed.
- Ensure all real gameplay and projectile snapshots, source receipts, pinned fixture bytes and isolated saved profile remain unchanged by the visual comparison itself. Actual nonbanking route return.

Run optionally on independently isolated exact predecessor/candidate Windows packaged builds with the same generated profile, exact engine 4.7.2, Dummy audio and source-based route admission. Use separate capture roots. Example existing tool runner pattern:

`Godot --audio-driver Dummy --main-pack candidate/ProjectStarfall.pck --fixed-fps 60 --script tools/rc7_dense_effects_readability_probe.gd`

Required environment: PERF_FIXTURE points at the checksum-pinned generated fixture; RC7_DENSE_VFX_CAPTURE_DIR points at an isolated evidence directory. Existing graphical workflow and all mandatory checks stay unchanged. Compare JSON source/root/signature/receipt/state hashes, exact event time, counts, capture pixels and workload across exact builds before claiming a visual difference. Any genuine missing owner, missing restored frame parity, event mismatch or density shortfall remains explicitly reported. User enjoyment and readability under human play remain separate from this test.

## Scope and limitation

This new test has not executed in the read-only cloud. It is an optional measurement proposal, not a replacement for existing verification or proof of a performance/visual improvement. No production source, warning geometry, encounter timing, gameplay, assets, profiles, branch, merge or release changed. The blocked C05 Rack tracking-indicator proposal is entirely excluded. Preserve generated-only media and all existing safety/receipt proofs.

### First native attempt and test-only correction

Exact draft `58cec1ba10b65952b037b1a882313780a655e45b`, lifecycle run 52786742666, Bullet job 163389294280. Genuine dense thresholds were observed in both modes (Normal 42 friendly/6 hostile at 7.0167 s; Bullet Hell 37/6 at 41.5167 s). 71/416 pressure samples, no unowned visible hostile; 16 paired style hashes and draw counts matched. The comparison failed raw actor/projectile serial parity: run-local allocator numbering and order of simultaneously spawned equivalent actors differed, while actual authored source/receipt/profile and all semantic state matched. Corrected test retains raw state/hash and exact same-run frozen state; verifies unique actor ID/serial bijection, every hostile serial and source crosslink, same hostile serial set, and sorts full stable semantic state excluding local allocator identity. Independent canonicalization of all four actual witnesses matched; deliberate wrong source serial rejected. The paired workflow requires both canonical hash and actual full semantic state equality and records raw state equality separately. No gameplay or rendering change. Native parser/full rerun required.
