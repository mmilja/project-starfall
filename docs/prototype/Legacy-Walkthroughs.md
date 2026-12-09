# Historical prototype walkthroughs

These notes describe the Phase A movement drill, early Combat Run and standalone boss fixtures. They are preserved for reproducing historical checks; they are not the current campaign walkthrough. For the current launch path and controls, see the [project README](../../README.md).

## Run the prototype

Use **Godot 4.7.2 stable (standard build)**. Import `game/project.godot` in the Godot Project Manager and press **F5** to run it. From the repository root, run `godot --headless --path game --editor --import` once after a fresh checkout, then start the game with `godot --path game`.

The 720 × 960 graybox scales to fit the window and shows left, center and right reference markers.

Steer the Vanguard by moving the **mouse horizontally**, or use **A/D** or the **left and right arrow keys**. Keyboard steering takes priority while a steering key is held. After releasing it, move the mouse horizontally to steer with the pointer again.

Hold **Space** or the **left mouse button** to fire. The drill runs through **Aim**, **Dodge**, and **Aim while dodging**. Shoot the highlighted target, steer clear of the marked bolt lanes, and watch for the Needle dive in the final beat. The ship returns to center between beats.

Press **Esc** to pause or resume, **R** to restart the trial, and **H** to show or hide hitboxes. Losing window focus pauses the drill until you resume. Choose **Flat**, **Shallow**, or **Deep** from the pause menu to start a fresh trial. Shallow is the default.

After the final beat, the results screen shows steering device usage, flight profile, elapsed time, contacts, and time to first hit for each target.

For the Windows x86-64 package and movement trial records, see the [Phase A playtest notes](../../docs/prototype/Project_Starfall_Phase_A_Playtest.md).

## Combat run

Open the movement drill’s pause menu and choose **Combat run**. Use the same steering and fire controls on the provisional Shallow profile. A hit costs one of your three lives and grants 1.5 seconds of invulnerability.

Press **X** or the **middle mouse button** to spend a charge on a missile burst. Collect **W** pickups for twin and triple pulse fire, **M** for a missile charge, and **S** for shield energy. Damage drops one pulse tier, down to tier one. Enemy kills and wave clears award points. Collecting another **W** at tier three also awards points.

Tap **Shift** or the **right mouse button** to reflect Rook bolts during the first 120 ms. Hold the input to absorb later bolts at an energy cost. Recharge starts one second after release. Orange guides mark Rook firing lanes. Dashed purple guides mark Needle dives, which can hit through the shield.

Two pairs of Needles open Wave 1, which awards a **W** pickup on clear. Destroy the marked Rook **Carrier** in Wave 2 to recover the Plasma Spreader and the Needle **Carrier** in Wave 3 to recover the Engine Accelerator. Other enemies count toward the clear when they are destroyed or leave the field.

The Relay **Carrier** in Wave 4 enters exposed, then protects the Rook escorts marked by blue links. The links fade when the protection window ends or you destroy the Relay and recover the Reflection Lens. In Wave 5, dodge Bastion's unblockable shot and return to the center to fire while its core is open. Clearing the wave awards an **S** pickup. The run lists all three recoveries as pending, and defeat or retry clears them.

In Wave 6, an inward arrow warns which flank a Wraith will sweep. Steer toward the opposite flank, then return to center for the **M** pickup. It restores one missile charge up to the two-charge cap.

Edit the encounter resource in the Godot Inspector to change enemies, paths, spawn times, required carriers, or pickups. Spawn times are relative to the start of their wave. Timed pickups use elapsed run time. A route with multiple points divides its travel time equally between consecutive points. A required carrier's route must end inside the field and hold that position. [Opening wave resource](../../game/combat/encounters/opening_waves.tres)

During a sortie, **H** toggles a ring around the ship’s contact area. Settings lets you remap this action. Losing window focus pauses the sortie. Choose **Resume** when you are ready to fly again.

Press **R** or choose **Retry** after defeat to start a fresh run. **Movement drill** returns to the Phase A arena.

## The Hive

Bank a Crimson Nebula victory, then select The Hive to fly the five Hive waves and face the Brood Regent. Watch the amber pointer move from the outer assembly to the signal organ. The barrels fire in that order, then the core opens. Destroy the outer assembly to remove the first lane, or break the signal organ to stop all upcoming linked fire. A surviving organ offers one Relay Pod on the results screen. Bank the victory for Heatbloom Titanium. Equip the pod in the Hangar and press X to anchor it ahead of the ship. Its amber ring fills before the three pulses launch.

## Event Horizon

Bank a Hive victory to open Event Horizon. Leave the Gravity Custodian’s field regulator intact and salvage it to unlock the Flux Regulator utility. A successful reflect while holding the shield earns 8 energy on release, up to maximum. Depletion cancels the refund. Regular recharge begins 1.5 seconds after release. Equip it in the Hangar to replay any available sector.

### Iron Warden targeting encounter (B09)

Run `godot --path game res://combat/iron_warden.tscn` or open that scene in the editor and press F6. Steer with the mouse or A/D and fire with left click or Space. Bright cyan targets accept damage. The readout counts contacts once per attack so the pilot can keep practicing. R restarts the encounter.

| Beat | Duration | Targeting and dodge cues |
| --- | --- | --- |
| Plasma warning and sweep | 1.3 s warning, 1.0 s sweep | The marked area sweeps left to right. The right flank stays clear. The plasma shoulder opens between attacks. |
| Rest | 1.4 s | Reposition before the missile lock. |
| Missile warning and volley | 1.2 s warning, 0.65 s volley | The bay opens during the warning. Three pulses follow the lane marked at lock time. Move out of the marked lane. |
| Rest | 1.4 s | Reposition before protection. |
| Shield | 1.0 s | The generator protects the outer pods. Its own housing stays exposed. |
| Core opening | 1.1 s plus 0.55 s per destroyed module | Fire from center. A pulse damages the first exposed target on its path. |

The cycle repeats. Both rests shorten to 0.65 s when the first module falls or core health drops below half. Destroyed modules cease attacking. The core takes 20 starter pulses and each subsystem takes eight.

### Iron Warden victory and salvage (B10)

Launch `godot --path game res://combat/warden_victory.tscn` or press F6 in that scene. Use the B09 controls. You have three lives. Destroy the core and click a surviving module to confirm recovery, or use the arrow keys and Enter. If every subsystem fell, the victory screen explains why there is no salvage. R starts a fresh encounter.
