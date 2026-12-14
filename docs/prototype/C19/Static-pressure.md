# C19 — static authored pressure reference

[Playability PR plan](../../design/Starfall-Playability-PR-Plan.md) C19, [Systems expansion design](../../design/Starfall-Systems-Expansion-Design.md) §§2.2–2.5.1, [X03a–b](../../design/Starfall-Systems-Expansion-PR-Plan.md). Source inspected at main `f18b7116ce7db54b4bbf5a2ccd427bcfd2da5032`. This is an offline authoring component with no game launch path, live rule, new enemies, public policy, user seed selection, or changes to authored encounters.

## Data flow

- `authored_reference.gd` reads actual Classic encounter resources for the six sectors and Belt. It uses authored enemy behavior, health and route travel/hold, ambush/jammer flags, Barge release clocks and explicit links, and actual warning/active rail, curve and tether durations. Owned distinct hazards are reserved by stable source ID, not charged by projectile. Eight seconds beyond a held actor's travel is a provisional accounting horizon, not a despawn or real survivability rule.
- `quarter_pricing.gd` prices stable channels and unions half-open 60 Hz attention intervals. Exact integer quarter rounding handles pairs (including unequal costs and partial overlap), explicit overlapping symmetric interactions, separated triple clusters, worst feasible branch and incremental late carry-over to the next packet. It never uses live kills, hit count, rank, profile, gear or time spent. Interruption choices do not trigger price refunds. No branch enumerator, selection or gate settlement is implemented here.
- `static_legality.gd` rejects missing geometry, unsafe closure and same-tick concurrency, too-short reaction, invalid role/gate/branch metadata, and unreasoned quiet. The author supplies the field-specific caps, validated motion speed, conservative contact bands and explicit start-to-end movement witness for each advertised ingress. It validates continuous movement per tick with hull plus cell padding. Static success is not a public template signoff: this checker cannot discover the entire path space, establish envelope completeness by itself, or tell whether humans understood a visual. The test proves only the actual Broken Conveyor *rail slice* and rejects the blocked line/added conflicting tether, not the entire authored encounter.

## Reproduced Classic historical references

| Route | Total BP | Gate X BP | Gate Y BP |
|---|---:|---:|---:|
| Orbital | 89.50 | 25.50 | 42.50 |
| Dead Colony | 66.50 | 24.50 | 39.00 |
| Crimson Nebula | 26.50 | 12.75 | 22.50 |
| Hive | 58.75 | 22.25 | 42.50 |
| Event Horizon | 26.50 | 9.75 | 22.25 |
| Final Armada | 23.25 | 4.75 | 15.50 |
| Derelict Belt | 50.75 | 13.75 | 23.50 |

Dead Colony Broken Conveyor costs 10.50 BP paid inside tranche two after crossing 24.50; Relay Gantry costs 19.00 BP paid inside tranche three after crossing 39.00. The remaining scheduled work is 4.00 BP before Y and 8.50 BP before Foundry. No arbitrary 30-BP universal target or width multiplier.

## What remains before measured v1 / live play

Author complete conservative envelopes with measured field-specific ingress/egress, travel slack, committed projectile lifetime and maximum legal hold; prove every permitted variant and branch with its actual manifests and no shield dependency. Gather comparable selected Normal Classic pre-boss durations, meaningful-danger time, average BP/s, peak/p95 overlap and six-second rolling density at matched fixed ranks plus natural entries. Keep the Hive average-density plateau with a measurable peak grouping test; raw workload alone is not a difficulty ordering. Report missing Wide evidence as missing, not as width-scaled Classic. Preserve teaching, carrier, even-access recovery, local hazard commitments and boss identities. After those observations, set measured v1 budgets/gates as a distinct explicit version, then review live use; these v0 estimates are not gameplay tuning or a release. No human, physical, asset-rights or public claims.

Focused pure test: `godot --headless --path game --script "$(pwd)/tools/c19_static_pressure_smoke.gd"` from the repository root after import.
