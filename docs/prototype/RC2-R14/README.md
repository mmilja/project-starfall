# R14 — Recover equipment as a physical capsule

In the actual isolated private Core campaign (and nonbanking Test Lab), a carrier's existing authored equipment reward now spawns a physical capsule at the real accepted lethal position. It drifts only continuously into the reachable lateral strip and falls at 200px/s; actual swept overlap with the unchanged pickup/hull radius is required. The equipment name appears over the distinct amber capsule; collected items are pending and bank **only** on actual sector victory. Uncollected capsules do not block wave/boss entry; miss, fatal defeat, or end of combat removes them without credit. Owned, already-collected and duplicate outstanding stable IDs cannot spawn another award. Lab's modules are loaners rather than real ownership, so capsules remain testable there but never bank.

Existing legitimate terminal salvage remains a choice after victory, not a fictional falling drop. Source identity, owned IDs, campaign authority, exact frozen Retry Save and cold profile semantics are preserved. Legacy and historical qualification fixtures retain direct reward semantics to preserve their evidence. This change alters only the private candidate, with R16 to measure practical collection rates.

Original vector icon grammar replaces W/S/M/+ with recognizable twin primary arrows, shield crest, secondary missile and score diamond. Equipment modules use a separate capsule body and label. Shapes remain distinguishable in high contrast; reduced flash fixes the capsule ring animation. Collision radius, pickup speed, and accepted pickup effects are unchanged. Practice uses the same Core icons.

Local actual genuine Normal Orbital campaign (real accepted kills and pickups) witnesses all three authored carrier capsules, no immediate inventory, swept collection, actual Iron Warden salvage, deliberately failed bank and exact Retry Save, cold reload, next-sector entitlement. Actual replay kills an already-owned carrier without a duplicate. Two actual Lab carrier rewards prove physical missed and collected-then-fatal cases with no persistent record. Existing exact Windows gates remain required; human pickup recognizability and balance are separate.

```
godot --headless --path game --fixed-fps 60 --script tools/r14_equipment_capsule_smoke.gd res://rc/private_core_entry.tscn
```
