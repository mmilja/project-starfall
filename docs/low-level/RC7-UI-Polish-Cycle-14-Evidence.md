# RC7 UI polish — cycle 14 evidence

## Observed interaction inconsistency

The current Test Lab is opened from Extras and has a visible "Back to Extras" action (actual native Windows C11 artifact 18275205407, `native-ui/test-lab-175.png`). Current Navigation and all alternate Hangars treat a remapped flight Pause command as an ordinary menu cancel when it does not belong to an actual input widget. They protect editable fields, native navigation/Accept, real pointer controls, popups and overflowing wheel scroll. Test Lab instead only recognized `ui_cancel` (Escape/controller B), so the same player setting behaved differently there. This is a reproduced issue: on the exact combined proposed C13 predecessor, ordinary remapped P from Test Lab's mode picker failed to return to Extras at **100%, 125%, 150%, and 175%**. The unchanged actual predecessor verified all other new and previous paths; no unrelated failures.

## Current presentation/input ownership fix

Current Test Lab now follows the same menu cancel ownership rules as Navigation and the Hangars. Ordinary remapped Pause closes the Lab to its existing Extras destination, restoring the real Test Lab opener focus. A genuine editable seed or tier field owns input; focused native navigation and Accept own their actual controls; a real pointer target receives its pointer event; an overflowing body receives its wheel scroll. Escape and controller B retain explicit cancel authority, with native picker popup cancellation first. No new input mapping, flight action, binding persistence or gameplay command. Historical Test Lab behavior remains unchanged.

## Guardrails and evidence

Only current `game/rc/test_lab_menu.gd` and existing actual menu smoke `tools/rc7_campaign_tabs_smoke.gd` change. No modification to fitting, source generation, packet admission, calibration, spawn/reward, profile/save authority or the previously blocked sortie file. The original Back button and destination, input ownership helper, actual seed and rank controls, and menu navigation callbacks are reused.

Actual tests at all four scales cover remapped digit in real seed/rank editors, focused Enter activation, real left-pointer activation, native picker Escape, nonediting P returning to Extras with opener focus, ordinary Back/explicit B after reopening, and exact saved settings/profile parity; 175% additionally proves wheel scrolling stays in the overflowing Lab body. All previous menu, exact packet selection/Repeat/profiles, practice and layout checks remain. No test creates a fake encounter or modifies live game files.

Local exact combined proposed C13 predecessor commit `54c08f896135e94ae02479e62fbc2c313684c1a5` (retained matching-editor pack) with this same new actual smoke was **6,655 checks / 4 failures**, exclusively the four new remapped nonediting Pause checks. Candidate official Godot 4.7.2 matching-editor exported pack entry/Retry proof and actual menu passed **6,659/0**. Four additional assertions exercise reopening after the newly working remapped exit; old predecessor cannot take that successful branch. Four fresh/populated scales, all16 comparison alternatives/beams, no raw runtime errors. Local actual headless input/layout evidence only; native Windows final verification is still required.


### Combined rebase to actual proposed C13

Exact proposed C13 head `7621571059730b758585337bff3fb9a8c33b04ca` plus all eight corrected C14 candidate content blobs staged local `10688a2db8cc8da5d87502a086b35551cd203cda` tree `f931e557fc624ad77916c6af10bd4f533a39aae7`. All exact hashes/whitespace,46/46 unit tests,2426/0 label comparisons, real14 original selected checks/full_required passed. Actual official4.7.2 pack entry/Retry/parser and exported menu `6659 failures=0`, four fresh/populated scales,16 alternates/beams. Same combined pack additionally passed actual headless Brood/Veil/tuned Foundry logic-only regression, profiles unchanged/no raw errors. Native Windows confirmation remains required.
