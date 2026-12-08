# Project Starfall — Phase I implementation plan

Planning draft · 6 December 2026

Phase I follows the Windows 1.0 milestone in Phase H. It adds three enemy behaviors, two replay routes, three sidegrades, two Vanguard styles and a small set of appearance and loadout tools. The companion Phase I design supplies the wave cards, recovery rules, cues and initial tuning values. Use the actual interfaces and profile version on the merged H05 baseline. [Phases D–H implementation plan](https://github.com/mmilja/project-starfall/blob/main/docs/design/Project_Starfall_Phases_D_to_H_Implementation_Plan.md)

## Merge sequence

| PR | Title | Depends on | What reviewers can verify after the merge |
| --- | --- | --- | --- |
| **I01** | Add Mender, Mine Layer and Broadside Rook behaviors | H05 | The enemies and their counterplay work in small internal fixtures. |
| **I02** | Author Crimson Nebula and Hive remixes | I01 | Both four-wave remixes work through internal routes, with distinct results and recoverable profile records. |
| **I03** | Add Threadbeam, Interceptor Pod and Quick-Charge Cell | I02 | The modules can be earned in the fixture, equipped and used in any tested sector. |
| **I04** | Add appearance layers, two styles and three loadout presets | I03 | A complete owned loadout can be saved, previewed, applied and reloaded. |
| **I05** | Open the remix routes and package the Windows update | I04 | The public launch, reward, preset and replay loop works in the extracted build. |

Use the H release’s Godot and Windows packaging baseline. Keep the public campaign playable after each merge and leave incomplete remix routes in internal fixtures until I05. For each PR record the source SHA, relevant fixed-step checks and any rendered or human evidence. Test profile operations in isolated directories. The subsystem paths below identify existing code seams. Reuse the classes and entry points that are on `main` when implementation begins.

## I01 — Add Mender, Mine Layer and Broadside Rook behaviors

**Scope.** Introduce the three combat behaviors and validate their immediate cues. Each behavior should be testable with a single encounter fixture.

**Code entry points.** `game/combat/encounters/`, `game/combat/wave_director.gd`, `game/combat/enemy_threats.gd`, `game/combat/sortie.gd` and the existing projectile and hit-target paths.

**Implementation**

1. Extend the existing encounter Resources with the fields each behavior actually needs. Validate the Mender’s eligible escort reference and repair parameters, mine timing and lane width, and Broadside’s ordered lane definitions. Provide defaults for existing enemies and encounter files.
2. Resolve a Mender’s authored escort by spawn ID. Open its visible wind-up once, then apply at most one bounded heal after that step’s damage is resolved. Clamp to the escort’s maximum health and consume the opportunity if the target is no longer eligible. Animate the tether using the same clock as its heal event.
3. Give Mine Layer a placement tell, a targetable arming entity and a finite heavy lane after arming. Run defuse through ordinary player hit resolution. Keep liability for a deployed mine with the active wave if the Layer dies. Retire the warning and hurt area on defuse, expiry or run reset. Advance a wave only after outstanding mines resolve.
4. Configure Broadside Rook using existing Rook bolts and contact logic. Lock its authored lane at warning start, alternate fire sides and leave a recovery interval between volleys. Reuse reflect and absorb via the ordinary hostile bolt path.
5. Add shape-first placeholder cues and a fixture for each isolated behavior. Include a rendered fixture that puts each cue over the existing background and through both effects settings.

**Merge checks**

- **Mender.** A wounded escort receives one bounded heal. Test an undamaged or missing recipient, a same-step lethal hit, leaving the repair window, and retry. A repair cannot resurrect an escort or alter kill credit.
- **Mine Layer.** Test defuse on the last eligible step, arming and heavy contact, layer death with a deployed mine, expiry, wave transition and retry. Confirm a warning-only lane deals no damage and the active lane has a reachable starter escape.
- **Broadside.** Check actual lane against the tell on both sides, reflection, absorption, and safe travel during recovery. Confirm ordinary Rook and old authored waves still behave as before.

## I02 — Author Crimson Nebula and Hive remixes

**Scope.** Create the two complete encounter routes behind an internal entry point. Establish durable route records as the basis for I03 rewards and I05 public navigation.

**Code entry points.** Encounter Resources, the Phase H sector catalog and selection flow, shared terminal encounters, `game/profile/local_profile.gd` and the existing campaign and profile smoke tests.

**Implementation**

1. Register two stable remix route IDs, proposed as `crimson_nebula_remix` and `the_hive_remix`. Resolve each against its source sector and banked campaign prerequisite. Keep each route keyed separately for completion and best score. Pass the selected route from the fixture into the same sortie constructor used by the campaign.
2. Add backward-compatible profile fields for remix records, appearance choices and the three empty preset slots. Use the project’s existing migration and backup mechanism. Initialize missing fields without changing the saved build or its campaign records. Treat these defaults as part of the Phase I schema so saves from the earlier I PRs load when I04 lands.
3. Author Crimson’s **Repair Beacon**, **Crossfire Relay** and **Double Exit**, and the Hive’s **Sporefield**, **Cut the Link** and **Broken Comb**. Set required carrier IDs, pickup positions, spawn windows and safe lanes. Retain the source sector’s terminal encounter and salvage definitions on both routes.
4. Write a wave sheet for each overlap with intended starting positions, warning lead time, expected escape, and boss transition. Validate the route and enemy references, then record rendered stub runs using starter gear.
5. Carry route identity into Results, Retry, the internal Hangar return and save retry. Have a route win call the established victory pipeline with distinct progression and boss salvage IDs. Introduce the carrier reward associations in I03.

**Merge checks**

- Each remix clears from launch through its boss using starter gear. Prove the escape routes with both steering inputs, the targets required for a wave clear, and mine resolution before the next wave.
- A remix personal best updates only its route record. With an existing original best, confirm remix victory permits valid reused boss salvage while preserving original completion and score. Verify original clear prerequisites and same-route retry.
- Read a clean 1.0 profile, an existing campaign completion profile and a damaged primary with a valid prior backup. Verify each migrated field, relaunch after a successful write, and a failed remix write followed by retry.

## I03 — Add Threadbeam, Interceptor Pod and Quick-Charge Cell

**Scope.** Implement the three sidegrades, their deterministic sources and fitted visuals. Organize the change so each module has a focused behavior check and can be reviewed independently within the PR.

**Code entry points.** `game/profile/module_catalog.gd`, `game/shared/pulse_cannon.gd`, projectile stream, `game/combat/active_shield.gd`, run state, sortie, the fitting resolver and the victory result.

**Implementation**

1. **Threadbeam.** Add a fixed-step line-hit cadence using first eligible target order. Identify the held target or boss part so the damage ramp resets cleanly when contact breaks, target changes, fire ends or the scene resets. Keep the normal scoring and tier paths. Attach the three emitter bodies and visible ramp cue to the correct tier. Bind ownership to the Crimson Remix carrier on victory.
2. **Interceptor Pod.** Query actual hostile bolt positions in the launch cone. Resolve eligible bolts in distance order with a stable tie break. Consume one charge in the secondary input step, remove up to the authored cap, then allow ordinary hostile handling to process the remaining shots. Integrate with charge pickups, cue layer and fitted launcher. Bind ownership to the Hive Remix carrier on victory.
3. **Quick-Charge Cell.** Resolve one effective shield capacity and recharge delay from the launch loadout. Apply them consistently to run start, HUD, absorb, release and refill. Give the player a steady fitted recharge indicator. Calculate the two-remix unlock after recording the current clear on the save candidate, then include it in the same write.
4. Register unique module IDs, slot compatibility, ownership hints and visible fittings for every 1.0 hull style. Publish pending, earned and already owned awards through the existing Results and Hangar views. Add the Eclipse Wing and Prism Veil art mappings in I04 as those hulls become available.

**Merge checks**

- Hold Threadbeam on one target while moving the ship. Compare uninterrupted damage with repeated switches, then exercise tier changes, pause, shield use, loss, release, and boss part-to-core switching. Verify no damage arrives on render-only updates.
- Intercept mixed straight and curved bolts from both edges of the cone with the capacity exceeded. Check that the selected bolts disappear once, heavy hazards and structural targets retain their state, and removed shots give no reflection or score credit. Test charge pickup, holding the input, pause and retry.
- Compare Quick-Charge Cell with standard shield across short taps, sustained absorption and several refill sources. Check the cap and delay, and confirm the reflection window matches the standard shield.
- Bank the carrier modules and the two-clear utility once. Try both remix orders, redo a clear, fail a victory write, retry, and reopen. Equip each module through the Hangar and confirm the same fitted piece and effect in an original sector.

## I04 — Add appearance layers, two styles and three loadout presets

**Scope.** Ship the two existing unlockable styles, three integrated cosmetic slots and three durable snapshots of equipment and appearance.

**Code entry points.** `game/profile/hangar.gd`, the shared Vanguard fitting resolver, LocalProfile, the victory style rules and assets cataloged under `assets/catalogs/`.

**Implementation**

1. Verify and import the runtime subset for Eclipse Wing, Prism Veil, wingtips, exhaust and livery. Validate texture references and per-style compatibility. Use the catalog’s local transforms and render order. Draw functional fittings above cosmetics using the preview and sortie’s existing shared resolver.
2. Apply the established unlock criteria. Evaluate Eclipse Wing from owned Warden rewards on upgrade and victory. Record successful reflect events within the current run and evaluate Prism Veil from the Orbital clear, immutable Reflection Lens launch selection and reflect count. Publish new ownership with the victory result.
3. Add preview, Apply and Cancel to the Appearance view. Resolve unavailable overlays to Stock per slot and show the resulting preview before apply. Validate owned style and choices at the save boundary. Keep the saved selection after a failed write.
4. Add three compact preset slots with editable names, **Save Current** and **Apply**. Each record captures three modules, one style and three cosmetics. Use the existing gear and style resolvers for every applied preset. Report stale items and substitutions before saving. Keep manual editing separate from stored snapshots and use one validated profile write for an Apply or overwrite.
5. Add or verify visible fittings across the two new styles for all shipped modules and all primary tiers. Include combined overlay and primary-tier inspection at gameplay scale, with reduced-effects previews and the normal combat route.

**Merge checks**

- Upgrade a profile that already owns all Warden rewards and verify Eclipse Wing. Exercise a successful Reflection Lens clear, a clear without a reflect, a reflect with a different utility, a loss and a failed save followed by retry.
- Preview a locked style and try Apply. Test stock, compatible and missing art choices, find and correct any attachment clipping, then compare the same ship between the hangar and sortie.
- Save, rename, preview, apply and overwrite presets with keyboard and mouse. Test a fallback from a stale item, an interrupted save, and persistence after relaunch. Check that manual edits after saving a preset leave that snapshot intact.

## I05 — Open the remix routes and package the Windows update

**Scope.** Expose the public route selector, integrate Phase I’s reward and replay flow, and verify an exact-SHA Windows candidate.

**Code entry points.** Sector Select, Results, the hangar and sortie entry points, `.github/workflows/windows-playtest.yml`, candidate packaging helpers, and the playtest run sheet.

**Implementation**

1. Add the original or Remix route choice to the two sector briefings. Show the unlock requirement and remix personal best in the briefing and pending or owned recovery state in Results. Preserve route selection through Retry and Hangar exits. Keep Next Sector driven by campaign unlocks. Let an existing 1.0 clear satisfy the matching remix prerequisite on first launch after upgrade.
2. Complete original art and audio cues for the new enemies, modules and encounter beats. Keep hints visible under normal and reduced effects and with audio muted. Review emitted silhouettes, tier parts and the cue hierarchy on the densest waves.
3. Run a fresh end-to-end route from the title, a prior-completion upgrade route, failure and retry of a reward write, and a preset equip and replay route. Retain independent sector and remix verification and rerun full original campaign regression.
4. Package a candidate with its source SHA. Record the Windows reference hardware and measure the densest remix threat and both reused boss sections against the Phase H 1080p/60 FPS baseline. Attach clips that show the dodge tells and fitted changes at play scale.
5. Observe five exploratory sessions. Record which threats each player recognized, which gear they changed before replay, and whether a loadout or look was saved and reapplied. Retain exact candidate artifacts, provenance and release notes.

**Release checks**

| Scenario | Expected result |
| --- | --- |
| Fresh campaign | Original clears open corresponding remixes; starter loadout clears both and remains eligible for all previous campaign progression. |
| Prior 1.0 save | Existing clears, scores, styles, gear and settings survive. The correct remix routes appear immediately after upgrade. |
| Reward, failure and retry | Both carriers and the two-clear reward publish once. Defeat discards pending items. A live write failure keeps the captured victory available for retry on Results. Restart after an interrupted write recovers the last valid profile. |
| Appearance and loadout | Apply a named preset containing new equipment and cosmetics, relaunch and see the same visible ship and effects at the recorded tier. |
| Readability and replay | Players can explain the three new tells and take a safe response. Record whether at least two of five try another build or recovery choice on replay, as a directional signal. |
| Extracted Windows candidate | Verify the SHA, launch paths, keyboard and mouse, reduced effects, save recovery and measured remix performance using the exact candidate. |

## Stable data and fixtures

| Record | Proposed identity or contract |
| --- | --- |
| Remix route records | Stable route ID, source sector and banked-clear prerequisite. Persist completion and best under each route ID. |
| Recoverable modules | Proposed IDs `threadbeam`, `interceptor_pod` and `quick_charge_cell`. Use the same ID in recovery, profile, slot catalog, tooltip and fitting definitions. |
| Run snapshot | Route, immutable launch equipment and qualifying run facts such as successful reflects. Retry after a failed write uses the same snapshot. |
| Saved appearance | Owned style ID and one validated selection per supported cosmetic slot. Stock choices are valid for every shipped style. |
| Preset | Slot index, name, three equipment IDs, style and compatible layer IDs. Three empty slots are valid for a migrated profile. |
| Fixture coverage | Single-enemy cue and behavior fixtures, starter clears for both remixes, mixed-module tests and a post-ending profile with preexisting original route bests. |

Keep the final PR report tied to the exact Windows artifact. Record unresolved tuning deviations with reproduction data and the next decision they affect.
