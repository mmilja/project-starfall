# RC7 headless verification pair experiment

## Purpose

Big cycle 3 investigates runner utilization without removing any mandatory test or changing qualification. Big cycle 2's integrated full gate completed in 18m37s; its CI-only predecessor completed in 18m57s despite a shorter Windows worker tail. Queue delays and runner variability prevent attributing the difference to code.

## Method and restrictions

Use the optional **RC7 headless pair benchmark** on the exact candidate (label `rc7-headless-pair-benchmark`, or manual dispatch). The two Windows 2022 matrix jobs each compare serial and two-process execution on the same runner, using the same imported tree and exact matching Godot editor. Two repeats use opposite ordering. The Hive pair is S13b2/S13c; the Lab pair is L02/L39. Preserve the existing source scripts, full argv, success markers and error/exit checks. Each invocation gets its own fresh application-data/config/cache directories; collect both original logs and a timing receipt. No playable package is uploaded. All existing mandatory checks stay unchanged.

The prior observed sequential test times were approximately 185 seconds for Hive and 408 seconds for Lab. These are comparison targets, not promised savings. A pair is a candidate for a future mandatory-gate scheduling change only if every exact marker succeeds in both modes and repeated same-run measurements show a meaningful wall-time reduction without source mutation. If contention eliminates the gain, retain serial execution.

The lifecycle benchmark PR comparison is pinned to the exact verified big cycle 2 merge (1ba881602c5b8b0fd2ac995d9d7dbeac8bd15881). Manual dispatch baseline choice and published baseline verification remain unchanged.

## Verification

Three local Python tests exercise exact marker and error gates, isolated application-data paths, and retention of both processes' results even when one fails. Windows timing is pending; this optional diagnostic does not establish a performance improvement or replace release qualification.

## Completed measured comparison and adoption

Exact benchmark head `1c0682b78191c0ba97bd739d6fa2b42c7e2fd7ee`, game tree `18d1f493446f98ec0c3d6049578c4754bc22788b`, Windows workflow [52648058385](https://github.com/mmilja/project-starfall/actions/runs/52648058385), matching Godot 4.7.2, four logical CPUs. Both matrix jobs passed. Every original subprocess exited zero and met its unchanged success/error checks. The SHA-256 values of raw output logs were independently recomputed and match all receipts; each individual source test produced byte-identical logs across all four executions.

| Pair and repeat | Serial wall | Concurrent wall | Wall reduction |
| --- | ---: | ---: | ---: |
| Hive 1 | 125.125 s | 64.495 s | 48.5% |
| Hive 2 | 122.243 s | 65.994 s | 46.0% |
| Lab 1 | 404.781 s | 238.903 s | 41.0% |
| Lab 2 | 407.602 s | 231.091 s | 43.3% |

The follow-up integrates those **two independently demonstrated pairs** into the existing mandatory Windows worker jobs, using the same tested process helper. No script, assertion, marker, exit validation, job name, job dependency, or unrelated step changes. Each process has five independent application data/cache/config paths, logs are retained and printed in the original job, and there is no custom timeout. Each job still fails if either original case fails. Added exact argv/marker mapping and synthetic failure/dual-success regression tests (six Python tests total pass locally). The workflow retains all 24 jobs and 315 original step blocks minus four original single-case steps plus two combined steps (313 total); all other steps retain order. The measurable pair speedups are not predictions for aggregate workflow time, which depends on runner scheduling. Final exact integrated Windows verification remains required.

### Focused gate registration

The first integration attempt correctly failed closed because the focused selector previously discovered test paths only in literal Godot workflow blocks. The combined runner names the actual cases in its reviewed pair table. The focused selector now recognizes only the exact two combined full-checkpoint step bodies in their existing jobs, rejects missing, duplicated, moved, or edited registrations, and reconstructs the original individually runnable focused commands from the same case/marker table. It retains native-only escalation for S13b2 and L02 and focused single-case selection for S13c and L39; it does not force the expensive companion into the fast gate. The original selector self-test and 2,030 label-trigger comparisons pass; seven malformed registry mutations fail closed, and eight comparison plans match the pre-group selection including full-risk escalation. The Python helper tests also execute in the focused gate. Exact corrected CI rerun succeeded. [Full verification #52652678534](https://github.com/mmilja/project-starfall/actions/runs/52652678534) completed all 24 jobs on `03b2247e219be7b6841cc3829643385c760afd6c`. Required pair receipts matched all original success markers, exit codes and raw output SHA-256 values; Hive 77.192s, Lab 233.067s. The full gate took 717s, including variability in queue and runner allocation. [PR #542](https://github.com/mmilja/project-starfall/pull/542) merged with exact tree equality.
