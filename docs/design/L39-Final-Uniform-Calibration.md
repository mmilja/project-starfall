# Final uniform calibration handoff (L37)

## Decision and scope

Consolidate the last qualified uniform settings (revision 17, L37). Multiple shared-base increases improved actual enemy pressure, but the automated 50–60% defeat reference per primary at authored sector-entry rank was not achieved. The final blanket attempt was rejected by the existing density and readable-source limits. This is approval to proceed with a playtest candidate, not evidence that the game is already difficult enough.

The calibrated profile is selectable in **Extras → Test Lab → L37 calibrated encounters**. Choose Normal, Expert, Bullet Hell, Expert Bullet Hell, or Bullet Hell ×2, a sector, rank, and fitting. Launch a full sector or choose a seeded isolated encounter. The full sector includes its calibrated terminal boss. Boss-only practice retains the original separate fixture and is unavailable while this profile is selected. Baseline Lab and banking campaign records retain their existing sources. No profile writes, progression or unlocks from calibrated practice. No public release or new campaign mode is implied.

## Exact tested settings and limits

- Source identity: `438e8c42e32ef9b09c335c56565a13b6d6dd2652`, revision 17. Shared nominal health factor 1.4774554437890625; eligible firing interval factor 0.43046721, subject to existing source warning, physical lead and recurrence constraints. Fixed authored sector ladder and source prices remain intact.
- 931 underlying actors after the final accepted increment; 53 additional arrivals at that step, +9.78% combined source budget. Regular Bullet Hell and ×2 derived from the same base; ×2 doubles eligible physical cadence, not arbitrary synthetic contacts. No pilot, player, entry rank, recovery, shield or defeat-definition changes.
- All 19 jobs passed on exact L37 benchmark 51810456109; 1,296/1,296 actual cleared (432/mode), 72/72 per primary in ×2, zero defeats. Normal 2,285 ordinary bolt commits / 36 accepted contacts; Bullet Hell 3,927 / 26; ×2 6,633 / 27. Hits are not a difficulty probability, and most were ship contacts rather than incoming bolts.
- L38 route-conditional health holds are **excluded**; L38 evidence retained for diagnosis only. All 1,296 cleared (2,348/42, 4,018/27, 6,789/37). Removing those holds and the new terminal cadence hold produced Horizon stress 8,477 > 8,192, Armada stress 8,338 > 8,192, Expert Bullet 8,530 after reductions, and a Foundry cancellation failure. Stop further escalation rather than loosen limits or add per-sector exceptions.

## Evidence and verification

The L37 and L38 exact archive rows, contexts and summaries are included under `docs/design/evidence/base-difficulty/`. Earlier experimental workflows and branches retain their source history at the immutable L37 and L38 evidence commits; only the final L37 dedicated source and matched-entry workflows are added to the main workflow set to avoid a new collection of skipped CI jobs. The existing per-PR focused gate and complete Windows gate remain unchanged. The new Lab selector is exercised in actual menu launch, full sector entry, seeded isolated ×2, same-seed repeat and nonbanking verification. The final source, focused Windows, matched entry benchmark, and full Windows playtest must be green on the consolidation head before merge. No custom timeout. Real human readability, challenge, input feel and audio still need playtesting.
