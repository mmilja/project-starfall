# Orbital Defense full-run verification

From the movement drill, press Escape and choose **Combat run**. After Wave 9, the director holds Wave 10 during the Iron Warden warning and fight. Destroy the core, confirm one surviving subsystem if offered, then use Retry or R for a fresh sector.

## Automated results

Godot 4.7.2 stable (ed1daf0bf), Linux headless, 60 fixed frames per second, provisional Shallow path. The pilot used the menu and normal steering, fire and shield bindings. It skipped the optional weapon upgrades and fought the boss with tier-one pulses. Each run finished with three lives, zero boss contacts and all three carrier recoveries. The mouse routes collected the optional 50-point pickup.

| Sole surviving subsystem | Steering and primary fire | Sector seconds | Score |
| --- | --- | ---: | ---: |
| Plasma cannon | Mouse | 195.38 | 3450 |
| Missile rack | Keyboard | 195.87 | 3400 |
| Shield core | Mouse | 202.87 | 3450 |

On the shield-core route, a Wave 2 shield tap returned both carrier bolts. Their common projectile hit and director damage path destroyed the six-health Rook, credited one 100-point kill and triggered its recovery without primary fire.

At Wave 9 the scripted pilot held the gap near x=410 during the concurrent right sweep and heavy warning. At the boss, x=640 clears the plasma sweep. Moving at least 85 pixels away from a centered missile mark before the volley cleared the tracked lane. Aiming inward from the flank puts shield and missile shots close together. Moving the shield target eight pixels right widened the independent aiming window on Shallow. The standalone targeting regression also cleared all three survivor routes on Flat, Shallow and Deep.

These are scripted input and timing observations. The local virtual display could not start, so warning readability and human steering comfort still need a rendered playtest.

## IDs for C01

The encounter resource uses `orbital_defense`. Its ordered wave IDs are `scout_entries`, `rook_lanes`, `staggered_dives`, `relay_formation`, `bastion_lane`, `wraith_sweeps`, `center_flanks`, `guarded_dives`, `offset_passes` and `iron_warden`.

| Source | Recovery ID |
| --- | --- |
| Rook carrier reward `rook_recovery` | `plasma_spreader` |
| Needle carrier reward `needle_recovery` | `engine_accelerator` |
| Relay carrier reward `relay_recovery` | `reflection_lens` |
| Warden plasma cannon | `warden_plasma_cannon` |
| Warden missile rack | `warden_missile_rack` |
| Warden shield core | `warden_shield_core` |

Rewards remain in the run ledger until retry or exit. Display labels can change independently of these IDs.

Reproduce the integrated check from the repository root after importing the game with the pinned editor.

```sh
godot --headless --editor --path game --import
godot --headless --path game --fixed-fps 60 --script "$PWD/tools/combat_opening_waves_smoke.gd"
```
