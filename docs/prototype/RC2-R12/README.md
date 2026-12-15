# R12 — Visible primary progression

Existing installed ship artwork and cosmetic options remain. The private Core ship has fifteen visually distinct rank markings: one static segment per accepted tier in three banks, with extra branch-specific primary hardware from tier 4 and progressively enhanced silhouette at groups 4–6, 7–9, 10–12 and 13–15. Expert ranks use a distinct purple accent and arc. There is no new hitbox, weapon emitter or collision/flight transform. An accepted pickup adds the next segment and a tier-loss contact immediately removes it; a shield-absorbed hit holds rank. Effects reduction changes only the artwork tint.

The fitting preview now includes a tier selector from 1 through 15 with actual canonical rank feature label. T11–15 are explicitly Expert preview only. It displays the same cosmetic model as combat, with a representative actual profile volley, not a simultaneous/damage guarantee or next live projectile claim. Dashed rays are delayed launches, and a fork uses its source profile's split distance and angle in a compressed schematic. Utility modifiers and player motion are not simulated by the preview. Threadbeam remains a single ray using its actual rank row. All selected draft and ownership data are unchanged by rank preview.

The test uses six real private Expert Lab fitted scenes, from T1 to T15 by actual swept diagnostic pickup collection. All 90 real firing ranks are witnessed, each actual accepted rank changes the ship model, each matches the Hangar model and actual enabled canonical feature; an actual accepted rank-loss contact drops T15 to T14 with stable ship and muzzle geometry. These are isolated rank diagnostics, not full-route or human balance evidence. Actual source/pack UI verifies rank 15 selection without draft/profile changes, restores preview T3 and enters genuine Normal T3. Existing firing profile and historical gates are preserved.

```
godot --headless --path game --fixed-fps 60 --script tools/r12_tier_art_smoke.gd res://rc/private_core_entry.tscn
```
