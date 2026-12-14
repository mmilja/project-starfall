# C09 — internal Threadbeam precision comparison

[Playability PR plan](../../design/Starfall-Playability-PR-Plan.md) C09 / [primary rung sketches](../../design/Starfall-Next-Review-Design.md). Dedicated comparison loaner only: no public eligibility, profile ownership, loadout commit, record or cap change. C06 shared launch integration and C07/C08 sequencing still need separate verification.

Legacy uses an exact nearest hit ray to the bounds diagonal with a 0.60 s ramp; the 160 px cone in neighboring code belongs to Interceptor Pod. Ranks 1–3 retain the shipped ray, contact eligibility and timing. Ranks 4–10 still require an exact ray hit. An **unapproved internal comparison parameter** uses 75% of logical field height as the finite ray length (720 px in Classic), plus the stated rank reach increments; this is shorter than the Legacy diagonal and needs encounter calibration before any publication decision. The center-bearing tolerance only rejects grazing contacts, not aim or auto-tracking.

| Rank | Ramp | Classic candidate reach | Maximum grazing center bearing | Sustained after uninterrupted ramp |
|---|---:|---:|---:|---:|
| 4 | 0.55 s | 720 px | 45° | 42 units/s |
| 5 | 0.50 s | 720 px | 40° | 42 units/s |
| 6 | 0.50 s | 728 px | 40° | 42 units/s |
| 7 | 0.45 s | 728 px | 40° | 42 units/s |
| 8 | 0.45 s | 728 px | 40° | 46.2 units/s |
| 9 | 0.40 s | 728 px | 37° | 46.2 units/s |
| 10 | 0.40 s | 736 px | 37° | 48.3 units/s |

The candidate ramps from the existing rank-three floor/ceiling (12 → 42), never multiplies raw damage by the current high rank. Only full sustained same-target lock gets the bonus. A different enemy, boss/part, empty ray, release, pause, replay or change of expanded rank clears ramp and fractional damage; Legacy 1–3 keeps its current continuous tier-change behavior. Existing separate support effects such as Signal Dart are unchanged.

A nearer eligible **arming mine** consumes that beam step, defuses without bonus score, and clears the lock and remainder. A farther arming mine behind a nearer valid contact remains intact. Active mines stay dangerous and cannot intercept/reset the beam. Closest-hit tie behavior is preserved. No new mine timers or extra hits.

Focused Godot checks use actual enemy instances and ray collisions, real Command Bastion exposed-part instances, and the actual mine detector. Results are mechanical fixture evidence, not a balance, human legibility, release or public playability claim.
