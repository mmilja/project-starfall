# RC7 exact-head CI observation index

This is an offline observation report, not a workflow, new job,
qualification policy or merge authorization. All original required
assertions, artifacts and source proofs still need independent
verification. Optional experiments remain excluded unless explicitly
selected as part of a separately understood plan.

## Why the per-workflow export matters

On exact cycle 04 candidate
`bbe2cfcc17d6453b754cac824b3ff4d6a8c5c276`, eight launch-selected
workflows generated 354 head-filtered global run list rows including
skipped label-event fanout. The connector's latest-100 listing showed
only two active workflows (art and native lifecycle). A global
four-page public listing contained 354 rows but only 348 unique IDs,
with page-boundary overlap; it still failed to expose one selected
reference-integrity run. A separate complete per-workflow exact-head
list recovered that run. No skipped event row is a failed
qualification, and absence from the truncated global list is not
evidence that a required workflow was never launched.

Use the actual launch-time known run IDs whenever available. This
tool checks the complete per-workflow list count, exact candidate
head, same repository, matching workflow filename and event, then
validates that all selected job receipts belong to that exact run.
Without explicit IDs it only accepts a unique non-skipped run per
workflow. Multiple non-skipped runs require selecting the known
launch ID; no latest-success heuristic. Explicit other non-skipped
IDs remain visible in the report.

## Reproduce the report

For each planned workflow, export all pages of that specific
workflow's exact-head pull-request run list as
`<workflow filename>.runs.json`; export the selected run's latest
attempt jobs (all pages) as `<workflow filename>.jobs.json`.
For example, use the authorized GitHub CLI:

```sh
gh api --paginate --slurp 'repos/mmilja/project-starfall/actions/workflows/windows-full-playtest.yml/runs?head_sha=EXACT_HEAD&event=pull_request&per_page=100' > windows-full-playtest.yml.runs.json
gh api --paginate --slurp 'repos/mmilja/project-starfall/actions/runs/EXACT_RUN_ID/jobs?filter=latest&per_page=100' > windows-full-playtest.yml.jobs.json
```

The standard seven-workflow view expects explicit full job identities,
including the existing validated 24-job full checkpoint, all four
native lifecycle modes, and six reference and six parent-layout
shards. Include the target-specific matched lazy flagship art gate
only when part of the actual launch plan. Partial matrix variants
are not silently reclassified as the standard full plan.

```sh
python tools/ci_exact_run_index.py --head EXACT_HEAD --directory exports   --expected-run-ids exact-launch-ids.json --include-art --output observations.json
```

The exact launch JSON maps each selected workflow filename to its run
ID. The report distinguishes successful, pending, failed/non-success,
missing expected jobs and unconfirmed/stale job receipts. A pending
full run whose aggregate job does not exist yet is correctly pending,
not failed or complete. A timestamp mismatch between independently
fetched run status and job receipts cannot be reported as confirmed
success. No other workflows are claimed to have been checked.

## Actual evidence

Complete per-workflow exports and selected run job receipts for the
eight exact C4 workflows were independently validated:
8/8 selected run summaries confirmed success, 44/44 expected job
identities observed, 50 skipped fanout rows ignored only within the
explicit selected workflow set, zero missing jobs. This differs
from the repository-wide 354 global rows by design.

During C5 validation, a partial actual snapshot for exact head
`d47c8bb7ae4a81f622f974c69b4cd95b61e9153a` confirmed 1/7 selected
workflow summaries (the fast gate) and recorded six pending
workflows with 37 skipped fanout rows in the selected set. The full
run had 23 observed job identities and its aggregate job had not
yet appeared; the report did not claim 24-job completion.

Unit tests exercise all 24/4/6 expected matrices, incomplete and
overlapping pagination, wrong workflow/head/repository and selected
run job identity, duplicate jobs, multiple active runs, missing
aggregates, failed/skipped jobs, and stale completion observations.
The existing fast Python step checks this observation contract;
no new mandatory Windows job or test reduction.

## Native exact-head job receipt binding (cycle 15)

For a stronger independent observation, export each selected run's complete
authenticated REST job list from
`/repos/mmilja/project-starfall/actions/runs/<exact-run-id>/jobs?filter=latest&per_page=100`.
Retain the complete `total_count` and every page if needed. Run the existing
index with `--strict-job-receipts` and the same exact selected run-ID map.
It verifies the full native job count, positive unique job IDs, exact run
URL, head SHA, head branch, workflow name and numbered run attempt. A newer
attempt with only earlier-attempt job rows cannot confirm success. A complete
latest list may retain earlier successful job receipts during a partial
rerun, provided at least one receipt belongs to the selected current attempt;
earlier non-success receipts are rejected. This is a conservative observation
of the supplied authenticated list, not authorization to rerun or merge. No
additional test execution or workflow mutation is requested. Compact connector
exports remain supported but explicitly report `compact_exact_run_only`:
there is no independent head or attempt binding when those fields are absent.

Cycle 6 exact historical main candidate head
`360fd8bd3d24af8ce18b2ffc01e7bb02f210ba7b` replayed with full public
REST job lists: all seven selected workflows, 43 of 43 original job receipts,
every receipt at the exact head, branch, workflow, URL and first run attempt;
seven confirmed successes. In an intermediate refresh the certification run
list was stale while its job had succeeded, correctly reported as awaiting
run confirmation until a fresh exact list was fetched. Ten focused tests pass,
including native identity/count/duplicates, old-attempt stale evidence,
partial-rerun receipt cases, complete pagination, queued empty observations,
and all previous gap/ambiguity/failure tests. The partial-rerun cases are
unit fixtures, not a claim that a real rerun was performed. No proof is
duplicated or removed.
