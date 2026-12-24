# L10 — Encounter Lab: first matched verification and decision record

## Purpose and experimental design

Make the six existing sectors challenging for different reasons, without expanding the campaign or optimizing a single number. Keep the fixed weapon ladder: geometry, handling, cadence and throughput matter, not just damage. Enemy model, actual grouping, behavior, attack geometry and fitting are the main experimental variables; sector gives expected rank, mode and authored source context.

- [Design and implementation plan](Encounter-Lab-Design-and-Plan.md)
- [Automated balance plan](Encounter-Lab-Automated-Balance-Plan.md)
- [Baseline review and evidence](L08-Encounter-Baseline-Review.md)
- [Complete matched descriptive report](L10-Encounter-Matched-Report.md)
- [Frozen scenario manifest and raw evidence](evidence/encounter-lab/)

The Lab launches real nonbanking paid encounter packets from production sources: two seed roots, four modes, three rank bands, two curated legal loaner fits, four pilot strategies (commander-first, escort-first, threat-first, stationary center), 99 model/group/mode packet selections = 198 seeded situations and 4,752 flights per cycle. Some policies legitimately fall back to threat-first if no eligible commander/escort exists; this is reported. The design covers all 24 enemy models, 54 formation/mechanism families and 255 model/family × mode objectives. Packets dependent on a later return chain or terminal-only encounters are excluded from isolated testing and remain covered by full campaign/native qualification.

Each flight uses actual game physics, input, projectiles and collisions; it records clear/loss/alive unfinished, kill timing, attacks and density, exposure, shield/contact use, pickup and rank recovery, source and packet identity, exact debit and effective policy. The 90 simulated-second censor is explicit per-encounter observation, not a CI or full-verification timeout. No live save, unlock, record or campaign mutation. Full-campaign balance, human feel and real-hardware performance remain separate.

## First matched comparison

| Metric | Baseline | Post |
|---|---:|---:|
| Valid flights / planned | 4752/4752 | 4752/4752 |
| Harness errors | 0 | 0 |
| Clear | 4592 | 4592 |
| Loss | 16 | 16 |
| Alive unfinished | 144 | 144 |
| Targeted clears | 3492/3564 | 3492/3564 |
| Stationary center clears | 1100/1188 | 1100/1188 |
| Median clear time | 8.00 s | 8.00 s |
| Accepted unshielded contacts | 557 | 557 |
| Upgrade offers / collections | 641 / 348 | 687 / 373 |

All 4,752 case keys match; no source signature, variant, packet/debit, target model, or effective policy label changed. Every case retains its clear/loss/unfinished outcome, accepted unshielded contacts, shield spending and rail-occupancy counters. All 24 route/mode groups retain clear counts and zero median paired clear-time delta.

| Sector (context only) | Cases | Clear each cycle | Contacts each cycle | Median clear s each cycle |
|---|---:|---:|---:|---:|
| Orbital | 576 | 536 | 172 | 7.30 |
| Dead Colony | 960 | 960 | 204 | 8.23 |
| Crimson | 480 | 480 | 12 | 8.60 |
| Hive | 1008 | 888 | 89 | 8.43 |
| Event Horizon | 768 | 768 | 44 | 5.75 |
| Final Armada | 960 | 960 | 36 | 8.10 |

There is **not** bitwise row parity. 4,650 rows have identical recorded values; 102 differ, all with pickup-offer differences. The changed rows are 72 Furnace Flank, 27 Approach Patrol, and 3 Armada r23_3_8 cases across ten seed/mode/packet contexts; **none are the Gantry Rail packet targeted by the presentation change**. Across these rows pickup offers net +46, collections and end tiers net +25 each, clear-time differences in 43 rows (range −1.60 to +0.45 s), attack commits in 15, one kill and one exit. The archived [field differences](evidence/encounter-lab/post/matched-field-differences.json.gz) give each affected key and every changed field. The seeded source and pilot are pinned, but recorded recovery telemetry is not identical across independent runs; therefore the differences are not evidence of an improvement, regression, or drop-rate change caused by the cue. No damage or drop-rate change is justified on this basis. The additional controlled replay below identifies an unintended source-selection ordering bug, not an intentional balance change.

## Reproducibility defect isolated after the first post cycle

A pinned Godot 4.7.2 replay confirmed 96/96 complete baseline subset rows and 191/192 complete post subset rows match their own CI rows (comparison excludes the collector-added projectile-model annotation). Of the same first 96 contexts, only 45 baseline rows match the post CI fields. The remaining partial shards were not used. This is not a random fluctuation in player skill.

In one actual Normal Dead Colony Approach Patrol run (seed 19002, low rank 3, fit A, commander policy), the identical manifest, source signature and loot seed 939316343143360023 produced six added-wave recovery slots on both sources, but the selected IDs were different. The baseline included Approach Patrol and its physical kill offered and collected the upgrade; the first post omitted it and produced no offer. The recovery builder used `names.sort()` on StringName keys, selecting every other member of the resulting intern-ordered list. The rendering-only source change rearranged this internal ordering. It did not change thresholds, point budgets, physical origin, or the sampled loot seed.

A controlled copy of each original source with only the lexical ordering corrected then produced **identical full opportunity lists and actual offer/collection traces** for that same input, including sample 1419730368 at chance 8500. The previously omitted physical source is restored without changing its sample. See [raw probe, replay subset, and exact plans](evidence/encounter-lab/recovery-order/). The reusable diagnostic observes the frozen L06 pilot; it is not the matrix pilot.

The correction is deliberately narrow: compare the actual wave IDs as strings lexically, then keep the existing every-other selection unchanged. This may reassign which legitimate added-wave actors carry opportunities; it does not change the count, rank ladder, adaptive probabilities, cap or authored original slots. The source change is a determinism fix, not an effort to improve aggregate clear rate. All 24 mode/sector source catalogues are checked against the canonical selection, no bank, exact source and loot seed. The next verification cycle will repeat the same manifest and pilot with the corrected recovery catalogue, alongside full Windows qualification. Its results will be published separately; the first two cycles retain their original raw evidence.

## Findings, interventions, and non-interventions

1. **Gantry Rail precision warning.** The actual Rail Tender charges at 1.6 s, but the committed exact band was visible only at 2.4 s, activating at 3.15 s. In both mirrored direct-input cases with a fixed 0.25 s response delay, the earlier precise static cue reduced accepted rail contacts from one to zero and overlapping ticks from 14 to zero. The same 50q debit, charge/commit/activation, actual visible owner, projector, collision and attack authority are unchanged. Both cancellation tests and an unrelated rail case passed. The frozen matrix pilot responds only to the committed rail query and should not be expected to benefit from the new visual cue; its Gantry cases remained identical. See [L09 focused evidence](L09-Gantry-Width-Candidate.md).
2. **Queen's Corridor.** The frozen direct-aim policy remains unfinished for all 72 targeted Flare/Sweep/Reflection B cases. Geometry-aware input using the flank fork and holding the same Bastion target through armor windows cleared all 24 targeted diagnostic cases (two seeds × four modes × three rank bands), zero accepted contacts. No armor bypass, weapon stat change, or pilot replacement in the comparison. The difficulty is a counterplay/fitting-readability lead, not proof of an ineffective weapon. See [L09 counterplay](L09-Queen-Corridor-Counterplay.md).
3. **Weapons, tiers, modes.** Actual all-tier N02 evidence: 180 authored ranks, 1,260 geometry checks, 330 held-fire controls, 1,980 tap comparisons; zero tap advantage. Earlier measured tier results matched the existing fixed ladder; some plateaus have legitimate geometry, target-lock, and arrival dependencies. Bullet modes show increased targeted peak projectile counts (median 3 vs 1 Normal/Expert). Do not increase a single damage or HP scalar merely because isolated aggregate clear rates are high. Review real attack intent, groups and progression together. The 31 pressure, 59 fitting, and 160 tier review flags are triage, not confirmed defects.
4. **Campaign and future priorities.** No new sector, enemy model, damage buff, difficulty scalar, drop or gear change. Focus future human playtests on danger readability, high-rank power versus later-sector challenge, mode distinction, boss endurance, and actual sustained combat/pacing. Isolated flight metrics are not a claim that the campaign is fun, hard enough, or fair on a real PC. Full campaign regression proof remains mandatory at checkpoints.

## Exact provenance and reproduction

Baseline: [13/13 jobs](https://github.com/mmilja/project-starfall/actions/runs/51486558903), source `985ba61c907fe2bea23d72fd51bc673ea65f5499`, game subtree `e5f7750ec5807e6a5b63103630d746cc65fb1019`, artifact `17729623107`, SHA-256 `364f6a26a62e572179c2569cadf2867ad282fa1aef35001c395cc54e95fa123f`.

Post: [13/13 jobs](https://github.com/mmilja/project-starfall/actions/runs/51496066598), source `5130b6cbca541ddd9e29ab8b9d55b26f7f2f8871`, game subtree `b6c1d7ed31412b9b0cde463a1f82f96d86efd131`, artifact `17734405032`, SHA-256 `fdb2170ce7125b2038e510d96c74fe2801185324178a860a03254312fc612262`. Both receipts: 48 shard log hashes, same scenario-plan SHA-256 `5b352782b22dd772a33c123d9965553b0422e508c84e5cfb2d367b81255334d9`, same flight-pilot SHA-256 `4eccb70c766b4522d9ffcd93a0cdccb1913d7d197a11bfcf1ca7e7e61103de50`; exact Godot 4.7.2.

[Focused gate](https://github.com/mmilja/project-starfall/actions/runs/51496066664) passed and [full Windows verification](https://github.com/mmilja/project-starfall/actions/runs/51496070307) passed all 21 jobs, including exact L09 rail checks, with artifacts 17732915680, 17732094026 and 17732093987 (exact head). Native and post checks ran concurrently; post aggregate artifact appeared at 03:32:07 UTC, about 34m23s from workflow creation around 02:57:44 UTC. Native proof artifact appeared at 03:15:25 UTC; its aggregate was green by the 03:50 check. These are artifact timestamps, not falsely precise gate or implementation durations. No timeouts reduced or coverage deleted. PR #445 merged at `ae5ddb7d52c22abda40be7bdcc3a3cc225eb30a6`, tree `f8e1373eb63184a843c8683386b0be1c4f627bd2` verified equal to tested head tree. See [PR #445](https://github.com/mmilja/project-starfall/pull/445).

The complete reports can be regenerated from compressed rows committed here (order does not affect the stable case-key comparison):
```sh
gzip -dc docs/design/evidence/encounter-lab/baseline/baseline-*.jsonl.gz > baseline-rows.jsonl
gzip -dc docs/design/evidence/encounter-lab/post/post-*.jsonl.gz > post-rows.jsonl
python tools/encounter_balance_report.py --plan docs/design/evidence/encounter-lab/Scenario-Manifest.json --baseline baseline-rows.jsonl --post post-rows.jsonl --attack-key-space model --markdown matched.md --json matched.json
```

The dedicated Encounter Lab workflow can be manually dispatched with `baseline` or `post` on a pinned source ref. Keep source, fitting/rank/seed plan, pilot and actual outcomes pinned; add new diagnostic policies separately instead of changing an old case and calling it matched.


