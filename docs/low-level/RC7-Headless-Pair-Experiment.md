# RC7 headless verification pair experiment

## Purpose

Big cycle 3 investigates runner utilization without removing any mandatory test or changing qualification. Big cycle 2's integrated full gate completed in 18m37s; its CI-only predecessor completed in 18m57s despite a shorter Windows worker tail. Queue delays and runner variability prevent attributing the difference to code.

## Method and restrictions

Use the optional **RC7 headless pair benchmark** on the exact candidate (label `rc7-headless-pair-benchmark`, or manual dispatch). The two Windows 2022 matrix jobs each compare serial and two-process execution on the same runner, using the same imported tree and exact matching Godot editor. Two repeats use opposite ordering. The Hive pair is S13b2/S13c; the Lab pair is L02/L39. Preserve the existing source scripts, full argv, success markers and error/exit checks. Each invocation gets its own fresh application-data/config/cache directories; collect both original logs and a timing receipt. No playable package is uploaded. All existing mandatory checks stay unchanged.

The prior observed sequential test times were approximately 185 seconds for Hive and 408 seconds for Lab. These are comparison targets, not promised savings. A pair is a candidate for a future mandatory-gate scheduling change only if every exact marker succeeds in both modes and repeated same-run measurements show a meaningful wall-time reduction without source mutation. If contention eliminates the gain, retain serial execution.

The lifecycle benchmark PR comparison is pinned to the exact verified big cycle 2 merge (1ba881602c5b8b0fd2ac995d9d7dbeac8bd15881). Manual dispatch baseline choice and published baseline verification remain unchanged.

## Verification

Three local Python tests exercise exact marker and error gates, isolated application-data paths, and retention of both processes' results even when one fails. Windows timing is pending; this optional diagnostic does not establish a performance improvement or replace release qualification.
