# RC7 music, sound, effects and parallel UI polish

## Scope and decisions

Fifteen substantial iterative cycles, requested 30 December 2026 after the fifteen performance/UI/CI cycles. In each cycle, audit the current game across soundtrack, mix and transitions, accepted sound effects and critical warnings, visual combat feedback and accessibility. Independently audit UI usability and visual hierarchy. Implement warranted changes, then reassess the integrated result. Do not equate one small fix with a completed cycle, or invent changes to reach a quota.

- Keep gameplay, damage, difficulty, progression, encounter certification, warning timing/geometry, input authority, and saves unchanged.
- Preserve the original Starfall art language and generated-only non-engine media. Document original synthesis or generated asset provenance; no externally sourced music or samples.
- Keep effects concise, readable, appropriate to their source, and clearly separated from critical alerts. Maintain independent settings and reduced-flash/high-contrast behavior.
- Preserve every existing mandatory test and exact proof. Use focused CI on changes and exact combined verification at integration; develop independent patches while CI runs. No new public release is authorized by this polish request.
- Report each cycle's concrete changes, measured evidence, exact qualification, and remaining subjective listening or readability checks. A numerical or headless pass is not equivalent to physical-device audio/visual review.

## Cycle register

Baseline: `f6e4b51918d0fc88ca516a078d75ad530ee83645` (all prior 15 runtime/UI/CI cycles complete).

| Cycle | Audio | Effects | Parallel UI | Integration |
|---|---|---|---|---|
| 01 | [Score fades, fitted voices and cue priority](RC7-Audio-Cycle-01-Evidence.md) | [Accepted feedback and shield clarity](RC7-Effects-Polish-Cycle-01-Evidence.md) | [Menu interaction and replay status](RC7-UI-Polish-Cycle-01-Evidence.md) | Candidate; exact combined verification pending |
| 02 | [Visible-source warning cues](RC7-Audio-Cycle-02-Evidence.md), [approved fitted routing](RC7-Audio-Cycle-01-Fitted-Routing-Evidence.md) | [Arrival clarity and actual graphical witness](RC7-Effects-Polish-Cycle-02-Evidence.md) | [Test Lab path and readiness](RC7-UI-Polish-Cycle-02-Evidence.md) | Candidate; exact combined verification pending |
| 03 | Prepared separately | Prepared separately | Prepared separately | Pending |
| 04 | Pending | Pending | Pending | Pending |
| 05 | Pending | Pending | Pending | Pending |
| 06 | Pending | Pending | Pending | Pending |
| 07 | Pending | Pending | Pending | Pending |
| 08 | Pending | Pending | Pending | Pending |
| 09 | Pending | Pending | Pending | Pending |
| 10 | Pending | Pending | Pending | Pending |
| 11 | Pending | Pending | Pending | Pending |
| 12 | Pending | Pending | Pending | Pending |
| 13 | Pending | Pending | Pending | Pending |
| 14 | Pending | Pending | Pending | Pending |
| 15 | Pending | Pending | Pending | Pending |

The first integration candidate combines three independently authored, disjoint source/test patches (#557 effects, #558 UI, #559 audio). Each original head remains part of the commit ancestry. Verify the exact combined tree, not simply the individual focused results. Later cycles remain separate until their predecessor is qualified.

Cycle 02 combines exact #560, #561, #563 and #565 source/test changes after the Cycle 01 combined content. The explicit owner-approved eight existing audio call-site substitutions preserve every nonaudio line, including historical fallback; exact E01–E08 behavior and R15 fitted-path assertions remain mandatory. The opt-in native feedback witness independently must pass; optional step status alone is not proof.
