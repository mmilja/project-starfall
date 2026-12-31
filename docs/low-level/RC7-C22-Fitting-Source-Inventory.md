# RC7 cycle 22 — fitting-source proof identity

Existing Linux exported-pack and native Windows fitting-source checks require
16 successful row patterns per scale and an actual zero-failure process and
marker. Those checks do not distinguish duplicated row tuples from all 16
different combinations. This is a demonstrated evidence-admission gap, not an
observed missing real input case.

The additive checker requires exactly each combination of four modes,
keyboard/controller, the requested scale, and two saved preset slots once.
Every row must retain actual popup opening, real input selection, matching
selected metadata, visibility, accessibility, bounds and arrangement checks,
and unchanged profile. The exact final success marker must appear once.
Existing commands, error checks, raw captures and screenshot checks are
unchanged. The Python fast-check self-test runs five tests. No new required
job and no new hosted benchmark.

## Independent actual receipt replay

From exact C9 corrected head
764d1d686fcdee3a8fcad293bceb2ae949b55ef1:
- Exported menu run 53014126651, job 164151065539.
- Native lifecycle Normal run 53014126635, job 164151024013.

The actual output was fetched from each completed job log, selecting only
timestamped emitted `FIT SOURCE READ` evidence rows/finals (no workflow
command echo). Each contained 64 rows and four authentic finals; the two
normalized subsets independently happen to be byte-identical with SHA-256
3421a131d8fb6175405d32b6e1ccc7f3411048fd9ee12f4d3f82275028c43ca4.
All eight actual per-scale blocks pass the new strict inventory.

In a disposable copy of each actual block, replacing its final case
(Expert Bullet Campaign/controller/slot 1) with its first case
(Normal/keyboard/slot 0) preserved exactly 16 rows matching the original
admission regex. The additive checker rejected all eight such substitutions,
identifying the missing and duplicated tuples. Original success logs were not
modified. Five independent unit tests, prior Results/seed marker contracts,
and 9,538 existing label comparisons also passed locally.

The new workflow command itself remains subject to regular exact candidate
qualification. No Windows runtime or CI speed improvement is inferred.
