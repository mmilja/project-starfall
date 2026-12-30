# RC7 UI polish — cycle 13 evidence

## Observed usability defect

The exact C11 native Windows Normal artifact 18273551045 (head `0bef57c70ea2f281f49c1502c6482f3115d67760`) contains `native-ui/hangar-comparison-start-175.png` and `native-ui/hangar-comparison-end-175.png`: comparison text is longer than its high-scale viewport, so it must be readable from its beginning. The old actual UI smoke explicitly called `scroll.ensure_control_visible(comparison)` and manually aligned the beginning and end before taking those screenshots. In ordinary play, however, clicking Compare opened text below the focused action without scrolling to it. This was not only a theoretical concern: the unchanged C12 predecessor UI package reproduced 20 actual failures when the collapsed action was placed at the bottom of its viewport and activated using the existing keyboard/controller-like action path. The first two comparison text lines were not visible, despite the visible disclosure action.

## Presentation-only change

Use the same current-only deferred comparison reveal in Normal and all three alternate Hangars. After the existing callback opens and computes actual comparison text, wait for the real container layout, then scroll only enough to reveal its heading and first detail line. Scroll amount uses the live label font and bounds. Do not jump to the bottom of long text, steal focus, move pinned Launch/Back controls, recompile data, or invoke any new fitting operation. If the panel is collapsed, closed, freed, reparented, or no longer focused before layout is ready, the deferred request is ignored. The original open/close state and accessibility labels remain unchanged. The original historical UI remains unchanged.

## Guardrails and evidence

Only shared Hangar presentation helper `game/rc/campaign_fit_view.gd`, its two UI call sites in Navigation and ExpertJourney (all alternate modes share that briefing) and existing actual menu smoke change. No modification to gear metadata, progression, fitting validity, launch/session authority, profile saves, or comparison sample facts. No changes to the earlier blocked sortie file.

The existing actual menu smoke now deliberately places the comparison opener at the lower viewport edge, verifies its visibility, activates the actual control, and verifies the first two lines are visible without a manual post-open scroll, opener focus stays, pinned Launch/Back remain visible, and rapid open/collapse cannot cause a late scroll. It retains all previous tests: authored sample values for every selected primary/path, rank-only previews, selected/equipped comparison, profile parity, and existing long comparison start/end manual access. Two new 100%/175% actual native captures are requested.

Local official Godot 4.7.2 matching-editor exported packs both passed the separate entry/Retry proof. Exact C11 source plus prepared C12 UI predecessor (same new smoke) reproduced **20** auto-disclosure failures out of 6,573 checks; candidate passed **6,573/6,573**, four fresh and populated scales and all16 comparison alternatives/beams. No raw parser/runtime errors. These are local Linux headless actual layout/input checks, not native Windows visual proof. Native exact candidate verification is pending.


### Combined local C12 + C13 proposal

All ten proposed C13 UI/audio/verification blobs staged on exact combined C12 proposal, synthetic commit `54c08f896135e94ae02479e62fbc2c313684c1a5`, tree `81534fbe247af620a442deaecb7118dfa8edf50d`, game tree `904612dc7e8835b134ede8ad80f7149e01c0dc17`. Exact blob hashes/whitespace and all46 unit suites passed; 2,426 label comparisons/0, fast selector self-test, actual plan 13 original selected checks including Q15/native menu requires Godot/full verification. Actual official4.7.2 pack entry/Retry, parser and exported menu `6573 failures=0`, four fresh/populated scales,16 alternates/beams. No raw errors. Audio candidate logic-only also passed on same pack without gameplay change. This is combined local evidence, not native Windows qualification.
