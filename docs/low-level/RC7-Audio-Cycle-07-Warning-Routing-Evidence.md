# RC7 audio cycle 07 — independent warning routing

**Status:** implementation candidate; not yet qualified.  
**Decision:** retain the existing warning, effects and music mix and authored cues. Correct export-time bus availability, not attack timing, gameplay or the volume control.

## Confirmed predecessor defect (cycle 06)

The matched native Windows Dummy mixer diagnostic on commit `6a12691b1fb329bfa76760dff44856cc3c3489ab`, tree `7eb29ded539b237797fcd84adc52c4488bf80625`, game tree `c01a8965645d3c08419215bf3cb8578a476fcf17`, official Godot 4.7.2, passed its complete diagnostic assertions. The candidate PCK SHA-256 was `0fe94af8bad1d5a188acc01f8accc7f154d979f326622626bca1eae44bddf22b`.

Evidence: [native lifecycle run 52792829213](https://github.com/mmilja/project-starfall/actions/runs/52792829213), [Expert Bullet artifact 18259660706](https://github.com/mmilja/project-starfall/actions/runs/52792829213/artifacts/18259660706), artifact SHA-256 `f8ceb175d6f141bdf602eaab0adee2cf83e695a7ab5ccb6523dd0ec8852ea091`. Its source and export raw JSON markers exactly match the verification JSON, both processes exited zero, with zero failed assertions, unchanged profile hashes and no raw errors. The source fixture waited for authentic deferred boot before taking its baseline, preserving the settings/profile and retiring only the ordinary title audio. The exported fixture used its own isolated profile. No physical listening is claimed.

The actual test mounted the existing Normal Dead Colony Foundry practice at rank 8 and observed naturally playing Warning and RailWarning cues (the original boss_warning.wav and rail_warning.wav, gains −7 and 0 dB). Music and Effects were muted, and no unrelated active audible Master player was found. All four source taps captured actual 44.1 kHz output without discarded frames or full-scale samples. The same two warning players used the intended source bus, but in the packaged runtime both reported Master. The following are measured Master output samples, not volume control labels:

| Warning level | Source Master peak | Export Master peak | Source Master nonzero stereo frames | Export Master nonzero stereo frames |
|---|---:|---:|---:|---:|
| 100% | 0.2441137433 (−12.248 dBFS) | 0.2441137433 | 55,935 | 55,935 |
| 0% | 0 | 0.2441137433 | 0 | 55,935 |
| 25% | 0.0610284358 (−24.289 dBFS) | 0.2441137433 | 55,436 | 55,935 |

The source 25%/100% peak ratio was exactly 0.25, and mute/100% was 0. The export ratios were both 1.0; the exported Warning Signals capture had zero nonzero frames in all three cases. Source Warning Signals captured 55,935 nonzero frames in all three cases (capture occurs before mute/volume, hence Master is the actual post-routing evidence). The observed defect is specifically that authored preconfigured warning players bypass the independent control in the packaged runtime.

The corrected matched S09/actual Lab teardown diagnostic also passed independently ([Expert artifact 18257818650](https://github.com/mmilja/project-starfall/actions/runs/52792829213/artifacts/18257818650), SHA-256 `e96ded0b5286a656b75d9f4c0bce300164b09c355439e8a78ed925112a352f1f`). Three fresh processes per original and drained exact S09 variant, plus two fresh actual four-mode source packet runs per variant, preserved the original assertions and saved-profile bytes, exact sources/receipts and all four real routes. Neither variant reproduced an audio or other leak in these ten processes. No production teardown change is justified by that result; the known intermittent package-exit diagnostic has not been claimed fixed.

## Candidate implementation

Add only the authored Godot audio resource `game/default_bus_layout.tres` (proposed blob `4378a9e8bbe84a807619036a9f18b4c728d723a3`): Master, Music, Effects, Warning Signals, in exactly the existing order used by `ui/preference_rules.gd` and `ui/access.gd`. All start at unity, unmuted, unsoloed, with no effects and the three subordinate buses send to Master. Existing Access preview/save handling remains authoritative and still applies the existing player settings. This makes the already named buses available during scene resource loading/export, rather than relying solely on the runtime autoload to create them. The identified export mismatch supports this narrowly scoped remedy; the causal repair is not asserted until confirmed with the actual packaged runtime.

No original score, sound effects, cue gains, assets, combat scenes, call-sites, attack geometry/timing, gameplay authority, balance, ranks, recovery, controls or banking behavior are changed. No new external music or media. The package script already stages the whole game tree and exports all resources; actual package certification, not a resource listing alone, must prove the correct integrated behavior.

## Strict matched acceptance method

Retain the original diagnostic label and evidence; add `rc7-boss-routing-strict` to the existing native lifecycle workflow (strict failure blocks the job). The source and newly packaged candidate run the same actual probe with `-- --require-correct-routing`; an independently rebuilt, pinned preceding C06 pack runs the same unchanged probe nonstrict on a third isolated profile. Require exact commit/pack/engine and raw marker identity; actual same Foundry route, rank, libraries, cue identities, original gains, and observed cue-event times matching within 0.10s; no altered saves, unrelated Master players, dropped capture frames or full-scale samples.

The predecessor must reproduce both authored warning players routed through Master, mute still audible, and ratios near 1.0. The source and candidate must route both to Warning Signals at every level, with actual Master silent at mute (ratio at most 0.001), and 25% gain ratio in 0.19–0.33. At 100%, candidate peak must match both source and predecessor within 0.005 (prevents an unintended global gain change). Raw source/candidate/prior logs and exact hash-bound report are retained. The candidate also runs the existing four-case audio mix witness and all mandatory verification and certification; no assertions are removed.

Any incomplete or non-reproduced diagnostic is not evidence that the repair works. Report actual output, not merely a green optional job or a declared bus name. Native Windows Dummy mixer is objective engine output only; speaker listening and user preference remain separate.
