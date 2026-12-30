# RC7 UI polish — cycle 10 evidence

Status: exact candidate passed local official Godot 4.7.2 matching-editor pack and actual exported headless menu smoke; exact native Windows verification pending.

## Observed issue

The actual C08 `flight-hud-100.png` shows the only in-flight menu button, Pause, as a small generic default target (~55×27 logical pixels). The current Ceramic menu actions reserve 44px height at 100%. The small flight target is inconsistent with those actions and difficult to hit quickly.

Evidence: [C08 corrected native lifecycle run](https://github.com/mmilja/project-starfall/actions/runs/52807027877), exact `2fe62e64a36e7f191f37fa843b8e68ee167b9b20`, Normal native artifact 18264851863, independently verified ZIP SHA-256 `acaa7185cd8cf3845c83ddd8c7513f3ee658fba70b7358d68bb75399cbb803d3`. Reviewed actual 100 and 175 flight HUD and practice panels. The older 175% flight capture also showed a small Pause button, but its test directly set UI scale and called only the sortie HUD scaler, not the independent Navigation pause scaler; this is not evidence that the actual user-setting callback fails to scale.

## Decision and restrictions

Use the current Ceramic action theme for the one in-flight Pause opener. Reserve a 90×44 logical minimum target at 100%, scaled with actual UI preferences, full centered caption, accessible purpose, and fixed right inset. Retain the existing vertical placement, mouse-down action, focus policy, current pause callback and all gameplay mechanics. No changes to the previously excluded combat file, world, warning geometry, input authority, progression or legacy styling.

The first local candidate used a 100×44 target. Actual exported UI tests exposed two geometry failures at 150% and 175% (target rectangle intersects resource strip). The corrected 90×44 target addresses both without weakening the no-overlap assertion.

## Exact candidate and test

Based on C09 initial integration `11b4321f6ed6f7b288b03b9e664fdec430370de0`:
- `game/ui/navigation.gd`: `85030afa0badf7324ba7ef1dc465a203b2f65832`
- `tools/rc7_campaign_tabs_smoke.gd`: `277dce7f34f77b28af781a2b2d61a7a4f1015501`

The actual exported flight fixture now mirrors the user's settings callback by invoking both existing scale functions. It checks every UI scale for full visible target, minimum dimensions, exact full caption, non-overlap with resource strip, accessible purpose, pointer-on-press and unchanged focus policy. At 100/175 it uses the real pointer action rather than calling Pause directly; all previous resume, profile, contrast and flight-resource assertions remain. Existing `flight-hud-{100,175}.png` and contrast capture will provide actual native visual evidence.

A separate isolated local clone received only the candidate changes and the already-prepared C09 focus-validator correction. Exact Git blob hashes matched. Local synthetic commit `c20a8fe` built via unchanged `package_rc7_l42_cyclic.py --pack-only`: actual matching-editor pack smoke passed. Both historical fixture archive and extracted profile SHA-256 verified. Fresh isolated profile actual exported `rc7_campaign_tabs_smoke.gd` completed 6,249 checks / 0 failures, fresh/populated four scales complete, 16 alternate and 16 beam comparisons, no disallowed errors. The previous 100px candidate failed exactly two geometry assertions; the corrected run retained them.

## Limits

Local Godot 4.7.2 Linux headless evidence proves actual exported control behavior and geometry, not native Windows visual/physical GPU behavior. Require exact integrated Windows menu/native captures and existing mandatory full gates before claiming completion. No release or gameplay changes.
