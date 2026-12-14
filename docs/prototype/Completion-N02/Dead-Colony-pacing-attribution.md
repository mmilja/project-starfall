# N02 — Dead Colony quiet-window attribution and paired Furnace retiming

[Completion PR plan N02](../../design/Starfall-Completion-PR-Plan.md) follows the [C22 qualification hold](../C22/Dead-Colony-Qualification.md). Internal technical comparison only. No public timing or difficulty selection, no global budget change, no altered WaveDirector clear rules. All original authored resources and public routes remain unchanged.

## Attribute the gap before selecting a candidate

The existing C22 live pressure proxy counts visible in-world actionable actors, one active/marked rail channel and one in-flight bolt channel. Its aggregate quiet metric is consecutive zero-proxy samples. N02 reuses the C22 pilot (real keyboard/mouse actions, guided stock fire or same controlled four-second test damage) and records contiguous quiet runs with per-wave/pending-source subdivisions, including the offscreen arrival after the scheduled spawn. Each longest run is checked against the unmodified C22 proxy. These are scripted measurements, not human engagement or a full reachability envelope.

The actual worst stock gap is 17.983 seconds in Salvage Line: 17.317 seconds from wave age 4.683 to 21.983 waiting for `tail_escort` at 22s, plus 0.667 seconds before that arrival becomes visible. Approach's `last_rook` can wait 14.350 seconds after fast clear; Relay Gantry's controlled `gantry_tail` gap reaches 12.700 seconds. Furnace Approach also has a 17.483-second pending-source segment before the rail warning with the late Wraith pass. These are several distinct sources of dead air; clearing one cannot establish a full-route pass. Do not solve them by clearing before pending spawns, committed hazards, or actual projectiles settle, or by charging fake budget.

## One paired timing knob

The existing Furnace rail warning at 17.5s and Wraith pass at 20s are intentionally related. In the named internal library compare shifting both 12 seconds earlier (warning 5.5s, pass 8s), after the opening Rook's first attack opportunity, maintaining the same 2.5s relation. Reuse exactly the 4s warning, 0.8s active rail, actual lane/escape, Wraith route/duration/enemy, Rook and clear reward. The earlier packet is repriced using the same actual source channel intervals and nonlinear model. It must still match every per-packet debit, the two gates at 98q/156q and boss threshold 266q. Actual required Salvage Line carrier and Foundry terminal unchanged. No altered tail expiry, spawn cap, new damage or score, no additional shield. Guarded only by the internal Classic manifest comparison, not ordinary or adaptive public routes.

96 actual paired rows: all twelve C22 bounded compositions × both real input paths × guided stock and controlled four-second damage × baseline and candidate. All candidate rows must use the actual budget and reach terminal with the required carrier, preserve real timed rail escapes; no synthetic broad generator admission. The [matched traces](Matched-pacing-traces.csv) and [quiet run subdivisions](Quiet-intervals.csv) contain the source/time details, including the offscreen wait. Thresholds and source objects are checked from the compiled actual catalog, not patched budget constants.

## Measured result (Godot 4.7.2)

| Metric | Baseline | Earlier paired Furnace |
| --- | ---: | ---: |
| Matched variants/inputs/pilots | 48 | 48 |
| Actual terminal arrivals with salvage | 48 | 48 |
| Candidate full five-rail safe crossings | — | 48 / 48 |
| Minimum candidate marked-gap margin | — | 2.567s |
| Pre-boss time, range | 134.333–147.767s | 122.333–135.767s |
| Max attributed Furnace pending-source segment | 17.483s | 5.483s |
| Full-route max contiguous quiet | 17.983s | 17.983s |
| Improved local Furnace segment | — | 48 / 48 |
| Improved full-route maximum quiet | — | 0 / 48 |

**Local evidence only; full-route pacing hold remains.** Both real inputs and both pilot classes reach the unchanged Foundry with required carrier; the shift removes 12 seconds of Furnace dead air without changing the quarter-point gate receipts or sacrificing tested rail escapes. The largest route gap remains the scheduled Salvage Line tail and arrival. Do not select this as calibrated public v1. N03 should examine earlier tail opportunities without silently changing overlap debit: author/reprice actual overlapping packet envelope and validate slow-clear/fast-clear controls, then recalibrate source weights/total budget transparently if warranted. Approach and Relay Gantry time gaps remain additional named candidates. Do not simply make all waves simultaneous. Physical/human/rights and actual full six-sector ramp/drop viability remain separate.

Final local Godot 4.7.2 import, 96-row comparison and adjacent C21/C22/C23/C24 smokes passed (zero unexpected script/runtime errors). C22 still verifies the original 12 compositions and 24 timed crossings; C23 real recovery/reroll remains unchanged. Windows exact gate remains required.

Run after import: `godot --headless --path game --fixed-fps 60 --script "$PWD/tools/n02_colony_quiet_smoke.gd"`. The expected exact measured hold is 96 rows, 0 failures, 48 local Furnace improvements, 48 safe candidate clear/crossing comparisons, no full-route max improvement; this is not a public balance pass.
