# R11 — Distinct six-sector backgrounds

Six original private Core vector backgrounds share one subdued visual system: dark cockpit-neutral central flight space, recognizable sector scenery toward upper and side margins, darkened lower flight strip. Orbital is a ringed planet and orbital works; Colony a steel gantry and conveyors; Crimson drifting nebula bands; Hive organic cellular walls; Horizon lensing and a black-hole silhouette; Armada distant fleet hulls. Existing sprite and background sources remain preserved for Legacy and provenance. Nothing here is an enemy, pickup or obstacle.

A separate decorative layer adds two slow parallax star depths (1.1 and 3.2 logical pixels per second) plus sector-specific marginal details. No combat RNG, actor or collision objects. Background Motion disables the scroll clock, Gameplay Effects Low halves particle density, and Background Brightness affects both layers. Existing damage-shake option remains independent. Art integrates only through the private Core route (Normal, Expert, Bullet Hell, practice); ordinary F5/Legacy remains unchanged.

All six actual Lab scenes use distinct imported 720×960 textures. The sampled maximum RGB channel is 0.333 (below 0.36) to maintain contrast with actual bright threats; this is a palette check, not a human visual recognition guarantee. Twelve actual mounted scene samples verify brightness, static/moving positions and density, source field/seed/ledger/ship invariance, no profile write. Local vector contact sheet was visually inspected. Actual full-window readability and comfort remain private-playtest gates.

```
godot --headless --path game --fixed-fps 60 --script tools/r11_sector_backdrops_smoke.gd res://rc/private_core_entry.tscn
```
