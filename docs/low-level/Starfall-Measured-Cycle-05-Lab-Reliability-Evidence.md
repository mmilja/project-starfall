# Starfall measurable cycle 5 — Test Lab reliability

**Status:** optional audit and coverage only; no production fix justified. The observations below concern actual exported menu controls, not synthetic model-only tests and not physical Windows user hardware.

## Inputs and scope

- C3+C4 cumulative unqualified candidate `73d1172ca4f851538d19bbb73a4e47bf7a8ac92c`; tree `b0708e68208f88a4ad618b0b43317c5d286eede0`, game tree `9603c620880fcefcf998a6c32e22f8cbf8f869f4`.
- Matching official Godot 4.7.2.stable.official.ed1daf0bf; actual matching-editor exported PCK SHA-256 `dab13ca144bb993bfa0d9226daf2dd3a752e31307bbb34ea3e4244298fb071bd` (package Build.json binds the commit/tree/game and isolated export-entry verification; not a native Windows build).
- Fresh isolated profile and actual PrivateCoreBoot title → Extras → Test Lab. No new player save, no banking or campaign progression. UI scale 100, 125, 150, 175 percent; physical window pairs 540×720, 1280×720, 1024×768, 1920×1080.
- No production code, existing tests, recipes, fitting rules, or required workflows changed.

## 1. Selected fitting denial survives unrelated refresh

The static concern was that changing Calibration or Isolated encounter could overwrite a selected utility's actual denial with generic effect copy while Launch remained unavailable. The existing fitting-copy key already protects that authority. The concern was disproven by real selection and refresh.

| Inventory | Observed |
| --- | ---: |
| Real selected denial cases | 32 |
| Actual unrelated control changes | 128 |
| Matched assertions | 2,256 |
| Failures | 0 |

All eight distinct reasons were checked across the four scale/window pairs: Stock Focus Lens, Stock Vector Lens, Stock/A Warden Shield Core, Stock Induction Coil, A Focus/Vector Lens with Threadbeam, and A Induction Coil with ranked Missile Burst. Each case selected the real fitting controls via keyboard/controller, then exercised actual Calibration on, isolation open, isolation close, Calibration off. At initial and every subsequent state the real launch authority remained denied with the same exact reason, the selected disabled path remained visibly selected and explained, the visible/accessibility/tooltip text remained consistent, the explanation fully fit when revealed, and the isolated profile/actual save bytes, draft and encounter preparation state stayed unchanged. Explicit compatible recovery restored Launch and the effect copy. No actual source was loaded or launched during the audit.

The preserved initial log SHA-256 is `8b0a332ebee7f1414c4c04888286d6db103f55cf09129b3cf727009594cdb4e7`. Exact marker: `ACTUAL LAB DENIAL REFRESH cases=32 refreshes=128 checks=2256 failures=0`. No error or shutdown diagnostics were observed.

## 2. Actual complete keyboard focus traversal

The second independent path examined full physical Tab/Shift-Tab traversal rather than directly selecting an individual control. Disabled visible actions are intentionally focusable in the native Godot graph: their existing accessible rejection descriptions can be read by the keyboard/assistive interface. The initial hypothesis that those controls should be skipped is not a production defect (the design retains visible disabled compatibility explanation). The final diagnostic tests this intended behavior: actual forward/reverse focus cycle, every visible eligible focus target, no hidden target, exact reverse order, complete focus rectangles inside the applicable viewport or scrolling body, actual keyboard Enter and controller A on disabled actions cannot activate or change state, nonempty accessibility denial descriptions, no changed draft/profile/save/prepare state.

| Independent inventory | Observed |
| --- | ---: |
| States (4 scales × ordinary, isolated/unloaded, stress, invalid fitting) | 16 |
| Actual complete forward/reverse Tab traversals | 32 |
| Actual focused targets per scale (17 + 20 + 17 + 17) | 71 |
| Matched assertions | 284 |
| Failures | 0 |

All full forward and reverse cycles closed at their real starting Mode focus. Each scale reached the same exact 17 ordinary, 20 isolated/unloaded, 17 stress, and 17 denied-fitting visible focus targets in both directions. No hidden target, missing target, clipped focus rectangle or reverse-order discrepancy. Disabled packet/Launch, boss-only and invalid direct utility/Launch buttons each retained a nonempty factual explanation and rejected actual Enter/controller A without changing selection, source generation, draft, or state. Exact profile bytes and practice fitting authority stayed unchanged.

Initial diagnostic classification wrongly excluded native disabled controls from its expected focus inventory; its eligibility mismatches were specifically visible explanatory controls (not lost focus, clipping, or activation). The final diagnostic corrects the expected semantics and actively confirms nonactivation with both input types, rather than modifying the native focus graph or claiming a production bug. The final strict run log SHA-256 is `5265f70402e77e0dfd4a0997c4f27b6cc657e57c53bc86cdffe2dcae5a62cec3`. Exact marker: `ACTUAL LAB TAB TRAVERSAL cases=16 traversals=32 checks=284 failures=0`. Exit code 0; no runtime/script/error/leak markers.

## Reproduce

From the exact source checkout, export the matching-editor pack via the existing `tools/package_rc7_l42_cyclic.py --godot <official matching editor> --output-dir <out> --pack-only` entry. Use separate fresh isolated XDG data/config/cache directories for each command; no player profile. From source checkout, run on the exported PCK (do not substitute an editor-only scene):

```bash
"$GODOT" --headless --main-pack "$PACK" --script "$PWD/tools/rc7_actual_lab_denial_refresh_probe.gd"
"$GODOT" --headless --main-pack "$PACK" --script "$PWD/tools/rc7_actual_lab_focus_traversal_probe.gd"
```

The optional probes derive the real exported title/Lab controls and use Godot key, controller and focus input events; no reliance on a physical screen reader or real driver device. They do not replace any mandatory checks, reduce test coverage, or qualify native Windows. Both close the actual final scene and verify its retirement. No retuning or user-facing redesign is justified by these matched observations.
