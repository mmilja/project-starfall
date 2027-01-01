# Measured cycle 04: paused UI scale layout recovery

## Decision and restriction

Correct a reproduced accessibility layout defect without redesigning combat HUD art, reducing a reserved row, changing text, or modifying run/profile/source authority. Prior successful capture, focus, fitting and layout assertions remain intact. This is a local exported-pack diagnosis and correction, not a native Windows qualification.

## Exact matched inputs

Cumulative unqualified C3 baseline `cac2dd6bdae824bb4031c7fc158d66c645e9683d`, tree `a91ba1c3049339a33c0151352a8608098f8e6726`, game `51f8d24cda88cee140f92db1a1adc21fe2ca9d77`; candidate source `ac11ce7727fedf421637d5c1f6ec213a4d18263b`, tree `a7f2d5b70989b6f9f8f88b14a8e315e29bfebeba`, game `9603c620880fcefcf998a6c32e22f8cbf8f869f4`. Matching official Godot `4.7.2.stable.official.ed1daf0bf`, both built with the existing pack-only entry/Launch/Retry smoke. Baseline PCK SHA-256 `d15aa07d0558d591ac572e1a7f96852d6e55ab031e1c0c41e23c0581a4f64b7b`; candidate `83e5606d0a0c6cb22bc8add9cf18d86848c461c05795310522f2260f170bc7b5`.

## Reproduction and correction

`tools/rc7_actual_paused_scale_transition_probe.gd` opens actual Normal and Test Lab sorties, uses the real pointer Pause and Settings Accessibility picker, accepts using keyboard/controller, and exits through Back/controller B. Both contexts exercise 100→175→100→150→125→175→100, including a failed profile save followed by a successful selection. The same 312 assertions cover route facts, frozen elapsed state, profile/career persistence, focus, visible HUD bounds and non-overlap, and repeat visits to a scale.

| Actual repeated 175%→100% | Fresh 100% | Baseline revisited | Candidate revisited |
| --- | ---: | ---: | ---: |
| Drawn status strip top (logical pixels) | 86 | 109 | 86 |
| Visible empty WaveStatus reserved label minimum height | 31 | 54 | 31 |
| Drawn status strip height | 32 | 32 | 32 |

Baseline: 312 checks, four failures (two per context). Candidate: identical 312 checks, zero failures. Both remained within actual HUD bounds and did not move Pause; the issue was a 23 logical-pixel gap, not broken navigation or lost progress. Invisible container overall size is not a drawn surface and is deliberately not treated as visual parity. A separate local causal observation called the built-in `update_minimum_size()` on the empty WaveStatus label: its stale 54-pixel font minimum immediately became the correct 31 pixels for font size 22 in both contexts. No artificial replacement text or visibility toggles were needed. The correction invalidates visible empty-label minimum sizing immediately after the existing font override, leaving text, alignment, visibility and font selection unchanged. No combat file changed.

## Reproduction command

Run the optional new probe against each exact PCK with fresh separate HOME/XDG directories, using matching engine:

```sh
"$GODOT" --headless --audio-driver Dummy --main-pack "$PACK" --script "$PWD/tools/rc7_actual_paused_scale_transition_probe.gd"
```

Related regression probes use the same isolated directories and command with `rc7_campaign_tabs_smoke.gd`, `rc7_input_viewport_recovery_probe.gd`, `rc7_actual_rank_editor_accessibility_probe.gd`, or `rc7_settings_drag_probe.gd`. For probes requiring `PERF_FIXTURE`, use the generated `historical-profile.save` from the repository historical progression ZIP (SHA-256 `183aeaf6c3b7c8edd3bbfd0b718fa1324ca622dfab71092e4c4d51277fc5a25b`), never user saves. Real Windows renderer, hardware, controller drivers and assistive technology remain unmeasured. No workflow or existing required assertion is changed.

Candidate related regressions all exited zero: actual campaign tabs smoke 7,936 checks/0 failures, input viewport/recovery 442/0 across 20 cases, actual rank editor accessibility 350/0 across 36 cases, settings drag 0 failures (60 slider changes, exactly one committed profile change). No error, warning or failure markers in those four logs or the corrected paused scale probe. The source correction applies at shared UI scaling only; full hosted validation remains pending.
