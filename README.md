# Project Starfall

Project Starfall is a top-down space shooter with a six-sector campaign, equipment recovered from enemies, and remix routes unlocked by clearing their original sectors.

## Play on Windows

1. Download the [latest verified Windows technical candidate](https://github.com/mmilja/project-starfall/actions/runs/49165606681/artifacts/16698526414). Sign in to GitHub if prompted. This is a playtest build, not a public release.
2. Extract the Actions download. Compare the inner ZIP's SHA-256 with its adjacent `.sha256` file using `Get-FileHash -Algorithm SHA256`. Extract the inner ZIP into a fresh folder and keep the EXE and PCK together.
3. Open **ProjectStarfall.exe**. From **Title**, choose **Combat run**, select a sector, and launch from its briefing. Use **Hangar** to change equipment and **Settings** to remap controls or reduce flash and shake.

| Action | Default input |
| --- | --- |
| Steer | Mouse horizontally, A/D, or Left/Right |
| Fire primary | Left mouse or Space |
| Fire secondary | Middle mouse or X |
| Shield | Right mouse or Shift. Tap to reflect eligible shots; hold to absorb. |
| Pause | Esc. Losing window focus also pauses a sortie. |

Windows saves progress under `%APPDATA%\Godot\app_userdata\Project Starfall`. Launch updates as the same Windows user to reuse the existing profile. The game tries `profile.save.bak` when the primary is missing or damaged. If saving a victory fails, keep the game open, fix the storage or permissions problem, and choose **Retry Save**.

See the [Windows candidate index](docs/Windows-Candidates.md) for the exact build SHA, verification status, and what still needs human or physical-device testing. If the artifact is no longer available, use the index to identify the source rather than substituting a newer build for that candidate.

## Run or contribute from source

Use **Godot 4.7.2 stable (standard build)**. Import [game/project.godot](game/project.godot) in Godot and press **F5** to launch Title. From the repository root:

```sh
godot --headless --path game --editor --import
godot --path game
```

See the [contributor test guide](CONTRIBUTING.md) for focused checks. The old movement drill instructions, early wave walkthrough and standalone boss fixtures are in [Historical prototype walkthroughs](docs/prototype/Legacy-Walkthroughs.md).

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
- [Phases M–O design](docs/design/Project_Starfall_Phases_M_to_O_Design.md) and [implementation plan](docs/design/Project_Starfall_Phases_M_to_O_Implementation_Plan.md) cover display options, the wider playfield, accessibility, optional Derelict Belt and Loadout Trials.
- [Gameplay follow-up design](docs/prototype/Starfall-Gameplay-Follow-Up-Design.md) and [PR plan](docs/prototype/Starfall-Gameplay-Follow-Up-PR-Plan.md) describe the completed GF01–GF06 gameplay comparisons; shield variants and expanded progression remain internal.
- [Consolidated playability roadmap](docs/design/Starfall-Playability-PR-Plan.md) (10 groups, 60 scoped candidate cards): [utility roles](docs/design/Starfall-Utility-Redesign-Design.md), [enemy/boss balance](docs/design/Starfall-Enemy-Boss-Balance-Design.md), [fair rewards](docs/design/Starfall-Run-Reward-Design.md), [campaign progression](docs/design/Starfall-Campaign-Progression-Design.md), [first-run teaching](docs/design/Starfall-First-Run-Design.md). Design and counting only; no implementation queue activated.
- [Core gameplay redesign: tier survival, adaptive drops and passive shields](docs/design/Starfall-Core-Rules-Design.md) and [revised implementation sequence](docs/design/Starfall-Core-Rules-PR-Plan.md) supersede earlier conflicting proposed rules; the current game remains unchanged.
- [Randomized difficulty budget and Bullet Hell design](docs/design/Starfall-Systems-Expansion-Design.md), [expert tiers and equipment ladders](docs/design/Starfall-Equipment-Expansion-Design.md), and [conditional PR plan](docs/design/Starfall-Systems-Expansion-PR-Plan.md) contain proposed level-specific source-priced budgets, fixed gates, time-constrained pressure variants, and mastery progression. Review only; no implementation authorized.
- [Next design review](docs/design/Starfall-Next-Review-Design.md) and [proposed PR sequence](docs/design/Starfall-Next-Review-PR-Plan.md) distinguish completed features, remaining evidence and conditional changes; they are not an active implementation queue.

## Art and assets

| Start here | Contents |
| --- | --- |
| [Orbital Defense asset pack](assets/packs/Project_Starfall_Orbital_Defense_Asset_Pack.zip) | Prototype sprites, audio, effects and a phase-mapped manifest |
| [All Vanguard variants](assets/packs/Project_Starfall_All_Variants.zip.parts/) | Ten hull styles, fitted parts, effects and reference art |
| [Vanguard customization pack](assets/packs/Project_Starfall_Customization_Pack.zip) | 150 overlays, editable SVGs, a catalog and an offline customizer |
| [Current visual field guide](docs/art/Starfall-Field-Guide.md) | Campaign routes, equipment, warnings, shield choices and finale evidence |
| [Art studies and atlases](docs/art/) | Visual direction, part schematics, material studies and customization |
| [Concept images](art/concepts/) | Original standalone ship, material and environment studies |

Download and unzip an asset pack to use its original paths. Follow the [asset pack instructions](assets/packs/README.md) to assemble the two larger archives. Open `Preview.html` inside the customization pack to try cosmetic combinations. The individual asset packs are preserved in [assets/packs](assets/packs/). Extracted manifests for the three packs above are also available in [assets/catalogs](assets/catalogs/).
