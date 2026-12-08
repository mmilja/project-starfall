# H05 Windows candidate handoff

Extract the inner ZIP from [artifact 16141497388](https://github.com/mmilja/project-starfall/actions/runs/48002287884/artifacts/16141497388). The [packaging run](https://github.com/mmilja/project-starfall/actions/runs/48002287884) used source `08146507e894302f5eff68a4b84877039940b6fc`. Match the full revision in Build.txt and the ZIP filename, and compare Get-FileHash -Algorithm SHA256 with the adjacent .sha256 before extracting. Launch ProjectStarfall.exe from the extracted folder. This H05 review uses the original H04 distribution throughout.

## Windows acceptance

The H05 PR's **Run H05 acceptance against the pinned distribution** step identifies the archive and prints each passed launch. The PR workflow also builds its normal regression package. Use artifact 16141497388 for all sessions. To repeat the acceptance step on Windows, set GODOT_EDITOR to the Godot 4.7.2 stable console editor and run from the H05 checkout:

```powershell
$revision = '08146507e894302f5eff68a4b84877039940b6fc'
python tools/check_windows_candidate.py "./ProjectStarfall-H04-$revision-Windows-x86_64.zip" $revision
```

| Gate | Evidence and decision |
| --- | --- |
| Install and recovery | H04 extracted EXE starts from a clean directory and creates a fresh profile. Synthetic v1/v2 upgrades, damaged-primary recovery, banking and reopening use isolated temporary directories. Keep test profiles local. |
| Campaign and replay | The extracted PCK runs in the matching editor with external test drivers. Follow the starter launch through all six victories and saved scores, then launch Orbital Defense after the ending and again after reopening. Returning flights equip recovered Reflection Lens and Engine Accelerator via Hangar across early and late sectors. H01 logs active simulation seconds, losses, fittings and recoveries per flight. |
| Controls and outcomes | The keyboard and mouse accessibility journeys exercise Title, briefing, launch, remaps, defeat, retry and victory Results. Their damage and ending transitions use deterministic combat setup. Separate starter flights exercise the authored encounters. Require both journeys to exit successfully on this archive. |
| Blocking defects | A failed progression, profile preservation, required control or starter-damage check holds handoff. Record the launch label, sector, input, expected/actual and reproduction in the PR. Retest the affected route and rerun archive checks after any rebuild. |
| Display and performance | Open. H04 Performance.md defines 24 reference-PC samples: six sectors × wave/boss × full/reduced effects at 1080p. Zero measured. Hosted runs cannot establish a 60 FPS pass or physical display fit. |
| Player validation | Open. Five sessions pending. No observed durations, replay counts, build changes or usability observations. |

## Known observations and dispositions

- Mixed input: the H01 mouse-to-keyboard pilot took a hit at 14.12 s in Relay Wall. The H05 pilot enters on the right flank and targets the opposite escort first using keyboard steering. The local regression finished Armada in 39.15 simulated seconds with three lives, restored missile charge and all five cues. The archive check repeats this as `older-mixed-input`. Keep authored damage and timing unchanged.
- Pacing: the H01 scripted starter times in campaign order were 203.45, 236.23, 71.70, 37.80, 59.27 and 39.15 seconds, all below the 300–600 second target. Hold tuning for first-time observations, including Hive and the intentionally short finale.
- Alternate fitting: the exploratory Accelerator pilot stalled in Hive formation five. The representative returning route clears Hive with Reflection Lens and flies Accelerator in Colony, Crimson, Horizon and Armada. Keep the all-Accelerator Hive route open; no clear time was established for it.

## Distribution inventory

Readme.txt in this archive covers extraction, updates, remapping, pause and controls (mouse movement or A/D/arrows, left click/Space for primary, middle click/X for missiles, right click/Shift for shield). Credits.txt attributes the project contributors and Godot. Release-notes.txt describes the six-sector campaign, onboarding, accessibility and save recovery. Build.txt supplies the revision for all three documents.

| Shipped content | Provenance and license record |
| --- | --- |
| Engine, bundled libraries and default resources | Godot 4.7.2. Godot-LICENSE.txt and Godot-COPYRIGHT.txt in the inner ZIP contain engine and third-party notices. |
| Orbital scenery, enemies, ship, Warden parts, music loop and effects | Project Starfall game/art/orbital and game/art/enemies. Source pack and asset catalog under assets/packs and assets/catalogs/orbital-defense. |
| Six styles, fittings and equipment cues | Project Starfall game/art/vanguard. Source style kits, texture variations and authored module derivatives are documented in game/art/vanguard/README.md and the style catalog. |
| Later sector backgrounds, ships, warnings and sounds | Project art under game/art/{dead_colony,crimson_nebula,hive,event_horizon,final_armada} plus procedural scene drawing. Dead Colony and Crimson include provenance records. |
| Project asset terms | The project credits establish attribution. A separate redistribution license for project assets is unconfirmed. Keep this item open for the owner before any release decision. |

## Five-player session sheet

Use the same archive and a clean local profile for each participant P1–P5. Record the SHA and archive digest once per session. Let each person choose controls, launch from Title, and decide when to stop. At Results allow an unprompted choice before asking about unlocks, permanent salvage and temporary tiers. Record whether they voluntarily launched again and whether they actually tried another build or salvage target. Count each person once per signal.

For each anonymous session note input, accessibility settings, start/stop times, active play minutes and pauses, last sector/wave, stopping reason, missed tells, text or contrast difficulty, control barriers and the player's explanation of progression. Record observed behavior separately from comments. Leave unavailable fields blank. Collect no profile files. Tally after five sessions: at least three voluntary replays and at least two changed-build or salvage choices are directional signals. Human timing and observations remain unmeasured.
