# E03 — internal Warden Missile Rack specialization

[Playability PR plan](../../design/Starfall-Playability-PR-Plan.md) E03 / [equipment ladder](../../design/Starfall-Equipment-Expansion-Design.md) / [E01 shared secondary pilot](../E01/Missile-specialization.md). Staged independently of E02. This private Orbital fixture borrows the existing Rack **before** C05 captures the actual gear and attempt seed. It reuses E01's finite real milestone observations, path/seed context, step settlement and fresh secondary input handling. No public gear, rank, profile or launch selection, no new module or new milestone budget.

## Named comparison rows

| Rank | A: Fast narrow lock | B: Patient guidance |
|---|---|---|
| 1 | Original 680 px/s, most aligned visible forward target, immediate guidance | Identical Rack |
| 2 | 720 px/s, same selection and guidance | Same |
| 3 | 760 px/s, accepts visible eligible targets only within ±30°, immediate guidance | 760 px/s, original forward selection, first 0.08 s flies straight |
| 4 | 800 px/s and ±25°, immediate guidance | 800 px/s, 0.12 s initially straight |
| 5 | 840 px/s and ±20°, existing instantaneous guidance (not a fictitious faster turn) | 840 px/s, 0.16 s initially straight, then turn capped at a candidate 360°/s |

Stock remains exact, including its directly selected visible forward target. A's tighter ranks prevent surprising wide acquisition; absent a legal target, it travels straight while still consuming the ordinary charge. B preserves wider selection but initially commits to the intended travel line; the turn rate shown for B5 is an **unapproved internal comparison value**. At a physics step that straddles the delay, only its guided remainder may turn. No target is acquired after launch or replaced if lost, including same-ID reuse or another terminal with the same part index.

One projectile costs one existing Rack charge, capacity stays one and each eligible collision stays at three damage. No split, pierce, extra life/rank protection, auto-refill, added score, new mark semantics or rule change for other secondaries. Snapshot includes the actual seed root, rank/path, launch origin/aim, target identity, speed, delay and turn behavior. Existing collisions operate along its actual swept path and can still be stopped by an intervening actor. Bounded by real field going out of bounds and an internal 1,800 px path cap. Snapshot persists across later milestone rank changes. Existing Stock ignores optional specialization effects without changing its tested ability.

Focused Godot checks exact rank-one Stock trajectory, both rows, hidden/wide eligibility, fractional delayed guidance, no retarget, original projectile speed after gaining rank, actual existing center terminal part damage, real charge/empty press and fresh Retry. One real obstacle comparison: stock struck the nearer obstruction for 3 and missed its chosen farther body; the B3 delay passed the nearer obstruction and struck the still-original farther body for 3. This demonstrates one distinct handling choice, not a balance result or evidence for a public choice.
