# Certified source timing receipt binding

The independently generated 48 roots and every original graph/index/receipt
assertion remain mandatory. This change only strengthens the detached
performance observation produced after the complete package. Fine-grained
timing rows must match the original `CERTIFIED TIME` rows in the actual six
logs, and each set of disjoint subphases must fit its enclosing original or
decoded proof interval. There is no speed threshold or time-out. The original
report fields remain identical; additional fields expose enclosing totals,
unattributed arithmetic residuals, and actual wall-time worker occupancy,
which must not be interpreted as CPU utilisation.

Native replay used complete SHA-checked Windows artifacts from [cycle 1
certification](https://github.com/mmilja/project-starfall/actions/runs/52985565723),
[cycle 5](https://github.com/mmilja/project-starfall/actions/runs/52997753500)
and [cycle 6](https://github.com/mmilja/project-starfall/actions/runs/53000777082).
Every original 48-row report field is identical to its archived value:

| Native cycle | Source worker wall | Shard wall sum | Two-worker slot occupancy | Original/decoded unattributed |
|---|---:|---:|---:|---:|
| 1 | 265.485s | 513.595s | 96.7277% | 0.510 / 0.475ms |
| 5 | 452.015s | 876.703s | 96.9772% | 0.884 / 0.824ms |
| 6 | 484.078s | 937.453s | 96.8287% | 0.903 / 0.885ms |

Cycle 6's exact published proof artifact 18345847256 has SHA-256
`e17f5646ef4d82dee6c34da1712b2b77f0babcaa1ffcd3395fd00491734d02b5`.
In the corresponding native package log, generation occupied 484.128s of
555.916s (87.1%). The subsequent matched native boot and real four-mode
certified/fallback verification occupied about 8m31s. The two-worker
scheduling ideal using these measured shard durations is 468.727s; even
perfect balancing could theoretically save only 15.351s of this observed
generation phase, before considering process contention. The current schedule
is therefore retained. These are independent hosted-run observations rather
than a timing-controlled comparison of candidates.

The 24-stage S19c full campaign remains a genuine single chronological
Normal → Expert → Expert Bullet → Bullet cold-profile and unlock witness.
Splitting it by mode would not preserve its existing cross-mode progression
contract. Native graphical transition timing similarly remains isolated.
No required job, proof, runner, package or production code is changed.

Five focused tests exercise the exact 48-root binding, missing/duplicate
and nonfinite rows, inconsistent raw enclosing logs, impossible subphase or
worker-slot intervals and duplicate JSON keys. The existing fast workflow
already invokes this exact test file.
