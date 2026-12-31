# RC7 CI timing: separate execution from scheduling

This additive diagnostic does not change any workflow, test, gate, release
or merge authority. It measures **observed timing**, not verification success
or billed Actions minutes.

## Reproduce a run report

Export a single exact GitHub Actions run's REST job metadata, preserving all
pages and timestamps. For example, with an already authorized GitHub CLI:

```sh
gh api --paginate --slurp 'repos/mmilja/project-starfall/actions/runs/52579868444/jobs?filter=latest&per_page=100' > jobs.json
python tools/ci_timing_report.py jobs.json --output timing.json
```

The parser accepts a single jobs object or paginated array, detects missing
pages when the REST count is supplied, and rejects duplicate job IDs or mixed
run IDs. It prefers complete official job and step timestamps. If these
timestamps are absent from an impoverished connector export, download the
selected run's individual job logs as numbered `<job-id>.log` files and pass
`--logs-dir`. Only timestamped first/last lines and run-group start intervals
are used; raw command strings and log bodies are not emitted. The optional
`--workflow-created-at` value is the exact run creation timestamp, not a
guessed scheduling time. Run the independent unit checks using:

```sh
python -m unittest discover -s tools -p 'test_ci_timing_report.py'
```

Read the timing basis and warnings before comparing. The report separates
whole observed first-to-last, summed worker durations, start spread,
last worker, maximum observed worker overlap, and aggregate duration/handoff.
Job and step timings from logs are observed intervals; they are not exact
API execution or queue times. A partial report cannot claim a complete wall
span. A retried run can retain successful jobs from an earlier attempt,
so mixed attempts and unknown attempt metadata need explicit qualification.
The focused or full verification gates remain the source of truth.

## Observed Dec. 29 full checkpoints

Exact run IDs and timestamps were inspected. These are rounded **runner-log**
spans, normally slightly shorter than the API's complete start-to-finish
wall time. The #506 rerun includes an earlier failed-job retry delay, so it
is shown separately rather than compared to an ordinary one-attempt run.

| Run | Worker jobs | First-to-last | Summed worker time | Last worker |
| --- | ---: | ---: | ---: | --- |
| #506 retry, 52560874164 | 20 | 34m32s including retry gap | ~158 min | Bullet Normal retried |
| #511, 52564509966 | 20 | 24m33s | ~157 min | Core |
| #516, 52569455316 | 23 | 16m24s | ~163 min | Full campaign |
| #524, 52579868444 | 23 | 19m09s | 170.8 min | Colony |

For #516, the full campaign started 4m45s after the first runner, executed
11m31s and was last; Colony itself started nearly immediately, executed
8m49s and finished far earlier. For #524, Colony first logged +5m17s and
executed 13m44s. Core started +8m16s, finished just 80s before Colony,
and thus also mattered to the tail. The serial full campaign started +50s,
executed 8m26s, and completed almost 10 minutes before Colony. The last
worker ended +19m00s and the aggregate began 8.6s later. Maximum observed
worker overlap on #524 was 18; the last worker start was +8m25s.

The three Colony proof groups have distinct temporary profiles. On #516
they took S18 **5m25s**, V23 **27s**, and L10 **2m31s**. On #524 they took
**8m31s**, **44s**, and **3m55s**. Thus a much slower runner affected all
three groups; this is not evidence that S18 coverage itself grew. At #524,
Colony's preparation comprised about 34s (checkout, editor and fresh
project import). Similar jobs spent approximately 30–40s total in this
preparation; ordinary editor install often took 2s and import 15–26s.
Caching imported projects would risk stale dependencies and cannot account
for the several-minute tail. No cache or setup checks have been removed.

An initial #529 observation while it was still executing counted 10 running,
2 complete and 11 queued full-worker jobs. This is a partial observation
only and is not included in the completed timing comparison.

## Decision and next measurement

Do not split Colony merely because #524 happened to finish there.
Observe #529 and the next ordinary complete checkpoint with this same
timing basis, including actual runner-start offsets and exact step durations.
If both support a persistently long Colony execution tail, consider a
separate mandatory S18 lane with its unchanged chained campaign proof and
leave the V23/L10 groups intact. Compare total worker time and wall time;
more jobs may increase setup or queue contention.

Check whether full and supplementary Windows gates contend for runner
starts. Record this as scheduling evidence, not proof of GitHub scheduling
policy. Avoid treating YAML job ordering as a priority guarantee. The
existing fast/fifth-PR, full Windows, certified entry and native lifecycle
requirements stay unchanged.

## Observed occupancy and setup breakdown

The report also emits the worker window, average observed active workers,
time spent with each observed concurrency count, last worker execution
and its start offset from the first worker. This measures only worker
intervals supplied in the exact run. Zero occupancy is retained when
there is an actual gap; tied end/start times do not fabricate additional
overlap. The maximum is not a runner capacity claim: other workflows
may be using available slots and partial runs omit untimed workers.

Observed checkout, editor install, source import and runner setup are
reported separately by API-step or log-group timing basis, with counts,
total observed seconds, median and range. Never combine observations
across incompatible timing bases. These are execution observations,
not billable minutes or a causal estimate of what setup caching would
save.

Integrated cycle 02 required full run 52988414637 (24/24) gives a
reference from complete mapped runner-log intervals: 23 workers occupied
a 928.437s window, with 9,150.825 summed worker-seconds, average 9.856
and observed peak 18. The last worker, Bullet Normal, started 467.731s
after first worker start and executed 460.706s. The aggregate completed
at +939.669s. This does not establish a per-job queue time.

| Observed setup component | Count | Sum (worker s) | Median (s) | Range (s) |
| --- | ---: | ---: | ---: | ---: |
| Checkout | 23 | 207.851 | 8.778 | 7.681–13.299 |
| Godot editor install | 23 | 57.563 | 1.927 | 1.585–10.227 |
| Source import | 22 | 405.241 | 19.331 | 10.451–21.945 |

Mapped setup components total 670.655 worker-seconds, 7.33% of total
observed worker duration. The report's derived numbers were
independently rechecked against all 23 actual mapped job spans. The
large delayed last worker matters more than a speculative editor
download optimization; no setup, import or proof was skipped.
