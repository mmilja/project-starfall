# L11 — RC7 Encounter Lab final qualification

**Merged and automatically qualified. Human playtest remains open.** Three independent full encounter cycles, 14,256 actual valid flights; all 24 enemy models, all four modes. The two evidence-led corrections are merged on main. This is a technical qualification of the existing six-sector gameplay and testing workflow, not a balance sign-off or public release.

## What we built, how, and why

- [Encounter Lab design and implementation plan](Encounter-Lab-Design-and-Plan.md): replay exact independently selected production encounters without changing career saves, gear ownership, score, unlocks or ordinary campaign retry.
- [Automated balance plan](Encounter-Lab-Automated-Balance-Plan.md): select enemy models, grouping and mechanisms rather than optimizing individual sector variants. Preserve real sector rank and geometry, fixed gates and difficulty budgets as context.
- [Baseline review](L08-Encounter-Baseline-Review.md) and [first matched review](L10-Encounter-Initial-Matched-Review.md): freeze the actual input pilot, seed, rank, gear, policies and manifest; compare genuinely matched outcomes, investigate the cause of discrepancies before proposing changes.
- [Baseline → corrected full report](L11-Encounter-Baseline-to-Canonical.md), [first post → corrected full report](L11-Encounter-Post-to-Canonical.md), [raw data, identities and field-level differences](evidence/encounter-lab/).

The independent coverage selection spans 99 encounter/mode selections × two seed roots; three starting-rank bands, two curated legal fittings and four pilot policies yield 198 situations and 4,752 actual flights per cycle. The 24 enemy models, 54 formation/mechanism families, and 255 model/family × mode objectives are observed in their actual authored combinations, not simulated as isolated abstract damage values. Real target priority, shot geometry, visibility, attacks, timing, physical pickups, adaptive recovery and accepted contacts are recorded. The fixed pilot approximates tactics, not an optimal player. Terminal-only and dependent return chains are covered by full campaign/native verification rather than isolated packet substitution. A 90-second simulated packet censor is not an imposed timeout on full verification.

## Three actual cycles

| Metric | Original baseline | Warning-only post | Canonical recovery post |
|---|---:|---:|---:|
| Valid cases | 4752 | 4752 | 4752 |
| Harness errors | 0 | 0 | 0 |
| Clears | 4592 | 4592 | 4592 |
| Losses | 16 | 16 | 16 |
| Alive unfinished | 144 | 144 | 144 |
| Targeted clears | 3492/3564 | 3492/3564 | 3492/3564 |
| Center-fire clears | 1100/1188 | 1100/1188 | 1100/1188 |
| Median clear time, all | 8.00 s | 8.00 s | 8.00 s |
| Median clear time, targeted | 6.633 s | 6.633 s | 6.742 s |
| Accepted unshielded contacts | 557 | 557 | 555 |
| Shields spent | 0 | 0 | 0 |
| Weapon-upgrade offers | 641 | 687 | 862 |
| Weapon-upgrade collections | 348 | 373 | 536 |

**Every one of the 4,752 case keys retains the identical clear/loss/alive-unfinished outcome across all three cycles.** No source signature, variant, debit, packet signature, target model, or effective-policy/fallback label changed. Corrected versus original: 499 rows differ, all with pickup-offer differences; corrected versus first post: 453 differ. Only two actual flights changed accepted unshielded contacts, each by −1. Both are Dead Colony; no new loss or unfinished case. No damage percentage, enemy HP, attack cadence, rank cap, duration, or drop chance was tuned to maximize these metrics.

### Sector context (canonical cycle)

| Sector | Cases | Clears | Contacts | Median clear s | Offers / collected |
|---|---:|---:|---:|---:|---:|
| Orbital | 576 | 536 | 172 | 7.30 | 164 / 104 |
| Dead Colony | 960 | 960 | 202 | 8.15 | 169 / 141 |
| Crimson Nebula | 480 | 480 | 12 | 8.60 | 50 / 34 |
| The Hive | 1008 | 888 | 89 | 8.43 | 208 / 131 |
| Event Horizon | 768 | 768 | 44 | 5.75 | 170 / 63 |
| Final Armada | 960 | 960 | 36 | 8.10 | 101 / 63 |

These are experimental packet samples with unequal group selection, not sector-wide damage or difficulty estimates. Shot density is differentiated: targeted Median peak bolts Normal 1, Expert 1, Bullet Hell 3, Expert Bullet Hell 3. Expert's tactical complexity remains a distinct question from projectile count. Of 1,584 cases in each rank band, upgrade offers/collections are 634/387 low, 181/113 expected and 47/36 high. This is consistent with the expected recovery hierarchy in the sampled encounters, not a guarantee of campaign drop rates or player attainment. Isolated packets reset rank and charges; they are not sustained campaign attrition.

## What changed and why

1. **Gantry warning** ([PR #445](https://github.com/mmilja/project-starfall/pull/445), [focused diagnostic](L09-Gantry-Width-Candidate.md)). When the real Rail Tender starts charging at 1.6 s, show the precise upcoming rail edges. Committed warning still begins at 2.4 s, attack at 3.15 s. Both mirrored 0.25 s controlled-response cases improved from one accepted contact and 14 overlapping active ticks to zero of each; physical owner, 50q receipt, activation, attacks and cancellation unchanged. The frozen matrix pilot responds only to committed rails; do not credit it with using the new visual cue. Framebuffer readability and human reaction are unverified.
2. **Recovery determinism** ([PR #446](https://github.com/mmilja/project-starfall/pull/446), [causal investigation and raw probe](L10-Encounter-Initial-Matched-Review.md)). 102 rows differed after a presentation-only change. Actual same-seed probes identified native StringName ordering changing which every-other added-wave recovery tokens are selected. Sort the wave IDs lexically before selecting them. This preserves the number of opportunities and the original authored opportunities, physical kill source, loot seed, chance curve, cap and rank rules. The two earlier source versions with only this correction produced identical full slot lists and exact physical offer/collection traces for the diagnostic. Uncorrected catalogue check failed 24/24 real route/mode sources; corrected passes 24/24, with identical source identities and opportunity counts. Native Windows repeated this check successfully. The corrected cycle has more sampled offers/collections because eligible recovery opportunities are now at determinate physical sources. That is a disclosed selection effect, not a balancing buff; do not deliberately choose order by maximizing drops. Monitor actual full-sector progression.
3. **Queen's Corridor** ([real counterplay diagnostic](L09-Queen-Corridor-Counterplay.md)). The frozen pilot still stalls on all 72 targeted Flare/Sweep/Reflection B cases. A geometry-aware flank-fork input pattern cleared all 24 dedicated runs, across all four modes, three rank bands and both seeds, with zero accepted contacts. No armor bypass, false clear, or weapon stat change. This supports counterplay/communication review rather than weakening the enemy or strengthening the weapon. Remaining stationary unresolved guarded-dives and Queen's Corridor cases are recorded as unfinished, not harness faults.
4. **Fixed ladders and challenge**: [actual all-tier evidence](L07-primary-ladder-baseline.md) covers 180 ranks, 1,260 geometry checks, 330 held-fire controls and 1,980 tap comparisons, zero tap-win. Keep meaningful pattern/geometry, cadence and handling changes rather than reduce tier progression to pure damage. The source and mechanism observations ([L07](L07-signature-observation-report.md)) complement the isolated outcomes. No blanket HP, damage, firing rate or campaign-length adjustment was supported by this run.

## Validation and timing

Original baseline [13/13 jobs](https://github.com/mmilja/project-starfall/actions/runs/51486558903) and first post [13/13 jobs](https://github.com/mmilja/project-starfall/actions/runs/51496066598) have the exact evidence recorded in the first matched review. Corrected post [13/13 jobs](https://github.com/mmilja/project-starfall/actions/runs/51508832058) used source `c287dd2e9eb59eb3490c53caebe23451aa5e7e58`, game tree `4a22aa1bd9a9205fa4532f0b6fec7bc03cd681e7`. Artifact `17739085721` SHA-256 `e2efed1033c25b7cdbbe41a4a30d5239e75e483a3358981c654493500b782267`; 48 shard log hashes in canonical identity; same plan SHA `5b352782b22dd772a33c123d9965553b0422e508c84e5cfb2d367b81255334d9` and pilot SHA `4eccb70c766b4522d9ffcd93a0cdccb1913d7d197a11bfcf1ca7e7e61103de50`, Godot 4.7.2. Independent analyzer twice validated 4,752/4,752 matched keys without errors.

Documentation EOF normalization followed the corrected matrix dispatch; tested final PR head `a880434740bfb415e7925c7dde49a2a18c6551ab` has exactly the same game subtree and frozen plan/pilot as the corrected matrix SHA. [Focused gate](https://github.com/mmilja/project-starfall/actions/runs/51508956908) 1/1 green and [full Windows verification](https://github.com/mmilja/project-starfall/actions/runs/51508956865) 21/21 green at the exact final head. Native artifacts 17738775245, 17738005253, 17736992244. The actual Windows canonical check recorded `L10 recovery sources=24 failures=0`. PR #446 merged at `83c9e9924a3f224d5ff47f0fc8d8b5ecead99cb6`, verified tree `5f787866e0d76226026eb1a446033dadf7f073b6` equal to tested head tree. No weakened gate, no full verification timeout.

Timing: corrected third-cycle label at 04:24:58 UTC, aggregate artifact/result at 04:57:33, roughly 32m35s. Exact-head fast job logs ran 04:25:57–04:31:37 (~5m40s); full Windows aggregate finished 04:54:52; its extra 24-source L10 check ran 04:39:16–04:44:59 in the parallel Colony job. Matrix and native runs were concurrent rather than serial. A documentation trailing-blank-line failure on the preceding head required the exact new focused/full rerun but did not change game code. Ordinary focused-only and this high-risk source correction have different gate costs; do not interpret this as the typical PR merge pace.

## Reproduce and inspect

```sh
gzip -dc docs/design/evidence/encounter-lab/baseline/baseline-*.jsonl.gz > baseline-rows.jsonl
gzip -dc docs/design/evidence/encounter-lab/post/post-*.jsonl.gz > post-rows.jsonl
gzip -dc docs/design/evidence/encounter-lab/canonical/canonical-*.jsonl.gz > canonical-rows.jsonl
python tools/encounter_balance_report.py --plan docs/design/evidence/encounter-lab/Scenario-Manifest.json --baseline baseline-rows.jsonl --post canonical-rows.jsonl --attack-key-space model --markdown comparison.md --json comparison.json
# Repeat with --baseline post-rows.jsonl for the correction-only comparison.
# Exact editor, full imported game source, isolated nonbanking Lab:
Godot --headless --path game --fixed-fps 60 --script ../tools/l10_recovery_order_smoke.gd res://rc/private_core_entry.tscn
```

The canonical directory contains the full final 4,752 rows and identity, both pairwise field differences, and the 24-source before/after catalogue proof. The first matched review preserves the original two complete cycles and causal one-case probe. Future matrix executions can use the dedicated workflow on pinned source and compare against this canonical reference, retaining separate diagnostic policies rather than changing the frozen pilot.

## What remains

Automated analysis and verification are complete for this scope. No campaign expansion or new content. Human validation still decides whether sectors are difficult and fun, whether escalation is distinct across modes, whether shot patterns and upgrade differences read clearly, whether bosses are appropriately enduring and whether rank gains feel rewarding rather than overwhelming enemies. Use the complete campaign in conjunction with Lab to inspect real attrition, equipment acquisition, warning readability and Windows reference-PC performance. No public release or replacement playtest ZIP was made as part of this verification. Keep the current fixed ladder and balance baseline until a specific new problem has evidence.
