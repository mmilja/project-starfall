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
