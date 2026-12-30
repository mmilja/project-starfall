# RC7 full-checkpoint recovery proof scheduling

## Decision and scope

Rebalance the existing L10 canonical recovery source order check from
`windows-rc3-colony` to `windows-expert-early`. Both use the same Windows
runner, pinned Godot version, exact source checkout and source import.
L10 initializes its own APPDATA and retains its exact command, error checks
and required 24-source success marker. Every other step, setup, job,
dependency, trigger and aggregate requirement is unchanged. No extra
runner or relaxed validation.

## Evidence

Exact historical job timestamps (seconds relative to first job start;
worker completion, not run metadata):

| Full run | L10 duration | Expert early end | Latest worker end | Replayed end with L10 moved | Hypothetical saving |
|---|---:|---:|---:|---:|---:|
| 52599019617 | 233 | 374 | 1165 | 1088 | 77 |
| 52590826567 | 244 | 349 | 1159 | 1159 | 0 |
| 52579868444 | 233 | 576 | 1142 | 1061 | 81 |

The replay holds all runner start times and step durations fixed. Actual
scheduler placement and processor speed can change; this is not a measured
speedup. The complete serial progression proof remains mandatory and
can dominate the critical path.

## Verification

Parsed old and new YAML with PyYAML 6.0.3. Removing the single L10 step
from the old Colony job and appending that exact object to Expert early
makes the entire YAML structure equal to the candidate (313 total
configured steps). L10 is present once. Pinned actionlint 1.7.7 passes.
Exact focused and full Windows checks must pass before merging; inspect
actual timings using the CI timing report.

## Big cycle 2: re-evaluate the measured worker tail

The previous relocation was a scoped scheduling improvement at the time.
Using the three latest clean exact full-run job and step timestamps,
rebalance four unchanged independent test processes:

| Test | From | To |
|---|---|---|
| L10 recovery order | Expert early | Normal Core |
| V23 roster (sector 2) | RC3 Colony | RC3 Armada |
| S13b1 Hive delivery | Campaign | Expert profiles |
| R30 full-mode duration and danger | Campaign | RC3 modes |

All four keep their original commands, isolated APPDATA directories,
arguments, failure handling and success markers. Job names, existing setup,
triggers, dependencies, aggregate conditions and all 314 configured steps
remain unchanged. The S19c serial four-mode campaign proof remains intact.

The latest exact worker tail, measured from first job start to last worker
end, was 750s (aggregate complete 759s). Fixed start-time replay predicts
1096→1083s, 927.5→927.5s, and 750→652s for the three latest clean runs.
These are counterfactual projections, not measured speedups. Runner
availability and per-test durations vary, so the exact full gate must run
and be compared with its worker timing receipt before claiming benefit.

### Certified source workers

The current certified build's independent route shards used two workers.
Exact #536 and #537 source proof receipts show Hive, Horizon and Armada
are the longest, while Orbital and Colony are the shortest. Submit the
longest measured group first, without changing worker limits or any
proof, index or payload validation. Fixed-duration two-worker replay
predicts approximately 11 seconds less elapsed proof time in both runs.
The existing canonical-index invariance test now also checks the actual
single-worker submission sequence; the index bytes remain identical
across one and six workers. Exact native certification must pass before
claiming qualification, and actual wall time must be measured separately.
