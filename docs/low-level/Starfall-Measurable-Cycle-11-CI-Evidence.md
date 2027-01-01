# Measurable cycle 11 — actual native boot observer integrity

Status: locally verified preparation against exact C10 cumulative parent
`2e7ac46196b2b6d8ec31f05a1944623778c4a2e0`, tree
`8aaf62f116ee613f1685620932c65e5f786eb5d8`, game
`d9e7211fc23a9e1ba411221d01476455a02081af`. No gameplay, profile policy,
sample count, workflow scheduling or test assertion removed or changed.

## Findings and correction

The actual mandatory native-entry job measures nine native title boots,
then all 32 certified/fallback graphical transitions. The boot observer
had matched the title and Core-ready strings as substrings; only the
title occurrence had a cardinality requirement. Its shutdown exception
also accepted any line containing the ordinary resource-release words,
including a different engine or script error. The native receipt replay
had some independent exact checks but did not check renderer ordering,
engine identity or the graphical/renderer distinction.

The shared observer now validates exact ordered Core-ready/title-ready
lines, actual renderer presence/order for graphical (absent for
headless), strict finite timestamp order, exact real engine on native
package boot and the exact ordinary shutdown diagnostic only. The
optional comparison pack intentionally has a different title marker and
no game entry; its marker, renderer and observed timings remain verified.
The same validation is used on historical archived boot receipts.
A conservative nonlive flag can occur because the process exits between
reading the marker and polling it again; neither the final file nor an
identical clock tick supplies new live evidence. Boot medians remain
unavailable for groups with a nonlive observation.

The exact early-native selector now explicitly recognizes the two shared mandatory
observer files (native boot and lifecycle benchmark); previously, changing
only one could defer full native verification. No existing risk path or
check is removed.

This corrects receipt acceptance only. It does not shorten or remove
any invocation, phase, fixture, proof or sample, and introduces no
timer/timeout.

## Real artifact evidence and controls

The prior [cycle 10 CI evidence](Starfall-Measurable-Cycle-10-CI-Evidence.md)
identifies the exact two native #602/#603 downloadable numeric/log-only
artifacts and SHA-256 digests. Both complete archives were re-replayed
and their original replay JSON and marker projections matched exactly:
96 generator roots, 64 actual graphical transition receipts, 18 boot
logs. The native boot log projection in
[cycle 11 receipts](../design/evidence/rc7-measurable-c11-ci) retains the
exact 18 raw UTF-8 logs with original hashes and the corresponding
observations, not invented screenshots or new hosted execution.

Thirteen detached controls against the actual #603 graphical boot log
and numeric row exercised duplicate/prefixed/reversed Core/title
markers, repeated/out-of-order/missing renderer, wrong engine, two
masked errors and three invalid observation types/timestamp orders.
The old final-log predicate was mechanically extracted from exact C10
source together with the caller's entry-marker existence check; all
13 altered records pass that prior acceptance and fail the new verifier.
The three returned-record mutations are receipt integrity controls, not
assertions that the actual original process delivered impossible times.
The exact ordinary shutdown exception and optional synthetic comparison
marker still pass.

Current C10 isolated fallback export SHA-256
`b166dcf9098fd68c69d1521ed95a4cedfb0722850e5b12c77b98aa2e4488d47a`
was opened by the exact matching Linux Godot editor with the real
`--headless --main-pack ... --audio-driver Dummy --quit-after 60 --log-file ...`
command; three alternating fresh and three populated isolated data
directories. All six actual boot logs and observations passed, all
three populated historical-save digests remained exact, and all three
fresh disposable saves were created normally. The actual pack proof,
engine/fixture digest and numeric/raw logs are in
`C11-Current-Local-Boot.json`. This was a fallback headless editor run,
not a new native Windows graphical qualification or timing comparison.

## Timing decision

C10's actual package timing and boot replay already show broad
same-game hosted variability. The ordinary native boot sampling and
renderer floor must not be dropped or reclassified as comparable to a
headless result. No material critical-tail optimization was established
this cycle, and parallel scheduling or shared package artifact reuse was
not promoted. Full exact mandatory 43-job/24 Windows qualification,
48 generator roots, and 32 actual native transitions remain unchanged.

## Replay

From repository root, use the same authorized artifact archives and
exact commands documented in cycle 10. Run:

```sh
python -m unittest discover -s tools -p 'test_rc7_native_boot*.py'
python -m unittest discover -s tools -p 'test_rc7_cert*.py'
python -m unittest discover -s tools -p 'test_rc7_transition_evidence.py'
python tools/ci_fast_checks.py --self-test
```

All nine boot units (four original, five additional actual-evidence
units), 21 certificate units (which include four original boot units),
five transition units, 9,538 selector comparisons and exact certificate
path controls (11 positive, 5 negative) pass. Exact candidate
selection requires full native verification. Full exact native Windows
qualification remains mandatory before integrating a qualified result.
