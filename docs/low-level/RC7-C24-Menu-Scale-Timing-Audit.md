# RC7 cycle 24 — exported menu scale scheduling audit

Observed C9 exact corrected native-qualification head
764d1d686fcdee3a8fcad293bceb2ae949b55ef1, exported menu run 53014126651,
job 164151065539: authentic roadmap completion timestamps
18:15:13.355, 18:15:32.394, 18:15:51.479, 18:16:10.599 UTC. Fitting-source
completions 18:16:16.397, 18:16:22.165, 18:16:27.878, 18:16:33.646 UTC.
That is roughly 19 seconds per roadmap scale and 5.8 seconds per fitting
scale in this observed job. Independent per-scale work uses unique profile
directories, reads the same verified immutable package/fixture, and does
not produce graphical capture files. Unlike native UI, these headless
cases can be considered for bounded local parallel scheduling. Retain the
existing workflow step barrier, original process/error/final-marker and
row-count checks, and exact case inventory validators.

An opt-in benchmark tool, not a workflow or required gate, reproduces
both stages in serial and two-worker counterbalanced A/B/B/A arms. It
requires exact checkout identity, unmodified game/tools, exact Godot
4.7.2, matching exported game tree and artifact hash, verified isolated
export entry, and the original historical fixture SHA. Every subprocess
uses a distinct fresh profile. Retain full raw logs and per-case normalized
proof hashes; require the entire ordered case inventory and matched output.
Compare two matched pairs before considering a scheduling change.

Local first serial arm (independently run equivalent command harness):
exact C23 game tree 66fc11dae5477357e32f05b295de03a2c78dddbe, exported PCK
8a6b0778782f14a98f28e25b246701f6754fd9f256cfdee3597e484717e352c0,
Godot 4.7.2. All eight real subprocesses and 96 exact cases completed in
106.6906 seconds. Three portable helper unit tests pass. Further timing
arms were still running when this initial record was drafted. This is
not evidence of a two-worker improvement or a native speed claim.

No production scheduling, game source, required workflow, existing
assertion, job count or timeout changes. No extra hosted jobs.

The completed matched four-arm local observation retained identical raw logs for all 32 subprocesses and 384 genuine cases: A1 serial106.6906s, B1 bounded2 53.4146s (49.935% faster); B2 bounded2 52.1637s, A2 serial105.7384s (50.667% faster). Every original and added exact proof succeeded. No required workflow scheduling change promoted. Comparable hosted evidence remains necessary before a throughput claim about the full CI gate.
