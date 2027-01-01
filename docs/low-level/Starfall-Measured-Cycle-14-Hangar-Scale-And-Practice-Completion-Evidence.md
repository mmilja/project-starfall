# Measured cycle 14: Hangar Settings scale return and full training completion

## Exact scope

Cumulative baseline `ceb2c9f7f017a150a5a6400243772db280c6414f`, tree `893cb8bc06ac95013a69ca534aace802c37ed99f`, game `7a404202fb776cbf29a44b0f836b8a6e694e3333`. Reused matching exact game bytes from cycle 13 candidate export `8c91afaf76d2064f29c4df3e87482cdf77d3389f`, SHA-256 `7580588c6faea1dfdcf302fd460f7f5d1f6a12e635f3101c3d73ffd08d079813`. Candidate matching-editor export commit `fc46460b03662f390782f67d21a48692e7c5554d`, tree `85f9a603c4601499e93a896196b28783c15d9b83`, game `06ba44259e5b59a47ce38ec7a23dc92ed341d8af`, PCK SHA-256 `15a8cacf64afd9ea1023d4a675f84f9d4638be553ecf217b42c34b2dbad5d409`. Official matching Linux Godot 4.7.2 ed1daf0bf; actual isolated exported Entry and Retry passed. No native Windows qualification.

## Reproduced actual focus/visibility defect

From a genuine Normal Hangar, physically select three owned alternate equipment pieces using native popups and type artwork preview rank 30. Expand the comparison, enter its actual Settings, choose Accessibility and change UI scale via native option popup. The scale is persisted and the rebuilt scale chooser focused and visible. Physical Back restores the original Settings button focus, exact draft, comparison text and artwork-only rank, and correct fixed launch eligibility, but the **focused Settings control is completely outside the scroll viewport** in all six actual transitions. The logical body ends at y942; scroll remains zero. Not a cosmetic request: keyboard/controller focus is not visibly discoverable until another input.

The scoped correction changes the existing `_menu(focus_settings)` private Hangar branch only. After already restoring the Settings button focus, the current ceramic menu invokes the existing two-frame `reveal_disclosure_item` helper, requiring that same actual control still owns focus and that the live scroll still contains it. No focus stealing, other reveal or navigation behavior changes. Existing comparison/popup/launch source identity, actual scale preference, pending actions, profile, geometry, controls, gameplay, banking, seed authority and gates are unchanged. No arbitrary layout redesign.

Baseline actual 260 assertions, six failures, all six same visibility condition. Candidate 260/0: restored Settings y898/887/876/865 for 100/125/150/175%, ending fully within body y942; scroll 877/1230/1599/2070 respectively. All other design and profile assertions unchanged. Settings y coordinates for target scale 100 / 125 / 150 / 175 were 1775 / 2117 / 2475 / 2935, respectively, beyond the same logical body end y942.

| Native scale transition | Native input | Requested window |
|---|---|---|
| 100 → 175% | keyboard | 1280×720 |
| 125 → 150% | controller | 1024×768 |
| 175 → 100% | keyboard | 540×720 |
| 150 → 125% | controller | 1920×1080 |
| 100 → 175% | keyboard | 540×720 |
| 125 → 175% | controller | 1920×1080 |

## Independent actual complete-practice handoff

In four scale/window contexts (100%/540×720, 125%/1280×720, 150%/1024×768, 175%/1920×1080), physically enter Extras → Learn to Fly → actual Practice. All eight real lesson proofs achieved using actual keyboard movement and held Space primary, pointer aim, key/right-pointer secondary, real falling shield, automatic repeated visible training emitter, actual absorbed and unshielded contacts, actual weapon recovery, unsafe rail failure and safe rail traversal. No injected lesson proof, simulated save or stage completion. Instruction geometry remains contained and avoids live HUD/Pause and the emitter. Complete only in session marker; actual Pause/Back returns to exact briefing focus and retires sortie input alias. Physically Skip after completion returns Extras focus and keeps the existing completed marker, not a skipped downgrade. All permanent progress, gear and settings bytes unchanged. Candidate 187/0, byte-identical to baseline raw log. Both runs use the actual fixed-step physics paths; the headless observer is not a playtest of enjoyment or physical audio/visual quality.

Optional tools: `tools/rc7_actual_hangar_scale_change_probe.gd` (existing validated historical fixture in `PERF_FIXTURE`, SHA-256 `183aeaf6c3b7c8edd3bbfd0b718fa1324ca622dfab71092e4c4d51277fc5a25b`) and `tools/rc7_actual_practice_completion_handoff_probe.gd` (no historical fixture). Use isolated XDG data/config/cache, matching Godot, `--headless --fixed-fps 60 --main-pack <pack> --script <absolute script>`. The new practice tool inherits the old `ACTUAL PRACTICE PAUSE RETURN` summary label and logs distinct completion case lines.

Baseline hashes: Hangar `855b72327141ae85aa9fa8467be8fe5c76570ac3d5b41c07ea7314cf7fa5b07c`; Practice `9a9b8dbca08d2867fb5553c92b0e7100abbcd1634fce341430fad05b6018a871` (187/0).


## Existing test contract retained

The first full candidate run preserved 7,936 checks but reported one old test assumption: following the newly corrected deeply focused Settings return, the existing independent default-scale geometry check expected the primary selector to be visible while the scroll was at the top. That premise now conflicts with correctly revealing the deep focused Settings button. The required campaign UI test retains its original focus, wheel, primary-selector and fixed header assertions. Two additional explicit assertions verify the new actual Settings Back and remapped Pause visibility after deferred layout. Only then does the test restore the top-of-list starting scroll for the independent old geometry check. No assertion removed or skipped. The final rerun achieved 7,938/0; existing comparison-reader Settings return independently achieved 143/0 (all eight contexts retired cleanly). Total 590/0 dedicated and existing comparison checks, plus 7,938/0 unchanged and extended full UI. No formerly denied Restart or tracking-indicator correction.

Candidate successful log SHA-256:
- Hangar `3338bce2d8facd643bc0aaa1f7571711e2d487d922acf2a20d499ff573c4ff8d`.
- Practice `9a9b8dbca08d2867fb5553c92b0e7100abbcd1634fce341430fad05b6018a871`.
- Comparison `5757c65adc359df6b16088ba11671af44646e0a1b2f67253da8b8a4b07098528`.
- Full UI `72d06b4dfb8a2a79fcbebf58dcf74f8d1623258d0c621c50ab3ea68f0adc826d`.
