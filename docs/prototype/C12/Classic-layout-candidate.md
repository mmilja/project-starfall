# C12: Classic-only Core candidate, existing layouts preserved

This is an internal calibration boundary, not a public layout selection.
Core fixtures use Classic world coordinates: x 0–720, y 0–960, player start
(360, 864), movement limits x 72–648. Straight keyboard and mouse steering,
spawn/route coordinates, warning widths, and hazard timings remain unchanged.
Window resizing and UI scaling affect only presentation. A fixture with
explicit Wide geometry stays on Legacy rules; it is not reframed into Classic.

## Existing dependencies

- Legacy campaign and remix launch choose a field from the saved `Playfield`
  preference or verified per-route override in `LaunchContext`. Legacy
  Trial field choice is independent per Trial and also uses this saved default.
  Both remain intact; no launch data, public menu, trial, or level asset removed.
- Profile bests store `best_score` and `wide_best_score` separately. A Wide-only
  clear can unlock the next sector even when no Classic best exists. Trial
  bests are keyed by route, field, and loaner/owned category. Do not copy
  those bests into new Core records or treat an archive as a reset.
- Trial participation/rewards, objectives, unlocks, owned gear, and saved
  appearance remain owned; no new Core completion is inferred from them.

## Public migration proposal, not active

Only after a final layout choice and approved public rollout: initialize new
Core routes to the selected field and leave the old preference and per-route
selection for remaining Legacy routes. Keep historic Classic and Wide results
readable with their original labels. If any write is later needed, write
versioned settings/outcomes using the normal profile backup and atomic save;
failed migration leaves the old profile unchanged and selectable. Tell the
player which field the new rule uses before first launch, not midway through a
sortie. The existing display controls, resolution fallback, input remaps, and
accessibility options remain independent of that choice.

## Evidence

`tools/c12_classic_field_smoke.gd` runs the real internal Core launch with
a persisted Wide preference and 175% UI, sends viewport mouse events and
physical keyboard events, and verifies the bounds and authored geometry at
540×720 and 1280×720. It reopens banked Legacy Classic/Wide and Trial records,
checks the explicit Wide fixture remains Legacy, and launches the actual
Legacy sector and Wide Trial. No new rule is reachable from public selectors.

Use a graphical Godot 4.7.2 runner with
`--audio-driver Dummy --fixed-fps 60 --script <absolute-smoke-path> -- --require-native`
for the actual windowed, borderless and exclusive fullscreen checks. It asserts
current desktop size, unchanged logical coordinates, 175% fit, larger window
when supported, and rollback of each preview without saving. The Dot runner
had no usable graphical display. Headless results establish the logical
mapping, not actual mode transition, real monitor disconnect, or hardware
readability. Run that gate before public exposure. The existing M02 suite
continues to own missing-monitor recovery and timeout behavior.
