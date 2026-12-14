# E04 — internal Relay Pod specialization

[Playability PR plan](../../design/Starfall-Playability-PR-Plan.md) E04 / [equipment ladder](../../design/Starfall-Equipment-Expansion-Design.md) / [E01 shared secondary pilot](../E01/Missile-specialization.md). Staged on E03/E01 only, independently of E02. Private fixed Orbital loaner uses the existing E01 independent milestone ledger and C05 attempt identity. No fit ownership, launch menu, new rank tree, secondary bonus score, health, extra charge, auto-refill or public role selection.

| Rank | A: Quick deployment (anchor / delay / spread) | B: Set and cover (anchor / delay / spread) |
|---|---|---|
| 1 | Stock: 44 px / 0.55 s / ±0.055 rad | Same |
| 2 | 44 px / 0.50 s / ±0.055 rad | Same |
| 3 | 34 px / 0.42 s / ±0.055 rad | 60 px / 0.60 s / ±0.085 rad |
| 4 | 28 px / 0.36 s / ±0.055 rad | 72 px / 0.65 s / ±0.105 rad |
| 5 | 22 px / 0.30 s / ±0.045 rad | 84 px / 0.70 s / ±0.130 rad |

Each fresh launch spends one of the existing two charges immediately. Deployment snapshots rank/path, seed, origin, aim, anchor, fuse and fan. Only one pattern releases for a pod: three ordinary Relay missiles using existing field bounds at the same stock 680 px/s and three damage each. Body, mine, shield, terminal and field contact still use the real Relay path; no Rail pierce, homing, profile-based aim assist or extra targets. The countdown uses the captured fuse, with the original stock math maintained on old pods. Ship movement, rank changes, pause, or acquiring another charge cannot move, redirect or reset an already-deployed pattern. Retry clears pending and launched ordnance.

Mechanical verification uses actual deployed pods and the real contact path. Stock/A/B rank 1 have the same world anchor, direction and first release frame. B4's halftime cue reads 50%, remains frozen during actual pause, and the original B4 capture releases once after the ship moves and the rank rises. At the test fixture's real 310-pixel target distance, A5 deals 9 to the centered body and 0 to either flank; B5 deals 3 to each; Stock deals 3 to center only. Each successful test costs the same charge. This shows distinct geometry under controlled input, not player balance, readiness, or release approval. A focused fixture and historical Relay campaign regression remain separate evidence paths.
