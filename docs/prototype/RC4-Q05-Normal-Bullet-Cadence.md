# RC4 Q05: Normal Bullet Hell cadence and density

## Decision

Keep the current Normal Bullet Hell sources. The higher scheduled shot counts are real if the player leaves those Rooks alive, but they already stop firing when the player prioritizes them. Increasing the multiplier, adding a wing, or toughening these two particular Rooks did not improve pressure in the matched actual run. Do not spend more budget for a theoretical shot count or lengthen the campaign to make it happen.

## Verified comparisons

- The matched expected-rank Pulse pilot cleared all six sectors under each local 1×, 2× and 3× cadence candidate. Seed, rank, input, weapon, fit, routes and selection stayed fixed. All three measured 14 actual emitted projectiles from the selected Rook sources, across seven firing beats. All three had 13,233 preboss ticks with at least one active projectile in total, and the same per-sector peak counts: 3, 3, 4, 3, 4, 3.
- Inspecting the actual Colony launch times shows that each projectile pair shares a commitment timestamp and only the opening volleys fired in those selected waves. A higher nominal cadence does not force the player to wait for ships to shoot. Keep the existing 3× paid option and the native sustained-source proof for surviving enemies.
- Thirty-five source-pool checks admit the denser two-wing layout at the same authored duration. Adding it to one Crimson packet and one Hive packet did **not** make either real expected-rank run denser: observed in-flight projectile time fell and the maxima stayed 4 and 3. This is a distinction between the guaranteed geometry reservation and shots that actually get fired.
- More hull on the same nominated relief ships, +2 and +4 in separate comparisons, added no scoped volleys in either sector. Moving only their first beat 0.35 s earlier kept the last clock and was source-legal, but real pressure remained unchanged. Moving the whole sequence violated the same-duration certificate and was rejected before a flight.

## Follow-on

Use actual surviving shooters, threatened space and dodging choices, not wave labels or source counts, when evaluating Expert Bullet Hell in Q06. Preserve the active Normal Bullet risk and duration rules. Revisit these results if a different player policy or a playtest shows that a specific route still lacks pressure. No persistence, geometry, enemy runtime, release behavior, or testing requirements change in this calibration card.

The isolated probe can be reproduced from the project root using the pinned Godot:

```sh
godot --headless --path game --fixed-fps 60 --script "$PWD/tools/q05_bullet_emissions.gd" res://rc/private_core_entry.tscn -- --rc4-baseline --strategy-matrix-mode=2
```
