# RC7 big cycle 7: result navigation and measured responsiveness

Candidate preparation; current user request covers performance, UI and CI. No release or change to gameplay rules.

## Runtime audit

Current exported RC7 Hangar with Recovery Roadmap and Compare open: 60/60 actual mouse-wheel events at 100% and 175% moved on the next delivered process frame; fixed actions and profile unchanged. Headless 120-process-FPS scroll response p95 8.723/8.869 ms, input dispatch elapsed p95 2/4 microseconds. Actual ship direction control began on the next physics update (13.47–16.64 ms); deliberate authored center-to-flank travel 288 px took 547–553 ms. This is flight transit, not dispatch delay. These are local process-frame observations, not native input-to-photon timing.

All 13 existing score resources ×12 cold loads and decoder starts (156 each): imported-load median 0.878–1.356 ms, worst p95 1.730 ms; instantiate/start median 0.429–0.494 ms, worst p95 0.670 ms; first 1,024-frame decode/mix median 0.026–0.065 ms, worst p95 0.155 ms. Existing warm lookup around 2 microseconds; retaining all resources to save about 1 ms is not justified.

Two actual 300 ms nonbanking L42 cyclic Lab runs completed: Hive 411.433 s, 212 kills and 3 hits; Horizon 475.717 s, 213 kills and 12 hits. 53,229 real physics callback elapsed measurements, p99 0.590/0.555 ms, 65 ≥2 ms (0.122%), only 5 ≥16.667 ms (0.0094%). Largest rare outliers occurred even with few enemies/no bolts and unchanged wave/terminal; no isolated presentation culprit, and host scheduling may contribute. No speculative runtime change or native GPU claim.

## Result flow

Current-only Expert replay picker uses the same modal FitOverlay as the existing shared Hangar: scaled controls, real unlocked route metadata, fixed actions, suppressed underlying focus/input, Escape/Back restore the actual result action, selection opens the authentic existing fitting. Legacy picker left unchanged. Alternate result-origin campaign starts and replay-next use the correct title action ID only on successful new mount. Full Bullet final save explicitly focuses a visible action, preferring Next when available and Back otherwise. Standalone results say sector cleared rather than suggesting a whole campaign completion. Current Expert continuation uses the same concise caption pattern as other modes.

An actual current exported-pack probe used only the validated generated historical profile for entitlements, then independently played three current replays. Expert Orbital 210.85 s, 98 kills/0 hits; Bullet Orbital 255.783 s, 102 kills/0 hits; Bullet Final Armada 359.717 s, 204 kills/1 hit. All three clear and bank via existing authority (Final Armada intentionally blocked first, then actual Retry Save). 34 added UI assertions passed, no script/engine errors. Actual 100/175% modal Back and Escape, existing route briefing, actual next sector launch and pause Back focus, final failed-save→Retry Save→Back. No profile write from merely opening/canceling the picker or launching the next unplayed route. One initial diagnostic explicitly forced a Retry that reused the fixture's already-banked root, correctly refused by the existing verifier; the actual current first replay used a distinct bank root. No record authority, seed rules or fixture validity modified.

Further actual campaign-completion offer checks and integrated required gates pending.

## CI audit

Current final-tail workers vary across runs. Exact cycle 5 #544 critical Horizon/Armada worker waited approximately 521.5 seconds and executed 488.8 seconds; previous tails were Bullet Normal and RC2 integration. Moving one independent 90-second test could improve that particular run by roughly 43 seconds but would not address earlier tails. S18 and S19c exercise separate authentic serial progression proofs; neither is redundant. Do not speculatively move or weaken tests based on one queue-limited run. The separate measured cycle 5 paired adoption and cycle 6 certified worker comparison are already in flight.
