# RC7 UI polish cycle 03

## Native visual audit

Reviewed existing native Windows captures from qualification run 52700491820, Normal lifecycle artifact 18219911978, downloaded SHA-256 `c6cde61a01b9e2eacadb8e39199693a77c3747bce626dd37bf40fd027c874e78`. This was a real qualified C15 executable at `cc24fc2d65ff119a5862bffcd19ccdb427bd4dfc`, not a generated mockup. The C03 base `3f525fc48583396329af5e23b2d337e52ead5611` has byte-identical result renderer, Sortie, journey builder and fitting view compared with that qualified head. The pictures therefore document the unchanged interfaces targeted here.

Reviewed 16 native captures:

- Results: ordinary 100%/175%, long-detail 175%, practice result 175%.
- Hangar: Normal and Expert entry/175%, unavailable utility 175%, sample comparison 175%. At 175% text is larger and the existing scrolling body remains necessary. The pinned headers were readable, yet alternate Hangars literally said “Back” while Normal said “Back to Campaign.”
- Settings: Controls 100%/175%, warning preview, display, binding cancellation, save failure, all at 175% as applicable. Existing settings hierarchy and fixed navigation were legible in the captures; no speculative style change is warranted here.

## Verified UX findings and changes

1. Result details show “2 sector recoveries remain · see Hangar,” but the actual remaining identities are only stored in a non-focusable label tooltip. Replace that current cyclic summary with a compact, focusable disclosure. It reveals the actual supplied, unrecovered gear identities with their existing original atlas art only when opened. Existing gear/record/payout facts are not changed. The closed state has no row construction, the count remains concise, and the disclosure is accessible to keyboard/controller. The existing independent result scroller follows focus; a Down action can transfer from an expanded disclosure into its scrollable details. Retry/Back remain outside the scroller.
2. Current alternate-mode Hangars show generic “Back” despite known destinations. Their existing shared builder names the actual underlying Campaign or results screen; the genuine result replay picker says “Back to results.” Original callback, opener focus, launch and save authority remain unchanged. The actual current header actions reserve the full caption including the preparing caption.
3. Practice and non-Normal result details showed a permanent-recovery heading immediately followed by an explanation that no gear can be recovered. Keep the existing factual no-banking copy, omit only the redundant current-mode heading. Normal actual recovery and pending-save status remain unchanged.

The actual comparison screenshot remains dense at 175%, and the practice result summary contains technical/raw packet labels. These deserve future measured layout/copy work; this cycle deliberately avoids speculative full redesign and changes to the shared Sortie script under active audio/effects work.

## Acceptance and evidence boundary

This C03 patch is scoped to the existing result renderer/shared alternate Hangar presentation and their two existing tests. No game mechanics, encounter sources, record or reward logic, art/media or public releases are changed. Historical noncyclic behavior is retained.

Added exact candidate tests:
- Real result in all four scales: closed/lazy list, actual keyboard/controller/pointer opening, correct names and original gear atlas for every supplied remaining item, full captions and readable bounds, fixed Retry/Back positions, expanded long-scroll controller navigation, collapse and exact profile preservation. Native 100%/175% disclosure captures are requested.
- Real practice result: no false recovery heading, one existing no-permanent-rewards fact and unchanged isolated profile.
- Actual alternate Campaign launch/replay Hangars at all scales: explicit Campaign destination, full header captions and existing focus/navigation assertions.
- Genuine result-origin replay picker/Hangar and next-sector overlay: explicit results destination alongside original focus and record preservation checks.

The child computer is read-only and disconnected again during this audit; existing native captures were read in memory, but the new exact head has not executed locally. The baseline screenshot/source defects are verified. Final local/new native numerical results, caption overflow at 175%, keyboard/controller disclosure scroll and capture review remain required on exact-head mandatory CI. No test assertion or gate was removed. 
