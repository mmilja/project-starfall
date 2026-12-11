# Project Starfall — Phases J–L implementation plan

Planning draft · 6 December 2026

This plan expands the fourteen PRs in the Phases J–L roadmap. Phase J follows the Phase I Windows update and builds on its remix route, victory save, equipped appearance and loadout preset contracts. Use the actual merged interfaces and Godot version when each phase starts.

## Merge and release order

| Phase | Sequence | Public result |
| --- | --- | --- |
| J | J01 threat controllers → J02 two remixes → J03 sidegrades; J04 appearance layers joins at J05 | Dead Colony and Event Horizon remixes, Sweep Disc, Vector Lens, lights and trails |
| K | K01 formation enemies → K02 two remixes → K03 sidegrades → K04 styles → K05 candidate | Orbital Defense and Final Armada remixes, Crossline Cannon, Signal Dart, Saffron Guard and Crimson Comet |
| L | L01 objective data → L02 briefing and Results → L03 rewards and hangar comparison → L04 candidate | One optional objective on each of the six remixes, two liveries, and clearer equipment and preset comparison |

Keep unfinished encounter routes available through the team’s internal fixtures. J05 and K05 open their respective remixes through the normal Sector Select flow. Preserve original-sector clear and best score records. Use the same authored warnings and damage state in fixed-step tests and rendered builds. Test fresh and upgraded profiles in isolated save locations. Attach the exact SHA, focused regression results and suitable rendered captures to each PR. Use live playtests for cue comprehension, build choices and run pacing.

### Choice evidence carried forward

Use existing PRs and fixtures. In J02 and K02, record each paired answer from the same route, wave-entry position, starter loadout and input. Record the decision, the warning and safe response, the exact source and event or opening ID, and what held the wave open at the end and for how long. If the remaining condition is a harmless chase, review the existing placement, movement, timing or clear rule in the same authored scope. Don’t hide the problem behind a hint or add another wave. Carry this evidence to L01 for mastery and M04 for steering and layout comparisons.

### Campaign progression handoff

Keep the six original sectors in order. The player can finish with starter gear, while an optional recovery should offer a clear reason to fly or aim differently. K05 records the original finale's two kinds of choice; L02 owns the next-sector focus and save boundary; L03 owns the first authored handoff and salvage trade-off. Phase M reuses that work for Results readability and straight-steering verification. No extra PR, new progression gate, economy or balance change is implied.

## Phase J — Control the hazard

### J01 — Rail Tender and Drift Pylon

**Depends on** I05. **Code touchpoints** encounter wave Resources, WaveDirector, enemy threat cues, Dead Colony rail events and Event Horizon projectile launches.

1. Add authored references from each controller to its switch or tagged escort. Validate missing IDs, invalid target types, duplicated ownership of an attack, and nonpositive warning times. Keep source IDs available for L’s objective events.
2. Give the Rail Tender an exposed charge window and a distinct commitment point. Resolve disabling hits before that step’s commitment. Once committed, hand the rail schedule to the existing hazard; it still displays its locked lane and completes if the Tender is subsequently destroyed.
3. Give the Drift Pylon one pending assisted volley per activation. Before launch, removing either required enemy cancels that volley. At launch, capture the authored trajectories and use them for both preview and simulation. The remaining projectiles follow their recorded curves if the Pylon dies.
4. Put the behaviors in isolated fixtures with the controller intact, canceled and destroyed after commitment. Reset threat state with the rest of the wave.

**Merge checks.** Exercise controller damage before, on and after the activation boundary, the assigned enemy exiting, duplicate evaluation and pause and retry. Compare rail hit timing and projectile landings with the rendered tells in normal and reduced effects. Verify previous rail and curve encounters still behave as authored.

### J02 — Dead Colony and Event Horizon remixes

**Depends on** J01. **Code touchpoints** encounter Resources, sector route registry, shared terminal encounters and internal remix launch fixtures.

1. Register provisional route IDs `dead_colony_remix` and `event_horizon_remix`, each with the corresponding banked original as its prerequisite and its own clear and score key.
2. Author Dead Colony’s Switchyard, Crossing Line and Double Shift, and Event Horizon’s Arc Station, Relay Lens and Bend and Brake. Give each wave-two carrier a required, reachable hold. Include explicit wave order, clear condition, pickup timing and expected safe positions.
3. Wire wave three into the Foundry Sentinel or Gravity Custodian with the existing boss settings and salvage options. Use the Phase I remix Results and Retry path to verify the route context before it is exposed in the public selector.
4. In the wave sheets, record useful threat timing at starter steering speed and the expected outcome of shooting the controller early. Identify the specific Tender and curved shot that L can later use for its objectives. Keep the route, wave, authored source or attack ID, and the bolt index when an attack has multiple bolts. Record the qualifying event and step.

**Merge checks.** Clear both remixes with starter gear using keyboard and mouse. Check the mine and rail stagger, the curve and rail overlap, each carrier’s hold, the reused boss outcomes and a lower-scoring replay. From matched wave-entry positions and starter loadouts on keyboard and mouse, prove a Tender interruption and a post-commit dodge through the announced gap. In the Pylon overlap, prove a safe dodge and an actual standard-shield reflect from the designated bolt. Record the remaining clear blocker and any wait or chase after pressure drops. Verify remix wins update only their own route records and add any valid existing salvage through the shared save.

### J03 — Sweep Disc and Vector Lens

**Depends on** J02. **Code touchpoints** secondary handling, shared projectile collisions, active shield, module catalog, fitting definitions and victory banking.

1. Add a one-charge Sweep Disc with an outgoing arc and an offset return route. Capture the route at launch. Sweep for collision through each simulated segment, including the turn between paths. Track which normal enemy IDs already took damage from the current deployment. Terminate at the first exposed boss part hit.
2. Implement Vector Lens as an explicit shield utility. Use the Vanguard aim at the contact step for the returned shot and apply the shorter reflection window through the existing shield timing. Retain the standard later absorption and heavy attack behavior. Use existing reflected-shot ownership and scoring.
3. Add both module IDs to their slot definitions, effects and fitting lookups. Add the arc launcher and directional lens with cues that stay visible at combat scale. Link each required carrier reward to victory banking and show the acquisition hint in the hangar.

**Merge checks.** Play the outgoing and returning arcs through moving groups, including the same enemy found on both passes and boss interception before a later eligible hit. Test a launch attempt at zero charges. Test Vector Lens at the center and both flanks, on early and late taps, and at shield depletion. Verify each carrier reward once, failed write and retry, and fitting and replay in an original sector.

### J04 — Navigation lights and engine trails

**Depends on** I04. Verify the shared drawings and module fittings after J03 before merging. **Code touchpoints** customization asset catalog, appearance resolver, Hangar controls, active appearance and saved presets.

1. Import the verified style-compatible `lights` and `trail` layers with their catalog transforms and provenance. Honor exhaust-specific trail offsets and the authored layer order. Validate optional references and fall back to Stock when a chosen option is absent.
2. Add both slots to the existing Appearance preview and Apply flow. Extend the preset snapshot and resolver to carry the options. Backfill the new slots as Stock in an older active appearance or preset without changing its other choices.
3. Keep lights and trails subordinate to projectile, shield and targeting cues. In reduced effects use the same legible hull and functional fittings and switch the cosmetic rendering to the appropriate lower-intensity version.

**Merge checks.** Preview and apply both new slots on each shipped style. Check exhaust offsets, the brightest combinations, a missing texture, prior presets, interrupted writes and a relaunched combat scene. Compare the normal and reduced effects captures against the same threat.

### J05 — Public remix launch and Windows candidate

**Depends on** J03 and J04. **Code touchpoints** Sector Select, Results, the extracted-build smoke script and the Windows package workflow.

1. Add both remix routes to their original sector briefings, using the existing clear requirements and next-action UI. Display completion and personal best for the selected route. Preserve route context across the Hangar and Retry.
2. Run migrated-profile launch, fresh unlock, successful or missed boss salvage, duplicate reward, original-sector replay and a failed victory save followed by retry. Check the new appearance slots and presets from the extracted candidate.
3. Package a SHA-stamped build. Record the densest overlap, rendered warning cues and reference-PC measurements. Observe whether players can distinguish a charge they can stop from a locked lane or an already launched curve.

**Phase exit.** Both public remix routes can award their respective new module and reused boss salvage. Starter clears, migration, appearance and earlier route regressions have verified evidence on the candidate.

## Phase K — Break the formation

### K01 — Screen Guard and Reinforcement Courier

**Depends on** J05. **Code touchpoints** enemy definitions, spawn events, WaveDirector, target queries and wave clear conditions.

1. Model Screen Guard’s front plate as first-hit protection with authored poses, a visible opening and a timed recovery beat. Snapshot the new pose as the cue changes. Route ordinary shots through the existing ordered target query so the plate and exposed body both follow their stated hit behavior.
2. Give Courier an authored signal point and a linked pair of reinforcement spawn IDs. Evaluate the signal once per eligible courier. Resolve lethal damage on the signal step before deciding whether the call proceeds. Once called, the pair keeps its normal warned entry and exit behavior.
3. Model called reinforcements as ordinary live or scheduled enemies for clear evaluation. Mark the unused batch resolved when a call is stopped. Use a configured holding route for a required carrier so it stays reachable whether the call proceeds or is stopped.
4. Produce separate fixtures for guarded approach, open recovery, courier interception, courier call, and a required courier carrier. Preserve authored IDs for later mastery tracking.

**Merge checks.** Verify starter shots from each relevant angle, first-hit order through the plate, repeated plate shifts and an exposed recovery beat. Exercise a stopped call, same-step kill and signal, a completed call and retry. Confirm both call branches clear and the required carrier never escapes the authored hold.

### K02 — Orbital Defense and Final Armada remixes

**Depends on** K01. **Code touchpoints** encounter Resources, the remix route registry and Iron Warden and Command Bastion terminal definitions.

1. Register `orbital_defense_remix` and `final_armada_remix`. Author Convoy Screen, Signal Intercept and Defense Relay for Orbital, and Running Orders, Split Escort and Command Screen for Final Armada. Use original-sector banked clear prerequisites and independent route records.
2. Configure required carriers, optional escort calls, warning timing and wave pickups. List the required carrier, its hold, the conditional escort batch, and what releases the wave in each call branch. A stopped call clears the unused batch; a completed call follows the authored escort defeat or exit rules. Give the Final Armada guard a readable recovery with a measured starter shot and a step away from the next threat.
3. Reuse the original bosses and preserve their existing hit and salvage state. Keep the final remix result tied to its route. Continue deriving the ending and Glacier Stencil from the original Final Armada record.
4. Mark the specific wave-three Courier and Final Armada Screen Guard that L will reference. Give the latter enough health for one starter hit in the first opening and a reachable second opening.

**Merge checks.** Use both steering inputs to clear both remixes with and without a reinforcement call. In a mixed Courier and Guard wave, replay the same starter entry by prioritizing the Courier, then by taking the Guard’s opening before handling the called escorts. Check both choices are survivable, remain readable, and reach the next wave without waiting on a canceled spawn or chasing a harmless required survivor. Confirm the slot reward carriers hold in reach, reused boss targets resolve correctly, and the original sector score and clear stay intact after a remix replay. Verify the original ending and final style through the original route.

### K03 — Crossline Cannon and Signal Dart

**Depends on** K02. **Code touchpoints** primary cadence, secondary hit resolution, combat run state, module catalog and fitting and reward lookup.

1. Add Crossline Cannon’s alternating left and right firing sequence on the existing primary cadence. Use a deterministic starting side and preserve the alternating geometry through tiers. Drive the next-side lighting and tier-specific split barrel from combat state.
2. Make the Signal Dart stop at the first eligible hit and put a single expiring mark on the exact enemy instance or boss part. On a matching primary hit, consume the mark before applying the bonus once through the common damage path. Clear it on death, exit, expiry or run reset. Use a bounded active mark so a later valid dart replaces the earlier one.
3. Add the two stable module IDs to slot compatibility, ownership hints and fitted visuals across shipped styles. Bind each to its marked carrier and the existing victory ledger.

**Merge checks.** Compare cadence and firing side at each Crossline tier and after retry. Exercise a Dart miss, first eligible hit, expiry, replacement, wrong target, multiple hits in one step and a marked boss part beside the core. Verify ordinary damage and score events are identical for unmarked targets. Earn and equip each sidegrade, then relaunch and replay an earlier route.

### K04 — Saffron Guard and Crimson Comet

**Depends on** K03. **Code touchpoints** style catalog, original Orbital Defense victory facts, LocalProfile, Hangar preview and the fitting resolver.

1. Register the two existing styles and import the validated hull, module fittings and compatible cosmetic layers. Include Crossline Cannon at all tiers, Signal Dart, and representative earlier gear and trail combinations. Verify the stock fallback.
2. For Saffron Guard, use actual life-loss events from the current original Orbital run and evaluate on victory. For Crimson Comet, compare both required Warden module IDs to the immutable launch equipment. If a prior profile stores exact qualifying evidence, honor it during upgrade. If the evidence is absent, apply the rule on the next qualifying run.
3. Show the unlock conditions in Appearance and grant ownership through the candidate victory save. Keep preview separate from Apply and keep presets usable with either new owned style.

**Merge checks.** Test full-life and life-loss clears, both Warden weapons versus just one, and the same launch on the remix. Check persistent ownership after a failed write and retry, locked preview, relaunch and all primary tier drawings on both styles.

### K05 — Open the remaining remixes and ship the candidate

**Depends on** K04. **Code touchpoints** Sector Select, profile upgrade fixtures, Remix Results and the Windows packaging workflow.

1. Open Orbital Defense Remix and Final Armada Remix at their existing original-clear prerequisites. Verify all six remix entries, direct replay of an original sector and Hangar return to the selected variant.
2. Run fresh and upgraded profiles through the new carrier rewards and representative existing boss salvage. Record reusable cue capture for L’s target encounters, including the Screen Guard’s second window and the Courier’s last chance to interrupt.
3. Export the candidate using the existing Windows toolchain. Record full starter routes and review whether players choose to change firing angle or target priority when they meet the new enemy roles. Run the original Final Armada ending route after the remix integration. Reuse that starter run to record the progression payoff: read/reposition in Picket Line; stop the signal or take the Bastion opening first in Relay Wall; cross the Fleet Gate rail gap and handle the remaining independent curve; then find Command Bastion's core opening. Capture the two target choices using matched entries where possible and note the blocker and time to the next meaningful decision after a threat is stopped. Keep this evidence separate from Final Armada Remix. Do not fix timing, escorts or boss mechanics inside K05; log specific findings for later review.

**Phase exit.** The extracted build exposes one remix per original sector, retains every original clear and best, and keeps rewards and ending behavior correct on a migrated profile.

## Phase L — Mastery and the hangar

### L01 — Objective rules, run facts and victory banking

**Depends on** K05. **Code touchpoints** route and encounter data, combat run state, existing threat and damage events, victory result and LocalProfile.

1. Add one versioned objective definition to each supported remix. Give each a stable ID, display copy, qualifying event, authored source ID and threshold. Validate that the source and event belong to the route and that compatible existing enemy and attack definitions can produce the event.
2. Capture the selected objective in the immutable launch context. Record the qualifying facts at the point where simulation confirms them. Reuse wave and damage IDs, with a distinct key for each guarded opening. Keep this data with the active run until normal victory, abandonment or retry. A fresh retry uses the same objective choice and a fresh event count.
3. Before publishing a victory, add valid objective completions to the same save candidate as the remix clear, score and recoveries. Keep the completion unique by objective ID. Carry captured results through a live write retry. Default older profiles to an empty objective record while preserving their other data.
4. Provide a focused fixture that exercises each event with a matching and unrelated source, a completion followed by defeat, and a successful clear that misses its objective.

| Route and objective | Event to prove |
| --- | --- |
| Dead Colony · Disarmed | The designated Tender’s extra rail pulse was canceled before simulation committed it. A disabling hit resolved before commitment on that same step counts; a hit after commitment does not, even if the warning is not yet visible. |
| Crimson Nebula · Clean Approach | The designated Mender was defeated before its first repair resolves. Removing the escort alone, or defeating the Mender after a no-op repair resolution, does not count. |
| The Hive · Clear Floor | The player defused the designated mine before it armed. Preventing deployment or waiting for the mine to expire does not count. |
| Event Horizon · Return Path | The player successfully reflected one designated curved shot. |
| Orbital Defense · Cut the Signal | The designated wave-three Courier was stopped before the call resolved. A lethal hit processed before the signal on the same step counts; one after a completed call does not. |
| Final Armada · Clear Passage | The designated guard took player body damage in two separate authored opening windows. |

**Merge checks.** Prove all six event sources through actual simulation. Include same-step cancel and release cases, unrelated targets, duplicate events, two hits in one guard opening, defeat, abandonment and retry. Record the route, wave, source and event or opening ID for each qualifying action and a near miss. Start the Phase I checks with Crimson’s Repair Beacon Mender (`beacon_mender`) and the Hive’s Sporefield Mine Layer (`spore`) as candidates; pin the actual sources only after verifying starter access and the exact simulation events. Confirm a missed objective still banks the standard victory, and a failed victory write can publish the original completion once on retry.

### L02 — Objective selection, visible progress and starter routes

**Depends on** L01. **Code touchpoints** sector briefing, sortie HUD, result screen, Hangar return and public retry handling.

1. Show an optional objective when a remix is selected. Provide the short goal, current completion and a launch choice. Keep the ordinary remix launch available from the same briefing.
2. Show objective progress in the sortie as a short text or icon with an accessible text label. Use recorded event state and keep it visible through reduced effects. When an opportunity has closed, show its missed state and leave the run playable.
3. On Results, report the objective attempt separately from the banked clear and score. Keep the intended route and objective on Retry. Allow the player to return to the briefing to change the selection.
4. Write and run an ordinary starter route for every objective with keyboard and mouse as appropriate. Record expected starting positions, safe openings and the exact signal or hit that satisfies the goal. In Final Armada, prove the guard survives a single starter hit and exposes a second opening.
5. Reuse the original campaign Results' Next Sector action: after a banked first clear with a next sector, label and focus **Continue to [sector]**. Open the next briefing, not a sortie, and leave Hangar and Retry available. Capture whether this is a first clear from the pre-bank record and keep that value through Retry Save. A failed write keeps Retry Save in focus and offers no Continue until banking succeeds. Leave replays, remixes, defeat Retry and the terminal ending on their existing paths. Reuse the fresh-input guard and Settings focus fix; no new profile fields or automatic equipment changes.

**Merge checks.** Launch and finish every objective from the public briefing with starter gear. Test a launch without an objective, an attempt that misses, defeat and retry, and changing the choice via the briefing. Verify the HUD and Results on both effects settings and with remapped controls. Show what opportunity was missed and when it closed without hiding Retry or making a normal victory look like failure. For the original route, exercise a first clear with and without new salvage, a failed first-clear write followed by Retry Save, held confirm across Results, earlier-sector replay and a final-sector clear. Verify Continue selects the right briefing without launching, and Hangar Back returns to that selection.

### L03 — Mastery liveries and Hangar comparison

**Depends on** L02. **Code touchpoints** LocalProfile victory, appearance and presets, the fitting resolver, module catalog and Hangar UI.

1. Register two new livery IDs and compatible art for the shipped hulls. Use the existing Livery slot and layering. Award them at three and six unique banked objectives. Evaluate the threshold on the candidate save after adding the current completion. If a valid development profile already has the required count, backfill from those durable records.
2. Extend the Hangar’s slot detail and comparison pane with each implemented module’s use case, cost and deterministic acquisition hint. Compare the equipped item against the inspected item for the same slot. Use the existing tier preview for primaries and the fitting resolver for the new livery preview.
3. Add a compact, keyboard- and mouse-accessible preset summary showing the three saved module names, hull style and look. Keep Apply and the existing validation of owned equipment, appearance and fallback choices. Report missing items when a preset resolves.
4. Add a short authored original-campaign handoff to the existing briefing, starting with Orbital → Dead Colony only. Tell every player to follow the marked rail gap and then take a shot at the Rook. If Engine Accelerator is owned, reuse its Hangar description to show the optional mobility choice (it occupies the utility slot); never suggest it blocks the rail. If it is not owned, show the starter answer alone. Reuse the existing Hangar return path, with no new screen, auto-equip or gear check on launch.
5. Add one real salvage trade-off to the existing original Crimson briefing: **Break the Veil Frigate emitter for a longer core opening, or keep it intact to recover Flare Cannon.** Use the actual boss and module definitions; no altered targeting, drop or ownership rules. Keep the starter victory path and ordinary sector unlock whether or not salvage is collected. Do not turn the remix into a progression requirement. Leave Results wording to M05a.

**Merge checks.** Bank the third and sixth objectives, redo either result, fail the save then retry, and relaunch. Check both liveries on representative fitted builds and validate mappings for all shipped hulls. Compare an owned and a locked module, inspect and apply a preset, and exercise the prior-version profile and appearance fallback paths. Verify the Dead Colony briefing with Engine Accelerator owned, fitted, and not owned; the starter route and unlock are identical in all three. Check the original Crimson emitter intact and destroyed paths and that the briefing doesn't imply a required reward. Keep suggested Flare formation use a later comparison, not a new Hive behavior change.

### L04 — Replay evidence and Windows candidate

**Depends on** L03. **Code touchpoints** campaign and remix smoke scripts, the Windows package workflow, exact-build verifier and playtest run sheet.

1. Run a fresh objective attempt after its original clear, a fully unlocked migrated profile, a failed objective-victory write, and a replay through a previously banked objective. Check the original campaign finish and all six independent remix records.
2. When human sessions are available, use the existing five-player exploratory format. Keep any missing observations open without blocking implementation merges. Record whether each participant notices the optional goal, understands its threat cue, chooses a different module or preset, and tries another remix. Retain the capture and exact setup when a target is ambiguous.
3. Package and launch the SHA-stamped Windows build from a clean directory and an earlier profile. Capture the densest new visual combination with full and reduced effects and compare performance with the previous reference-PC baseline.
4. Review the measured objective completion and replay outcomes. Tune specific windows, wording or visibility if needed. Re-run the affected acceptance routes on any rebuilt candidate and tie the final notes to its SHA.

**Phase exit.** Each remix has one optional, starter-achievable mastery objective. Original progression and bests, all six remix records, liveries and presets survive relaunch and migration on the exact candidate. Use measured replay results to focus the next update when sessions are available. Otherwise record that evidence as open.

## Integration records to retain

| Record | Use |
| --- | --- |
| Authored identifiers | Keep route, carrier, controller, conditional spawn, objective, module and cosmetic IDs stable once shipped. |
| Timing sheets | Record commitment or signal step, safe starting position, expected escape or attack angle, and observed result for every new overlap. |
| Profile fixtures | Retain I and each onward phase’s published save, with original bests, remix bests, equipment, styles, presets, and any objective completions. |
| Reward transaction evidence | Verify an earned, missed and repeated recovery, style or livery. Record behavior after a live write failure and after reopening a valid backup. |
| Visual checks | Compare each new threat at gameplay scale, and each fitted part and bright cosmetic combination under full and reduced effects. |
| Candidate evidence | Match SHA, artifact, rendered captures, reference-PC measurements and human observations for J05, K05 and L04. |
