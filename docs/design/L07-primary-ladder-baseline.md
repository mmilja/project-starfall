# L07 — Primary ladder evidence and decision criteria

## Why / what / how

The objective is a challenging six-sector vertical slice with a sense of growing firepower, not a pure percentage-damage staircase. Keep the existing fixed tier ladder: authored firing cadence, coverage, shape, commitment, lock, split and re-entry behavior. Preserve the normal and expert headroom, authored entry/expected ranks, campaign carryover, physical pickups and survival rules. Test groups and enemy mechanics first; sectors set the eligible sources, budget and progression context rather than defining arbitrary equal test quotas.

**Actual baseline**: Lab gameplay head `07288602a59adc4708be6fdcbd0ca37cf288d4dd`, Godot 4.7.2 stable. Four real existing N02 headless fixture suites rerun: projectile cadence 150 rows, projectile geometry 150 rows, Threadbeam cadence 30 rows, beam geometry 30 rows. All 360 stable row IDs and entire row objects exactly equal the earlier actual evidence from `0225e0172e02ad55fd7d80a6d2338b7a4711b11c`. Explicit completion markers show zero failures; both tap-policy summaries show zero wins. The current beam-geometry process emitted resource/object cleanup notices at exit after successful completion; this is not a native Windows qualification.

- All 180 weapon-tier combinations (six families × 30), seven geometries each = 1,260 actual geometry cases.
- 330 held-fire controls and 1,980 tap comparisons; zero measured tap advantage. This does not claim human input feel.
- `primary-ladders.csv` associates authored mechanical features and exact measured fields with each rank; prior evidence SHA is retained and independently revalidated by current receipts.
- `current-n02-receipts.json.gz` contains current full structured rows, source/engine and raw log hashes. This is measured fixed-target/geometry behavior, not a substitute for real RC7 encounters, new hull hitboxes, boss openings or human play.
- To reproduce, import the project and run the four existing `tools/n02_*.gd` fixture scripts (project path game, fixed fps 60, headless). Reconcile the source-labelled table using `tools/l07_weapon_ladder_audit.py` against the archived repeated receipts (which record the prior source and exact row equality) or independently compare the complete structured rows.

## What to investigate, not automatic changes

- Crossline T3→4 widens the alternating rays (15° to 17°). The loss at the fixed x±90 radius-24 fixture is a geometry trade-off. Verify actual varied targets and deliberate aim before changing it.
- Spreader early fan and T5→6 changes trade lateral coverage for near/large targets; assess its intended formation niche against real groups.
- Warden T14→15 shows no measured improvement in these seven fixed geometries. Test committed volleys versus real vulnerable boss openings before altering the ladder.
- Flare T27→28 is a large nominal/measured step (large fixed target 19.67→30.50, near 10.83→17.33 damage/s); evaluate only as rare high-rank headroom, not the normal target.
- Threadbeam ordinary fixture plateaus around T11–16; test lock continuity and real target re-entry, not just output on a stationary fixture.

The matched Encounter Lab matrix must compare actual low, expected and high rank outcomes, legal opportunity/coverage, attack cues and source ownership, targeted versus center-fire policy, accepted contacts and recovery, clear times, unresolved/loss outcomes, and fitting effects. Report subgroup regressions explicitly; do not optimize one average or require monotonic DPS in all geometries. A supported intervention needs a repeatable, practically meaningful problem and a narrow mechanism; retest the same manifest, seeds, input policy and ranks against the final changed source. Keep no-op outcomes when evidence is insufficient.

Normal/Bullet entry ranks 3/6/8/8/9/9 and expected finish 8/8/9/9/10/10; Expert/Expert Bullet entry 8/11/13/14/14/14 and finish 11/12/14/15/15/15. Cap 20/30 remains headroom, not target. The source budgets and density rise overall with authored plateaus, but are not proof of actual difficulty. Later sectors must challenge stronger players through increasingly dangerous group composition and sustained pressure, with authored sector scaling where supported, while the player still feels stronger. No blanket HP or damage escalation is justified by fixed-target results alone.

Human enjoyment, recognition, fairness and actual Windows PC performance remain open, even if numerical checks pass.

## Repeatable long-running verification

The independent 4,752-case baseline and equally sized post cycle are deliberately not every-PR checks. The dedicated Encounter Lab workflow runs on the initial expressly scoped baseline PR, explicit `encounter-baseline` / `encounter-post` label, or manual dispatch. The 48 frozen shards are distributed across 12 Linux jobs, four shards each, with failure isolation, exact head, frozen plan hash, independent profile directories, and no new custom process/job timeout. It preserves all existing Windows CI. An aggregate job validates all shard markers, exact identities and all planned case keys; uploads raw rows and identities (plus descriptive baseline report). The post report is computed against the complete baseline, not a selection of successful runs. Local completed shards are exploratory parallel evidence if the cloud computer suspends; no mixing source identities or log fragments into the final CI result. Native Windows regression remains separate and mandatory for changes as agreed.
