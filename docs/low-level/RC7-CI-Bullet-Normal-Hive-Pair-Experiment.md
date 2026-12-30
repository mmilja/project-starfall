# RC7 optional R34/S13a CI throughput experiment

Status: test-only candidate. No mandatory gate changed; actual Windows timing proof pending.

## Evidence and bottleneck

Exact C06 full run [52794926423](https://github.com/mmilja/project-starfall/actions/runs/52794926423) at `6a12691b1fb329bfa76760dff44856cc3c3489ab` ran 16:45:46–17:01:36 UTC (15m50s). The last underlying job, windows-bullet-normal, waited 348s from run creation, then executed for 591s. R34 matched Normal/Bullet took 144s, S13a Hive strategic authority 94s; separate private Core source verification took 314s (282.5s actual deterministic editor-entry proof). The next overall finish was windows-package, 102s earlier. Starting both isolated headless probes together therefore has at most 94s theoretical path saving, before accounting for contention. The large single entry proof is not part of this experiment.

Earlier exact C06 native run [52792829213](https://github.com/mmilja/project-starfall/actions/runs/52792829213) ran 10m50s, no significant queue; native and full were sequential with a 51s gap, total 27m31s. These are runner timings, not game responsiveness.

## Decision and restrictions

Use the established optional serial/concurrent benchmark runner for matched R34 and S13a. The two original commands execute identical imported source and pinned Godot 4.7.2; each gets fresh independent APPDATA, LOCALAPPDATA and XDG roots, no production/profile sharing. Exact original scripts, fixed-fps argv, original markers, all raw output, failure/error checks and tracked-source integrity remain. Required pair catalogue `PAIRS`, required runner and every mandatory workflow are unchanged.

Add only optional label `rc7-headless-bullet-normal-hive` (own repository or explicit manual dispatch) with two counterbalanced repeats. Record eight raw logs and per-script timings/SHA-256 in timing.json. Any missing/failing case or different raw output across serial/parallel arms and repeats rejects the optional proof; nothing is silently normalized or skipped. Only consider mandatory integration after independently observed exact parity and meaningful repeatable speed gains; no claim until measured.

## Exact prepared blobs

- `.github/workflows/rc7-bullet-normal-hive-benchmark.yml`: `7b921ab3c4be1d8b4ea06e3ff5d27d6823fbdece`
- `tools/benchmark_rc7_headless_pairs.py`: `c9744db240cd4dc372fee494e12d49ae610246c8`
- `tools/test_benchmark_rc7_headless_pairs.py`: `841dcc38ed313b22c197ca244282d47d8f1187e0`

Python compilation and PyYAML six-step parse passed. In-memory optional label/group and raw hash equality unit tests passed; the exact marker/argv test passed with mocked process and temporary path (read-only local environment). Actual Windows process isolation, raw parity and speed are not yet measured. This optional experiment is separate from the audio/effects/UI cycle.
