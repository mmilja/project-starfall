# C10 — Crossline internal alternating-lane comparison

[Playability PR plan](../../design/Starfall-Playability-PR-Plan.md) C10 / [primary rung sketches](../../design/Starfall-Next-Review-Design.md). Dedicated comparison loaner only. C06 shared launch integration and C07–C09 sequence remain prerequisites. Nothing in this candidate selects a public version or changes profile equipment, public cap, records or enemy balance.

Legacy ranks 1–3 keep ±9°/±12°/±15°, 0.125 s, mirrored six-pixel muzzle offsets and one payload. Each proposed higher-rank cycle still launches one exact parallel-angle lane on the currently indicated left/right side. The visible fitting flips on actual emission only. Tier loss/gain resets the *rung pattern* but not the next already advertised side, preserves launched shot parameters, and does not reset cooldown. A fresh attempt starts left.

| Rank | Cycle | Angle magnitude on the scheduled side |
|---|---:|---|
| 4 | 0.125 s | 17° |
| 5 | 0.125 s | 17°; every fourth left/right pair uses 10° instead |
| 6 | 0.125 s | Alternate wide 17° / narrow 12° between whole two-shot pairs |
| 7 | 0.118 s | Same pairs, faster cycle |
| 8 | 0.118 s | Same pairs; every fourth shot is a 7° single lane instead |
| 9 | 0.118 s | Rank 8 plus 8° first shot after a real 0.20 s released interval; retains the advertised side |
| 10 | 0.110 s | Strict alternation of wide/narrow pairs, no center burst or re-entry exception |

One projectile per cycle, one-unit payload, 800 px/s and no piercing, splitting, fan, tracking or automatic centered coverage. Release can skew the upcoming angle at rank 9 only after real released time, not by holding Toggle off; no cooldown reset. Focused Godot checks the actual visible side cue with reduced decorative effects, target hits on both offset lanes versus a recessed center body, precise Legacy trajectories, cadence, release, loss and Retry. These are mechanical fixture results, not a balance, physical-input or release claim.
