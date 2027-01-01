# Starfall measured cycle 15: Audio reset bus and settings lifecycle evidence

## Scope and reproducibility

Exact tested cumulative Cycle 14 parent: `d33d63151e911f223ea1eaf37c1f57cf2579b1ba`; tree `26e618beed64ef65e7c659a1aa027cc476e69dc4`; game tree `06ba44259e5b59a47ce38ec7a23dc92ed341d8af`. The freshly rebuilt matching isolated pack has SHA-256 `38aae1bafe02d10bd66a1cef2574e2d364a066250093f9ab8d93b0d7f18f8a99`. Godot 4.7.2.stable.official.ed1daf0bf; Linux headless, Dummy audio driver. Actual native-input events were exercised in Godot controls; this is not optical, human listening, assistive-technology, or Windows-driver qualification.

Run the optional probe in an isolated fresh XDG_DATA_HOME/XDG_CONFIG_HOME/XDG_CACHE_HOME directory, with no user profiles, using:

```sh
"$GODOT" --headless --audio-driver Dummy --main-pack "$PACK" --script "$CHECKOUT/tools/rc7_actual_audio_reset_bus_probe.gd"
```

The generated fresh store fixture is internal to the new script. Its SHA-256 is `638fe3a988a3a773e0395e0eaac59c99559fb3d2b326f28a0ca497d5d8dda42e`.
The two existing regression probes use the same invocation, replacing the script with `tools/rc7_settings_drag_probe.gd` and `tools/rc7_actual_paused_scale_transition_probe.gd`; supply `PERF_FIXTURE` as the original generated historical-profile.save from tools/fixtures/rc7-l42-historical-progression.zip (expected fixture SHA-256 `183aeaf6c3b7c8edd3bbfd0b718fa1324ca622dfab71092e4c4d51277fc5a25b`) where needed. Keep isolation per process.

## Actual fresh results

| Probe | Actual result | Raw log SHA-256 |
| --- | --- | --- |
| New Audio reset bus probe | eight cases, 225 checks, zero failures, exit 0 | `6ea1170c164f8b69fa9a99e1a6f02791b8db021814e02d9598aa9fdb58f41a5c` |
| Existing Settings drag | 60 changes, exactly one committed profile change, zero failures, exit 0 | `5718acc84a9bdc4560b97a063d525f3f6b9573e64b04c8145d0057fae3393c5f` |
| Existing paused-scale transitions | 12 cases, 312 checks, zero failures, exit 0 | `1626ec3838b52243682c7a8c6f3be86d42eee853369479518d8cb382d287d8ac` |

All three raw logs contain their actual terminal markers and no error/failure markers. The new probe covers four UI scales, both explicit and inherited Warning volume, actual keyboard/controller/pointer activation, true failed storage save followed by real retry, three actual AudioServer bus mute/decibel states and rendered slider/readout at all three phases, truthful Warning linkage text, exact profile/career preservation, and visible initiating focus. Existing reset tests already covered page-only profile semantics; these 225 checks add current live bus and linkage evidence. The two existing probes are cumulative re-verification of distinct earlier covered flows, not new coverage counts.

## Independent source audit and remaining limitation

Reviewed actual Settings save/rollback, display-preview/cancel ownership, action capture, Tab/popup and wheel dispatch, Lab pending-generation/readiness and comparison reader teardown. One source-only observation remains unproven: `game/rc/test_lab_menu.gd` blob `d609d39e0d2f9c147d06d57e601161687a3a1a65`, lines 634–660, sets visible "Unavailable test fitting or source" on a scene-null mount, without explicitly updating status tooltip/accessibility description. The normal mount paths enforce store, mode, fit, seed/source and revision checks. No real user-reachable scene-null reproducer on qualified sources was established; no change or weakened authority is recommended. Native display and manual accessibility validation remain separate.

No production, balance, campaign state authority, asset, or mandatory gate change. The new test is optional evidence only. No PR/release or claim of hosted qualification.
