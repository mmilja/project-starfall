# RC6 N02: actual primary diagnostic evidence

Baseline game RC5 0225e01, Godot 4.7.2. Four optional adapters reuse the actual projectile stream or real sortie beam path. 360 unique rank/fixture-family rows (180 input comparison rows and 180 geometry rows), 1,590 nested fixture cases; all four receipt completion markers passed. The strict expected-ID set was independently constructed for six weapons × ranks 1–30 × two adapter groups. Input parity: 0 wins for tapping among 1,980 distinct held vs six tap comparisons (projectile center/group and actual beam center). Geometry adds seven held/reentry/window fixtures for each rank. Fixed-muzzle moving hurtboxes and synthetic interruption windows are controlled conditions, not actual enemies or boss AI.

At T14→15 Warden declined in every nonzero fixture below, supporting a focused N08 investigation instead of blanket upgrading. Other weapon families show situational geometry effects: Flare large-centered T14 14.83→T15 13.00 but side pair 0→1.83; this is a tradeoff, not a universal regression. T15 Spreader and Pulse were exactly equal in seven geometry fixtures, so geometry or re-entry benefits still deserve targeted further proof rather than assuming every flat row is useless.

| Warden fixture | T14 accepted damage/s | T15 accepted damage/s |
|---|---:|---:|
| Near center | 41.88 | 40.88 |
| Far center | 41.75 | 41.00 |
| Large center | 41.88 | 40.88 |
| Moving target | 7.00 | 6.12 |
| Short opening | 15.00 | 14.38 |
| Reentry | 38.62 | 36.00 |

No claim of relative overall weapon strength from stationary target results. The actual center-only Crossline miss is expected from the lane geometry. Flare and Crossline late nominal payload cliffs may not improve actual contacts in certain fixtures (e.g. actual fixed group Crossline T23–24 both 4.17/s). Prioritize useful landing patterns, preserve held-fire parity. No game code changed. N08 and N09 recheck the same fixtures, real route and boss data before intervention. This does not substitute for the separately running N04 pressure benchmark.

## Reproduce

Run `tools/rc6_evidence.py run --card N02` with each of the four scripts (`n02_projectile_matrix.gd`, `n02_threadbeam_matrix.gd`, `n02_geometry_matrix.gd`, `n02_beam_geometry.gd`), an absolute pinned engine path and separate output path. Combine using 360 expected IDs: ordinary `<module>:T01` to T30 and `geometry/<module>:T01` to T30 for each of the six catalog primaries. Actual beam and projectile geometries intentionally differ in their close baseline fixture. All measurements discard 2s warmup and aggregate 24s.
