# L08 — complete Encounter Lab baseline, review and decision path

## What and why

The objective is to identify repeatable problems in actual authored enemy groups and their interaction with weapons, progression and pilot decisions, **not** to enforce a target win rate, a universal percentage-damage staircase, or a longer campaign. Sector context reflects authored threats and rank progression. Human enjoyment, readability, reaction, full-sector difficulty and reference-PC performance remain distinct questions.

The dedicated [baseline run](https://github.com/mmilja/project-starfall/actions/runs/51486558903) completed all 12 matrix groups and aggregate successfully. Artifact 17729623107, SHA-256 `364f6a26a62e572179c2569cadf2867ad282fa1aef35001c395cc54e95fa123f`, exact source head `985ba61c907fe2bea23d72fd51bc673ea65f5499`, game tree `e5f7750ec5807e6a5b63103630d746cc65fb1019`. The latter equals the qualified merged Lab game source. Frozen scenario manifest SHA and exact pilot SHA are in the identity receipt. All 48 shard log hashes retained there. Independent local revalidation of the artifact rows passed against the full manifest: 4,752/4,752 unique cases, zero harness errors, 198 seeded situations; all 24 enemy models observed. No local incomplete rows were mixed into this result.

See [complete descriptive baseline](L08-Encounter-Baseline-Report.md), [baseline identity and compressed rows](evidence/encounter-lab/baseline/). To independently regenerate the full machine/Markdown report, concatenate the six gzip streams (ordering is immaterial to stable case validation), then run the existing analyzer against the original manifest:
```sh
gzip -dc docs/design/evidence/encounter-lab/baseline/baseline-*.jsonl.gz > baseline-rows.jsonl
python tools/encounter_balance_report.py --plan docs/design/evidence/encounter-lab/Scenario-Manifest.json --baseline baseline-rows.jsonl --attack-key-space model --markdown baseline.md --json baseline.json
```

## Actual results

| Policy | Clears | Losses | Censored alive | Median clear |
|---|---:|---:|---:|---:|
| All | 4592/4752 | 16 | 144 | 8.00 s |
| Targeted | 3492/3564 | 0 | 72 | 6.63 s |
| Stationary center fire | 1100/1188 | 16 | 72 | 9.55 s |

These are isolated packets, not campaign clears. Targeted results are 98.0% and center 92.6%, unlike full-campaign center-fire results: fresh controlled ranks and charges deliberately do not model sustained sector attrition. Low-rank center accounts for all 16 losses (Orbital). Every targeted nonclear is specifically the Hive Queen's Corridor with fitting B; all other targeted cases clear, all four modes. Normal/Expert median peak bolts 1 for targeted runs; Bullet Hell / Expert Bullet Hell 3. This shows observed projectile pressure differs, not that those modes are sufficiently hard for a person. Crimson and Horizon targeted runs incurred zero accepted unshielded contacts; Dead Colony 92 contacts across 80/720 targeted runs, Armada 36 across 36/720. Isolated metrics do not justify adding blanket damage, HP, or arbitrary density.

## Evidence-led decision rules

- **Queen's Corridor:** fitting A (Threadbeam/Anchor/Engine) clears every targeted run; fitting B (Flare/Sweep/Reflection) remains alive and unresolved 72/72. Both seeds, all modes and all rank bands. Stationary center has 48 unresolved Queen's Corridor cases, and 24 guarded-dives unresolved; the latter also has losses at low rank. The frozen targeted policy approximates conventional direct aim and does not model every weapon's fork geometry or time-on-target across armor windows. A whole-fitting comparison cannot isolate one weapon or guarantee fair counterplay. Investigate with actual alternate-input diagnostics before changing the game, do not treat these as harness errors or fake clears.
- **Pressure/recovery:** total 31 pressure-review flags, 59 fitting-review flags, 160 tier-review flags, all descriptive triage. Higher tiers sometimes take longer/plateau when encounter arrival timing, split geometry or objective locks dominate. The all-tier fixture and source audits independently checked cadence and geometry. No universal damage% buff is supported by these flags; keep fixed ladder and role tradeoffs. In particular later-sector low contact counts justify further human design/pressure review, not a single scalar optimization.
- **Source demonstrations:** all models observed in the full matrix. Short kills are not proof a special attack is broken; the separate 17 actual observation flights deliberately allowed source commitments. See L07 signature report. The earlier confirmed mirrored Gantry warning width issue has a narrow presentation-only candidate, with timing, owner, damage, HP, budgets and source unchanged.
- **Next:** targeted Queen's Corridor counterplay diagnosis, integrate only genuinely supported correction(s), native regression and the exact same 4,752 post case keys, compare outcomes, source identities and subgroup effects. No public release or unrelated content.
