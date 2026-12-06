# Project Starfall — Phase D implementation plan

Baseline verified 6 December 2026 at [main commit 9730c67](https://github.com/mmilja/project-starfall/commit/9730c67cec3336cbb1174a7a55d15dc069deb6fd), the C08 merge. Eight PRs take the game from the shipped prototype to a two-sector Windows candidate.

## Merge order

| PR | Title | Depends on | What reviewers can verify after merge |
| --- | --- | --- | --- |
| D01 | Add sector records and migrate local profiles | C08 baseline review | Old and fresh profiles play Orbital Defense and preserve earned progress. |
| D02 | Route combat through sector selection | D01 | Title, Hangar, Results and Retry all keep the correct sector context. |
| D03 | Render fitted modules and live primary tiers | D01 | The existing nine modules show fitted parts in the hangar and in combat. Tier pickups and damage change the primary model. |
| D04 | Unlock and equip Vanguard styles | D01, D03 | Ceramic Patrol and Foundry Fleet can be earned and equipped. Orbital Standard is available immediately. |
| D05 | Author Dead Colony waves and the rail hazard | D02 | Six graybox waves can be played through an internal sector fixture. |
| D06 | Add the Foundry Sentinel and sector victory | D05 | The full second sector can be cleared through the internal fixture, with conditional boss salvage. |
| D07 | Wire Dead Colony progression and both modules | D04, D06 | A player can unlock Dead Colony, earn both modules, equip them and replay either sector. |
| D08 | Finish presentation and package the Windows candidate | D07 | The packaged build exercises both sectors with final Phase D art, audio and test evidence. |

Use the [C08 candidate and run sheet](https://github.com/mmilja/project-starfall/blob/9730c67cec3336cbb1174a7a55d15dc069deb6fd/docs/prototype/C08-run-sheet.md) for the baseline review before D01. The human sessions, human run duration and reference-PC measurements were pending when this plan was written. Capture any baseline fixes needed for movement, warning readability or rewards against their own acceptance criteria so D05 can tune from a known baseline.

Build and test each PR with the repository’s pinned Godot 4.7.2. Extend the existing smoke scripts where they already exercise the feature. Run the affected checks from a fresh import and use isolated profile data for save and migration cases. Include the tested commit, commands, results and any relevant rendered captures in the PR. Keep `main` playable through the title screen at every merge.

## D01 — Add sector records and migrate local profiles

**Implementation**

1. Define a sector catalog with a stable ID, display name, briefing, encounter reference and prerequisite IDs. Register `orbital_defense` as the default. Validate unique IDs, prerequisites, cycles and missing encounter references. Add Dead Colony when there is content to validate.
2. Introduce profile v2. Store completed sector records keyed by sector ID with their best completed-run score. Add owned and equipped Vanguard style IDs, initially Orbital Standard. Preserve settings, owned modules and resolved equipment. Migrate a recorded Orbital clear and its best score from v1 into the Orbital sector record.
3. Keep the existing validated temporary-write, primary rotation and backup recovery path. Read and validate v1 and v2 from primary and backup, normalize equipment, and publish v2 on the next successful profile write. Update the existing victory caller to pass its sector ID. Compute best score and module ownership on a single candidate profile before publishing.
4. Update callers and fixtures that read the former global score or completion list. Leave the existing Orbital launch route working and defer style unlock evaluation to D04.

**Code entry points.** `game/profile/local_profile.gd`, `game/combat/sortie.gd`, `game/combat/encounters/combat_encounter.gd`, `tools/local_profile_smoke.gd` and `tools/combat_opening_waves_smoke.gd`.

**Merge checks**

- Exercise a fresh v2 profile, a v1 profile before any clear, a v1 profile with all settings and earned gear, stale equipment, and a damaged primary with a valid v1 backup. Reopen after migration and verify score, clear, settings and gear.
- Simulate interruption around backup rotation and a failed victory write. Confirm the last valid profile remains recoverable and a retry publishes one victory. Confirm invalid sector and reward IDs leave the profile intact.
- Play an Orbital victory using the normal game route. Replay with a lower score and confirm the personal best stays intact. Use a second-sector fixture to verify records remain independent.

## D02 — Route combat through sector selection

**Implementation**

1. Open a sector selector from **Combat Run** on the title. Render the briefing, availability, completion and personal best from the catalog and profile. At this merge the public selector lists Orbital Defense.
2. Pass the selected ID into the existing sortie before it builds the wave director. Keep selection context through Hangar, Results and Retry. Continue routing the movement drill’s combat shortcut to Orbital Defense and allow the title to open Hangar and Movement Drill directly.
3. Make Results offer retry, Hangar or sector selection as appropriate. Retain the selected sector through a failed write and retry. A successful new launch starts a fresh run with the saved loadout.
4. Establish visible focus, back navigation and disabled-state semantics using the current UI patterns. Use the existing settings and remapped combat inputs.

**Code entry points.** `game/ui/navigation.gd`, `game/ui/title.tscn`, `game/profile/hangar.gd`, `game/combat/sortie.gd`, `game/combat/sortie.tscn` and `game/prototype/drill_controls.gd`.

**Merge checks**

- From the configured main scene, test Title → Sector Select → Hangar → same sector → Sortie. Verify keyboard-only and mouse navigation, back behavior and the drill shortcut.
- Test pause, defeat, abandon, victory, retry, and returning from Results to Hangar or Sector Select. Confirm committed rewards and score appear after save success. Verify lives, tier and charges reset on a new run.
- Update the relevant `hangar_smoke.gd`, `access_smoke.gd` and C08 candidate launch checks for the public entry route.

## D03 — Render fitted modules and live primary tiers

**Implementation**

1. Inventory the Orbital Standard socket, part and cue files in the Vanguard styles pack. Prepare the runtime subset for the three primary families at tiers 1–3, two launchers and four utilities. Validate asset paths and pivots against the [style catalog](https://github.com/mmilja/project-starfall/blob/9730c67cec3336cbb1174a7a55d15dc069deb6fd/assets/catalogs/vanguard-styles/style_catalog.json). Retain source provenance.
2. Use one presentation resolver keyed by style, equipped module and current primary tier. Instantiate the layers on the hangar preview and Vanguard. Equip changes and the preview tier control update the hangar immediately.
3. On combat launch and retry render tier one. Update the part and muzzle cue from the existing combat tier update after pickups and damage. Drive secondary and utility cues from existing fire and shield events. Keep visual anchor transforms separate from projectile origins, shield and ship hit regions, and steering physics.

**Code entry points.** `game/profile/hangar.gd`, `game/profile/hangar.tscn`, `game/prototype/vanguard.tscn`, `game/combat/sortie.gd` and `game/combat/run_state.gd`.

**Merge checks**

- Inspect the three tier variants of every existing primary, both secondary modules and all four utilities. Compare the preview and sortie for the same equipment and tier.
- Exercise tier 1 → 2 → 3 → 2 through pickups and a real hit, the tier-one damage floor, and tier-one restart. Run the loadout and weapons smokes to protect firing behavior.
- Capture one normal and one reduced-effects sortie with the new fittings at gameplay scale. Check module shapes and contrast against hostile cues.

## D04 — Unlock and equip Vanguard styles

**Implementation**

1. Import the verified Ceramic Patrol and Foundry Fleet art for the existing modules and tiers. Add an Appearance view to the hangar with locked-condition hints, live preview, and a separate equip action. Equipment and Appearance share the ship preview.
2. On load, backfill Ceramic Patrol from an already recorded Orbital Defense clear. For new careers, grant it with that victory. Grant Foundry Fleet on a successful Orbital victory with a recovered module in the immutable launch loadout. Snapshot launch ownership and equipped IDs before any combat rewards are earned.
3. Add both styles to the same candidate profile as victory rewards. On a failed write keep the earned styles pending on Results. Persist the equipped owned style, and resolve missing selections or style assets to Orbital Standard.

**Code entry points.** `game/profile/local_profile.gd`, `game/profile/hangar.gd`, `game/combat/sortie.gd` and the D03 presentation resolver.

**Merge checks**

- A fresh pilot launches with Orbital Standard, earns Ceramic Patrol on the first clear and earns Foundry Fleet only on a qualifying clear. Recovering a module during a starter sortie leaves Foundry Fleet locked. A migrated clear earns Ceramic Patrol while historic equipment remains unknown.
- Defeat, abandonment, and a failed victory save leave ownership unchanged. Retrying the same save grants each earned style once. Verify equipped style persists across relaunch and matches the sortie.
- Exercise keyboard and mouse for locked preview, equip and reselect. Validate all part mappings across the three styles and sample each style at gameplay scale. Capture the normal and reduced-effects views.

## D05 — Author Dead Colony waves and the rail hazard

**Implementation**

1. Create a Dead Colony encounter Resource and six wave cards with spawn IDs and times, route coordinates, clear rules, pickups, rail lanes and expected escape positions. Follow the design sequence from Approach to Furnace Approach. Reuse Needle, Rook, Relay, Bastion and Wraith behaviors.
2. Add wave-relative rail warning and active intervals. Use a striped lane warning with shape and contrast independent of flash. Make the active lane use the heavy-attack damage rules and respect pause, hit invulnerability and retry. Validate lane bounds, positive durations and rail-to-rail overlap. Verify overlaps with mobile enemies in the running fixture.
3. Author the wave-two required carrier as a reachable, holding target. Wire its module recovery in D07. Expose a direct fixture for all six ordinary waves and a deterministic wave-six completion signal for D06.

**Code entry points.** `game/combat/encounters/`, `game/combat/wave_director.gd`, `game/combat/enemy_threats.gd` and `game/combat/sortie.gd`.

**Merge checks**

- Play the six waves with starter gear using both steering devices. Start on each flank before the wave-six overlap and record the far-side escape. Verify warning, damage and pickup order, the carrier hold, pause and retry.
- Time each pulse warning against the distance to the verified gap at starter speed, with room for human reaction. Use the graybox capture to check that the striped rail cue, Wraith tell and remaining gap can all be seen with reduced effects.
- Run the existing wave validation and Orbital wave-nine rendered checks. Confirm the new authored fields default cleanly for Orbital Defense and existing fixtures.

## D06 — Add the Foundry Sentinel and sector victory

**Implementation**

1. Replace the Warden-only terminal wave flag with a terminal encounter reference for the two sectors. Require exactly one terminal encounter in the final wave of each playable sector. Keep ordinary-wave fixtures playable. Move the common hooks into sortie and wave handling for boss startup, warning, contact, target lookup, end-of-step outcome and salvage confirmation. Convert Orbital’s final wave to that contract while retaining its standalone Warden scenes and rules.
2. Write the Sentinel’s phase and target data. The repeating cycle warns for one rail pulse, launches two reflectable bolts while the coil survives, then opens the core at the announced bay after the lane clears. Start with a center opening and include left and right openings. Give the rail controller and induction assembly separate hit regions. A destroyed controller disables later rail attacks.
3. Feed primary, missiles and returned fire through the same resolution order. Snapshot which boss parts survive after all damage in the final step. Offer the coil when eligible, represent a clear without coil salvage, and route both to the common result. Verify the resulting reward ID in the internal fixture. D07 registers it for profile banking and opens the sector to players.

**Code entry points.** `game/combat/sortie.gd`, `game/combat/wave_director.gd`, `game/combat/encounters/wave_definition.gd`, `game/combat/iron_warden.gd`, `game/combat/warden_victory.gd` and new Sentinel scene and script files.

**Merge checks**

- Play the full Dead Colony fixture with starter gear. Test the coil alive, coil destroyed, rail controller destroyed, core and coil destroyed in the same step, and core destroyed on the last-life hit. A core defeat on the last-life step resolves as victory.
- Verify the survivor offer remains stable through selection and rejects duplicate confirmation. Check first eligible target behavior, that the core opens only after the rail clears, and that both steering devices can reach all bays.
- Re-run `combat_warden_smoke.gd` and the integrated Orbital salvage routes through `combat_opening_waves_smoke.gd`. Check boss scoring, tracking and reflected shots.

## D07 — Wire Dead Colony progression and both modules

**Implementation**

1. Register Rail Capacitor as a secondary and Induction Coil as a utility. Connect the wave-two carrier and surviving Sentinel coil to the existing run recovery ledger. Validate the reward IDs and present pending, newly banked and already owned states through Results and Hangar.
2. Rail Capacitor spends one charge per forward shot, with one charge of capacity. It can pass through one ordinary enemy it damages, then stops at the next eligible target. Resolve targets in travel order and stop at the first exposed boss part. Induction Coil keeps the standard reflection window, increases returned-shot damage and raises absorption drain. Preserve ordinary shield and projectile rules from the other modules.
3. Add distinct fitted art and cues for each new module on all three styles, plus acquisition and trade-off text. Tune initial values in the Dead Colony fixture and check both modules in Orbital Defense.
4. Publish Dead Colony in sector selection with the Orbital clear prerequisite. Show **Next Sector** after that clear saves, open Dead Colony’s briefing and carry the saved loadout into a fresh run. Preserve replay access to Orbital Defense. The existing v1-migrated clear satisfies the same prerequisite.

**Code entry points.** Sector catalog and selector, `game/combat/sortie.gd`, `game/combat/active_shield.gd`, encounter reward Resources, `game/profile/local_profile.gd`, Hangar and the D03 resolver.

**Merge checks**

- Through the title, clear Orbital on a fresh profile, then launch Dead Colony with starter gear. Bank both modules, relaunch, equip each and replay either sector. Verify a migrated Orbital clear opens Dead Colony and a victory without Warden salvage qualifies.
- Confirm each banked reward is unique and victory publication is a single save across score, clears, modules and styles. Simulate a failed write, retry it, and verify pending rewards and the selected launch context survive. Defeat or abandonment clears pending recoveries.
- Test both Rail Capacitor collisions in one simulation step, the boss stop rule and charge reset. Compare Coil and starter reflect timing, absorb drain and returned-shot damage. Check per-sector score independence and both fitted modules in all three styles.

## D08 — Finish presentation and package the Windows candidate

**Implementation**

1. Replace the Dead Colony graybox backdrop, rail emitters and Sentinel parts with a provenance-tracked runtime asset set. Add distinct rail warning, coil bolt and core opening cues. Wire the effects and music to the existing buses. Retest warning shapes and timing under reduced flash, reduced shake and a quiet audio mix.
2. Extend the existing Windows packaging and verification path to stamp the Phase D candidate with its source SHA. Preserve a bundled run sheet and route it through a fresh or migrated profile, Sector Select, Hangar, both sectors and Results. Update the repo’s run instructions and identify the new artifact in the PR.
3. Record performance on the documented Windows reference PC during Orbital wave nine, Dead Colony’s densest wave and both boss warnings. Record active human run length by sector and observe whether players understand unlocks, recognize the fitted changes and choose a different build or salvage target on replay.

**Code entry points.** `.github/workflows/windows-playtest.yml`, `tools/package_windows.py`, `tools/check_windows_candidate.py`, the rendered presentation checks and the Dead Colony presentation files.

**Acceptance evidence**

- Passing Windows workflow and an extracted candidate with its exact source SHA. The normal title route, both sectors, both steering inputs, remapping, reduced effects, independent audio, migrated and recovered saves, and reward banking have passing checks.
- Frame-time evidence against 60 FPS at 1080p and active run times against the 5–10 minute target. Include the hardware and build information and record deviations with a follow-up decision.
- Observe five human sessions. Track voluntary replay and whether the pilot tries a different build or salvage target. Use the existing directional signals of at least three voluntary replays and at least two changed builds or targets. Capture confusion about rail cues, salvage, sector progression or visual fitting for the next tuning pass.
