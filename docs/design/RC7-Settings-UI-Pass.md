# RC7 settings interface pass

## Goal and decisions

Make the four existing settings pages easier to scan and navigate without expanding the settings catalogue. Preserve every control, preference key, display confirmation and saved value. Use the existing Ceramic console palette and glyphs, not additional artwork.

- Give the active Display / Controls / Accessibility / Audio tab the primary action treatment. Keep Back before the long settings content, not beneath it; page-scoped Restore defaults remains below the controls.
- Distinguish Window from Performance in Display, Firing from Bindings in Controls, and HUD & warnings from Motion & effects in Accessibility. Keep the warning sample beside the warning controls. Do not duplicate long help text. The display preview still requires Keep to save.
- Use readable numeric slider values and high-contrast ink where requested. The settings drag transaction is already scoped separately; these changes do not modify that mechanism.
- At 100%, 125%, 150% and 175%, retain all real setting controls, one selected tab and horizontal containment. Preserve keyboard focus and the existing display availability handling.

## Verification

The exact local integrated PCK passed the exported settings probe on the actual settings pages across all four scales, including selected tabs, Back order, controls' horizontal bounds, warning sample ordering and slider persistence/cancellation. The source change is UI-only; verify the native Windows captures and required full check on the combined head before merge. Native display options are not claimed verified by a headless layout probe.
