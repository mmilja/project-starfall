# Integrated improvement cycle 01 — gameplay robustness

Baseline: `4a87ae86a04e05f486d9c02f7431a9eb97d4a413`. Local Godot **4.7.2.stable.official.ed1daf0bf**, Linux headless, fixed simulation at 60 Hz. This is source-runtime evidence, not native Windows hardware, subjective fairness, or a full campaign qualification. The ordinary rules, shield caps/grace, enemy stats, authored schedules, proof authority and progression are unchanged. The owner explicitly approved the narrowly scoped recurring Needle/dive and Mine Layer contact-identity correction. Existing first-pass and legacy fixture identities remain intact.

## Live contact defect and correction

`WaveDirector` keeps the same actor serial across circuits and re-arms `dive_contact`. Mines also carry unique committed physical source IDs (`__cycle_N`, `__rate2`). `RunState` deliberately deduplicates each *physical attack* across its lifetime, but `Sortie` previously reused the first attack's ID for every circuit or deployment from that actor. This made genuine repeat attacks harmless after the first accepted contact, even after expiry of the 0.55 s grace interval. The fix changes only the dive and ordinary mine contact identities in the two existing call sites. It does not change hit detection, physical timing, source ownership, score, recovery, grace, damage or deduplication.

Reproduce from repository root with the actual sortie fixture, real fixed-step `Sortie`, `WaveDirector`, `EnemyThreats`, contact settlement, and three ordinary pickups collected before testing. No synthetic contact injection; the ship sits on the real physical attack path. The mine duration in this explicit test fixture is 0.85 s, longer than the ordinary 0.55 s grace, so the first two overlapping physical mines in each case also verify that a continuing single mine cannot debit again after grace. The rate-two fixture passes the actual explicit rate admission checks (real model `mine`, unmarked finite route, visible second deployment).

```sh
godot --headless --path game --fixed-fps 60 --script "$PWD/tools/gp_cycle1_contact_witness.gd"
```

| Physical source | Actual contact times (s) | Baseline accepted / physical | Candidate accepted / physical | Candidate final rank / shields |
|---|---|---:|---:|---:|
| Needle (same actor, circuits 0/1/2) | 4.10, 12.75, 21.40 | 1/3 | 3/3 | 3 / 0 |
| Mine Layer (same actor, circuits 0/1/2) | 4.00, 10.75, 17.50 | 1/3 | 3/3 | 3 / 0 |
| Mine Layer rate two (circuit 0 first/second, circuit 1 first) | 4.00, 6.15, 10.75 | 1/3 | 3/3 | 3 / 0 |

Candidate exit 0, `GP CONTACT WITNESS failures=0`, with no engine error/warning. Exact baseline using the same final regression script exits 1 with all three expected failed cases; all nine physical contacts still occur at identical times and no source admission errors. All three baseline final states are rank 3 / shields 2. First-pass receipts retain `dive:0` and `mine:0:independent`; later dives include circuit, later mines identify their actual committed source. Original C01 survival, C02 passive shield, and cyclic live regression probes all exit 0 on both sources; C01 has the same preexisting 4-object / 2-resource teardown warning on both. Baseline also passed cyclic flight contract, commander order (5 kinds, 30 pairs, six malformed rejected), finite return reserve (eight actual cases, one partial), and extended rank recovery (2,760 integer oracle and 155,075 monotonic cases). These are targeted probes, not complete native CI.

## 300 ms pilot receipt integrity (verification tooling only)

The independent validator previously accepted positive elapsed flight durations with an internally consistent but empty or truncated command stream. For example, an elapsed 6.717 s row with 0, 17 or 200 submitted commands at 300 ms passes the old validator, even though a real 60 Hz flight needs 403 submissions. `validate_timing` now requires supported latency, integer (not Boolean/float) timing fields and positive submission count; verifies finite independently observed flight duration against submitted commands / 60 (within the prior 1 ms tolerance for rounding); retains previous applied/pending/lag/fire invariants and rejects nonfinite/negative primary held-fire time. Five additive unit tests, including all 3,888 immutable archived L40/L41/L42 300 ms rows, pass. No change to reaction FIFO, combat policy, fit, seed, archived dataset, or calibration targets.

```sh
python -m unittest discover -s tools -p test_l40_reaction_report.py
```

The existing exact current cyclic L22 300 ms matrix on the baseline source was independently started with real source admission (Orbital Defense guarded dives, both selected roots, all six primaries, Normal/Bullet Hell/Bullet Hell ×2). At evidence cutoff, 11/36 rows had completed: 11 clears, 2 unshielded contacts, no errors and all 11 passed the stricter timing validator. This is a partial observation, not a pass of the complete shard or any statistical recalibration. The current optional `cyclic_production_probe.gd` cannot run: it declares `PressureObserver` also inherited from `l22_sector_entry_matrix.gd`, which produces a parse error. Address this separate diagnostic regression with the next cycle rather than claim candidate pilot qualification from the fixture alone.

## Deferred: cyclic prediction diagnostic

A read-only actual admitted Needle fixture with a valid test phase period of 20 s exposed an inaccuracy in the *pilot-only* look-ahead `cyclic_position_at`: when a decision looks ahead 30 ticks from the last 30 outbound ticks into the future return, the function uses natural return duration instead of the certified phase duration. Across 30 cross-boundary predictions, max error was 159.754 px (decision tick 335, actual tick 365, predicted (762, 809.317), actual (762, 969.071)). Across 834 predictions already in return, max error was 0.0 px. No validation errors. The function is used by existing test pilots and capture tools, not by runtime enemy decisions. Do not silently change the reference pilot or treat this fixture as a quantified campaign effect. Next-cycle matched actual certified-source probe should quantify occurrence and decision/outcome effect before any proposed revision of the calibrated pilot. Separately, recurring Wellwright field pulses have a similar potential identity issue; their source index/clock identity requires a dedicated live witness and separate scoped approval, not an unreviewed extension of this fix.

## Audited scope

Actual cyclic persistence, formation plan commits and finite escape reserve; ordinary shield collection/cap/contact ordering; terminal tie and victory/recovery restrictions; extended rank recovery integer oracle; 300 ms FIFO inputs and report-time evidence. No new claims about all boss fights, all 24 enemy types, or human balance: the full native gate and dedicated matched gameplay study remain necessary. No speculative health, rate, progression rank, source budget, or weapon tuning changes.
