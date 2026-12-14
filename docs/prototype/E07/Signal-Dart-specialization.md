# E07 — internal Signal Dart specialization

[E07 in the playability PR plan](../../design/Starfall-Playability-PR-Plan.md), [equipment ladder](../../design/Starfall-Equipment-Expansion-Design.md) and [E01 shared secondary pilot](../E01/Missile-specialization.md). Staged on E06; no public gear, rank, records or Signal Dart behavior changes. The private Core loaner reuses the established E01 rank/path ledger and C05 attempt seed; no health, ammo refill or score is attached to the specialization.

| Rank | A: Snap mark | B: Patient mark |
|---|---|---|
| 1 | Stock: 680 px/s, 2.0 s | Stock |
| 2 | 740 px/s, 2.0 s | Same |
| 3 | 820 px/s, 1.8 s | 700 px/s, 2.3 s |
| 4 | 900 px/s, 1.7 s | 680 px/s, 2.5 s |
| 5 | 960 px/s, 1.6 s | 660 px/s, 2.8 s |

The paid fresh press consumes one of the ordinary two charges and emits a single zero-direct-damage dart, with immutable path/rank, seed, speed, origin, aim and duration. No homing, pierce, split, extra dart or automatic refill. It still uses the real Signal Dart eligibility and closest-hit order: only the first valid contact marks, mine and armor restrictions are unchanged, and stock travel remains exact. Its mark lasts from actual impact rather than from launch. If specialization changes before impact, the initial dart still uses its captured speed and duration; the current mark cannot be lengthened by a rank change.

A mark belongs to one exact enemy object, or one exact exposed part of one boss. Only the next legal primary hit on that same live identity before expiry earns the existing +3; neither other parts/targets nor nonprimary damage consumes it. A new paid dart can replace the existing single mark; one projectile cannot repeatedly stack or refresh. At the existing fixed-step ordering the primary is processed before a newly arriving dart, so a mark never retroactively changes an earlier hit. The private countdown reads the actual remaining time; Legacy presentation remains unchanged.

Focused Godot checks exact Stock/A1/B1 impact-frame and duration parity; earlier A5 arrival and B5's longer follow-up after 2.4 s; real hit, miss, expiry boundary, replacement, hidden/ineligible target, held input and Retry; no score or direct mark damage, and a real exposed Command Bastion part plus actual same-step primary ordering. The fixture proves the mechanical trade-off, not player balance, readiness, or release approval.
