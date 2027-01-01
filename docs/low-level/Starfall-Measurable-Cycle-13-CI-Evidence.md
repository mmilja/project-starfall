# Measurable cycle 13 — exact #604 critical tail and timing evidence

Status: locally verified preparation against exact C12 cumulative
`968e0434d7f7119382a25b935c6224fcd18ac724` (tree
`836e01f9cdc7eb394ad8792d4437ee04d0c8c3ac`, game
`6b8a0050a444ef72ce1ba5ff594ef84d48f50d89`). This cycle changes offline
timing diagnostics only, not production/gameplay, package audio fixture,
workflow schedules or mandatory test assertions.

## Exact historical #604 observation

Actual merged PR #604 head `4bbc162ba4eb53173ccaa5ae76e6326be9d0db99`,
merge `24e0e1e503d1ef5985dc4aa73d0a876d8f38f871`, exact Build tree
`fe2d7bf6cbf8c6c81ec9eb3586af2ef76c0efe00`, game
`9603c620880fcefcf998a6c32e22f8cbf8f869f4`. Fresh read-only GitHub
metadata and 43 genuine decoded job logs establish all seven qualifying
workflows successful, including all 24 full Windows jobs. Each log has a
distinct strong hash. Four critical raw logs (native-certified-entry,
windows-full-campaign, windows-bullet-normal and windows-private-package)
were independently rechecked with the local Python collector against
their numeric observations, including the actual first exact-head
checkout command and printed SHA. The remaining 39 were collected from
actual decoded logs but not independently locally rehashed. No raw
logs or credentials are published; exact numeric observations, hashes
and an actual native marker projection are in
[cycle 13 receipts](../design/evidence/rc7-measurable-c13-ci).

## Critical-path diagnosis

Observed runner bounds are not Actions queue/billable times.

| Observed #604 | Seconds |
| --- | ---: |
| Window from first to last labeled runner line | 993.721 |
| Critical native-certified-entry job | 993.662 |
| Native package job step | 473.864 |
| Actual four-mode entry/fallback step | 494.656 |
| Certified generation rounded console marker (48 roots) | 390.31 |
| Eight actual graphical-process wall intervals (32 transitions) | 457.678 |
| Full Windows workers window (23 workers) | 950.846 |
| Full Windows aggregate start after last worker | 8.157 |
| Last full worker, Colony S18 campaign step | 507.709 |

Full Windows mapped checkout/install/import setup sums to 643.950s,
only 7.57% of the worker-time sum (8,505.746s), not 643.950s
of critical-path wall savings. The actual last worker
`windows-rc3-colony` started 411.844 seconds after the first labeled
runner, with 539.594s observed execution. `windows-bullet-normal`
started at +385.083s and ran 492.835s. Its private-source entry and
ordinary-save proof occupied 295.786s of the observed step; actual
Bullet/Hive campaigns occupied 166.116s. Both remain required.

The exact #603→#604 43-job comparison shows observed native job finish
10.050s earlier, with execution 8.181s shorter and start 1.869s earlier.
Colony's start shifted 411.472s later and execution 86.167s longer;
Bullet Normal's start shifted 384.989s later and execution 119.802s longer.
These distinct-run shifts are scheduling/execution observations, not
proof that a code change caused regression or that a specific worker was
queued for the entire start offset. The 48 roots, six source shards,
eight actual native process intervals and 32 actual transition markers
remain. Native package monotonic elapsed was 468.786s (#603 456.522s),
generation console marker 390.31s (#603 382.86s), actual entry step
494.656s (#603 505.433s). No measured basis for reducing coverage,
altering source same-profile unlock order, moving a worker, or publishing
a playable shared artifact is established.

## Timing-evidence corrections

Standalone qualification timing validation now rejects an observation
copied from another required job and a boolean schema value, rather than
accepting them as distinct real jobs. The actual native log diagnostic
now requires the exact ordered thirteen packaging phases, strict typed
schema/cpu/digest identities, nonnegative integer durations and exact
total containment in the actual observed build step. Its source-generation
marker must be in the build step and within the enclosing generation
phase (only rounding tolerance). Actual four-mode start/frame/result
markers must be in their actual verification-step window. All existing
source shard count/occupancy, exact step order, mode/variant ordering and
completion checks remain.

Eleven independently detached mutations of actual #604 receipts/log
markers pass the exact old C12 diagnostic predicates and fail the
stronger ones: two whole-CI identity gaps, eight exact package timing
identity/phase/containment gaps, and one misplaced actual lifecycle
process-marker sequence. No actual successful historical run is alleged
malformed. The actual #601, #602, #603 and #604 native decoded logs
reproduce every previously recorded native report field exactly.

Four new actual-receipt units, ten whole-CI comparison/timing units,
three existing native log units (their synthetic positive fixture now
contains all required phases), and 9,538 selector comparisons passed.
No mandatory native gate changed and no throughput improvement was
claimed from these separate hosted observations.

## Replay

From repository root, replay the numeric and actual projected marker
receipts without obtaining any executable:

```sh
python tools/ci_qualification_timing_report.py docs/design/evidence/rc7-measurable-c13-ci/PR604-Qualification-Observation.json --expected-head 4bbc162ba4eb53173ccaa5ae76e6326be9d0db99 --expected-merge 24e0e1e503d1ef5985dc4aa73d0a876d8f38f871 --expected-pr 604
python tools/ci_qualification_compare.py docs/design/evidence/rc7-measurable-c09-ci/PR603-Qualification-Observation.json docs/design/evidence/rc7-measurable-c13-ci/PR604-Qualification-Observation.json --previous-head a8bea87103d4b988209cc147e8fa5251232284ad --previous-merge c29db2bb43931f79344a9007ee442a9277572875 --previous-pr 603 --current-head 4bbc162ba4eb53173ccaa5ae76e6326be9d0db99 --current-merge 24e0e1e503d1ef5985dc4aa73d0a876d8f38f871 --current-pr 604 --summary-only
python -m unittest discover -s tools -p 'test_rc7_measured_c13_timing.py'
python -m unittest discover -s tools -p 'test_ci_qualification*.py'
python -m unittest discover -s tools -p 'test_rc7_measured_c06_native_observation.py'
python tools/ci_fast_checks.py --self-test
```

With the separately authorized exact native decoded job log 164362513071:

```sh
python tools/rc7_measured_c06_native_observation.py /path/to/164362513071.log --commit 4bbc162ba4eb53173ccaa5ae76e6326be9d0db99 --tree fe2d7bf6cbf8c6c81ec9eb3586af2ef76c0efe00 --game-tree 9603c620880fcefcf998a6c32e22f8cbf8f869f4
```

No new hosted run, PR or release started here.
