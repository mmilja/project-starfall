# First parallel native minimum-entry benchmark

Status: diagnostic complete; **not release qualification**. The previously published serial verifier remains required. No game code or balance changes.

Exact run: [52176204936](https://github.com/mmilja/project-starfall/actions/runs/52176204936), source `e4282f417231e7fbd03d56d5b228ddb8e0ce5d08`, game tree `f88ae3b0e51aadf80b2a043db747ed433ea604e8`. One native export ([artifact 18001943476](https://github.com/mmilja/project-starfall/actions/runs/52176204936/artifacts/18001943476)), archive SHA-256 `f5551c474313d93757bc8df17693c54470ac6cf79be80740bce049223e792755`, 24 independent Windows cases, maximum 12 simultaneous cases.

## Performance

- Whole workflow: **17:04** (21:45:48–22:02:52 UTC), including packaging, audio, generated-only origin and aggregation. Previous serial native campaign simulation alone: approximately 3:35; this is a comparison of the critical path, not identical campaign coverage.
- Total measured runner time: 101.07 minutes; longest sector job: Final Armada Bullet Hell, 11:18. Sum of actual sector runner measurements: 88.12 minutes.
- All 24 minimum-entry cases cleared; 23/24 passed every per-case check. Hive Bullet Hell had a quiet interval of 8.017 seconds (limit 6 seconds). The diagnostic aggregate correctly failed. All 12 paired-mode duration differences remained below 25% (maximum 24.73%, Event Horizon Expert Bullet Hell), and all 12 density checks passed.
- This first benchmark is not a new progression gate. Its use of the first certified root in every case and authored minimum entry tiers differs from the original serial campaign’s carried tiers and Retry-selected roots. Retain both sets of evidence.

## Actual sector results

| Sector | Mode | Entry tier | Simulated seconds | Quiet seconds | Case wall seconds | Result |
| --- | --- | ---: | ---: | ---: | ---: | --- |
| Orbital Defense | Normal | 3 | 230.550 | 3.250 | 32.418 | Pass |
| Orbital Defense | Expert | 8 | 211.917 | 3.067 | 34.808 | Pass |
| Orbital Defense | Bullet Hell | 3 | 253.700 | 3.250 | 198.483 | Pass |
| Orbital Defense | Expert Bullet Hell | 8 | 255.850 | 2.983 | 164.444 | Pass |
| Dead Colony | Normal | 6 | 273.750 | 5.917 | 36.902 | Pass |
| Dead Colony | Expert | 11 | 278.183 | 5.917 | 64.582 | Pass |
| Dead Colony | Bullet Hell | 6 | 297.400 | 2.783 | 389.128 | Pass |
| Dead Colony | Expert Bullet Hell | 11 | 295.967 | 2.750 | 225.228 | Pass |
| Crimson Nebula | Normal | 8 | 369.483 | 3.533 | 83.856 | Pass |
| Crimson Nebula | Expert | 13 | 339.117 | 3.617 | 58.072 | Pass |
| Crimson Nebula | Bullet Hell | 8 | 383.917 | 3.533 | 380.777 | Pass |
| Crimson Nebula | Expert Bullet Hell | 13 | 398.017 | 3.633 | 263.162 | Pass |
| The Hive | Normal | 8 | 355.950 | 2.417 | 74.601 | Pass |
| The Hive | Expert | 14 | 334.067 | 2.417 | 90.889 | Pass |
| The Hive | Bullet Hell | 8 | 369.400 | 8.017 | 414.151 | Pacing fail; cleared |
| The Hive | Expert Bullet Hell | 14 | 366.700 | 2.017 | 544.411 | Pass |
| Event Horizon | Normal | 9 | 354.783 | 3.267 | 40.540 | Pass |
| Event Horizon | Expert | 14 | 373.383 | 3.533 | 60.105 | Pass |
| Event Horizon | Bullet Hell | 9 | 389.117 | 3.333 | 501.880 | Pass |
| Event Horizon | Expert Bullet Hell | 14 | 465.717 | 4.250 | 478.531 | Pass |
| Final Armada | Normal | 9 | 353.683 | 3.183 | 37.071 | Pass |
| Final Armada | Expert | 14 | 357.883 | 3.417 | 50.511 | Pass |
| Final Armada | Bullet Hell | 9 | 374.267 | 3.467 | 651.474 | Pass |
| Final Armada | Expert Bullet Hell | 14 | 428.967 | 5.167 | 411.114 | Pass |

## Next step

Maintain the current pacing restriction and investigate the Hive result without changing the shipped game. Complete the separate actual progression-contract fixture verification and a second measured parallel benchmark before switching any required gate.

## Hive quiet-interval follow-up

Read-only replay of the exact published Windows PCK with matching Linux 4.7.2 editor, first certified Hive Bullet Hell root `0000000000000000000000000000070b`, entry tier 8, unchanged pilot and per-tick observer. Result matched the Windows case exactly: 369.400 seconds, 8.017 seconds quiet, 72 cyclic repeats, 142 attributed bolts, source/settlement 6211, one pacing failure. During the longest quiet interval in `r21_1_3` from simulation time about 36.35 to 44.37, the only surviving actor was `r21_1_3_relief`. It moved from y=-8.7 to y=-50, then remained there through the sampled 37–44 second interval with 33 HP and no counted threat. Its certified recurrence period is 930 ticks (15.5 seconds). Thus the failure is a real off-screen pause, not simply hit-count or timing variance. Preserve the 6-second restriction and current release unchanged. Gameplay adjustment awaits owner direction/human playtest.

## Historical progression reference

The one-time actual serial verification [52179212467](https://github.com/mmilja/project-starfall/actions/runs/52179212467) succeeded on 28 December 2026 UTC: 24 full clears, 20 contiguous actual historical rank links, no failures, maximum paired duration delta 0.221 and worst quiet 5.933 seconds. The downloaded artifact was independently checked against its exact digest. The generated non-game test fixture is pinned under [tools/fixtures](../../../tools/fixtures/README.md) so subsequent jobs need not repeat the historical campaign or rely on artifact retention. These are historical facts, not freshly flown current transitions.

The combined diagnostic workflow exports one package for all 24 sector tests and its five dedicated progression probes. It requires the exact historical fixture digest and checks actual current Continue/Retry in four modes, including an independently verified standalone clear for Normal. It remains opt-in and does not replace the required serial release gate.

The [combined native benchmark](Parallel-Native-Combined-Benchmark-2.md) completes the second measured run and records the five actual progression outcomes.
