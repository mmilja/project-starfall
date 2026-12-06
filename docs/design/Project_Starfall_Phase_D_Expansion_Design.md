# Project Starfall — Phase D expansion design

Design draft for review · 6 December 2026

## Git baseline

All 26 prototype PRs are merged, covering A01–A07, B01–B11 and C01–C08. There are zero open PRs and zero open issues in the repository. The default branch is at `9730c67cec3336cbb1174a7a55d15dc069deb6fd`, the merge of [C08, PR #26](https://github.com/mmilja/project-starfall/pull/26).

Orbital Defense has ten waves through Iron Warden, a three-slot hangar, six permanent recoveries, a recoverable local save, accessibility settings and representative art and audio. The [Windows candidate](https://github.com/mmilja/project-starfall/actions/runs/47635048780/artifacts/15980838467) passed the [Windows run #22](https://github.com/mmilja/project-starfall/actions/runs/47635048780) automated checks at source commit `aceb47a65b42771101f037c73d879862b61467c5`. The [comparison with main](https://github.com/mmilja/project-starfall/compare/aceb47a65b42771101f037c73d879862b61467c5...9730c67cec3336cbb1174a7a55d15dc069deb6fd) reports an identical file tree.

The [C08 run sheet](https://github.com/mmilja/project-starfall/blob/9730c67cec3336cbb1174a7a55d15dc069deb6fd/docs/prototype/C08-run-sheet.md) still marks human sessions, reference-PC frame times and completed-run duration as pending. The [Phase B scripted routes](https://github.com/mmilja/project-starfall/blob/9730c67cec3336cbb1174a7a55d15dc069deb6fd/docs/prototype/Project_Starfall_Phase_B_Run.md) took 195–203 seconds. Measure human duration before adjusting wave pacing. Shallow movement and module balance are still provisional.

## The first expansion

Clearing **Orbital Defense** opens **Dead Colony**, an abandoned orbital foundry where the fleet’s command signal reappears. The pilot can replay Orbital Defense for salvage, try a new build in either sector, or change the Vanguard’s appearance in the hangar. The [original game design](https://github.com/mmilja/project-starfall/blob/9730c67cec3336cbb1174a7a55d15dc069deb6fd/docs/design/Project_Starfall_Game_Design_Plan.pdf) establishes Dead Colony as the first candidate after Orbital Defense and calls for linear sector progression with equipment choices across replays.

The release target is two complete sectors, visibly fitted Vanguard modules, three usable Vanguard styles including the default, one new industrial hazard and two new recoveries. Keep the three slots and let starter gear clear both sectors. Use deterministic encounters and recoveries with the existing victory-only banking rule. Consider Crimson Nebula after measuring production effort and seeing whether players return to either sector for a different build. Additional hull mechanics and modes follow that review.

## Sector selection and progression

| Screen or event | Player-facing behavior |
| --- | --- |
| Title | **Combat Run** opens sector selection. A fresh profile can launch Orbital Defense. The Dead Colony card shows **Clear Orbital Defense to unlock** once Dead Colony ships. |
| Sector selection | Show the sector briefing, completion status and completed-run personal best. Launch uses the saved loadout. Hangar opens with the selected sector in context and returns to it. Title can still open Hangar and Movement Drill directly. |
| Successful victory save | Show recovered and already owned gear, new styles, and a new sector if earned. Offer **Next Sector** when available, **Retry Sector**, **Hangar** and **Sector Select**. Next Sector opens its briefing before launch. An Orbital clear opens Dead Colony even when all Warden subsystems were destroyed. |
| Defeat or abandonment | Discard current-run pickups, recovery claims and mastery counters. Let the pilot retry the same sector or return to selection and hangar. |
| Save failure | Keep the outcome, salvage choice and reward snapshot on Results. **Retry Save** republishes the same result. Show ownership, best score and sector availability after successful publication. |

Use the encounter ID throughout launch, retry, results and save. Store clear state and completed-run best per sector. Deduce availability from prerequisites and completed sectors. On version-one migration, map the old completed-run best to Orbital Defense, preserving ownership, equipment, settings, and completion data. An existing Orbital clear qualifies for Dead Colony when content is available. Keep the recoverable backup valid during migration. Try a damaged primary with a version-one backup as part of the rollout. A fresh sortie resets lives, tier and charges even if the player just cleared the previous sector.

The current profile validates a fixed list of modules and one sector. The current sortie and wave director bind boss behavior and victory to Iron Warden. Reuse the authored wave Resources and their validation. Add sector and terminal encounter data incrementally with the second playable sector. Check for duplicate IDs, missing prerequisites or cycles, invalid reward references, and a missing terminal encounter. Keep Warden behavior covered through the normal entry point while extracting just the hooks the second boss uses for warnings, targeting, resolution and salvage. See [local profile](https://github.com/mmilja/project-starfall/blob/9730c67cec3336cbb1174a7a55d15dc069deb6fd/game/profile/local_profile.gd), [sortie](https://github.com/mmilja/project-starfall/blob/9730c67cec3336cbb1174a7a55d15dc069deb6fd/game/combat/sortie.gd) and [wave director](https://github.com/mmilja/project-starfall/blob/9730c67cec3336cbb1174a7a55d15dc069deb6fd/game/combat/wave_director.gd).

## Vanguard parts and unlockable styles

Add **Equipment** and **Appearance** views to the hangar, with a shared live preview and keyboard and mouse navigation. Equipment shows the fitted part, effect, trade-off and source hint for locked modules. Appearance shows each available style and its unlock condition. Selecting a style previews it. Equipping an owned style saves it and applies it in combat. Use Orbital Standard when the selected style or its assets cannot resolve. A failed save restores the last equipped choice and keeps the preview available.

| Change | Hangar preview | In a sortie |
| --- | --- | --- |
| Primary module or tier | Preview the part at T1, T2 or T3. Launch always starts at T1. | The part silhouette changes on a tier pickup and changes back on a hit that drops a tier. Match the authored muzzle cue to the current tier. |
| Secondary module | Show the launcher fitted to its socket and its charge capacity in the module details. | Use the fitted launcher and its authored fire cue when a charge is spent. |
| Utility module | Show the fitted shield or engine assembly and its trade-off. | Use the module’s distinct active cue, such as a different engine plume or shield shape. Preserve warning visibility with reduced effects enabled. |
| Style | Swap hull finish and style-specific fitted art on the preview. | Use the same equipment and tier silhouette on the selected hull. Keep the gameplay muzzle, collision and steering driven by combat state. |

| Style | Unlock in the first expansion |
| --- | --- |
| Orbital Standard | Available from the start. |
| Ceramic Patrol | Bank the first Orbital Defense clear. Backfill from an existing recorded clear. |
| Foundry Fleet | Clear Orbital Defense with at least one recovered module in the launch loadout. Arm this rule for future sorties because the existing profile lacks historical launch equipment. |

These are the first three styles in the existing [Vanguard catalog](https://github.com/mmilja/project-starfall/blob/9730c67cec3336cbb1174a7a55d15dc069deb6fd/assets/catalogs/vanguard-styles/style_catalog.json). The catalog supplies style sockets, tier-specific primary parts and cues for all nine existing modules. Verify the three selected styles against the shipped asset files and use the pack defaults for local pivots. Add fitting art for both Dead Colony modules before shipping them. Eclipse Wing and the other catalogued variants can follow once the first set reads well at combat scale. Keep their unlock rules wherever the catalog already proposes one.

Acceptance covers all nine existing modules across the three styles, all three tiers of each existing primary, a live tier rise and loss, both new modules on every shipped style, relaunch and retry, and readable cues with reduced effects. The preview and sortie should resolve matching parts from the same definitions.

## Dead Colony encounter

**Player decision:** Move early through a marked gap or stay on a firing line long enough to finish the target. An industrial rail pulse lights a striped block, then energizes that lane. It counts as a heavy attack. Start with one active rail lane at a time. Tested routes should stay reachable at starter speed, with warning lead time measured from the worst legal starting position and room for reaction. Avoid overlapping a rail with another heavy tell until its remaining gap is verified.

| Wave | Formation, lesson and reward |
| --- | --- |
| 1 · Approach | Staggered Rooks and one rail pulse with no other heavy threat. Teach the striped rail tell and gap. Drop a weapon-tier pickup on clear. |
| 2 · Salvage line | A marked Rook carrier holds inside the firing area. An exposed Relay protects its escorts after entry. Destroying the required carrier makes the Rail Capacitor pending. |
| 3 · Broken conveyor | A left rail pulse and then a right rail pulse punctuate Needle dives. Publish the next lane after the current lane clears. Award a shield pickup when the wave ends. |
| 4 · Loading bay | Wraith enters from the opposite side of the previous safe flank. A Bastion takes the center after the Wraith pass. Reopen the center for a secondary pickup and a clean shot at the Bastion. |
| 5 · Relay gantry | Put a Relay over off-center Rook lanes. The first rail pulse gives time to pick off the Relay or take the wide route and reopen a better angle. |
| 6 · Furnace approach | Pair one offset rail with a staggered Wraith tell. Keep the far escape corridor open for the full overlap. Award a weapon-tier pickup and show the boss warning after the wave clears. |
| 7 · Foundry Sentinel | Teach the core’s position changes and repeat a three-beat cycle with an explicit core opening. Offer the Induction Coil on victory if its assembly survives. |

Use roughly 40–50 seconds per ordinary wave and 80–115 seconds for the boss as authoring estimates. Tune against the existing 5–10 minute human run target without forcing a timer after a player earns an early clear.

### Foundry Sentinel

The boss moves its core opening between left, center and right work bays in a predictable sequence. Each cycle starts with a striped warning and one rail pulse, follows with two reflectable bolts from the induction assembly, then opens the core at the announced bay after the lane clears. Offer a central opening in the first cycle. Allow a starter pilot to reach every opening and allow return fire to hit the intended exposed target.

Give the rail controller and induction assembly distinct silhouettes and collision targets. Destroying the rail controller removes the rail attack from subsequent cycles. Destroying the induction assembly removes the bolt volley and the chance to recover the coil. A pilot pursuing the coil can disable the controller and wait for the next firing window, or keep both active and aim directly for the core. Display coil status in the HUD. Resolve contacts and damage through the existing end-of-step rules, including a core and last-life tie and a coil destroyed on the final step. Victory with a destroyed coil still banks the sector and any earned carrier reward.

| Recovery | Slot and behavior | Trade-off and source |
| --- | --- | --- |
| Rail Capacitor | Secondary. One charged narrow shot that can pierce one ordinary enemy, then hits the next eligible target. Boss contact ends the shot at the first exposed part. | Rewards lining up formations. One charge and a narrow shot give less coverage than the starter burst, and the bolt has no tracking. Guaranteed carrier in wave 2, banked on victory. |
| Induction Coil | Utility. Deals more damage with a successful reflect while keeping the standard activation window. Absorption drains energy faster. | Rewards well-timed taps against clustered threats and gives up sustained defense. Recover from the Sentinel when the coil survives. Its reflect cue needs to read through reduced effects. |

Tune damage, rail timings, shield drain and moving-core openings in graybox. Existing Orbital rewards, tiers and starter loadouts must stay viable. Playtest a starter Dead Colony clear, a clear that keeps the coil alive, a clear after destroying it, and an upgraded replay that makes each new module’s trade-off obvious.

## Pull request sequence

| PR | Scope | Acceptance and dependency |
| --- | --- | --- |
| D01 · Sector records and profile migration | Stable sector IDs, prerequisites, per-sector best and version-one migration. Prepare profile storage for owned and equipped styles with a default. | Existing settings, gear and Orbital records survive normal load and damaged-primary recovery. A victory retry stays idempotent. |
| D02 · Sector launch and return flow | Route Title, Hangar, Results and Retry through sector context. Ship Orbital as the only exposed sector until the second sector is ready. | Play Orbital through the normal title path, win or lose, retry, return to its briefing and retain the saved equipment. Depends on D01. |
| D03 · Visible fittings | Shared part resolution and preview for all currently available gameplay modules on Orbital Standard. Sync primary tiers and module cues. | Each part change is visible, including in-run tier loss. Existing aim, projectile origins and contacts match the prototype. |
| D04 · Style selection and unlocks | Add Ceramic Patrol and Foundry Fleet, with acquisition hints and victory-time unlock evaluation. | Test fresh and migrated profiles, qualifying and nonqualifying runs, retry after save failure and both menu input methods. Depends on D01 and D03. |
| D05 · Dead Colony waves and rail hazard | Author and tune six graybox waves. Reuse existing enemies and add the rail warning and damage rules. | Check starter dodge routes at both flanks, both steering inputs and reduced effects. Depends on D02. |
| D06 · Foundry Sentinel | Connect the second terminal encounter to sortie, targeting, salvage and Results. | Starter clears with the coil alive or destroyed, correct same-step outcomes, and unchanged Warden salvage routes. Depends on D05. |
| D07 · Recoveries and sector unlock | Wire both new modules, fitting art and rewards. Expose Dead Colony in sector selection on the Orbital clear prerequisite. | Clear Orbital, unlock Dead Colony, bank each reward once, equip it, relaunch and replay either sector. Verify failed writes and migrated ownership. Depends on D04 and D06. |
| D08 · Presentation and candidate | Add the industrial backdrop, Sentinel parts, warning audio and packaged Windows run sheet. | Repeat full Windows automated checks, time both sectors, capture the densest Dead Colony wave and boss warnings at 1080p on the reference PC, and watch players select, equip and replay. Depends on D07. |

## Review decisions

1. Use the existing C08 candidate for five fresh-profile sessions. Record voluntary replays, build or reward changes, run duration and reference-PC frame times. The approved signals are at least three voluntary replays, at least two players trying a different build or salvage target, a 5–10 minute run and a 60 FPS target at 1080p. Use the findings to decide which baseline fixes precede player-facing expansion work. Start D01 once this plan is approved and the baseline review is in hand.
2. Approve the first batch as Dead Colony, two gameplay recoveries and the three selected styles. Review early rail and boss grayboxes before spending on full sector art.
3. Keep the two-sector build as the next content milestone. Use completed-run timing, reward comprehension, fitting visibility and the time it took to produce Dead Colony to scope any third sector.
