# RC7 UI polish cycle 06 — actionable display settings and clear effects control

## Evidence

Qualified C04 native Windows artifact 18243984999 (SHA-256 650ec5a0e1ad6e355d40364a51e4ff8b90251b14e1ed480ef2210019da0d5bbc) passed 5,972 actual graphical UI checks. Its `settings-display-175.png` shows fixed Display/Controls/Accessibility/Audio tabs and Back, then current display and proposed window controls. The only Apply action is below every window and performance field; source confirms it was a child of the scrolled settings body. This needlessly requires scrolling down for a reversible display change at large scale.

The Accessibility page exposes a "Gameplay effects" choice without help even though the established accessibility contract (`docs/prototype/M05a/Accessibility.md`) identifies Low/Standard as decorative effects, and prior actual warning proofs retain hazards in Low mode. This distinction matters to players who want visual comfort without hiding essential warnings.

## Scope

- Move the same actual ApplyDisplay button into the current cyclic fixed Display header, below the existing tabs, Back and feedback. Keep the existing callback, proposed settings, native reversible preview, timeout, Keep/Revert, default restore and profile authority untouched. Its accessible purpose explicitly distinguishes preview from save. Non-native unavailable and historical display behavior are unchanged.
- Label the current visible setting "Decorative effects" and show a short explanation ("Low reduces decoration; attack warnings stay."). Keep the original `Gameplay Effects` saved setting, Standard/Low metadata, mode logic and save/rollback entirely unchanged.

## Exact verification

Based on exact C05 merged main df461c0c73592f0bb1140b57994f9fb76f1127f9. Actual exported UI suite checks native Apply/tabs/Back visible and non-overlapping at 100/125/150/175%, keeps the same rectangles through real body scrolling, and verifies proposed data and profile untouched. Native pointer Apply previously scrolled to its position: verify the same actual button is now visible outside the scroller, then retain actual press/release, remapped Pause, Keep/Revert and profile/OS restoration proofs. Existing keyboard/controller confirmation paths are retained. Captures include current Display top and fixed bottom at 100/175%. The actual Accessibility setting name, description, original metadata and visible help/control are checked at all scales, with 100/175% captures; original actual save failure/rollback/retry checks remain.

No audio, rendering, gameplay, progression, settings-authority, test-weight or release changes. Local environment read-only; exact combined focused and native/full gates pending.

### Initial exact native evidence

Draft `58cec1ba10b65952b037b1a882313780a655e45b`, native lifecycle run 52786742666 Normal artifact 18256278540 (SHA-256 `3103eaef9dda673ff1013674e67d84ac73b0d087b4bd135580644c25bfd28827`), 6053/0 UI checks and four authentic salvage offers/zero failures, 78 captures (+4). Independently decoded and examined all image deltas: 53 previous images identical, 21 changed (two intended Display changes, two build-caption changes, remaining small rendering differences). Apply remains fixed beneath Back at 100/175% including scroll bottom; the decorative-effects label and explanatory copy are readable at both scales. Exported menu run 52786717839 5885/0, 273 identity checks, 105 SFX comparisons and all original checks passed. Exact final combined re-verification remains required after diagnostic fixture corrections.
