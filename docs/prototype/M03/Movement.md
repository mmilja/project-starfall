# M03 straight steering and centered field evidence

The old internal Shallow fixture retains its original curved player path (including the flank at x648, y806.4). Live original and remix sorties use Flat: fixed y864, upright aim and the same ship/projectile scale. Historical movement comparison fixtures still keep all three profiles. No authored enemy projectile curve or attack timing was retuned.

| Field | Authored world rectangle | Reachable center positions | Starter flank time | Accelerator flank time |
| --- | --- | --- | --- | --- |
| Classic | x0–720, y0–960 | x72–648 | 288 / 523.64 = 0.55 s; 33 fixed steps | 0.44 s; 27 steps |
| Wide | x−72–792, y0–960 | x0–720 | 360 / 523.64 = 0.6875 s; 42 fixed steps | 0.55 s; 33 steps |

Wide is an internal framing fixture in M03; public route selection and the verified layouts are M04. Both field rectangles preserve the authored world center at x360. Window/viewport aspect fitting is independent of playfield. Physical pointer coordinates are converted by the viewport once (including any letterbox offset), then the world canvas transform once. Pointer motion outside the visible field clamps to the nearest reachable flank; aim remains upright and margin clicks do not teleport the ship. Pause and focus loss clear stale mouse targets.

## Local source evidence before exact Windows gate

- Focused Classic and Wide fixture measured the velocities above, actual edge correction, reversal and stop, focus/Resume freshness, restored menu geometry, visible-field bounds and actual projectile expiry. Both authored mirrored curve landings remain (504, 849.6) and (216, 849.6); real Flat collision and reflection resolve them without changing enemy geometry.
- Original Orbital test cleared all ten waves with mouse and keyboard, actual protected escort, deliberate contact, three distinct salvage choices (the missile rack's outer side avoids the shield behind it), and no-loss starter victories. Full starter original campaign, old-profile replay, returning fitted flight and mixed-input finale passed; the starter Dead Colony pilot took two accepted hits and still cleared. These results are not human difficulty or comfort measurements.
- Actual all-six-objective Classic chain passed using the same migrated profile, both mastery thresholds and independent records. Dead Colony Tender commit/cancel and Event Horizon alternative responses retained the established boundaries; the Flat assisted curve's actual reflection occurred on step 208, not the former Shallow step 206. Both K02 late-interrupt variants still cancel the authored call at step 239 (one fixed step before commitment), and the Guard proof still accepts one starter hit 6→5 followed by 5→4 in a separate opening on the same living Guard. Pilots changed where they aim and when they move/fire; no changed objective or enemy health.
- Historical curve/weapon/shield/drill and special encounter checks retained the curved player fixture. Native Windows framing and the full exact-head extracted package and regression suite remain the implementation gate. M02's native display test is retained to exercise physical viewport mapping through the actual supported modes. Physical reference-PC and human playtest checks remain open.
