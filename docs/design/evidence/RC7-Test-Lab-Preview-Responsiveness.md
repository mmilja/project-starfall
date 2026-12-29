# RC7 Test Lab: reuse the selected encounter preview

Status: scoped responsiveness change. The Test Lab remains nonbanking; campaign, encounter content, balance, source certification and save rules are unchanged.

## Measured cause

The isolated Test Lab compiles its selected seed to display legitimate ordinary encounter rows. Previously, launching a selected row compiled the same preview again merely to construct the request, before the live director independently compiled and verified it on actual entry. Reloading the same selection and returning to the Test Lab also rebuilt the preview.

Measured with Godot 4.7.2 stable Linux headless, the published RC7 L42 cyclic Windows PCK (ZIP SHA-256 `b73f51841bb8866d486579fd8d903c3868c482139110fe54f0a77e290f3dd6aa`) and a locally exported candidate, using Normal, Orbital Defense, diagnostic seed 240001, revision 20:

| Operation | Published | Candidate |
| --- | ---: | ---: |
| Cold preview compilation | 2,392.768 ms | 2,928.485 ms |
| Build request from selected row | 2,218.716 ms | 0.041 ms |
| Eligible rows | 16 | 16 |

Both source signatures were `3d002b68de90ef645cfafbb513e2a64ca32595036cb40e6a9b827ab20b6a9241`, and the selected row matched exactly. An earlier candidate measurement returned 0.046 ms for request construction. These are individual CPU-side samples, not Windows end-to-end rendered latency. No claim is made that the cold compilation or independently verified scene entry has become instantaneous.

## Decision and restrictions

- Retain only plain preview data, keyed by complete mode, route, seed and calibration revision. Keep a maximum of four copies in the disposable Test Lab store's memory. Never persist them to a player profile or share live game objects.
- Reuse the current valid preview when selecting a row or reloading identical inputs; reject stale seed / mode / route / revision and missing rows. Returned rows are deep copies. Do not treat cached UI data as source approval.
- The existing live entry path still recompiles and checks the exact source signature, base signature, seed, eligible row and nonbanking store authority. A mismatched or forged request cannot bypass those checks.
- The existing L03 actual-menu check now covers repeat loading, stale inputs, exact selection, repeat and loss, including unchanged real and Lab profiles. Run the existing full Windows gate and selected capability checks before merging.

## Reproduction

Run `tools/l03_encounter_lab_ui_smoke.gd` under the matching Godot editor with `--headless --path game --fixed-fps 60 --script ... res://rc/private_core_entry.tscn` and a disposable profile directory. For timing, call `EncounterLab.preview("Normal", "orbital_defense", 240001, 20)` in the published and candidate packs, then time `EncounterLab.choose(...)` in the published pack and `EncounterLab.choose_preview(preview, ...)` in the candidate using the same first ordinary row. Verify row and signature equality. No timing threshold is added to CI.
