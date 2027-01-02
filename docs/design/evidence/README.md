# Balance and verification evidence

Evidence is versioned by source SHA, seed cohort, pilot, rank/fit, mode and denominator. An older pass does not certify a later candidate. Isolated encounters, complete sectors and native release qualification answer different questions.

## Start with the evidence for your question

| Question | Report |
| --- | --- |
| What did the independent reviews observe? | [Dated review archive](2027-01-01-independent-reviews.md) |
| Where can I reproduce the Cycle 14 Crossline comparison? | [Fitting evidence](../../low-level/Starfall-Measured-Cycle-14-Crossline-Fitting-Evidence.md), [diagnostic probe](../../../tools/measured_cycle14_crossline_fitting_probe.gd) |
| Where can I reproduce the #609 entry damage and six-primary comparison? | [Damage continuity diagnostic](../../low-level/Starfall-Entry-Damage-Continuity-Diagnostic.md), [matched receipts](entry-damage-continuity), [optional Lab probe](../../../tools/entry_damage_continuity_probe.gd) |
| What verified the latest engineering phase? | [#607 qualification](../../low-level/Starfall-15-Measurable-Cycle-Register.md#final-hosted-qualification-and-merge) |
| What did the current cyclic entry benchmark actually measure? | [V9 completed entry summary](cyclic-flight/V9-Completed-entry-summary.md), [qualification receipt and provenance](cyclic-flight/V9-Entry-Qualification-Receipt.md) |
| How did independent ×2 full-sector repeats perform? | [V9 completed repeat summary](cyclic-flight/V9-Completed-x2-repeat-summary.md) |
| Why did some Normal formations fail, and what counters were investigated? | [V9 Normal formation counters](cyclic-flight/V9-Normal-Formation-Counters.md) |
| How did we identify stall and reentry issues? | [V9 stall-risk and repeat checks](cyclic-flight/V9-Stall-Risk-and-Repeat.md), [V8 failure investigation](cyclic-flight/V8-Failure-Investigation.md) |
| What changed before cyclic paths? | [L42 qualification](base-difficulty/L42-Qualification-Receipt.md), [L42 outcome](base-difficulty/L42-Completed-summary.md), [L41 outcome](base-difficulty/L41-Completed-Summary.md) |
| What difference did reaction time make? | [L40 matched reaction pilot](base-difficulty/L40-Completed-Summary.md), [model contract](../L40-Human-Reaction-Pilot.md) |
| Why are hits not a monotone difficulty metric? | [L35 hit-variance audit](base-difficulty/L35-Hit-Variance-Audit.md) |
| What was changed or rejected during the second large performance/UI audit? | [Big cycle 2 evidence](../../low-level/RC7-Big-Cycle-2-Evidence.md) |
| What has each large performance/UI/CI cycle fixed? | [Cycle register](../../low-level/RC7-Performance-UI-Cycle-Register.md), [Big cycle 3 evidence](../../low-level/RC7-Big-Cycle-3-Evidence.md) |
| What is the release/package proof? | [Windows candidates](../../Windows-Candidates.md) |

## Method and interpretation

- For testing difficulty, use the [Encounter Lab methodology](../Encounter-Lab-Automated-Balance-Plan.md) and [shared-base difficulty design](../L20-Shared-Base-Difficulty-Design.md). Group formations by behavior and enemy type; retain sectors as source, entry-rank and fitting context.
- Compare exact matched seeds, fits, entry tiers and pilot settings. Distinguish clears, genuine fatal defeats, unfinished/stalled fights, rejected inputs and invalid runs. Do not count invalid or incomplete cases as deaths.
- Compare Normal, regular Bullet Hell and ×2 separately. The 300 ms baseline models delayed decisions, not random errors; ×2 is the stress profile, not an actual campaign difficulty.
- A per-primary 50–60% ×2 defeat acceptance target is not the same as the whole sample or whole-sector defeat rate. Keep distinct sample sizes visible.
- Use evidence of a source-owned attack, actual hazard overlap, accepted contacts and persistence to explain observations. Don't assume every non-hit projectile was actively dodged or use damage events per volley as projectile accuracy.

## Archive

The [base-difficulty folder](base-difficulty/) retains the sequential L20–L42 calibration receipts and trial outcomes, including unsuccessful experiments. The [cyclic-flight folder](cyclic-flight/) holds the separate V8/V9 experiment evidence and compressed exact rows/context records. Do not overwrite or delete historical data during a documentation cleanup. A later receipt can supersede an earlier interpretation without rewriting the earlier measurement.

For new reports record the source and build identity, valid denominator, exact observation limit, pilot settings and comparison control; link raw results and describe what remains for human validation.
