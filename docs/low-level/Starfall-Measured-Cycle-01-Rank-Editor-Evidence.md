# Measured cycle 1: actual focused rank controls

## Scope and finding

On merged #600, the shared Hangar SpinBox has a truthful artwork-preview accessibility name and tooltip, and the Test Lab SpinBox has a real entry-tier name. However the physically focused native LineEdit child in both cases has no explicit contextual name, description or tooltip. The player sees or edits the number in that child; its metadata at the real focused control does not distinguish an artwork-only preview (permitted up to 30) from a real test entry tier (mode-dependent cap). We verified the missing metadata, not an actual screen reader's speech; no screen-reader backend is available in this matching-engine headless run.

The current-only presentation change copies the established Hangar context to the focused native editor, and gives the Lab parent/child matching range and consequence help after each mode update. Normal/Bullet Hell/Bullet Hell ×2 are 1–20; Expert/Expert Bullet Hell are 1–30. Existing visible hierarchy, control geometry, role/authority, input mapping, rank limits, sources, equipment, campaign and save semantics remain unchanged.

## Exact matched evidence

Official matching Godot `4.7.2.stable.official.ed1daf0bf`, `tools/package_rc7_l42_cyclic.py --pack-only`. Both isolated pack builds passed actual title, campaign Launch and Retry entry smoke. Not a native Windows build or physical display/assistive-technology qualification.

| Package | Source / game tree | SHA-256 |
| --- | --- | --- |
| Baseline | `7d24f3198091d33ac2bf52a216ce34d3aef891d2` / `0ba1c5b3c4428f7b998afe2826e43b7a17f193f1` | `da8ee13ceae8707453a32e2fe07badaa5b4073ba37d6b1c93b11a0fd8f522f6a` |
| Candidate | `1108e1fffa339c6995355938c875c1b75e15550d` / `edfe80adb0368d8132e81a1a7033cdb56878e7fb` | `b06ce40386855cc4393a5356865b25ccbcc2d7c94af6e828c334e200f469a3f6` |

New actual `tools/rc7_actual_rank_editor_accessibility_probe.gd`: four scale / physical-size pairs (100%/540×720, 125%/1280×720, 150%/1024×768, 175%/1920×1080); 16 actual Normal/Expert/Bullet Hell/Expert Bullet Hell fitting screens, and 20 actual Test Lab mode entries including stress mode. Physical pointer events focus the real editable child, native popup keyboard selection switches each Lab mode. Verify visible focus and geometry, actual range/current value, focused contextual metadata, correct distinct preview/entry help and exact profile/campaign bytes and state unchanged. Actual menu teardown stops and clears title audio after witnesses and proves retirement. Baseline had 72 missing-context/help assertions across all 36 cases, with all other 278 checks passing. Candidate passed all 350 checks and all 36 cases.

Existing actual exported probes `rc7_input_viewport_recovery_probe.gd` (442 checks, zero failures; 20 physical-size/scale input, conflict and save rollback cases) and `rc7_seed_input_probe.gd` (7 checks, zero failures; typed overflow/min/max behavior) passed candidate. No script, engine error or shutdown leak in those three matching headless runs. Native clipboard remains the existing separate required check.

Run the new diagnostic with fresh separate HOME/XDG directories, `PERF_FIXTURE` set to the generated `historical-profile.save` from `tools/fixtures/rc7-l42-historical-progression.zip` (SHA-256 `183aeaf6c3b7c8edd3bbfd0b718fa1324ca622dfab71092e4c4d51277fc5a25b`), matching engine `--headless --audio-driver Dummy --main-pack <pack> --script <absolute probe path>`. No user saves, no released executable, no workflow or required assertion changes. Native Windows and real assistive technology still require qualification; no performance claim.
