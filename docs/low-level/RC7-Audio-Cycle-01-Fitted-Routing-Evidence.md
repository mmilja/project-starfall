# RC7 audio cycle 01 follow-up: existing paid secondary call sites

## Explicit decision and exact scope

The owner separately approved the eight existing audio-only call-site substitutions in seven specialization fixture scripts after the first audio cycle exposed their bypass of CoreSfx. This is a stacked follow-up to PR #559 and the independent cycle-02 warnings candidate. Authorization is only the existing paid sound dispatch, including delayed Rail discharge; no charge, damage, input, targeting, collision, movement, projectile creation, timing, rank, balance, profile or authority change.

The seven files and number of existing audio calls are:

| Specialization | Existing calls replaced |
| --- | ---: |
| E01 Missile Burst | 1 |
| E02 Sweep Disc | 1 |
| E03 Warden Missile Rack | 1 |
| E04 Relay Pod | 1 |
| E05 Rail Capacitor | 2 (immediate and previously delayed release) |
| E07 Signal Dart | 1 |
| E08 Anchor Shot | 1 |

Every replacement takes the same shape: when the existing CoreSfx instance is present, play the existing accepted secondary cue at the same run elapsed-time argument; otherwise retain the exact historical Launch player call. Source diff audit inverted those eight substitutions and reproduced each predecessor file byte for byte. Interceptor already uses the base accepted cue path. There is no new event listener, charge spender, timer, or duplication through a new gameplay callback.

## Verification and limits

A local Godot 4.7.2 exact-version experiment before the cloud reset first reproduced three missing Stock routes (Sweep Disc, Rail and Anchor) and confirmed that other specialization overrides bypass the new sound. With precisely these eight substitutions, all eight modules on Stock/A/B (24 actual mounted isolated Normal Lab fits) selected their authoritative fitted new PCM voice after actual accepted input. Every paid action consumed one charge, each played exactly once, delayed Rail used its existing actual discharge timing, and empty repeats remained silent. Eight distinct waveforms observed. Existing R15 checks also passed (primary=6, failures=0), including mute/gameplay parity, accepted damage/recovery and unchanged isolated profile. No subjective sound judgment is inferred.

The rapid fixed-fps test mount sequence previously reproduced intermittent old Orbital-score teardown leakage, including independently in another baseline test. This follow-up does not edit the production legacy score startup; it only gives the existing mixer a wall-clock stop acknowledgement before rapid test fixture teardown, after the actual assertions. A separate production startup issue remains outside this authorization. Exact local logs were lost when the development environment disconnected, and the final stacked candidate plus this test-only drain have not yet executed. Full exact GitHub verification of all existing E01–E08 specialization and other mandatory tests, expanded R15, and native Windows gates is required before merge. No existing assertion or gate is removed.
