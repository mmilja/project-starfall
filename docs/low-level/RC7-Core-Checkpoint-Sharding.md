# Full Windows checkpoint: split the serial Core bottleneck

## Evidence

In full checkpoint [52560874164](https://github.com/mmilja/project-starfall/actions/runs/52560874164), `windows-core` job [162627646664](https://github.com/mmilja/project-starfall/actions/runs/52560874164/job/162627646664) spent 1,498 seconds in its recorded steps: approximately 25 minutes. The 98 actual verification steps have independent APPDATA directories and do not consume outputs from other verification steps. The other jobs were already mostly complete before Core finished.

| Job | Existing verification steps | Recorded historical verification seconds |
| --- | ---: | ---: |
| windows-core | 68 (original steps 5–72) | 495 |
| windows-core-authored-sources | 14 (original steps 73–86) | 496 |
| windows-core-mode-presentation | 16 (original steps 87–102) | 470 |

With independent runners available, the estimated Core critical path becomes about 9 minutes including the repeated setup (35 seconds on observed run), rather than 25 minutes. This estimate excludes queue contention, other jobs and actual runner variation. Measure real full-checkpoint wall time before claiming a throughput improvement.

## Restrictions and exact checks

- The 98 verification steps, their order within each shard, original commands, assertions, isolated profile locations and source checkout are unchanged.
- Each shard uses the same exact Godot editor and independent source import. The existing `windows-core` name remains for the first group.
- The complete gate now requires all 22 Windows jobs plus the original fail-closed aggregate. No test removed, no failure ignored, no new custom timeout. Focused check behavior and required full checkpoint cadence remain unchanged; the selector registry now includes both new mandatory jobs.
- A local YAML structural comparison verified exact equality of all 98 original step objects, all shared setup, all unrelated job objects, original trigger conditions and the expanded aggregate dependency/result/loop registry. Selector self-test passed, and omission of either new mandatory job result was rejected.
- Exact native Windows full verification remains required before merging this workflow change. No gameplay, progression, release qualification, or build publication change.
