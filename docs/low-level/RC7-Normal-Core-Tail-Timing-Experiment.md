# RC7 Normal Core tail timing experiment

Status: measured native experiment passed; the proposed required two-lane
runner retains all five original commands in the same Windows job. Exact
integration must pass all required checks before adoption.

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


## Native Windows measurement (integrated cycle 02)

Run 52988445760, exact candidate commit
`c54125be33c6532cf749a151466f72d1fedc1f86`, game tree
`61f04f6e4d56aea8842a6e2f4ce3b3ea7a22c594`, four logical CPUs,
official Godot 4.7.2. Both counterbalanced trials passed and showed:

| Order | Serial | Concurrent | Execution reduction |
| --- | ---: | ---: | ---: |
| Serial then concurrent | 347.923s | 213.108s | 38.748% |
| Concurrent then serial | 343.432s | 211.388s | 38.448% |

The 82,063-byte original artifact 18341665872 has SHA-256
`2aa549228bdfaec65a4a76e3f59901ac714cc0b72218e12604c0868955501b00`.
An independent revalidation of all 20 exact native raw logs confirmed
72 distinct actual roots, four independent six-route Armada origins,
all original marker/error/exit assertions, and identical fixed and
aggregate proof hashes across all four arms:

- C27r: `21cdee536b69b9aef66c3cbf6299d701454f670c51b0285bfa029e44907208f0`
- C28r: `8323e60f6dc253a06ebe7845c161dc2bc6ad8c3c873ac2e71e49c447fbbce67f`
- C29r: `ed4e64b3c7545ef4d5751f2bfa90ee4b483a12b6fe6d6817b64cdf846872a5c7`
- C30r: `6d3549657f7cceffbd7929df606bbe397659884d255ceaa610e2cec23693a30c`
- L10: `36bf191fd0e6636e6b2bafbda2696347565da1adee039c9371866378b9b5156e`

The proposed required wrapper executes each original process exactly
once, preserving the existing C25r/C26r pair. It reports every raw log,
requires the genuine original success markers, and additionally checks
18 fresh actual roots, one C30r ordered same-origin witness, and all 24
L10 sources. The fast selector expands the exact wrapper back into the
original five independent checks and rejects missing, duplicated or
modified invocation guards; runner changes require early full proof.
None of the original 24 required Windows jobs or gameplay assertions
is removed. About 132–135 seconds of worker execution were saved in
this measured comparison; whole-checkpoint savings depend on scheduling
and are not inferred from these trials.

## Exact integrated cycle 04 required execution

Required full run 52994525850, windows-normal-core job 164085199126,
exact candidate `bbe2cfcc17d6453b754cac824b3ff4d6a8c5c276`, game
tree `255701806800408197ee7325737f55681321013f`: the unchanged
C25r/C26r pair and new required two-lane Normal Core tail both
completed successfully. The required wrapper actual receipt reported
128.679s wall on this runner, with all five original commands exit zero,
18 distinct live roots and one ordered actual Armada origin. All five
fixed/aggregate SHA-256 digests match the cycle 02 controlled native
comparison above; L10's complete 24-source raw hash also matches.
The explicit `REQUIRED NORMAL CORE TAIL PASSED` marker was observed.
This documents successful integration of the worker change only; the
entire full checkpoint remains independently required. A faster native
runner may explain some of the shorter absolute duration, so causal
speedup remains the controlled 38.748/38.448% comparison rather than
a comparison of the two unrelated wall times.
