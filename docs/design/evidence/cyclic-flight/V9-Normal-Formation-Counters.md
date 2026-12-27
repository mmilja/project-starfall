# Normal formation counters (V9 diagnostic only)

Owner requested checking both formations, including strategy and shields. Frozen source 88a868e18fd22a53807346025f04858ea6fa0343; game tree d603a0e65cd82a32db172c6b3661321ed42fdd5b. This is a separate sensitivity experiment; never replace any original benchmark rows, blend these outcomes into the denominator, or claim human fairness from automated clears.

At 936/1296 verified original isolated flights the 7 Normal defeats were 5 Orbital Defense r18_dive_screen cases (rank 3, 2 Flare, 2 Threadbeam, 1 Crossline) and 2 Hive r21_4_3 cases (rank 8, Plasma Spreader). All seven original cases entered with zero shields, had zero recovery offers/collections, and spent both real secondary charges. All six full-stage Normal reference trials cleared. The late-wave isolated fixture is not a full campaign run.

Two interventions ran independently on each of the seven exact failed cases, retaining source proof, real scene physics, original threat priority, real Stock secondaries and the full physical 18-tick (300 ms) decision FIFO:

1. Aim-only forecast lead +0.15 s: moving target intercept point predicted slightly further ahead, no shields added, no change to dodge policy, firing rate, damage or any gameplay statistics. All seven cleared.
2. Carry-in sensitivity: three hypothetical previously collected passive shields applied through the actual RunState pickup contract at fixture start (cap respected, no mid-encounter additions), original aiming retained. This models a plausible prior-wave carry-in state; no actual preceding shield pickup is asserted. Four of seven cleared; the other three eventually died after consuming their shields. It is not a replacement for the zero-shield calibration.

| Formation / initial primary | Failed original | Aim-only clear | Three carried-in shields clear | Aim-only completion / unshielded hits |
| --- | ---: | ---: | ---: | --- |
| Orbital / Flare | 2 | 2 | 0 | both 55.567 s / 0 |
| Orbital / Threadbeam | 2 | 2 | 2 | both 8.983 s / 1 |
| Orbital / Crossline | 1 | 1 | 1 | 62.100 s / 1 |
| Hive / Plasma Spreader | 2 | 2 | 1 | 55.150 s / 6; 69.650 s / 7 |
| Total | 7 | 7 | 4 | |

All 14 diagnostic flights completed technically: exact frozen certificate equality, 18-tick min/max actual delay, no timing violations, no gameplay/script error, no bank, shield ledger reconciled against actual accepted contacts. Raw archived rows: V9-Normal-Formation-Counters.jsonl.gz, SHA256 cce7e162ea185aff5a8066aa9fd8f50b5ebc85beb6f128e1961c3d2cf60f205b. Diagnostic script tools/entry_formation_counter_diagnostic.gd.

Recommendation: keep enemy persistence and existing uniform balance for the playtest candidate. Aiming ahead is a demonstrated counter even without shields; retained shields provide additional protection but cannot remedy systematically poor aiming (Flare and one Hive root). Hive still has very narrow margin with the aim-only strategy; future playtest should examine readable enemy movement, actual shield availability and human tactics. No production changes, no weakened acceptance, no new scalar tuning.
