# Actual input viewport and recovery validation

## Scope and finding

On the cumulative cycle-25 source (`f9228b82edb94f5be9869e4607e6629eab85b38a`, game tree `5897e2180acefe8c4491aa557a865d309faa361f`), an ordinary conflicting binding is correctly rejected, but its reason can be partly outside the scrolling settings body. At 175% UI scale, selecting the Pause / Resume binding and attempting the already assigned Space key reproduces the defect at every tested size. The existing reserved-input branch already reveals its feedback after layout. Give the ordinary conflict branch that same deferred visibility behavior on the current Ceramic UI. Keep the existing binding authority, conflict detection, text, profile writer, focus, and viewport geometry.

## Exact tests

Matching official Godot `4.7.2.stable.official.ed1daf0bf`, package script `tools/package_rc7_l42_cyclic.py --pack-only`, actual isolated exported menus. Both packages also passed the packaging tool's clean isolated title, campaign launch and Retry smoke. These are Linux headless matching-editor packages, **not** native Windows releases or physical-display/OS driver qualification.

| Package | Source / game tree | SHA-256 |
| --- | --- | --- |
| Baseline | `f9228b82edb94f5be9869e4607e6629eab85b38a` / `5897e2180acefe8c4491aa557a865d309faa361f` | `c8dbe454d18c1faebf68da1845162d96a90c91856123cfbce6a5130acc910976` |
| Candidate | `70611675794b1500b4b58ac4705595ca31463d63` / `19ba3a97bafa2c7c1d927a80800ec8f4a1b51117` | `3c4822f58f895853ece51e82e354828e1afbe7df27d18fa4c0e5e4c278cdef18` |

`tools/rc7_input_viewport_recovery_probe.gd` applies 5 physical window dimensions × all 4 UI scales: 540×720, 1280×720, 1024×768, 900×1200, 1920×1080 at 100%, 125%, 150%, 175%. The engine reports the same 720×960 logical Classic viewport, with actual scaling factors and offsets. In each case physical pointer events reach Settings, Controls, the last binding, and Cancel; controller/keyboard input enters capture and changes to a legal unused key. Conflicting and deliberately failed saves retain exact profile bytes, all input-map labels, the unchanged detached campaign profile, and retryable capture. Successful save reparses identically from disk. Feedback and pinned navigation must remain fully visible while the originating binding retains focus.

| Probe | Baseline | Candidate |
| --- | --- | --- |
| `rc7_input_viewport_recovery_probe.gd` | 442 checks, 5 failures, all clipped ordinary conflict feedback at 175% | 442 checks, 0 failures |
| `rc7_reserved_binding_probe.gd` | Not repeated (existing prior proof) | 82 checks, 0 failures, all 8 cases |
| `rc7_settings_drag_probe.gd` | Not repeated (existing prior proof) | 0 failures |

For each probe launch, set unique fresh HOME, XDG_DATA_HOME, XDG_CONFIG_HOME, and XDG_CACHE_HOME. Use the actual matching-engine exported PCK and `--headless --main-pack <pack> --script <absolute probe path>`. For the reserved-binding test, `PERF_FIXTURE` is the generated `historical-profile.save` extracted from `tools/fixtures/rc7-l42-historical-progression.zip` (SHA-256 `183aeaf6c3b7c8edd3bbfd0b718fa1324ca622dfab71092e4c4d51277fc5a25b`). No user profile involved.

## Restrictions and follow-up

Only one production source line is changed. No profile schema, input mapping, campaign/source authority, balance, assets, release, or required test scheduling changes. The new probe is independently runnable and not added to hosted CI yet; integrate it with explicit receipt/exit-status verification after the current baseline batch qualifies. Native Windows display transform and screenshot evidence remains outstanding. This result cannot claim a physical rendering/performance change.
