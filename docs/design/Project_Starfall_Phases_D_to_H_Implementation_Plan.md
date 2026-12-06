# Project Starfall — Phases D–H implementation plan

Planning baseline verified 6 December 2026. A01–A07, B01–B11 and C01–C08 are merged. GitHub lists no open PRs, and `main` is at the C08 merge, `9730c67cec3336cbb1174a7a55d15dc069deb6fd`. D–H are the implementation backlog. This document consolidates the eight Phase D PRs and expands the Phase E–H design into nineteen additional PRs. [Repository baseline](https://github.com/mmilja/project-starfall/commit/9730c67cec3336cbb1174a7a55d15dc069deb6fd)

## Phase and release sequence

| Phase | PRs | Public milestone | Evidence before starting the next phase |
| --- | --- | --- | --- |
| D | D01–D08 | Orbital Defense and Dead Colony, visible fittings, three Vanguard styles | Packaged two-sector run, exercise migrated saves, starter routes and recovery. Record Dead Colony production effort and where replay or readability falls short. |
| E | E01–E04 | Crimson Nebula, Flare Cannon, Carbon Circuit | Starter clear with either boss outcome, readable ambush tells, and a packaged replay with the Flare Cannon fitted. |
| F | F01–F04 | The Hive, Relay Pod, Heatbloom Titanium | Starter clear with either boss outcome, human recognition of the firing order, and measured E/F production effort to confirm the size of G. |
| G | G01–G06 | Event Horizon, Final Armada, Flux Regulator, campaign completion and Glacier Stencil | Six-sector Windows candidate tested on fresh and upgraded profiles, full starter route, ending and replay. |
| H | H01–H05 | Verified Windows 1.0 candidate | Campaign, compatibility, accessibility and performance evidence attached to the candidate, with remaining defects reviewed. |

Use the existing C08 run sheet for the baseline review before D01. Human sessions, human duration and reference-PC measurements were pending at the planning baseline. Record any follow-up baseline fixes against the existing tests. [C08 candidate run sheet](https://github.com/mmilja/project-starfall/blob/9730c67cec3336cbb1174a7a55d15dc069deb6fd/docs/prototype/C08-run-sheet.md)

### Implementation and test conventions

- **Dependencies.** Each PR names the minimum predecessor for its scope within the roadmap. The numbered order is the suggested merge order. The first PR in each phase follows the preceding phase’s candidate and evidence review. Rebase on the merged predecessor before running integration checks.
- **Internal and public routes.** Use direct test fixtures while a sector is incomplete. Public Sector Select gains Dead Colony in D07, Crimson Nebula in E04, The Hive in F04, Event Horizon in G03, and Final Armada in G05. In each case the predecessor’s banked clear is the sole campaign prerequisite. Validate availability through the configured main scene.
- **Identifiers and data.** Keep shipped sector, module and style IDs stable across save versions. Propose sector IDs `orbital_defense`, `dead_colony`, `crimson_nebula`, `the_hive`, `event_horizon` and `final_armada`. Store timings, paths, planned overlaps and reward references in authored encounter data where the existing Resources support them. Use phase fixtures to tune the timings before commissioning final visual effects.
- **Victory transaction.** A clear, new personal best, qualifying rewards and style unlocks publish together. Defeat and departure discard pending recoveries. Save retry submits the captured result once. Temporary tier and charges reset at each launch. A campaign clear can be earned with starter gear and with all optional boss salvage missed.
- **Verification.** Use the repository’s pinned Godot 4.7.2 and existing Windows workflow. Reuse fixed-step combat smokes, then add a targeted regression for each new behavior. Use isolated saves for migration and write-failure tests. Verify visual tells in rendered runs and use human play for interpretation, input comfort and replay choices. The file paths below identify current subsystem entry points. Fit later work to the interfaces actually merged in Phase D.

## Phase D — Two-sector foundation

### D01 — Sector records and profile migration

**Depends on** the C08 baseline review. **Touchpoints** `game/profile/local_profile.gd`, `game/combat/sortie.gd`, the sector catalog and `tools/local_profile_smoke.gd`.

1. Define the sector registry, default Orbital Defense, stable IDs, encounter references and prerequisite validation. Validate duplicate IDs, missing references and cycles.
2. Replace the global completed-run best with v2 per-sector records and add owned and equipped style fields. Migrate the v1 Orbital clear and best score. Carry forward settings, ownership and resolved equipment, with Orbital Standard as the default. Keep v1 primary and backup readable and publish v2 on the next successful profile write.
3. Pass the sector ID to victory banking. Preserve temporary-write validation and rotation of the last valid save. Update the caller and fixtures that read the former global fields.

**Merge checks.** Exercise fresh and previously completed profiles, stale equipment, malformed IDs, a damaged primary with a valid v1 backup, and interruption around rotation. Confirm the scores of two sector fixtures remain independent and a victory retry banks rewards once. Complete Orbital from its current normal entry point.

### D02 — Sector selector and launch context

**Depends on** D01. **Touchpoints** `game/ui/navigation.gd`, `game/profile/hangar.gd`, and `game/combat/sortie.tscn`.

1. Open a selector from Combat Run. Show the briefing, availability, completion and per-sector best. Wire the selected ID before the sortie constructs its wave director. Expose Orbital Defense in this PR.
2. Preserve sector context across Hangar, Results, Retry and pause exits. Retain the movement drill shortcut to Orbital Defense and the title’s direct Hangar entry.
3. Gate next-sector navigation on a successful victory save. Keep loss, abandonment and save retry connected to the selected sector.

**Merge checks.** Run the public launch flow with keyboard and mouse, return from Hangar to the same briefing, and verify pause, retry, abandonment, defeat and victory. Rerun access and candidate launch checks. Confirm a fresh run receives starter-tier state and the saved loadout.

### D03 — Visible fittings and primary tiers

**Depends on** D01. **Touchpoints** `game/profile/hangar.tscn`, `game/prototype/vanguard.tscn`, `game/combat/run_state.gd`, and the asset catalog.

1. Import the verified Orbital Standard socket, part and cue files for all nine existing modules. Author mapping for each of the three tiers of the three existing primaries. Keep provenance with the imported assets.
2. Resolve visuals from the same style, module and tier definitions in the hangar preview and sortie. Update the primary part on launch, a tier pickup, a damage-induced tier loss and retry. Bind launcher and utility cues to existing combat events.
3. Keep collision geometry, projectile origins and steering tied to combat state. Align presentation anchors without changing recorded dodge or hit behavior.

**Merge checks.** Compare all mappings and exercise tier 1 → 2 → 3 → 2, the tier-one damage floor, and reset on retry. Verify starter and upgraded firing through existing weapon and loadout smokes. Capture fitted parts in normal and reduced effects at combat scale.

### D04 — Ceramic Patrol and Foundry Fleet

**Depends on** D01 and D03. **Touchpoints** Hangar Appearance, the fitting resolver, LocalProfile and the victory result.

1. Add locked previews, unlock hints and equip for the two styles. Use the same ship preview while inspecting equipment or appearance. Select Orbital Standard when the saved choice or its required assets cannot resolve.
2. Award Ceramic Patrol on the first banked Orbital clear and backfill recorded clears. Award Foundry Fleet for an Orbital victory with an already owned recovered module fitted in the launch snapshot.
3. Add earned styles to the same save candidate as the victory. Restore the last equipped choice when an equip write fails.

**Merge checks.** Verify the three styles and module mappings, fresh and migrated profiles, a qualifying and nonqualifying victory, earning a module during a starter run, and a failed victory write followed by retry. Check appearance persistence on relaunch and keyboard-only operation.

### D05 — Dead Colony waves and rails

**Depends on** D02. **Touchpoints** `game/combat/encounters/`, `game/combat/wave_director.gd`, and `game/combat/enemy_threats.gd`.

1. Author six waves and an internal fixture. Reuse existing enemy families and bind spawn IDs, lanes, paths, clear conditions and pickups. Keep the wave-two carrier required and reachable. D07 supplies its permanent reward.
2. Add wave-relative rail warning and active intervals. Render a striped lane and apply heavy-attack damage. Validate lane bounds, interval lengths and rail overlap. Author wave six’s Wraith and rail overlap around a measured starter escape corridor.

**Merge checks.** Clear the six waves using keyboard and mouse. From either relevant flank, reach the remaining gap at starter speed before the warning expires. Verify pause, retry, reduced effects, and Orbital wave nine.

### D06 — Foundry Sentinel and shared terminal encounters

**Depends on** D05. **Touchpoints** `wave_definition.gd`, `sortie.gd`, `warden_victory.gd`, and the Sentinel scene and scripts.

1. Replace the Warden-only terminal flag with a terminal encounter reference for playable sectors. Reuse a common path for startup, targeting, resolution and salvage. Keep ordinary-wave fixtures playable and the standalone Warden scenes intact.
2. Implement the Sentinel’s rail warning, reflectable bolts and announced moving core opening. Give its rail controller and induction assembly separate hit regions. Stop subsequent rail attacks when the controller falls. Capture coil eligibility from the final simulation state.

**Merge checks.** Clear the internal sector with the coil alive and destroyed. Exercise same-step coil/core destruction, a last-life/core tie, duplicate confirmation and both steering inputs. Rerun existing Warden targeting, score, reflect and salvage routes. Verify the fixture produces the intended reward ID for D07.

### D07 — Dead Colony progression and recovered modules

**Depends on** D04 and D06. **Touchpoints** sector selector, LocalProfile, `active_shield.gd`, sortie weapons and the fitting resolver.

1. Register Rail Capacitor as a one-charge piercing secondary and Induction Coil as a utility that strengthens returned shots at a higher absorption cost. Stop Rail Capacitor at the first exposed boss part. Keep the Coil’s standard reflection window.
2. Connect the required carrier and surviving Sentinel coil to victory banking. Add fitted parts and cues across all three styles, acquisition hints, and pending or already-owned reward states.
3. Open Dead Colony after a saved Orbital clear, including migrated clears and clears without Warden salvage. Show Next Sector after publication and keep earlier sectors replayable.

**Merge checks.** Use the public flow to clear Orbital, unlock Dead Colony, earn both modules once, equip each and replay either sector. Test ordered piercing, boss contact, reflect damage, absorption drain, loss, failed writes and migrated prerequisites.

### D08 — Dead Colony presentation and Windows candidate

**Depends on** D07. **Touchpoints** `game/art/`, `.github/workflows/windows-playtest.yml`, `tools/package_windows.py`, and `tools/check_windows_candidate.py`.

1. Finish the industrial background, rail emitters, Sentinel parts and warning audio. Record asset provenance and check the same warning structure in normal and reduced effects.
2. Package an exact-SHA candidate through the existing Windows workflow. Update the run sheet for both sectors and attach fresh, migrated and recovered-profile results.
3. Capture run timing, dense-wave frame times, warning comprehension and replay behavior. Record time spent on reusable system work, encounter authoring and art so E can be budgeted from observed effort.

**Phase exit.** The extracted build passes both sectors, both steering inputs, the hangar and the loss and victory flows. Record deviations from the 5–10 minute run and 1080p/60 FPS targets, along with fixes needed for the next sector.

## Phase E — Crimson Nebula

### E01 — Ambush state, emergence cue and test fixture

**Depends on** D08. **Touchpoints** encounter wave Resources, WaveDirector, enemy threat rendering and a direct-run fixture.

1. Add an authored ambush event with a stable spawn reference, marked entry side, reveal interval and first eligible attack. Use the existing encounter clock so pause freezes all stages and retry recreates the sequence.
2. Tie visibility, target eligibility and safe attack timing to the reveal state. Draw side markers and future attack warnings over the fog. Use one-way state transitions so skipped frames and duplicate spawn evaluation cannot trigger the same entry twice.
3. Provide a small fixture with left and right emergence, one sequential pair and an existing enemy without an ambush event. Validate missing spawn references and time ordering.

**Merge checks.** In fixed-step and rendered runs, the marker identifies the correct side before reveal, and the enemy is visible and targetable before it can fire or make contact. Compare pause and retry, default enemies and normal and reduced effects. Attach captures for both sides.

### E02 — Author the five Crimson Nebula waves

**Depends on** E01. **Touchpoints** Crimson encounter data, enemy routes and the nebula background asset set.

1. Author Red Inlet, Split Signal, Escort Blind, Crosswind and Beacon Approach. Move from one exit to sequential exits, then combine ambushes with Relay protection, Wraith sweeps and the exposed Bastion.
2. Define pickup positions and clear rules. Record safe positions during each overlap and the worst relevant starting point. Leave a readable interval between a hidden approach and any flank attack.
3. Add the fog layer at a contrast that preserves exit silhouettes, enemy fire and pickups. Keep wave-five completion available to the boss fixture in E03.

**Merge checks.** Clear all five waves with starter gear and both steering devices. Confirm pickup access, Wraith timing, a recoverable escape from the intended flanks, and deterministic reset. Check all exits at full and reduced effects. Keep previous sector encounters green.

### E03 — Veil Frigate targeting and salvage

**Depends on** E02. **Touchpoints** terminal encounter interface, Veil Frigate scene, Crimson boss data and the salvage result.

1. Implement marked approaches with two possible beacon exits. Identify the active exit, then expose the core and emitter along distinct hit regions. Use a central shot in the first cycle.
2. When the emitter is destroyed, shorten future covered movement and lengthen openings. If it survives the final step, publish a single Flare Cannon offer through the shared salvage path. Use captured final-step state for projectile, reflect and missile damage.
3. Wire wave-five completion to the boss in the internal Crimson sector. Provide a clearly labeled victory state for both salvage outcomes.

**Merge checks.** Starter gear clears with the emitter alive or destroyed. Verify emitter and core deaths in the same step, the last-life/core tie, repeated confirmation, beacon positions and keyboard and mouse targeting. Rerun Warden and Sentinel salvage checks.

### E04 — Flare Cannon, Carbon Circuit and Crimson release

**Depends on** E03. **Touchpoints** `game/shared/pulse_cannon.gd`, projectile stream, LocalProfile, Sector Select, Hangar Fittings and Windows candidate tooling.

1. Implement Flare Cannon shots that split once at a fixed distance, with authored tier behavior and a readable gap at range. Use projectile travel distance, including fixed-step overshoot, for the split. Connect the module to surviving-emitter salvage and register slot, stats, hints and fitted art for each shipped style.
2. Add Carbon Circuit, validate all its available fittings, and award it on the first banked Crimson clear. Surface Crimson Nebula after a Dead Colony clear. Update Results, next-sector briefing, and the previous-sector replay path.
3. Package a three-sector Windows candidate. Run the new sector on both a fresh progression path and a profile with an existing Dead Colony completion.

**Phase exit.** Test split range, tier transitions and intent around boss hit regions. Verify both Crimson victories, the Carbon Circuit award, an interrupted save, and Flare Cannon use in an earlier sector. Observe whether players identify the active exit before the Frigate fires.

## Phase F — The Hive

### F01 — Conductor groups and ordered volleys

**Depends on** E04. **Touchpoints** enemy definitions, spawn references, WaveDirector, enemy threat cues and a formation fixture.

1. Define an authored Conductor group whose coordinator and ordered escorts refer to stable spawn IDs. Give each ship its normal health and hit eligibility. Validate unknown, repeated and self-linked IDs, positive cue lead time, and whether group members can actually be present for their first scheduled turn.
2. Highlight the next escort before its launch using a shape and position cue. Define the handoff so the next valid escort and its visible cue stay in sync when a target dies or exits. When the Conductor is destroyed before a launch resolves, cancel the pending linked launch. Allow already-fired shots to finish.
3. Use a single deterministic sequence per group. Integrate with the existing wave clock and reset path. Build a fixture for an intact group, one removed escort, and a destroyed Conductor.

**Merge checks.** Compare announced and actual firing order. Verify coordinator and escort death before launch, a shot already in flight, fixed-step repeatability, pause and retry. Confirm a Conductor cue stays distinguishable from Relay protection at reduced effects.

### F02 — Author and balance five Hive waves

**Depends on** F01. **Touchpoints** Hive encounter Resources, route and clear data, backgrounds and cue art.

1. Author Outer Comb, Split Brood, Feeding Lane, Shedding Chamber and Queen’s Corridor. Teach a single group first, then combine ordered volleys with straight Rook fire, Needle dives and a protected Conductor near a Bastion lane.
2. Set spawn order, pickup timing and clear rules. For Queen’s Corridor, author a reachable coordinator exposure and an escape around the heavy lane. Keep any protection links visibly distinct from Conductor links.
3. Add the Hive environment and bind art to the prototype’s threat-priority and reduced-effects behavior. Use wave-five completion as the internal boss entry.

**Merge checks.** Clear the ordinary waves with starter gear by breaking the Conductor early and by dodging a full sequence. Verify pickups, visibility of the next shooter and a reachable gap at starter speed. Capture the densest wave at gameplay scale.

### F03 — Brood Regent and signal-organ salvage

**Depends on** F02. **Touchpoints** terminal encounter interface, Brood Regent scene, Hive boss data and salvage result.

1. Reuse the firing-order pattern for the Regent’s outer assemblies. Give the player a demonstration, a short volley, then a predictable core window. Include independently targetable outer attack and signal organ hit regions.
2. Remove upcoming linked volleys when the signal organ falls. Destroying the outer attack assembly makes the dodge simpler while the organ can still survive. Offer Relay Pod salvage from a surviving organ after the final step.
3. Route the full internal sector through the common result with the correct reward or no-salvage state.

**Merge checks.** Starter gear clears with the organ intact and destroyed. Exercise an outer assembly kill with the organ still present, same-step organ/core damage, reflect and missile collision, and repeat confirmation. Regress all previous terminal encounters.

### F04 — Relay Pod, Heatbloom Titanium and Hive release

**Depends on** F03. **Touchpoints** sortie secondary handling, projectile collision, LocalProfile, Hangar Fittings and Windows candidate packaging.

1. Spend a secondary charge once at deployment. Capture the pod’s armed position and firing direction independently of later player movement. Show the arming cue and emit the delayed narrow volley. Make each pulse stop at its first eligible hit so a pilot can preserve a selected boss target.
2. Add the pod to the shared slot, ownership and fitting definitions, including matching modules across all shipped styles. Add Heatbloom Titanium and backfill its availability only from a banked Hive completion when applicable. Award the style on the first new Hive victory.
3. Open The Hive after a saved Crimson Nebula clear and package the four-sector Windows candidate. Record authoring and art effort for E and F before committing Final Armada’s remaining production scope.

**Phase exit.** Verify charge use, arming delay, pause, retry cleanup, first-target behavior and the launch-direction snapshot. Earn, equip and replay with the pod in the Hive and another sector. Check both recovery outcomes and the style through a successful and a retried save. Observe whether players identify the linked firing order and understand the delay.

## Phase G — Event Horizon and Final Armada

### G01 — Curved hostile projectiles and landing preview

**Depends on** F04. **Touchpoints** `game/shared/projectile_stream.gd`, sortie shield interception, enemy threat cues and a curve fixture.

1. Define an authored curve with a launch origin, time or distance progression and landing lane. Compute the warning from the same trajectory used in the simulation. Check bounds, duration and left/right symmetry in the fixture.
2. Use swept movement over each fixed step for contact along the trajectory. On a successful reflect, capture the incoming direction at contact and reverse it through the ordinary reflected-shot path. Credit kills through the existing scoring logic.
3. Render the trajectory and landing cue with a shape that remains identifiable at reduced effects. Keep player steering and aim driven by the existing flight profile.

**Merge checks.** Test mirrored curves, expected landing lanes, pause and retry, close hits near step boundaries, and reflection at multiple points on the path. Compare the rendered preview with the recorded crossings. Regress straight, heavy and reflected projectile behavior.

### G02 — Event Horizon waves and Gravity Custodian

**Depends on** G01. **Touchpoints** Event Horizon Resources, rail definitions, Gravity Custodian scene and the terminal encounter interface.

1. Author Gate Rim, Flyby, Lagrange Pocket, Lens Array and Anchor Bridge. Teach a single bend, combine straight and curved patterns, then add one rail overlap with a verified escape. Place pickups along achievable routes.
2. Implement the Gravity Custodian’s bend sequence, central core opening and separately targetable field regulator. Destroying the regulator simplifies later cycles. A surviving regulator yields the Flux Regulator reward ID through the terminal result.
3. Add gravity field, emitter and warning art to the internal sector. Use the same curve cues in the boss and ordinary waves.

**Merge checks.** Test starter clears with the regulator alive and destroyed and a same-step core/regulator destruction. Show the Anchor Bridge escape from the intended extremes at starter speed using keyboard and mouse. Verify the preview’s accuracy in ordinary waves and boss phases and keep earlier bosses green.

### G03 — Flux Regulator and Event Horizon progression

**Depends on** G02. **Touchpoints** `game/combat/active_shield.gd`, run state, module definitions, LocalProfile, fitting resolver and Sector Select.

1. Register Flux Regulator as a utility. Track the first successful reflect per activation. Apply a capped energy refund on release when earned, then begin normal recharge after its longer delay. Clear the activation marker when the run resets and confirm forced deactivation follows the existing shield input semantics.
2. Add a visible fitted part and a release cue for the earned refund across all shipped styles. Connect the surviving boss regulator to the same victory transaction as the clear and personal best.
3. Make Event Horizon selectable after a banked Hive clear. Keep the end of Event Horizon replayable through Results and Hangar while Final Armada is in its fixture.

**Merge checks.** Test no-reflect release, multiple reflects in one hold, energy cap, recharge timing, depleted shield behavior and retry cleanup. Test the reward once, failed save and replay with the utility in an earlier sector. Verify a profile with an existing Hive clear can launch Event Horizon.

### G04 — Final Armada waves and encounter integration

**Depends on** G01, with E04 and F04 through the phase handoff. **Touchpoints** Final Armada Resources, reusable E and F threat cues, Dead Colony rail data and an internal fixture.

1. Author Picket Line, Relay Wall and Fleet Gate. Reuse the ambush marker, ordered Conductor fire, rail warning and gravity preview. Give each encounter a distinct escape and firing opportunity.
2. Sequence mixed attacks with recorded safe positions and usable starter travel time. Use a tested grouping of threats at each beat and reserve the attack cycles for the boss fixture.
3. Add the command fleet backdrop and existing threat instances with their original readable silhouettes. Finish the three-wave transition to the flagship warning.

**Merge checks.** Clear all three waves with starter gear after entering from different positions. Verify warning and clear order, remaining gaps, pickups and reset behavior. Capture mixed warnings and check that each directs the player toward a reachable escape.

### G05 — Command Bastion, ending and Glacier Stencil

**Depends on** G03 and G04. **Touchpoints** Command Bastion scene, terminal encounter interface, LocalProfile, Results, Sector Select and the fitting resolver.

1. Author three flagship cycles around ambush, linked fire and curved shots, with an explicit core opening in each. Let a player disable the assembly responsible for each cycle with a targeted shot. Give starter gear reachable shots and escapes throughout.
2. Register Final Armada after the banked Event Horizon clear. On victory, write the Final Armada record and Glacier Stencil in the shared transaction. Derive campaign completion from the final sector record so its end state agrees with the numbered sectors and the profile. Keep the ending reward pending on save failure and surface it after a successful retry.
3. Add the Glacier Stencil fittings, ending summary and replay destinations. Keep all cleared briefings, best scores and the hangar accessible after the finale.

**Merge checks.** Clear with starter gear and each flagship assembly combination needed to prove the three patterns. Verify final-victory retry, the last-life/core tie, one style unlock and relaunch. Check that the ending opens after the win is saved and that previous sectors can still be replayed.

### G06 — Six-sector integration and Windows campaign candidate

**Depends on** G05. **Touchpoints** existing Windows workflow, package smoke, sector flow tests, full-run fixtures and campaign run sheet.

1. Add an end-to-end route from the title through all six sectors to the ending and replay. Exercise a fresh starter loadout throughout. Leave optional boss salvage unearned on a reference route, using available no-salvage outcomes. Accept required carrier rewards in the save while leaving the starter build equipped.
2. Add a migrated-profile route with old clears, cosmetics and earned modules. Verify prerequisite backfill, distinct sector scores, consecutive launches with correct sector context, and an ending save retry.
3. Package the exact-SHA candidate and capture the densest relevant beat and each boss warning. Record the six starter routes, candidate issues and the H tuning backlog.

**Phase exit.** The extracted candidate reaches the ending from fresh and upgraded profiles, can replay an earlier sector after relaunch, and passes prior sector regressions. Confirm true six-sector launch order and stable profile data.

## Phase H — Campaign finish and Windows release

### H01 — Campaign balance and onboarding cues

**Depends on** G06. **Touchpoints** sector briefings, encounter timing and health data, module tuning and Results copy.

1. Time fresh and returning pilot routes per sector. Review loss points, reward comprehension, fixture records and intentionally skipped salvage. Tune spawn intervals, openings, HP and pickup spacing where the data shows a problem.
2. Put each teaching cue before the first combined attack that needs it. Make sector unlock, temporary primary tiers, permanent recovery and fitted changes distinguishable in the relevant UI.
3. Compare a starter route and representative recovered builds across the campaign. Preserve meaningful trade-offs, safe starter travel time and per-sector score rules.

**Merge checks.** Run affected wave and boss fixtures after each adjustment. Play each changed sector end to end and record active times separately from menus and pauses. Compare with the 5–10 minute target and record an explicit pacing decision for the shorter finale.

### H02 — Accessibility, fitted art and audio consistency

**Depends on** G06. **Touchpoints** `game/ui/access.gd`, menus, hangar presentation, sector cues and audio settings.

1. Audit keyboard focus, back navigation, mouse input, remapping and readable prompts from Title through the ending. Check resizing, focus-loss recovery and accessible hit-region indicators.
2. Review distinct warning shapes for rail, ambush, linked volleys and curved shots, including simultaneous cues. Recheck reduced flash and shake and a quiet effects mix. Calibrate cue sizes and contrasts at gameplay scale.
3. Validate all shipped module-to-style mappings and primary tiers. Correct clipping, misleading pivots and inconsistent launch or shield cues. Verify each new cue on the normal and reduced-effects paths.

**Merge checks.** Complete one keyboard-only and one mouse-led public journey through the affected screens. Capture the densest beat and boss tell in each sector. Compare style and tier visuals in Hangar and sortie and verify settings survive relaunch.

### H03 — Save upgrades, recovery and install compatibility

**Depends on** G06. **Touchpoints** LocalProfile validation and migration, install smoke scripts, package and run instructions.

1. Create fixtures for v1 and every shipped profile version. Include a completed sector, owned and equipped modules, settings, styles, and an earlier best score. Test loading a previous installed save into a newly extracted candidate.
2. Exercise stale equipment and style selections, damaged primary and good backup, interrupted rotation, and failed victory or ending writes. Preserve the last recoverable copy when publication fails. Validate that a retry still uses the original outcome and sector.
3. Verify isolated clean install, upgrade, relaunch and launching after backup recovery on Windows. Record what the package expects of existing player data in the player-facing instructions.

**Merge checks.** Use profile fixtures and the extracted Windows build. Inventory each expected field after upgrade and recovery, then earn a new result and reopen. Check previously unlocked sectors, all scores and durable equipment against the starting records.

### H04 — Reference-PC performance and packaging

**Depends on** H01, H02 and H03. **Touchpoints** the Windows workflow, packaging helpers, rendered smoke scripts and any measured performance bottlenecks.

1. Profile the densest wave and boss warning in every sector on the documented reference PC at 1080p. Record hardware, driver, actual viewport, build SHA and effects setting. Capture presented frame times during full and reduced effects and compare with the 16.67 ms frame budget at 60 FPS.
2. Target measured bottlenecks. Rerun the affected combat and rendering checks to preserve simulation timing, hit eligibility and visible cues. Record before and after timing on the same scenes.
3. Produce the candidate archive with build SHA, controls, credits, licenses and release notes. Check extraction, startup, native display modes and save path, and keep the candidate packaging steps reproducible in the Windows workflow.

**Merge checks.** Attach the metrics and traces. Verify the archive and extracted launch path through Title, Hangar and Combat Run. Re-run any frame-time sections affected by the fixes and record deviations from the target with a disposition.

### H05 — Release candidate verification and handoff

**Depends on** H04. **Touchpoints** the existing candidate workflow, acceptance run sheet, issue records, credits and release notes.

1. Build the candidate at a pinned SHA and use that artifact for final checks. Run the full campaign on a fresh starter profile, replay after the ending, and verify install and prior-save recovery routes. Check loss and victory on both launch inputs and use a representative upgraded build across earlier and later sectors.
2. Run the five-player exploratory sessions. Record voluntary replays, different build or salvage choices, observed run duration, readability and accessibility notes. Use the existing signals of at least three voluntary replays and at least two people trying another build or salvage target as directional evidence.
3. Close and retest progression, save loss, control and unavoidable-damage defects on the actual candidate. Record smaller issues with an explicit release disposition. Verify controls, credits, asset-license inventory and release notes refer to the same artifact before the release handoff.

**Phase exit.** The 1.0 Windows candidate has passing campaign, save, accessibility and performance evidence. Keep the exact SHA, artifact and evidence together. Re-run affected acceptance checks if the candidate is rebuilt.

## Integration scenarios to retain

| Scenario | Primary checks |
| --- | --- |
| Fresh starter campaign | Start at Title, unlock each sector through its predecessor’s banked victory, reach the ending without relying on recovered gear and replay any earlier sector. |
| Upgraded or migrated campaign | Preserve gear, settings, cosmetics, best scores and prerequisite clears from existing saves. Launch the newly available briefing through the public route. |
| Optional salvage | Test a boss reward earned, missed and already owned. Include simultaneous core/subsystem death, last-life/core tie, and a save retry from the same captured outcome. |
| Module behavior and visual parity | Equip in Hangar, compare the fitted part in combat and exercise its advantage and cost. Verify tier gains and losses, each shipped style, fallback, reduced effects, and retry cleanup. |
| Warning and dodge validity | For each authored overlap, preserve input, starting position, expected gap and actual outcome. Verify hits and timings with fixed-step runs, visuals with rendered captures, and comprehension with human sessions. |
| Package and release | Verify the extracted SHA-stamped Windows build, fresh and upgraded saves, exact-candidate performance evidence, credits, licenses and known issues. |
