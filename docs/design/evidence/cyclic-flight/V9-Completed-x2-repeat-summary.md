# V9 matched full-sector repeat

Immutable source: `88a868e18fd22a53807346025f04858ea6fa0343`; game tree `d603a0e65cd82a32db172c6b3661321ed42fdd5b`. [GitHub Actions run 52029121330](https://github.com/mmilja/project-starfall/actions/runs/52029121330): 13/13 jobs succeeded. 26 independently validated real sorties, paired old/cyclic with matching route, root, entry rank, primary and source signature. All use Pulse Cannon, careful pilot, 300 ms (18 ticks) command FIFO, constant boss fire, opt-in bounded stall-risk, revision20 and no bank. No timing violations, script errors, unfinished sorties or sector durations beyond twenty minutes.

| Batch | Flight policy | Clears | Genuine defeats | Accepted hits | Ordinary bolts |
|---|---|---:|---:|---:|---:|
| 1 | Old | 3 | 3 | 52 | 1812 |
| 1 | Cyclic | 2 | 4 | 70 | 2685 |
| 2 | Old | 5 | 1 | 49 | 1832 |
| 2 | Cyclic | 2 | 4 | 58 | 2482 |
| 0 original Hive retest | Old | 1 | 0 | 7 | 336 |
| 0 original Hive retest | Cyclic | 1 | 0 | 7 | 491 |

Two independent batches: cyclic 8/12 genuine defeats (66.7%), old 4/12 (33.3%). Original Hive retest: old 307.433 s, cyclic 476.867 s, both cleared with 7 hits. Each invoked the bounded stall-risk policy once against the same stationary Rook in feeding_lane, committing via the same 18-tick physical input FIFO. No state/damage injection. This resolves the prior observed pilot stalemate without cutting gameplay paths. Do not mix the original repeat into the independent-batch denominator.

This is single-primary full-sector evidence; it does not establish the per-primary isolated-entry 50–60% defeat target. Regular Bullet Hell defeat observations from V8 remain unresolved balance evidence. These are experimental playtest settings, not final balance sign-off. Raw verified rows are in V9-Completed-x2-repeat-rows.jsonl.gz.
