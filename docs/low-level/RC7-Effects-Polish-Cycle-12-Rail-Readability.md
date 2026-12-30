# RC7 Effects Polish Cycle 12 — genuine rail warning and live beam readability

## Decision and evidence

Retain original approved art, opaque HUD backing, C10 Standard arrival
brightness, previous ambush concealment and all existing combat geometry,
hazard timing, source authority, reward and progression behavior.

C10 exact native Bullet artifact 18270574227 (SHA-256
7557cf3d542d68f6bbb5857ae6c96518a27b43f249d2a363dde1f45cb8f614c1)
contains genuine accepted weapon and shield feedback. Independent native
rendered with/without-event comparisons show Standard changed-pixel
luminance ratio medians 5.49 and 5.03, p90 7.67 and 6.74; Low/Reduced
medians 6.63 and 5.90, p90 9.35 and 8.24. High Contrast bright latch
strokes are visible (p90 13.05 and 11.09; median includes dark backing).
The two actual ordinary pickups have distinct original shapes and colors.
The accepted feedback is deliberately compact and subordinate to the
resource HUD. No larger flash, new glyph or backing change is warranted
from these observations.

The current core rail renderer in
`game/combat/encounters/rail_pulse.gd` already uses a 9%/27% transparent
danger-column fill, dashed warning versus solid live boundaries, and a
42% live centerline. The empty playfield outside the actual rail width
is the gap; SAFE GAP text remains in the legacy branch only. This
implements the intended nonverbal language, but prior actual native
visual capture work has not independently sampled a genuine committed
rail through warning and live phases with the real actor/projectile field.

## Test-only method

The optional actual Windows lifecycle step `rc7-rail-readability-probe`
uses genuine Normal Dead Colony and Event Horizon through the existing
visible Campaign/Hangar actions and certified source bank. It observes
up to 240 game-seconds per route with the inherited legal pilot actions,
not a new gameplay timeout. A source may be defeated before its rail
commits; record precommit-width and warning observations, actual phase
coverage, and explicit absent coverage. Never fabricate an attack,
freeze an invented hazard, change its geometry, force a source, advance
the clock outside real pilot steps, or spawn a projectile. Where a real
committed warning appears, capture the same rail object in warning and
then active if the pilot remains alive and the rail reaches that phase.
The separate precommit-width observation count is not evidence of a
committed warning/live pair.

In each actual phase, freeze gameplay and capture Standard, High
Contrast, Reduced Flash, Low Effects and Warning Outlines. Restore
Standard after each; require exact same-frame full RGBA hash, raw gameplay
and rail identity, source/receipt/projectile/actor/pickup/profile parity.
Record actual rail width, schedule, safe escape x, attack identity and
real world projector ID and muzzle where present. Sample six actual
vertical positions: danger band, center, authored safe gap, both rail
boundaries and neighboring inside/outside pixels. Capture the actual
player ship and any visible enemy or hostile projectile inside the real
rail lane; use observed positions only, no synthetic foreground.

The phase snapshots are at different actual game times; the changed
scene between warning and active is not an isolated rail-only diff.
Use the explicitly sampled RGBs, conservative boundary/adjacent ratio
and median lane/gap ratio as descriptive observations, not proof of
human recognition, physical hardware performance or accessible contrast.
Any actor/projectile ROI statistic is similarly descriptive, not a
segmented foreground mask. Inspect actual raster evidence, confirm any
observed defect with the actual source and only then consider a bounded
visual-only change.

## Implementation and verification

`tools/rc7_rail_readability_probe.gd` initial exact blob
`f04421bc0d14a91588bd1093ee94636cb4540f57` inherits the existing C11
parallax helper and actual arrival/source/feedback helpers. No production
file changed. One native Normal optional job only, retaining all
existing lifecycle and mandatory gates. Source/commit/tree/pack/fixture
and dependency blob hashes will be included in the independent
verified JSON artifact.

Actual native proof pending. Do not equate absence of genuine phase
coverage with success for that phase or human playtest qualification.


### Combined exact local structural preflight

Official matching Godot `4.7.2.stable.official.ed1daf0bf`, candidate local synthetic `0722f1cba6afb543d11eae1e20460219a55d353b` tree `1887b8c646a6da469e834a21b78d93793bbe6ba1` (exact proposed 14 content blobs; only future evidence/register and qualified baseline pin remain), exported PCK SHA-256 `e4b9f5562c72dd86a003b49d9992de75075c47c4597a3aa52fa15c2a58f1d674`. Matching-editor pack entry/Retry and probe parser passed. A temporary headless structural preflight extended the actual rail observer, overriding only image capture, and passed four actual rows, two complete authentic committed warning-to-same-active pairs and all five styles/six geometry samples. Dead Colony warning4.0→active7.5, ends8.3, authored lane140–340, escape480, projector(240,0), wave0; Event Horizon warning119.0167→active120.5167, ends121.1667, lane0–430, escape610, projector(215,0), wave11. Actual pilot alive both routes,210/90 warning samples, exact state, source/receipt, profile, geometry and setting restoration; failures[] and no raw errors. The temporary probe is not part of the production or committed test tree. This verifies runtime structure and route coverage, **not** graphical pixels or human recognition. Actual native raster remains required.
