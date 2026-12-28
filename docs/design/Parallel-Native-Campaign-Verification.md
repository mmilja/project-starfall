# Parallel native campaign verification

## Purpose and status

Approved for implementation on 2026-12-27. The current RC7 L42 cyclic and audio release must finish unchanged. This work changes verification only, not game rules, balance, release scope or existing saves.

The current native release workflow runs an actual exported campaign across four modes and six sectors in one Windows job. Its previous complete run took approximately 2 h 47 min. Longer cyclic enemy encounters have made this a critical path. The current program also withholds per-stage logs until the process exits.

## Decisions and restrictions

- Run independent full-sector cases at their declared minimum entry tier. No requirement to execute all 24 cases sequentially.
- Preserve the genuine campaign progression contract in a separate integration test: mode locks and unlock order, same-origin carry, Continue and Retry, save failure/recovery, actual settlement, cold reload, record validation and rejection of forged predecessors. Use real transitions and explicit test fixtures for short integration cases; do not treat fixture-derived records as proof of full gameplay.
- All full-sector cases use the one exact Windows export, the same source revision, real game entry, certified seeds, normal simulation and unchanged checks. No balance alteration or special pilot assistance for a passing test.
- Preserve independently verified source certificates, actual enemy reentry and provenance, source settlement, fixed terminal hull, no independent escapes, pacing and cross-mode pressure tests, and generated-only asset review. Maintain the approved 2–20 minute simulation duration and RC7-specific 25% mode difference and 6 s quiet gates unless separately revised.
- Standalone minimum-entry findings and sequential carried-tier findings are different measures. Record actual entry tier, seed and input policy. Do not silently use the old sequential timing values as the new independent baseline. Keep the existing sequential verifier available as a reference and retain its completed evidence.

## Implementation plan

1. Measure the baseline from the completed exact native run; separate export/import, full sector simulation, package inventory and upload. Add monotonic wall-time measurements and live, per-case progress to new jobs.
2. Build the Windows export once, verify native entry and audio, and publish its archive/hash as a private workflow artifact. Run 24 independent Windows cases using that exact artifact and isolated user profiles: one sector per mode, fixed certified seed, the authored normal or expert entry minimum. Do not rebuild or package once per case. Emit a structured result and raw log for each case; each contains source commit, game tree, archive hash, route, mode, root, entry tier, simulated duration, wall time, completion, settlement, quiet, source and cyclic checks.
3. Build a separate progression integration verifier using the actual game entry/save APIs, including the original four-mode unlock order, validation of all 20 historical contiguous rank links, and four new actual Continue/Retry transitions (one per mode). Make any fixture setup explicit and keep nonbanking isolation. It must test all old record-forgery and save retry checks; it must not fabricate or silently replace certified gameplay result data. Run alongside sector jobs once the identical export is ready.
4. Aggregate exactly 24 unique route/mode records with one expected key each, exact artifact identity, no missing rows, no errors and complete passing progression evidence. Compare mode timing and density using the paired declared entry tiers; if a new baseline reveals regressions, report them instead of disabling tests. Reject corrupt, duplicate, incomplete or mismatched artifacts. The final gate retains exact PCK inventory, generated-only provenance and release checks. The opt-in candidate aggregator distinguishes four current transitions from 20 historical link validations and cannot issue release qualification; until the candidate protocol is adopted, the existing serial release gate remains required.
5. On one unchanged pinned candidate, compare all expected invariants against the retained serial reference and report differences due to entry tiers, not just totals. Measure at least two workflow runs including queue time, export, longest shard, aggregate, total runner-minutes and wall clock; avoid excessive fanout or redundant installation work. Tune job concurrency based on actual capacity.
6. Only after the new gate is validated, switch future release verification to the parallel aggregate. Keep the existing full technical cadence and no custom full-verification timeout. Do not cancel or alter #481, change main during its publication, or delete historical tests/evidence.

## Success criteria

- 24/24 real exported full-sector cases and complete dedicated progression checks, with the same test intents and explicit distinctions in evidence.
- Fail-closed aggregate, exact source and artifact identity, and unmodified provenance checks.
- Measured material reduction in critical-path wall time, with per-sector progress available while the run is active. Target below 45 minutes initially; this is a target, not a promised result.
- Preserve the serial tool for audit/reference and document test coverage mapping and timing results.
