# Project Starfall

Project Starfall is a top-down space shooter. Orbital Defense is the first prototype.

## Windows candidate

Download the commit-labelled **ProjectStarfall-H04** artifact from the Windows playtest Actions run. Extract the Actions download, compare the inner ZIP’s SHA-256 (PowerShell `Get-FileHash`) with its .sha256 sidecar, then extract the inner ZIP and open **ProjectStarfall.exe** with its PCK beside it. The title opens Combat run, Hangar, Settings or the movement drill. The package includes the [Phase-G run sheet](docs/prototype/Phase-G-run-sheet.md) and the [physical capture procedure](docs/prototype/H04/Performance.md), with its full source SHA in Build.txt.

Windows stores progress in `%APPDATA%\Godot\app_userdata\Project Starfall`. Extract each update into a fresh folder and launch it under the same Windows account. The game opens the existing profile, including older Orbital Defense saves, and tries `profile.save.bak` if the primary is missing or damaged. A failed victory save stays pending on the results screen. Keep the game open and choose Retry Save after freeing disk space or restoring write access.

## Run the prototype

Use **Godot 4.7.2 stable (standard build)**. Import `game/project.godot` in the Godot Project Manager and press **F5** to run it. From the repository root, run `godot --headless --path game --editor --import` once after a fresh checkout, then start the game with `godot --path game`.

The 720 × 960 graybox scales to fit the window and shows left, center and right reference markers.

Steer the Vanguard by moving the **mouse horizontally**, or use **A/D** or the **left and right arrow keys**. Keyboard steering takes priority while a steering key is held. After releasing it, move the mouse horizontally to steer with the pointer again.

Hold **Space** or the **left mouse button** to fire. The drill runs through **Aim**, **Dodge**, and **Aim while dodging**. Shoot the highlighted target, steer clear of the marked bolt lanes, and watch for the Needle dive in the final beat. The ship returns to center between beats.

Press **Esc** to pause or resume, **R** to restart the trial, and **H** to show or hide hitboxes. Losing window focus pauses the drill until you resume. Choose **Flat**, **Shallow**, or **Deep** from the pause menu to start a fresh trial. Shallow is the default.

After the final beat, the results screen shows steering device usage, flight profile, elapsed time, contacts, and time to first hit for each target.

For the Windows x86-64 package and movement trial records, see the [Phase A playtest notes](docs/prototype/Project_Starfall_Phase_A_Playtest.md).

## Combat run

Open the movement drill’s pause menu and choose **Combat run**. Use the same steering and fire controls on the provisional Shallow profile. A hit costs one of your three lives and grants 1.5 seconds of invulnerability.

Press **X** or the **middle mouse button** to spend a charge on a missile burst. Collect **W** pickups for twin and triple pulse fire, **M** for a missile charge, and **S** for shield energy. Damage drops one pulse tier, down to tier one. Enemy kills and wave clears award points. Collecting another **W** at tier three also awards points.

Tap **Shift** or the **right mouse button** to reflect Rook bolts during the first 120 ms. Hold the input to absorb later bolts at an energy cost. Recharge starts one second after release. Orange guides mark Rook firing lanes. Dashed purple guides mark Needle dives, which can hit through the shield.

Two pairs of Needles open Wave 1, which awards a **W** pickup on clear. Destroy the marked Rook **Carrier** in Wave 2 to recover the Plasma Spreader and the Needle **Carrier** in Wave 3 to recover the Engine Accelerator. Other enemies count toward the clear when they are destroyed or leave the field.

The Relay **Carrier** in Wave 4 enters exposed, then protects the Rook escorts marked by blue links. The links fade when the protection window ends or you destroy the Relay and recover the Reflection Lens. In Wave 5, dodge Bastion's unblockable shot and return to the center to fire while its core is open. Clearing the wave awards an **S** pickup. The run lists all three recoveries as pending, and defeat or retry clears them.

In Wave 6, an inward arrow warns which flank a Wraith will sweep. Steer toward the opposite flank, then return to center for the **M** pickup. It restores one missile charge up to the two-charge cap.

Edit the encounter resource in the Godot Inspector to change enemies, paths, spawn times, required carriers, or pickups. Spawn times are relative to the start of their wave. Timed pickups use elapsed run time. A route with multiple points divides its travel time equally between consecutive points. A required carrier's route must end inside the field and hold that position. [Opening wave resource](game/combat/encounters/opening_waves.tres)

During a sortie, **H** toggles a ring around the ship’s contact area. Settings lets you remap this action. Losing window focus pauses the sortie. Choose **Resume** when you are ready to fly again.

Press **R** or choose **Retry** after defeat to start a fresh run. **Movement drill** returns to the Phase A arena.

## The Hive

Bank a Crimson Nebula victory, then select The Hive to fly the five Hive waves and face the Brood Regent. Watch the amber pointer move from the outer assembly to the signal organ. The barrels fire in that order, then the core opens. Destroy the outer assembly to remove the first lane, or break the signal organ to stop all upcoming linked fire. A surviving organ offers one Relay Pod on the results screen. Bank the victory for Heatbloom Titanium. Equip the pod in the Hangar and press X to anchor it ahead of the ship. Its amber ring fills before the three pulses launch.

## Event Horizon

Bank a Hive victory to open Event Horizon. Leave the Gravity Custodian’s field regulator intact and salvage it to unlock the Flux Regulator utility. A successful reflect while holding the shield earns 8 energy on release, up to maximum. Depletion cancels the refund. Regular recharge begins 1.5 seconds after release. Equip it in the Hangar to replay any available sector.

## Design and prototype

- [Illustrated game design plan](docs/design/Project_Starfall_Illustrated_Game_Design_Plan.pdf) covers the core loop, controls and visual sketches.
- [Kickoff packet](docs/prototype/Project_Starfall_Kickoff_Packet.md) captures the A01 handoff and the Phase A test record.
- [Prototype decision register](docs/prototype/Project_Starfall_Prototype_Decision_Register.pdf) records the approved defaults and open playtest questions.
- [Implementation plan](docs/prototype/Project_Starfall_Prototype_Implementation_Plan.pdf) and [PR plan](docs/prototype/Project_Starfall_Prototype_PR_Plan.pdf) cover Phases A, B and C.
- [Build and playtest brief](docs/prototype/Project_Starfall_Prototype_Build_and_Playtest_Brief.pdf) describes the gameplay tests.
- [Phase D expansion design](docs/design/Project_Starfall_Phase_D_Expansion_Design.md) and [Phase D implementation plan](docs/design/Project_Starfall_Phase_D_Implementation_Plan.md) cover Dead Colony, sector progression and Vanguard customization.
- [Phases E–H design](docs/design/Project_Starfall_Phases_E_to_H_Design.md) and [Phases D–H implementation plan](docs/design/Project_Starfall_Phases_D_to_H_Implementation_Plan.md) cover the rest of the campaign and the pull request sequence through Windows release.
- [Phase I design](docs/design/Project_Starfall_Phase_I_Design.md) and [implementation plan](docs/design/Project_Starfall_Phase_I_Implementation_Plan.md) cover new enemies, Crimson Nebula and Hive remixes, equipment, and Vanguard customization.
- [Phases J–L design roadmap](docs/design/Project_Starfall_Phases_J_to_L_Roadmap.md) and [implementation plan](docs/design/Project_Starfall_Phases_J_to_L_Implementation_Plan.md) cover the remaining campaign remixes, equipment, and optional mastery objectives.
- [Phases M–O design](docs/design/Project_Starfall_Phases_M_to_O_Design.md) and [implementation plan](docs/design/Project_Starfall_Phases_M_to_O_Implementation_Plan.md) cover display options, the wider playfield, accessibility and two proposed follow-on updates.

## Art and assets

| Start here | Contents |
| --- | --- |
| [Orbital Defense asset pack](assets/packs/Project_Starfall_Orbital_Defense_Asset_Pack.zip) | Prototype sprites, audio, effects and a phase-mapped manifest |
| [All Vanguard variants](assets/packs/Project_Starfall_All_Variants.zip.parts/) | Ten hull styles, fitted parts, effects and reference art |
| [Vanguard customization pack](assets/packs/Project_Starfall_Customization_Pack.zip) | 150 overlays, editable SVGs, a catalog and an offline customizer |
| [Art studies and atlases](docs/art/) | Visual direction, part schematics, material studies and customization |
| [Concept images](art/concepts/) | Original standalone ship, material and environment studies |

Download and unzip an asset pack to use its original paths. Follow the [asset pack instructions](assets/packs/README.md) to assemble the two larger archives. Open `Preview.html` inside the customization pack to try cosmetic combinations. The individual asset packs are preserved in [assets/packs](assets/packs/). Extracted manifests for the three packs above are also available in [assets/catalogs](assets/catalogs/).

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
