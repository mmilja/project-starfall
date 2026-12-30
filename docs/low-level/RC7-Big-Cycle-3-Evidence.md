# RC7 big cycle 3 – fresh runtime, UI and CI audit

## Baseline and constraints

Use the exact verified big cycle 2 merge `1ba881602c5b8b0fd2ac995d9d7dbeac8bd15881`. The owner requested 15 comprehensive cycles in total. Each cycle starts from a verified integration, investigates multiple parts of runtime, UI and CI, implements every justified concrete improvement, and retains exact qualification. Do not equate headless measurements with human graphical performance or publish a new release as part of this work.

## Runtime

The Ceramic console theme allocated six legacy StyleBoxFlat objects and immediately replaced all six with Ceramic variants. Allocate only the intended branch. No shared mutable theme cache, changed property, or gameplay dependency is introduced.

Three repeated samples per branch per process, with paired exported-pack runs, showed a median 86.274 to 42.831 ms for 3,000 actual Ceramic theme constructions (50.4% less isolated work). All 48 compared serialized stylebox property sets (four scales, two styles, six styleboxes) were identical. Legacy construction remained within variance. Actual Campaign and Back callback latency did not materially improve, so do not claim a whole-menu speedup. The `tools/rc7_console_theme_cost_probe.gd` diagnostic can be run against both baseline and candidate packs.

Other investigated areas:

- Combined deferred artwork references reduced actual headless title boot median from 600.91 to 554.36 ms, but first Hangar rose from 51.25 to 117.13 ms. This shifted work instead of eliminating it; do not ship.
- Delaying a mode-offer presentation load would move 37–41 ms from one entry to later gameplay and risks interacting with eligibility. Keep the existing authority and presentation boundary.
- Removing the intermediate navigation theme assignment failed to improve paired actual menu callbacks.
- Twenty actual Hangar/Back cycles returned to identical node, object and resource counts (71, 2,288, 462; two orphan nodes consistently). No accumulating resource leak was demonstrated.

No source-admission, gameplay, profile, balance or bank policy has changed.

## UI

- Keyboard Escape retains its menu-only Back role even when Pause/Resume is remapped. The actual remapped Pause action closes Hangar Settings before the selector's return-to-title action. Unpaused flight does not acquire a new control binding. Existing picker, capture and display-preview precedence is kept.
- Long results details can receive focus and scroll using Up/Down and the controller D-pad. At the top, Up returns to the fixed actions; Retry/Back remain visible. Remaining recovery names are also exposed to accessibility.
- Recovery filter shows a clear empty-state message and an accessible name; the opener announces expansion state. Ownership and unlocked-sector rows use the existing facts.
- Invalid Lab seeds disable Load, explain valid input and cannot begin preparation through Enter. L42 finite comparison is named visibly, rather than implying identical live cyclic encounters.
- New native captures record genuine Hangar entry separately from the already-tested deep-scroll fitting interaction, plus long result details. The prior 175% screenshot showing a partially clipped upper content row was a deliberately scrolled state, not evidence that the fixed header or actions were clipped.

Local integrated isolated export: 3,897 headless UI assertions passed with no failures (prior 3,766). Native Windows capture and all existing verification remain required. The long result is a pure fixture, not a forged progression or bank receipt.

## CI

[Headless pair experiment](RC7-Headless-Pair-Experiment.md): compare exact independent source tests using the same runner, two counterbalanced repeats. No mandatory check changed. Three synthetic tests and four literal gate marker checks passed locally. The optional paired Windows benchmark completed: Hive pair 125.125→64.495s and 122.243→65.994s, Lab pair 404.781→238.903s and 407.602→231.091s. Both counterbalanced repeats passed all exact checks and each test’s raw logs were byte-identical. Both pairs are adopted in their existing full-gate jobs, retaining all original underlying assertions and isolated application-data paths, with no custom timeout. Six local Python tests passed; the follow-up exact integrated full Windows gate is required. Baseline pin updated for incremental rather than cumulative lifecycle comparison.

## Integrated completion

PRs #540–542 merged. Exact #541 graphical UI 3,941/0, 36 screenshot captures reviewed; full 24/24, native certified 48 roots / 32 matching transition executions. The final required pair adoption #542 passed all 24 jobs; actual mandatory Hive 77.192s and Lab 233.067s, with original benchmark output hashes matching exactly. Full gate first job to aggregate completion 717s (11m57s), compared with 1,474s on #541; queue and runner variation contribute, so only the same-run pair comparison establishes causal speedup. Exact final source `03b2247e219be7b6841cc3829643385c760afd6c` equals main merge `a1a7008132c6911102181ad2688f6535e6e1328b` by tree. No release produced.
