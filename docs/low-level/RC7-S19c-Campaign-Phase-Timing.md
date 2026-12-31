# RC7 S19c full campaign phase timing

The unchanged S19c integration proof is the last worker in the completed
Cycle 15 full gate (run 52844626355). Its runner started approximately
348s after the first runner, executed approximately 509s, and completed
approximately 857s after the first runner. The aggregate completed at
867s. The 24 actual stage traces were printed at process completion;
runner timestamps cannot distinguish each stage's launch and flight cost.
Other independent worker optimizations do not imply this critical path
has shortened.

## Decision and restrictions

S19c remains one genuine, contiguous campaign integration proof: Normal,
Expert, Expert Bullet Hell, then Bullet Hell. Mode locks and unlock order,
same-origin rank carry, normal and alternate source receipts, 24 actual
flagship hull and source witnesses, actual final Retry Save, cold bank,
forged predecessor rejection and mode parity remain mandatory. No
sector/mode split, fixture substitution, cost estimate, new gameplay
policy or time threshold is permitted. The original source script and
all original success markers remain authoritative.

Add opt-in monotonic microsecond timing observations inside the existing
test script. No original mandatory check is changed. After an exact
predecessor and candidate run match their original gameplay proof,
the existing full Windows S19c step may enable the flag and numeric
report. Other callers remain unchanged unless they explicitly set
`STARFALL_S19C_TIMINGS=1`. Every existing simulated action, wait,
original check, marker and settlement is still exercised.

Each actual stage records:

- **Launch**: from the real Launch event through the existing scene
  entry and first quiet barrier, including actual source construction.
- **Retry**: the original diagnostic Retry event through its original
  quiet barrier; zero on Normal, present for the other three modes.
- **Preparation**: remaining source, mode, rank and provenance proof
  work before the original pilot's `play_row`.
- **Flight and automatic bank**: the complete unmodified `play_row`
  call, including actual fixed-step gameplay, terminal salvage and
  automatic banking. This is intentionally not claimed as pure CPU
  physics time.
- **Postflight**: original outside-`play_row` source checks, settlement
  checks, rank receipts, Continue or explicit final Retry Save.
- **Other**: measured full `verify` wall time less the 24 stage totals,
  covering title setup, cold profile close/reopen between modes,
  final authority checks, observation printing and cleanup.

These are non-overlapping wall intervals, not a release deadline. The
existing exact progress proof still passes or fails on its original
conditions. The additive timing report verifies its own exact 24
mode/route identities and fixed roots, matched original actual R16
flight rows and R38 mode rows, unchanged 24-stage/20-link proof
markers and all phase sums. It fails on missing, duplicate, nonfinite,
negative, mismatched or reordered observations; no arbitrary latency
threshold or shortened run may substitute for evidence.

To reproduce locally with fresh independent data directories after
importing the matching Godot 4.7.2 editor, run the exact original
headless script once from the predecessor checkout without the flag,
then from the candidate checkout with the flag. Keep the two original
raw outputs. Compare all actual gameplay/aggregate proof lines as
well as the timing report:

```sh
python tools/s19c_timing_report.py candidate.log --baseline predecessor.log --output timing.json
```

The parser's predecessor digest includes all 24 original R16 row lines,
all 24 R38 labeled mode rows and all six original aggregate markers.
Only when these match exactly may an instrumented run be described as
isolated telemetry. Different wall-clock results on shared hosted CPU
or different runner scheduling cannot alone justify a speedup.

## Matched actual local qualification (integrated cycle 02)

Two actual full headless source proofs used matching Godot
4.7.2.stable.official.ed1daf0bf and isolated fresh profiles. Both ran
the unchanged original S19c command (fixed 60 fps, original private
Core entry scene), one without the flag on exact cycle 01 candidate
`9336d4ed479e4d69aaa44a65bb1eaac8cf4600ff`, the other with the flag
and only test timing observations. The candidate and subsequently
merged cycle 01 `4daddcaff30e3b0b02aef39c48980d93b8039670` have
identical complete tree `8700edcfd0865039cb85d06c71fdea5c61cbd455`
and game tree `e21018bbc3d1c764b68642bc297342eeaf652e2d` (zero
source diff). Neither test changes tracked game source.

Both processes exited zero. All 54 original proof lines matched
byte-for-byte (24 R16 actual stages, 24 R38 labeled mode rows and six
original aggregate markers), SHA-256
`39029a20d44243bfbec5cad9e5508412602e9d499c4257ac5013e1bc3ddb6d86`.
Both measured 24 actual clears, 20 contiguous rank links, 24 tuned
flagship hull and four Orbital witnesses, 1,149 actual sourced bolts,
six source kinds, 0.124 maximum mode delta, 3.717 worst quiet interval
and zero failures. The additive timing parser accepted all 24
observations with exact phase partitions and cumulative sums.

Recovered instrumented local campaign timing:

| Observed phase | Wall seconds |
| --- | ---: |
| Real launch/source preparation | 233.394 |
| Real diagnostic Retry/rebuild | 163.144 |
| Remaining source/rank/preflight verification | 42.127 |
| Original flight and automatic bank | 145.843 |
| Postflight proof/Continue/explicit Retry Save | 0.896 |
| Other setup/cold teardown/observation overhead | 0.537 |
| **Complete measured verify** | **585.940** |

Launch, Retry and preflight accounted for 438.665s (74.865%) of measured
test wall time. The most expensive stages were Expert Bullet Hell
Hive (55.596s), Horizon (52.214s), Armada (45.175s), Crimson (44.516s).
Normal summed 72.254s, Expert 117.234s, Expert Bullet Hell 256.686s,
Bullet Hell 139.229s. These are local Linux shared-compute timings of
the technical integration proof, not physical Windows/player startup.
Original process wall was 583.30s, instrumented process wall 589.35s;
because the runs competed on shared compute, neither a speedup nor a
regression is established by that difference.

Raw original log SHA-256:
`a5b4da153a79a4bb680f0c4cfb457b0bdd929ae4f0a528ef128233d4c47c16f9`.
Raw instrumented log SHA-256:
`6d832869c5d52da4ea1e68c9545308c619d6d03c53efee3cc9c4a1d254403cf5`.
Timing report SHA-256:
`03c1d1ca4bc92d71aa0c0713d227c4d4c927fcc584b25b1f6733677af0f4a507`.
All three exit statuses zero. The game source tree was unchanged.
This establishes isolated telemetry parity and supports enabling the
existing full Windows step's numeric timing observation in cycle 03.
The original native Windows proof must still pass on the exact new
integrated candidate; no CI runtime gain is claimed from instrumentation.
