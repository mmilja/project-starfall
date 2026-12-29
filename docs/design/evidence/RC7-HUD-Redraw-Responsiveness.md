# RC7 HUD redraw responsiveness

## Investigation

The actual Core status strip receives `apply_scale()` and `configure()` during repeated HUD refreshes. Both previously requested a CanvasItem redraw even if tier, secondary charges, passive shields, caps, contrast, and scale were unchanged. The engine coalesced the two requests but still rebuilt the visual every process frame.

## Decision and restrictions

Retain the last requested eight scalar visual values and redraw only on change. Update the control minimum size only if its size really changes. Direct contrast assignment before `apply_scale()` remains covered. No game state, damage, resource acquisition, UI artwork, warning, or save behavior is changed. The displayed values and 175% layout remain exactly the same.

## Evidence

Actual `CanvasItem.draw` events from matching Godot 4.7.2 headless exports, 120 fps cap, 240 repeated updates after initial node readiness:

| Metric | Published RC7 | Local candidate |
| --- | ---: | ---: |
| Steady update draw events (includes first changed state) | 240 | 1 |
| Rank-change draw events | 1 | 1 |
| Direct contrast-change draw events | 1 | 1 |
| 175% scale-change draw events | 1 | 1 |
| 175% control footprint | 385 × 49 | 385 × 49 |

Wall time at the imposed 120 fps cap was approximately 2 s in both; these measurements demonstrate fewer draw events, not a measured frame-rate gain. The existing C13 probe now waits for all 240 unchanged frames after first state initialization and verifies zero additional draws, one redraw for every independently changed visual field, direct contrast assignment, and exact 175% footprint. C13 also retains the existing actual controls, capture, focus, Toggle and Results checks, all of which passed locally. Required Windows verification still applies.
