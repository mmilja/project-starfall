# RC7 CI proof — required Normal Bullet / Hive pair

Status: measured optional proof passed; required integration candidate pending exact full Windows verification. No gameplay, presentation or qualification criteria changed.

## Measured evidence

[Optional Windows run 52804148692](https://github.com/mmilja/project-starfall/actions/runs/52804148692), job 163448956343, exact C08 head `46c02d8b60d6e9799a05ab822f85fc66ee6d20b6`, tree `7f38f4ff736a4311af46d8bfcd20bace8634a583`, game tree `f17fd70e4d4a6ce745e6bc44bd2777fb5e254db1`, engine 4.7.2.stable.official.ed1daf0bf, Windows Server 2022, four CPUs. Artifact 18262574766, independent ZIP SHA-256 `e0e4d0432cf519e0ebfe5f40ae5c3c13c08b7f03d19c51efdc1a245043d1f838`. All 11 verifier units passed.

| Repetition | Order | Serial wall | Concurrent wall | Saving |
| --- | --- | ---: | ---: | ---: |
| 0 | Serial → concurrent | 166.344 s | 110.231 s | 56.113 s (33.73%) |
| 1 | Concurrent → serial | 167.734 s | 107.518 s | 60.216 s (35.90%) |
| Mean | Counterbalanced | 167.039 s | 108.874 s | 58.165 s (34.82%) |

Independent raw-byte review found all eight logs exactly match their recorded SHA-256 values, all eight processes exit 0, exact original markers present and no disallowed errors:

- R34: four identical 63,223-byte logs, SHA-256 `0be7977fe69ac1bd988549204ad0fc7e3a071575f6ae42aac1d04b3ce46f2d39`. Actual pairs=12, minimum=136.783, max_delta=0.096, entry=6, pressure_hits=1, failures=0.
- S13a: four identical 5,138-byte logs, SHA-256 `89836652bf69f875b8ba129b493d91ffeffd6a1c9368fec69009ef159593f094`. Actual strategic clears=2, failures=0.

Optional run queued 5m29s, executed 9m48s including two counterbalanced repetitions (benchmark step 9m13s). These measurements establish improvement of this pair, not a guaranteed wall-clock reduction for every full CI run.

## Required integration decision and restrictions

Replace only the sequential R34 and S13a steps in the existing **windows-bullet-normal** job with the established required concurrent headless-pair runner and the newly promoted pair catalogue entry. Exact original `--headless --path game --fixed-fps 60 --script ... res://rc/private_core_entry.tscn` argv, per-script marker regex, nonzero/error failure conditions, raw logs, independent roots and pinned exact engine/head remain. The independent private Core source editor-entry/save-isolation step runs afterward unchanged, with the original two pass markers. Other jobs, workflow trigger, permissions, aggregation/dependencies, test coverage and no-custom-timeout policy are unchanged. The optional counterbalanced workflow remains opt-in and unchanged; it is not substituted for the required gate.

## Exact candidate

Based on C08 corrected head `2fe62e64a36e7f191f37fa843b8e68ee167b9b20`:

- `.github/workflows/windows-full-playtest.yml`: `c4817465212ca2497cb784b0966fd6db3a143285`
- `tools/benchmark_rc7_headless_pairs.py`: `9ba64ef5a54b3ca9500a9478b5ab5542409ace6f`
- `tools/test_benchmark_rc7_headless_pairs.py`: `693161c8a60112798c3cd5c41740b978e6d7c668`

Exact workflow insertion was reversed byte-for-byte to the original. Changed job YAML parsed with only the two serial source steps replaced by one required pair step; all other fields and remaining steps equivalent. Python compilation and six focused unit checks passed in memory (mocked process/temp paths where necessary). Unit assertions extend the required and optional pair mapping, exact original markers, argv and private-source gate without removing existing checks.

Require the exact integrated full 24-job Windows gate to pass, inspect the required pair's timing receipt/logs and unchanged private-source proof, and report actual pair/job/full timing separately from queue. No new release or performance claim until verified.

### Required selector integration preflight

The initial exact C09 draft `11b4321f6ed6f7b288b03b9e664fdec430370de0` passed the 12 required pair tests, but its focused Lab/fast selector contract correctly rejected the newly registered fourth required pair because the selector's expected registry still described the preceding three. The narrow correction extends the exact expected job/title/profile/script/argv/marker registry and asserts all eight expanded original checks rather than six. All previous mutation/negative tests remain intact and new negatives cover the new pair; R34 remains native-only and S13a keeps existing focused selection. Real isolated local test suite passed all43 units (12 pair, 6 focused Lab, 2 cert phase, 3 timing, 3 packaging, 6 import, 6 certified sources,5 certified entry), CI label triggers2426/0, fast selector self-test and exact base/head plan (13 focused checks, full required). No mandatory job, gate, original check or production gameplay change beyond the authorized pair integration. Exact corrected hosted rerun required.
