# L41: shared-base difficulty, 300 ms reference

Marko chose the 300 ms delayed-decision model as the reference and requested one further combined difficulty round: hull health, eligible firing frequency and real enemy arrivals, without sector-specific holds. The original L40 300 ms control contains 1,296 flights, identical seeds and sector entry tiers, zero defeats, Normal/Bullet Hell/Bullet Hell ×2 ordinary bolt commits 2,530/4,165/7,022 and accepted hits 61/88/122 (incoming projectiles 30/67/99). The 0 and 150 ms controls remain unchanged.

A full +5% health-only rehearsal exceeded the former 8,192-q sector ceiling: Event Horizon ×2 8,477 and Final Armada ×2 8,338, with the latter Expert Bullet optional density 8,530 even after twelve reductions. Marko explicitly requested removal of that ceiling. Revision 19 therefore uses an uncapped **sector-wide** ledger, keeping exact positive finite receipt totals, per-packet price bounds, threat overlap accounting, source identity, gate/terminal order, warning, dodge-path and return-branch validity checks. Older revisions retain their prior signed limits, so the existing L37 selected profile remains reproducible. Expert no longer removes otherwise legal optional wings to fit an arbitrary sector maximum. No per-sector exception.

The full combined increment uses nominal health ×1.05 over L37 (cumulative 1.551328215978515625, actual authored HP quantized and measured), +5% terminal HP, eligible ordinary direct intervals 0.43046721→0.387420489 with existing physical cue/open-window constraints, and 11 additional authored arrivals subject to unchanged per-packet geometry and source checks. Terminal cadence retains the prior globally admitted schedule to preserve component-destruction cancellation; no new sector-specific hold.

Revision 19 is deliberately distinct from rejected revision 18. The selector remains L37 revision 17; revision 19 is isolated/nonbanking test-only until a candidate is qualified and explicitly promoted. Normal is the shared source; Bullet Hell and ×2 derive from it. Existing player stats, ranks, damage, pickups, support, pilot decisions and duration are unchanged.

Run 18 source-matched shards at 300 ms, 72 flights each. Report actual defeat, unfinished, source HP/arrivals, firing intervals, ordinary projectile commits and accepted contacts by cause at each mode and per-primary loss rate. No match against instant or 150 ms profiles for tuning decisions. Verify every delayed command receipt and same seed/rank/fit. Do not equate any hit with a defeat. Final promotion requires full qualification and owner's decision.

## Completed exact benchmark (26 December)

All 19 comparison jobs in [run 51945516717](https://github.com/mmilja/project-starfall/actions/runs/51945516717) passed. Exact tested source `28ff06d772df3f6b415a811a925e02de507d55cb`, game tree `c74b8ab68a567427cfa35eee5b6c8409baabc83a`. All 18 raw shards were independently verified with `tools/l41_delayed_entry_report.py` against the pinned L40 300 ms control; the resulting summary, contexts and rows matched the remote aggregate byte for byte.

| Mode | Bolts | Contacts | Defeats | Unfinished |
|---|---:|---:|---:|---:|
| Normal | 2,530 → 2,593 | 61 → 68 | 0 → 0 | 0 → 0 |
| Bullet Hell | 4,165 → 4,214 | 88 → 80 | 0 → 0 | 0 → 0 |
| Bullet Hell ×2 | 7,022 → 7,143 | 122 → 121 | 0 → 0 | 0 → 0 |

All six primaries cleared 72/72 ×2 flights. All 24 models appeared in each mode. The defeat target **was not reached**. No human difficulty or balance claim follows. Source census: actual retained hull HP +11.44%, paid source budget +9.02%, 11 added actors. The direct interval reduction remains conditional on existing source constraints.

Evidence:
- [Complete summary](evidence/base-difficulty/L41-Completed-Summary.md)
- [Complete actual rows](evidence/base-difficulty/L41-Completed-rows.jsonl.gz)
- [Complete source contexts](evidence/base-difficulty/L41-Completed-contexts.jsonl.gz)
- [Exact GitHub evidence](https://github.com/mmilja/project-starfall/actions/runs/51945516717/artifacts/17919304117)

L41 is still an experimental profile, not a balance sign-off. The proposed Windows prerelease is an explicitly isolated, full-game human playtest candidate, requiring a new exact-source campaign admission and native qualification before publication. No existing campaign save or historical Lab control should be silently migrated. Release notes must state the open automated difficulty target and human feedback requirement.
