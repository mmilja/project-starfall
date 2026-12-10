# Project Starfall — Phases M–O implementation plan

Planning draft · 7 December 2026

Phase M follows the Phase L candidate. It is an Options and game-feel pass: reliable Windows display modes, tighter straight-line steering, clearer combat, accessibility settings and verified Wide routes. Phase O is the endpoint of the current implementation roadmap. Keep new features and phases outside that boundary. The N and O PR sequences are proposals to firm up at the existing review after Phase M; publication of this roadmap does not start those PRs. Use the actual merged interfaces and save version when implementation starts. The code touchpoints below describe seams verified at the current repository baseline or expected from prior phases. [Repository baseline](https://github.com/mmilja/project-starfall/commit/890eb0684cfbfefe8ca8cf4a01f0acd474d87b68)

## Merge order

| PRs | Sequence | Public result |
| --- | --- | --- |
| **M01–M06** | Options and defaults → display → straight steering and geometry → Wide layouts → readability and HUD (M05a) → primary fire input (M05b) → Windows verification | Reliable display options, tighter controls, and readable Classic and Wide playfields |
| **N01a, N01b, N02–N05** | Threat mechanics → jammer presentation → four waves → boss → module and livery → candidate | Derelict Belt as an optional mission |
| **O01–O04** | Trial launch → three scenarios → Results and records → candidate | Short trials that let players compare loaner and owned builds |

Keep the public launch routes available after each merge. Use internal fixtures for Wide until each layout is verified. Record the source SHA, automated checks, renders and observations as appropriate to the PR. Use isolated profiles for migration, save failure and first-launch tests. Keep rendered checks distinct from measured Windows frame-time and human comfort evidence.

Reuse the J/K/L and Current Build Polish baseline fixtures and capture setups where the checks carry forward. Add only coverage for the new change in each PR; rerun the relevant reused coverage on the exact packaged phase candidate. Do not combine J02 with polish or drop the phase-exit candidate gates.

## Phase M — Options and game feel

### M01 — Shared Options and preference migration

**Depends on** L04. **Code touchpoints** `game/ui/navigation.gd`, `game/ui/access.gd`, the Title and Pause entry points and LocalProfile.

1. Reuse one Options view with Display, Playfield, Controls, Accessibility and Audio pages. Route keyboard and mouse focus through tabs, scrollable content, actions and Back. Reuse the opener-focus and pause handling shipped by [Current Build Polish](../prototype/Current-Build-Polish.md), which owns the fix in existing Settings. Exercise both entry points against the new Options view without duplicating that handling.
2. Introduce validated defaults and per-page resets behind the existing settings save boundary. Preserve old Music and Effects values, input mappings, reduced flash and shake, and unrelated profile data. Keep Classic as the initial preference for both migrated and fresh profiles.
3. Give immediate changes and changes for the next sortie clear labels. Roll back previews on failed saves. Keep pause state independent from settings navigation.
4. Use a shared binding label resolver in Briefing, Pause and tutorials. Read effective action bindings, label keyboard and mouse controls clearly, and provide an explicit unbound state without inventing a default.

**Merge checks.** Exercise both entry points and keyboard-only navigation at the current minimum window. Verify exit, focus return, reset scope, pause state, corrupt or missing setting fallbacks, and persistence across relaunch. Verify binding prompts after remap, unbinding when supported, Restore Defaults and cold relaunch, including a mouse side button.

### M02 — Resolution, window modes and display recovery

**Depends on** M01. **Code touchpoints** `game/project.godot`, the display runtime controller, Options Display, LocalProfile and the Windows package checks.

1. Populate active displays and three modes: resizable Windowed with work-area-filtered sizes, Borderless Fullscreen at the selected display's desktop resolution without a separate size choice, and Fullscreen with supported modes only. Show effective mode and resolution after applying. Add frame-cap and VSync controls, retaining existing defaults.
2. Apply risky changes as a preview. Show a 15-second confirmation with initial focus on Revert; support keyboard, mouse and Escape. Save only on Keep. Restore the last valid configuration or a safe window after timeout, save failure, monitor loss or invalid launch data, preserving other preferences.
3. Fit the full playfield without cropping or stretching, and preserve the active sortie and mouse mapping through resize, display move and confirmation. Leave combat paused when changed from Pause. Exercise changes at the normal application entry point.

**Merge checks.** Test each window mode, a small portrait size, a common landscape size, one supported higher resolution, unsupported sizes and a foreground change during confirmation. On Windows, test two displays when available, disconnect the active display and verify fallback and relaunch. Check that the selected frame pacing does not change fixed-step combat outcomes.

### M03 — Straight steering and playfield geometry

**Depends on** M01. Integrate with M02 before examining resized or fullscreen behavior. **Code touchpoints** `game/prototype/flight_path.gd`, `game/prototype/vanguard.gd`, sortie bounds, wave bounds validation and the movement drill fixtures.

1. Define measured Classic and Wide field rectangles and their insets. Feed one launch field into flight path, pointer conversion, authored spawn bounds, expiry, threat geometry and render framing. Keep Classic's field dimensions and lateral endpoints. Use Flat for live campaign and remix ship movement in both fields: fixed height and upright aim. Keep the 0.55-second Classic starter center-to-flank time and Engine Accelerator tradeoff on the first pass. Keep historical curved player fixtures and authored enemy projectile curves.
2. Convert from the aspect-fit window rectangle through a shared coordinate path. Define margin and edge behavior consistently. Keep both inputs clamped to the same field. Verify movement, stop and reversal on the next physics step, and mouse target handoff without teleporting or following stale input after keyboard steering, pause or focus loss.
3. Build fixtures for left and right flank travel, center aim, projectile expiry and equivalent screen-to-world mapping with both presets. Use the existing ship and projectile scales while measuring the added travel distance.

**Merge checks.** Compare Classic reach, aim, timing and contact traces against the previous build in the same scene with the same gear. Include keyboard reversal, a small mouse correction near each edge, and the deliberate change in ship height and firing angle near the flanks. Verify an ordinary wave, a dense overlap and a boss opening with each input. Prove Wide adds the intended side space, collision follows the signal and old enemy curves still land as authored. Check resizing, fullscreen, focus return and clicks or pointer motion in margins.

### M04 — Wide layouts, briefing choice and field-specific bests

**Depends on** M02 and M03. **Code touchpoints** `game/combat/encounters/`, WaveDirector, terminal encounters, Sector Select, Results and LocalProfile.

1. Author Wide placements for both flanks, spawn approaches, rail, mine and curve boundaries, overlaps and boss openings. Start with one ordinary wave, a heavy overlap and a boss before migrating the remaining campaign and remix routes.
2. Validate field references, required carriers, overlap escapes and accessible boss and salvage targets. Record actual starter travel time from the worst supported entry. Retest Classic original and remix routes for carrier, pickup and salvage reach, boss openings and dodge margins after the ship path changes. Reuse the J02/K02 matched starter setups for a representative hazard choice and formation choice. Compare both responses after straight steering on Classic and authored Wide, including reach to the gap or opening and the remaining wave blocker. A successful clear alone does not establish that both decisions survived. Fix measured layout or timing problems locally; keep event identities and ordinary rewards stable.
3. Capture the selected field with the route and loadout at launch and reuse it for Retry. Expose field selection via briefing and Options for validated routes. Keep unavailable Wide routes labeled in the internal validation list.
4. Migrate existing personal bests to Classic, add per-route Wide bests and retain a common progression and ownership record. Include the field, score and clear in the existing victory publication so a failed save can retry the same outcome.
5. Carry forward the existing fresh-input Retry behavior and extend the launch snapshot to include the field and the selected mastery objective. Verify focus on defeat and that held fire, held confirm and auto-repeat do not launch or fire on a new run. Reuse earlier polish coverage; add field, Options and remap cases rather than rebuilding the shared handling.

**Merge checks.** Complete a representative original route and remix through both fields using starter gear. Test field choice, Retry, migrated Classic best, new Wide best, shared progression, a preserved boss recovery and a failed write retry. Confirm that a field change during Pause is applied only on the next launch. Verify focused Retry with keyboard and mouse, remapped and shared fire/confirm input, held input and release/repress, keeping the exact launch snapshot.

### M05a — Readable visuals, accessible HUD and combat feedback

**Depends on** M01, M03 and M04. **Code touchpoints** HUD containers, theme, cue renderers and audio bus setup. Preserve the existing Hold fire behavior; do not change input capture in this PR.

1. Add 100%, 125%, 150% and 175% UI and HUD scaling. Reflow menu and HUD content for smaller windows. Keep keyboard focus, scroll targets, score, life, primary tier, shield and recovery status reachable or readable.
2. Add larger warning outlines, High Contrast, scenery-only Background Brightness, a decorative Background Motion toggle, and Gameplay Effects Low / Standard for decorative particles and trails. Preserve independent flash and shake preferences and keep necessary signals visible on Low. Move selected warning audio to Warning Signals, with visible shape and position cues when muted.
3. Add a live preview with a representative busy-background rail warning. Keep its geometry fixed while visual settings change; reuse actual cue styling and do not write preferences or affect a sortie during preview.
4. Use resolved contact outcomes to give absorption, reflection and life loss distinct, shape-first feedback. Show a brief life-loss contact marker and an attack label where attribution is reliable. Show compact HUD pickup feedback from the actual applied change, including capped cases. Give Results text states for Pending, Saved and Already owned, tied to the existing save transaction rather than a timer or animation.
5. Surface a short wave-clear hint when only a required encounter condition remains. Read the actual clear gate for cases such as a remaining carrier or unresolved mine. Mark a visible target or hazard without disclosing hidden enemies or future spawns; clear the hint on resolution, wave change or Retry. Do not change clear or combat rules.

**Merge checks.** Check all size choices at the smallest window and a common larger display. At 175% UI scale and with audio muted, verify keyboard navigation, shield and recovery status, and a visible rail escape gap. Compare the preview against the in-game cue. Run representative threat cues in both fields with full and reduced effects, high contrast and warning audio muted. In the busiest existing overlap, verify that the danger and escape gap remain readable above pickup notices, damage flashes, particles and wave hints in the default presentation and with Low effects, Reduced Flash and Reduced Shake. Reduce competing visuals before increasing warning intensity. Check keyboard and mouse access and persistence of these visual and audio preferences on relaunch. Check contact cues under muted audio and Reduced Shake without obscuring live warnings, real and capped pickups at minimum window/maximum scale, and pending versus saved or already owned on successful, failed and retried writes. Verify a final required carrier and an unresolved mine, hidden encounter protection, and hint dismissal on resolution and Retry at maximum UI scale.

### M05b — Primary fire input: Hold and Toggle

**Depends on** M01 and M04; merge after M05a in the build sequence. **Code touchpoints** Controls preference, primary-fire input state and the existing pause/focus/retry boundaries. Reuse the Controls page and the existing fresh-input guard. Do not restyle HUD, warnings or combat feedback.

1. Add Hold or Toggle for primary fire with Hold as the fresh and migrated default. Use the same mapped action for keyboard and mouse. Preserve remap and conflict handling, shield and secondary inputs.
2. Clear the toggle on pause, focus loss, restart and leaving a sortie. A held press, auto-repeat or overlapping confirm binding cannot arm fire or restart inadvertently; wait for fresh input after the transition.
3. Persist the setting through the existing Options path. Reuse existing input prompts and fresh-Retry checks from polish/M04 instead of creating a second input guard.

**Merge checks.** Exercise Hold and Toggle on keyboard and mouse, remap a binding, check press/release and auto-repeat, pause via menu and focus loss, defeat and Retry, sortie exit and cold relaunch. Check overlapping fire/confirm and that active shield and secondary controls remain unchanged. No visual or wave retune.

### M06 — Wide rollout and Windows accessibility candidate

**Depends on** M04, M05a and M05b. **Code touchpoints** the Windows workflow, candidate packaging and verification helpers, rendered smoke scripts and the release run sheet.

1. Verify starter routes for each published campaign and remix layout in Classic and Wide, including dense warnings, required carriers and boss openings after the move to straight steering. Publish Wide availability from that verified list and retain earlier campaign regression results. Rerun all six Phase L mastery routes on Classic after the steering change, and verify mastery on each Wide remix before offering that layout; check the qualifying event and banked outcome, not only the route clear.
2. Exercise the exact packaged build on keyboard and mouse at the smallest supported window and maximum UI scale. Test every display mode, display reversal, a moved or disconnected monitor, recovery after relaunch and settings from both Title and Pause. Verify the smallest-window keyboard and muted-readability checks on the exact build, including the loss-to-Retry loop, pickup-to-saved reward feedback, a last-condition wave hint and actual remapped bindings. Recheck Hold and Toggle reset and fresh input on this combined build.
3. Record presented frame times at 1080p on the reference PC for both playfields plus a higher output sample. When available, run directional usability sessions covering navigation, readable warnings, aiming and recovery. Attach the settings, traces and candidate SHA. Report missing physical captures and human sessions separately; they do not block implementation merges or count as verified release evidence.

**Phase exit.** The verified Windows candidate retains prior saves and Classic records, offers usable display recovery and accessibility controls, proves straight steering and readable warnings, and exposes Wide on verified routes. Record any missing route coverage and current performance results before planning a content rollout.

## Phase N proposal — Derelict Belt

| PR | Depends on | Implementation and evidence |
| --- | --- | --- |
| **N01a** | M06 | Define Grappler tether phases and Salvage Barge escort events as authored Resources. Add matched normal cues and damage geometry for Classic and Wide. Check interrupted and released events, pause and Retry, reachable starter escapes and unchanged prior threats. No jammer wiring or changes to existing intent overlays. |
| **N01b** | N01a | Inventory enemy and boss intent cues, including the new threat fixtures. Classify them as optional prediction, physical tell or essential danger marker. Add shared, spawn-authored jammer presentation with a visible antenna and broken-signal marker. Suppress only optional predictions for the owning enemy and keep or supply a readable equivalent tell. Compare one normal and jammed Rook with identical attack clocks and geometry, then record repeatable normal/jammed cases and exceptions for every eligible cue. No attack, damage, path or geometry changes. |
| **N02** | N01a, N01b | Author four ordinary waves as an internal optional route. Use one threat at a time in the first two beats. Teach the jammer on one familiar Rook after the Graveyard Entry passage, then use tagged variants only after their attack patterns have been taught; keep untagged enemies unchanged. Record the safest route through the final overlap. Verify both fields using keyboard and mouse. Pilot repeatable Belt Crossing endings: least-threatening required survivor, main threat removed early, and a survivor with an active committed hazard. Compare starter gear with one existing kill-order-changing loadout; log the final clear blocker, its duration and remaining pressure. Run the initial cases without a jammer. Repeat one matched setup with a jammed enemy to separate cue comprehension from pacing. Reuse the same clear-blocker evidence fields for any later Split Brood work; no Hive encounter changes in N02. |
| **N03** | N02 | Add Breaker Rig and its exposed winch through the shared terminal encounter contract. Test both salvage outcomes and a same-step winch and core hit on both fields. |
| **N04** | N03 | Register Anchor Shot and the first-clear livery. Fit the launcher and cue across shipped styles. Test arming, first eligible hit, expiry, charge use, repeated reward, and a failed victory save. Keep bests and unlock hints tied to the optional mission. |
| **N05** | N04 | Expose the mission after a banked Dead Colony clear. Verify starter clears and recovery on the exact Windows candidate, then test Anchor Shot in an earlier sector and capture the field and warning settings. Verify normal and jammed coverage for each intent-bearing enemy in the internal fixtures and the authored jammer encounter on the exact candidate. Compare attack clocks and paths, visible windup lead, and essential geometry. Check Classic and Wide, keyboard and mouse starter escapes, muted audio, Low effects, Reduced Flash, and High Contrast. Include a mixed normal/jammed case and pause/Retry. Record whether players can identify what changed and call the attack before it fires when human observations are available. Carry the pilot cases and findings into the run sheet. Recheck any tuned ending from the same setup and record a few full human runs separately where available. Pacing flags point to cases worth reviewing rather than serving as automatic merge failures. Required starter-safe routes, cue readability checks, and exact-build regressions still gate the scoped implementation. Missing human observations remain open. |

## Phase O proposal — Loadout Trials

| PR | Depends on | Implementation and evidence |
| --- | --- | --- |
| **O01** | N05 | Define authored trial IDs and launch snapshots with loaner or owned gear. Scope loaner access to the run, preserve the saved active build, and prove repeatable Retry through a fixture. Own the fixed launch/Retry snapshot and trial-scoped rule selector for the internal comparison, with the current shield as the baseline. Do not implement the one-hit/none behavior here or persist the rule to the active build. |
| **O02** | O01 | Author Hold the Line, Thread the Gap and Return Fire using existing opponents. Specify a winning event and reference input route for each trial, then validate cue visibility and both playable fields. Own the short internal Bullet Hell fixture and the three behaviors (current, one hit, none) using O01's snapshot and selector. Do not add a second launch path. See the comparison checks below. |
| **O03** | O02 | Add trial-specific Results, bests by trial, field and gear category, a Hangar comparison shortcut and cosmetic awards. Test a failed write and retry, relaunch, and that trial equipment access expires on exit. Show the shield rule and survival outcome in the internal comparison, with same-setup Retry and a rule switch; keep prototype results out of production records and rewards. |
| **O04** | O03 | Package the Windows candidate for the agreed authored loadout trials. Verify both gear categories, prior records, display settings and a clean campaign replay. Keep the Bullet Hell shield comparison internal. When human sessions are available, observe whether players understand the loaner trade-offs and take the build into a later sortie; record missing observations separately. |

**Bullet Hell comparison checks.** Use the same fixed loadout, starting state and pattern clock for Current, One hit and None. Include one announced left-to-right gap crossing in all three rules. Use fixed emitters whose schedule cannot be shortened by a reflect; verify that valid reflects still return shots and that the emitted timing and geometry match across rules. Check one-hit consumption on absorption and reflect (including same-step contacts with no second free save), no passive recharge, Retry resetting the rule's starting state, and the standard shield returning unchanged on a campaign launch. Script a reachable no-shield clear on keyboard and mouse in Classic, then validate Wide separately if proposed; check readable overlapping cues with Low effects, Reduced Flash and muted audio. Record survival time, contacts, shield saves and purposeful reflects; classify crossing outcomes as reached the gap, moved late and used the shield, or took the hit without crossing. Test optional score pickups and a flipped or jammed finale only as separate follow-ups. Compare player decisions with trial order rotated where sessions are available. Keep a fixed shield pickup as a follow-up only if the no-shield result warrants it. Human observations inform the public trial and shield decision; they do not block unrelated implementation merges. Public launch, wider rollout, random drops and campaign shield changes are out of scope until reviewed.

After the Phase M candidate, use the measured cost of authoring both playfields and the usability of the new Options to settle the work already proposed for N and O: mission size, trial count and performance coverage. Trim or defer what the evidence does not support. Do not add a phase or new feature. Keep fixes and release verification separate from the feature freeze, and report release readiness separately from the end of implementation.
