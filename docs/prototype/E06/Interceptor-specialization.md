# E06 — internal Interceptor Pod specialization

[E06 in the playability PR plan](../../design/Starfall-Playability-PR-Plan.md), [equipment ladder](../../design/Starfall-Equipment-Expansion-Design.md) and [E01 shared secondary pilot](../E01/Missile-specialization.md). Local comparison independently staged on E04/E03/E01, not on independent E05. The private fixed Orbital fixture borrows the actual Interceptor before the C05 gear/seed capture. No new public role, persistent tier, extra health/defense charge, ammo refill or score.

| Rank | A: Reach zone (radius / half-angle) | B: Wide cone (radius / half-angle) |
|---|---|---|
| 1 | Stock: 160 px / 45° | Stock |
| 2 | 170 px / 45° | Same |
| 3 | 190 px / 35° | 150 px / 55° |
| 4 | 210 px / 30° | 145 px / 65° |
| 5 | 225 px / 25° | 140 px / 75° |

At most four shieldable bolts, nearest first and original launch order on exact distance ties. Existing input queues; the fixed step actually spends the only current charge and captures origin, direction, time, seed, path, rank, paid geometry and selected bolt IDs. A missed or empty pulse still spends it as stock does. One pulse can remove actual ordinary shieldable straight or curved bolts present in its cone at that instant; no reflection, no mark, no returned projectile, no score and no immunity. Unblockable attacks remain intact; mines, rails, contact and active shield are not reinterpreted. The existing 0.18 s drawn cue matches the actual paid dimensions and offers no continued destruction of later shots.

Stock legacy rank 1 is exact, with the original nearest/tie logic and actual cone geometry unchanged. The candidate is never selectable in public trials or objectives; compatibility guard in the internal case also refuses a bolt that exactly matches a currently required reflection fact. The test attaches that explicit fact to a real curved-bolt object for a compatibility check, not as evidence of a public Trial or Objective rewrite.

Focused Godot checks the actual stock edge/nearest/curve cases and same outcome at A1/B1, long/narrow versus short/wide outcomes at rank 5, paid fixed-step/cap/tie/cue receipt, wrong geometry and heavy rejection, later shot survival and no charge refund, queued activation canceled on pause, same-step milestone not retroactive, and exact versus fresh path/seed attempt behavior. The result is a mechanical fixture comparison, not a balance, human or release claim.
