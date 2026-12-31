# RC7 Normal Core tail timing experiment

Status: optional comparative test only. No required check changed, and no
Windows speedup is claimed before measured native evidence.

## Measured baseline

The exact completed Cycle 15 full Windows checkpoint (run 52844626355,
job 163586665608) retained all 24 jobs. The full wall span from first
worker to aggregate was 14m27s; S19c was the last worker, beginning
approximately 5m48s after first worker start and executing for 8m29s.
S19c is one actual campaign progression chain, not independent stage
simulations: splitting it would lose the cross-mode unlock, same-origin
rank carry, save/retry and cold record checks.

The Normal Core worker was longer in execution (~552s) but completed
earlier because it started almost immediately. Its runner-log step start
intervals were:

| Original check | Approx. execution including handoff |
| --- | ---: |
| C25r + C26r (already concurrent) | 143.8s |
| C27r | 39.1s |
| C28r | 35.7s |
| C29r | 48.0s |
| C30r | 40.8s |
| L10 | 200.5s |

The remaining serial tail is approximately 364s. C27r–C30r each start
from genuinely separate fresh profiles. Each retains its full authentic
Normal campaign prefix; no route splitting or fixture substitution.
L10 performs its own 24 exact Lab source and recovery order assertions
under another profile and never banks campaign records. Running the
original checks as two lanes (C27r–C30r serial on one, L10 on the other)
offers a balanced 164s vs 200s scheduling opportunity. This is only
theoretical: contention may eliminate some or all of it. Do not infer a
whole-gate speedup from one worker or assign GitHub runner priority by
workflow order.

The final source generation/certified package remained approximately
435s/510s respectively, and has independent hash, seed, topology and
source proof checks. Those are not replaced with cached or mocked
source receipts. Native certification, focused UI, other supplementary
gates and the existing 24-job full gate remain unchanged.

## Exact optional experiment

The new opt-in workflow runs only on its own
`rc7-normal-core-tail-benchmark` label (or manual dispatch), on the exact
candidate tree with matching Godot 4.7.2. It executes each of the five
original argv sequences unchanged; only the L10 command has its
original trailing entry scene. The only modified execution dimension
is scheduling: each original process receives private isolated user
profile and config directories. The two counterbalanced comparisons
are serial–parallel followed by parallel–serial on one runner.

The benchmark retains all 20 full raw logs and per-command timings
with raw SHA-256. It rejects any original errors, nonzero process
status or missing original completion marker; requires all four
qualification aggregate decisions and all 24 exact L10 recovery rows;
compares deterministic prefix and aggregate bytes across all four
arms. C27r/C28r/C29r/C30r have respectively 3/4/5/6 authentic live
campaign trace rows after their fixed prefixes. These randomly generated
roots must differ across independent original attempts; they are not
subject to byte equality. The experiment requires exact expected row
positions, schema, live banked/clear status, entry rank, recovery,
source Q and salvage predicates, appropriate Retry Save evidence, 72
distinct validated live roots and four actual C30r six-route
same-origin ordered internal witnesses. Receipt IDs are checked
against the actual trace roots. All variable trace data remains in its
unmodified original log; only deterministic text and aggregate markers
enter the parity digest. This supplements rather than replaces the
original GDScript assertions.

An optional run is not qualification. Only promote an unchanged
two-worker gate after both native Windows comparisons pass all
original proof markers and parity checks, and show a reproducible
material reduction in execution time. Native integration must then
remain exact-head and retain every mandatory Windows job name and
original assertion. If the experiment fails or is slower, keep the
current gate, retain evidence, and report the limitation.
