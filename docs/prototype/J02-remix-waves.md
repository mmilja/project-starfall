# J02 internal remix wave sheets

Both remixes require a banked victory on their corresponding original. The pilot enters Combat Run from the title, selects the original, then uses the internal LaunchContext.launch_remix entry. Each result goes through the existing victory bank and Retry. One simulation step is 1/60 s. All times below are wave-relative.

| Dead Colony Remix | Position and pressure | Clear and pickup |
| --- | --- | --- |
| Switchyard | Start centered. The isolated Tender charges at 0.50 s. If it commits at 3.00, cross to the announced x216 gap before the center rail fires at 4.00. | An interrupt clears immediately. Otherwise the Tender exits as the rail ends at 4.50. Weapon pickup at (360,650) on clear. |
| Crossing Line | The marked Tender holds (426,335). Either interrupt its extra rail or stay at x504 until it ends at 4.50. The center Rooks start staggered fire at 5.00 and 6.50. | Destroy both Rooks and the required carrier. Score pickup falls from the carrier on destruction. |
| Double Shift | The layer at x306 releases its mine at 1.00. The mine is active from 2.20 to 2.55. The center rail warns at 3.00 and fires from 4.00 to 4.50. x504 stays clear of both. | Destroy the layer and resolve the mine and rail. Secondary charge at (216,650) on clear. |
| Foundry Sentinel | Break the controller and follow the exposed core between bays. | Confirm the surviving coil to bank Induction Coil. |

| Event Horizon Remix | Position and pressure | Clear and pickup |
| --- | --- | --- |
| Arc Station | Preview the tagged Rook’s assisted pair at 0.75, launch at 2.00, then straight fire at 5.00. Center lies between the x216 and x504 landings. | Resolve both enemies and the volley. Weapon pickup at (360,650) on clear. |
| Relay Lens | The required pylon holds (426,335). It tags the center Rook, with the same preview and launch timing. Stay outside center for the straight line at 5.00. | Destroy both enemies and resolve the volley. Score pickup falls from the carrier. |
| Bend and Brake | Rail marks x300–420 at 1.00 and fires at 2.00–2.50 alongside the assisted pair. The right bolt lands at x504. Dodge outside at x575 or meet it with the shield, then clear the next landing. | Shield drops at (504,650) at 3.25. The independent curve warns at 3.50 and launches at 4.75 with the rail clear. Resolve its flight at 6.25 to advance. |
| Gravity Custodian | Stay centered for its exposed core. | Confirm the surviving regulator to bank Flux Regulator. |

## Matched starter decisions

Godot 4.7.2 stable, tier-one Pulse Cannon, Missile Burst and Standard Shield. Each input ran each answer from the same wave-entry position. Both answers preserved the entry life count through wave clear.

| Route and wave | Input and entry | Decision, source and observed step | Remaining clear condition |
| --- | --- | --- | --- |
| dead_colony_remix / switchyard | Keyboard and mouse (360,864) | Shoot switchyard_tender. controller_resolved for switchyard_rail reports committed=false on step 77 (1.283 s), 103 steps before commitment. | Last enemy and wave clear on step 77. Zero wait or chase. |
| dead_colony_remix / switchyard | Same entries | Hold fire until controller_resolved reports committed=true on step 180. Cross to x216. The rail is active on step 240 with the ship safely in the gap. | The pulse and Tender pass finish together on step 270. Hold the gap for 30 active steps. Zero wait after pressure ends. |
| event_horizon_remix / bend_and_brake | Keyboard (571.89,832.82), mouse (573.00,832.49) | Leave the shield idle and steer outside the x504 landing toward x575. bend_and_brake_pylon and bend_and_brake_rook launch bend_and_brake_curve at step 120 during the active rail. Both bolts finish by step 210. | Last enemy exits on step 240. The independent curve is already warning. Hold clear through step 375. The remaining 135 steps contain its preview and flight. Zero chase or post-flight wait. |
| event_horizon_remix / bend_and_brake | Same entries | Steer to x504 and tap Standard Shield after 203 completed steps. assisted_curve_reflected identifies controller bend_and_brake_pylon, emitter bend_and_brake_rook, attack bend_and_brake_curve, bolt index 0. Contact is step 206, at 3.426 s keyboard and 3.425 s mouse. | Move outside the second landing. Same exit and clear steps as the dodge route. |

Before the commitment boundary, destroying the Tender cancels its extra rail. Destroying the Pylon or its tagged emitter before launch cancels the assisted pair. After commitment the rail or launched bolts complete their authored paths. The second independent curve remains available after either enemy leaves.

The pilot waits through 5.6 s in each recovery wave to check the required hold before shooting. Keyboard collects the carrier score drop. The final mouse replay misses it and preserves the higher banked best. All eight runs confirm boss salvage and reload the save to check original and other remix records. Reproduce with `godot --headless --path game --fixed-fps 60 --script ../tools/j02_remix_smoke.gd`. Human readability and physical controls remain open.
