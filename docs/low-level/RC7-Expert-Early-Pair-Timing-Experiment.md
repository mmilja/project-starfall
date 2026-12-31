# RC7 Expert Early pair timing experiment

Status: opt-in comparative test only. No required check changed, and
no native Windows speedup is claimed before measured native evidence.

## Measured critical-path candidate

The exact completed integrated cycle 01 full Windows checkpoint (run
52985571184, 24/24 jobs) took approximately 831.1s from first worker to
aggregate. The last worker, windows-expert-early (job 164055118394),
started at +322.2s, executed for 501.5s, and completed at +823.7s. The
full campaign S19c worker started almost immediately and took 509.3s;
it was not the final worker of this run, although it was the last
worker of the previous Cycle 15 checkpoint. Queueing remains variable.

The Expert Early worker's original test step start intervals were:

| Original check | Approx. execution including handoff |
| --- | ---: |
| X08 Expert Orbital | 81.6s |
| X09 Expert Colony | 103.2s |
| X10 Expert Crimson | 114.1s |
| X14 actual Expert campaign and replay | 33.1s |
| X11 Expert Hive | 135.9s |

X10 and X11 are the two longest checks. Each starts from its own
distinct private APPDATA profile, executes the complete authentic
six-route Normal Warden-plasma authorization chain, and performs its
own 17 actual Expert stage cases plus actual previous-stage helpers
and fatal Retry assertions. Neither uses the other process's profile,
result or source receipt. Their combined serial work was approximately
250s; two workers could in theory save up to 114s, but actual runner
contention may eliminate some or all of that reduction. Do not infer
a full-gate speedup from one worker or assign GitHub runner priority
by workflow order.

## Exact optional experiment

The new `rc7-expert-early-pair-benchmark` label (or manual dispatch)
runs one matching Windows Godot 4.7.2 runner on the exact candidate
head. The original two argv sequences, marker checks, error/exit checks,
and all GDScript source/authority/gameplay assertions remain unchanged.
The serial and concurrent arms each use fresh per-process user data,
config and cache directories, and the two comparisons are
counterbalanced serial–parallel followed by parallel–serial.

All eight full raw output logs, exact SHA-256 digests and per-command
timings are retained. The parser verifies the exact six contiguous
C25r–C30r actual Normal chain trace schemas per invocation and the
original banked ownership, Warden-plasma salvage, entry ranks, paid
source Q, clear/alive/non-diagnostic predicates, and distinct fresh seed
roots (48 across all eight invocations). These six live rows are the
only permitted non-byte-equal prefix; all raw data remains in its
original log. Each original X10 and X11 stage trace, inherited actual
Expert helper trace, 17-row aggregate and success marker must match
byte-for-byte in all four arms. The aggregate must also equal its own
17 actual target-stage trace rows.

The comparator was independently checked against the actual completed
cycle 01 native job's X10 and X11 logs, not just synthetic fixtures:
all original trace schemas/counts and aggregate relationships matched,
with 12 distinct live roots. Fixed portions of those original logs
have SHA-256
`2ed3853ab4bb2de1b23c8721801b9a4d2c966854966c529ff03159753b7eafbe`
(X10) and
`3bf36c1c3911830d643125d58b78f02ff25e458aff2f51114d9e52d871a9c27e`
(X11). These are a format preflight, not a serial/parallel native
comparison. The original processes remain authoritative for their
complete assertions.

No promotion without both measured Windows trials passing their
original markers and strict parity, with a reproducible material
execution reduction. Keep all original Windows job names and checks,
including the genuine complete X14 Expert campaign, S19c four-mode
progression, source certifications and native lifecycle checks.
