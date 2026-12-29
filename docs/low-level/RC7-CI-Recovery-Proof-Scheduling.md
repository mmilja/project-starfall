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
