# Project Starfall

Project Starfall is a top-down space shooter with a six-sector campaign, equipment recovered from enemies, and replayable unlocked sectors across four campaign modes.

## Play on Windows

The current engineering candidate is Core, with the six-sector campaign, four modes and strategic encounters. The owner playtest archive is distributed privately; this repo does not publish an executable release. For historical public CI artifacts, see the [Windows candidate index](docs/Windows-Candidates.md); they may use retired mechanics and must not be substituted for the current candidate.

1. Extract the provided Windows ZIP into a fresh folder and keep the EXE and PCK together. Compare its SHA-256 with the provided checksum using `Get-FileHash -Algorithm SHA256`.
2. Open **ProjectStarfall.exe** and choose **Campaign**. Use **Hangar** to fit equipment, **Settings** to adjust display, input and effects, and **Extras** for Flight Practice or the nonbanking Test Lab (all four modes and boss drills).
3. Clear Normal from the first sector to unlock later sectors and the separate Expert and Bullet Hell campaigns. Expert Bullet Hell unlocks after the full Expert campaign. Unlocks do not advance from standalone replay.

| Action | Default input |
| --- | --- |
| Steer | Mouse horizontally, A/D, or Left/Right |
| Fire primary | Left mouse or Space |
| Fire secondary | Right mouse or X |
| Shield | Passive pickups, up to three; one hit per pickup. No shield button. |
| Pause | Esc. Losing window focus also pauses a sortie. |

Classic is the sole logical playfield; window and fullscreen settings change framing only. Unshielded hits lose one weapon rank; a hit at rank one ends the sortie. Normal/Bullet support tiers 1–20 and Expert/Expert Bullet tiers 1–30. Consecutive campaign sectors carry the higher of the earned rank or the next sector's starting rank. Standalone sectors use their defined starting rank.

Core progress and settings are stored under `%APPDATA%\Godot\app_userdata\Project Starfall\core`. A validated older `profile.save` or backup is migrated without overwriting its original bytes. If a victory save fails, restore write access and choose **Retry Save**. Test Lab does not write real progress. See the [RC3 owner run sheet](docs/prototype/RC3-Core/Run-sheet.md), [performance checklist](docs/prototype/RC3-Core/Performance.md), and [open rights/release evidence](docs/Windows-Candidates.md). A green technical gate does not establish human balance, comfort, performance or asset permission.

## Run or contribute from source

Use **Godot 4.7.2 stable (standard build)**. Import [game/project.godot](game/project.godot) in Godot and press **F5** to launch Title. From the repository root:

```sh
godot --headless --path game --editor --import
godot --path game
```

See the [contributor test guide](CONTRIBUTING.md) for focused checks. The old movement drill instructions, early wave walkthrough and standalone boss fixtures are in [Historical prototype walkthroughs](docs/prototype/Legacy-Walkthroughs.md).

## Design and prototype

- **Current:** [RC3 strategy](docs/design/Starfall-RC3-Strategic-Waves-Design.md), [RC2/RC3 implementation sequence](docs/design/Starfall-RC2-RC3-Polish-Strategy-PR-Plan.md), and [RC3–RC5 follow-up](docs/design/Starfall-RC3-RC5-Playtest-Followup-PR-Plan.md). RC4/RC5 presentation, art and progression follow-up remain separate.
- Earlier phase docs below are historical context, not instructions for the current controls or feature scope.

- [Illustrated game design plan](docs/design/Project_Starfall_Illustrated_Game_Design_Plan.pdf) covers the core loop, controls and visual sketches.
- [Kickoff packet](docs/prototype/Project_Starfall_Kickoff_Packet.md) captures the A01 handoff and the Phase A test record.
- [Prototype decision register](docs/prototype/Project_Starfall_Prototype_Decision_Register.pdf) records the approved defaults and open playtest questions.
- [Implementation plan](docs/prototype/Project_Starfall_Prototype_Implementation_Plan.pdf) and [PR plan](docs/prototype/Project_Starfall_Prototype_PR_Plan.pdf) cover Phases A, B and C.
- [Build and playtest brief](docs/prototype/Project_Starfall_Prototype_Build_and_Playtest_Brief.pdf) describes the gameplay tests.
- [Phase D expansion design](docs/design/Project_Starfall_Phase_D_Expansion_Design.md) and [Phase D implementation plan](docs/design/Project_Starfall_Phase_D_Implementation_Plan.md) cover Dead Colony, sector progression and Vanguard customization.
- [Phases E–H design](docs/design/Project_Starfall_Phases_E_to_H_Design.md) and [Phases D–H implementation plan](docs/design/Project_Starfall_Phases_D_to_H_Implementation_Plan.md) cover the rest of the campaign and the pull request sequence through Windows release.
- [Phase I design](docs/design/Project_Starfall_Phase_I_Design.md) and [implementation plan](docs/design/Project_Starfall_Phase_I_Implementation_Plan.md) cover new enemies, Crimson Nebula and Hive remixes, equipment, and Vanguard customization.
- [Phases J–L design roadmap](docs/design/Project_Starfall_Phases_J_to_L_Roadmap.md) and [implementation plan](docs/design/Project_Starfall_Phases_J_to_L_Implementation_Plan.md) cover the remaining campaign remixes, equipment, and optional mastery objectives.
- [Phases M–O design](docs/design/Project_Starfall_Phases_M_to_O_Design.md) and [implementation plan](docs/design/Project_Starfall_Phases_M_to_O_Implementation_Plan.md) describe historical display and optional-mode proposals; the wider playfield and retired playable routes are not current Core options.
- [Gameplay follow-up design](docs/prototype/Starfall-Gameplay-Follow-Up-Design.md) and [PR plan](docs/prototype/Starfall-Gameplay-Follow-Up-PR-Plan.md) describe the completed GF01–GF06 gameplay comparisons; shield variants and expanded progression remain internal.
- [Consolidated playability roadmap](docs/design/Starfall-Playability-PR-Plan.md) (10 groups, 60 scoped candidate cards): [utility roles](docs/design/Starfall-Utility-Redesign-Design.md), [enemy/boss balance](docs/design/Starfall-Enemy-Boss-Balance-Design.md), [fair rewards](docs/design/Starfall-Run-Reward-Design.md), [campaign progression](docs/design/Starfall-Campaign-Progression-Design.md), [first-run teaching](docs/design/Starfall-First-Run-Design.md). Historical design and counting; later Core and RC plans supersede conflicting scopes.
- [Core gameplay redesign: tier survival, adaptive drops and passive shields](docs/design/Starfall-Core-Rules-Design.md) and [revised implementation sequence](docs/design/Starfall-Core-Rules-PR-Plan.md) supersede earlier conflicting rules and define the current Core gameplay.
- [Randomized difficulty budget and Bullet Hell design](docs/design/Starfall-Systems-Expansion-Design.md), [expert tiers and equipment ladders](docs/design/Starfall-Equipment-Expansion-Design.md), and [conditional PR plan](docs/design/Starfall-Systems-Expansion-PR-Plan.md) record the source-priced budgets, fixed gates, pressure variants and progression proposals; current accepted implementations follow the RC2–RC3 plans.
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
