# CI opt-in label dispatch and exact-head concurrency

## Decision

Retain the five existing opt-in workflows and every required job. A label event admits real work only when its `github.event.label.name` is that workflow's own opt-in label and the label is present on the PR. Synchronize/reopen (and opened where already supported) still admit an exact-head run when the opt-in label is present. Existing same-repository checks and manual dispatch paths are unchanged.

GitHub's workflow-level concurrency is considered before `jobs.<job>.if`. The previous stable PR-number group meant an unrelated label event could cancel an already-running full checkpoint even if all of the new event's jobs were skipped. Use the same admission predicate for the group: active events keep their stable PR/ref group, while ineligible events use unique `ignored-<run_id>` groups. New heads continue to cancel obsolete admitted runs. The full aggregate still uses `always()` and checks that every configured Windows dependency succeeded; a skipped, canceled or failed run is not qualification.

GitHub does not expose a `pull_request.types: labeled` trigger filter on the label **name**, so unrelated events still create skipped workflow metadata. There is intentionally no privileged dispatch router, broader calibration/release rewrite, or branch protection change.

## Observed overhead

For [integration candidate a2625aa](https://github.com/mmilja/project-starfall/commit/a2625aafe6eca6ef5c7d72c1546a3658da6d917f), GitHub REST returned 178 workflow records (162 skipped, 14 canceled, 1 success, 1 failure). These five workflows made 26 records on the opened event and five label events between 15:03:12 and 15:03:29 UTC. All 14 canceled records belonged to the five opted-in workflows. Job metadata returned 58 rows across those cancellations (57 canceled, 1 aggregate failure), 11 jobs completed setup and 9 completed the editor installation. This total includes legitimate cancellation when the candidate head was subsequently corrected, so it is not all avoidable.

The first full-checkpoint label run [52547830505](https://github.com/mmilja/project-starfall/actions/runs/52547830505) illustrates avoidable same-head replacement: it started at 15:03:17 UTC, the next same-head full-workflow event was created at 15:03:19, and 20 Windows jobs eventually canceled. The public job timestamps show Windows Normal Core assigned at 15:03:20 and canceled at 15:08:20, three other assigned Windows jobs canceled after two seconds, and the final failed aggregate ran three seconds. Approximately 309 seconds of assigned-runner wall time were recorded on this prematurely replaced run; this is not a billing estimate. Several later duplicate runs canceled before allocating runners. With the new predicate and unique groups, unrelated label events cannot cause this replacement; a later commit still can.

## Verification

- `python tools/ci_label_triggers_check.py`: 1,970 comparisons, zero failures. The test reads the exact workflow conditions and group expressions, and exercises every workflow's admitted event type, label presence, unrelated/matching label events, same-repository vs fork context, manual dispatch where supported, and changed run IDs. It checks aggregate dependencies and the failure-path `always()` condition. It rejects unsupported expression syntax.
- Pinned actionlint 1.7.7 parsed all five changed workflow files with no errors.
- Parsed YAML comparison to the exact input tree `91fbe913e4b80edfdd5f02fd8d669ca920b7de30`, removing only top-level job conditions and concurrency, was identical for every workflow. All triggers, permissions, test commands, matrix axes, dependencies, checks and output handling were retained.
- `git diff --check` passes. Actual workflow event behavior requires the normal integrated exact-head CI run; no source or gameplay changes or published build are involved.

## Integrated qualification opt-in (RC7 cycle 13)

For a new same-repository integration candidate, attach **only**
`rc7-integrated-qualification` to opt in to the six existing gated workflows:
full Windows checkpoint, certified native entry, menu UI, reference cache,
parent layout and native lifecycle. The focused Windows fast workflow remains
unchanged and runs from its existing opened/synchronize/reopen/ready-for-review
events, for seven required workflows in total. Individual labels and manual
dispatch remain available, with their original repository/event restrictions.
Do not add an individual qualification label as well to an already-running
integrated qualification unless deliberately replacing that same-head run.
Optional benchmarks, calibration and publishing retain their separate labels.
A future synchronize/reopen retains normal exact-head qualification of a
candidate carrying the integrated label. An unrelated label event cannot
replace an admitted integrated run: it receives the ignored run-ID group.

At cycle 6, the public API returned 319 run metadata rows on exact head
`360fd8bd3d24af8ce18b2ffc01e7bb02f210ba7b` (seven required workflow paths).
Separate per-workflow exports returned 44 rows across those seven paths.
The current tree has 44 workflows listening for label events. Replacing six
separate activation events with one projects 220 fewer metadata rows
(5 × 44), not 220 fewer executing jobs or a measured wall-clock speedup.
The combined event still produces skipped metadata for unrelated workflows.
Measure actual exact-head row count and native qualification outcomes before
claiming a throughput improvement.

Offline validation exercises the extended label truth table, including fork
contexts, all 44 label-triggered workflows, optional/publish exclusions,
manual dispatch, duplicate-label contexts and independent ignored concurrency
keys. No job name, command, matrix, dependency, checkout or proof assertion
has changed; exact native qualification remains required.
