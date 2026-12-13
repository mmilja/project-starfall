# Project Starfall — Phases M–O design

Planning draft · 7 December 2026

**Phase M is an Options and game-feel pass: reliable display modes, tighter straight-line steering and clearer combat.** It also adds a wider playfield where the encounters have been verified. Phase N uses the larger field in an optional mission. Phase O gives players short trials for comparing builds. **Phase O is the end of the current roadmap.** Freeze new feature and phase ideas beyond O. After M, use the candidate evidence to turn the existing N and O proposals into bounded designs, not to add more content. Bug fixes, polish and release verification for the agreed scope can continue.

The current game uses a 720 × 960 logical canvas, a 540 × 720 initial window, preserved aspect ratio and a shallow curved steering path. Its Settings already includes input remapping, reduced flash and shake, and Music and Effects volume. Phase M builds on those behaviors and on the campaign, remix and hangar contracts in the earlier plans. [Verified repository baseline](https://github.com/mmilja/project-starfall/commit/890eb0684cfbfefe8ca8cf4a01f0acd474d87b68)

## Phase M — Options and game feel

### What the player should experience

- **Steering feels precise at the current speed.** When the player lets go or reverses on keyboard, the ship stops or changes direction without coasting. A small mouse correction near either edge moves the ship predictably, with no sudden jump or sideways aim. Compare the old and new steering in the same scene, on the same field, with the same gear. Keep the existing speed if the new path already feels tighter.
- **The next safe move is readable in a crowded fight.** With sound muted in the busiest existing overlap, the player should see where the danger is and where the safe gap is while there is still time to move. The warning and gap take priority over particles, damage flashes, pickup notices and wave hints. If the scene is hard to read, quiet the competing visuals before making the warning brighter or louder. Check Standard and Low effects with Reduced Flash and Reduced Shake enabled as well as the default presentation.
- **Changing an option never leaves the player guessing.** Options shows what is active, what still needs confirmation and what takes effect next sortie. If a display change fails, the player lands in a usable view with their readability settings intact. If they opened Options from Pause, combat stays paused until they choose Resume.

### Options layout

Current Build Polish owns the return-focus and pause fix on the existing Settings screen. The shared Options screen keeps that behavior and reuses the opener/focus path instead of adding a second fix. Reuse the earlier fresh-input Retry behavior when adding a playfield or remapping a binding.

Use the same Options screen from Title and Pause. Organize it as **Display**, **Playfield**, **Controls**, **Accessibility** and **Audio**. Each page has a clear focus order, a per-page Restore Defaults action and a return path that keeps focus on its opener. Show which changes are pending and whether they apply immediately or at the next launch. Use scrollable panels with readable labels at the smallest supported window.

| Area | Choices and behavior |
| --- | --- |
| Window mode | **Windowed** supports presets and drag resizing. **Borderless Fullscreen** (windowed fullscreen) fills the selected monitor at its desktop resolution. **Fullscreen** offers only modes the selected display supports. |
| Display and resolution | Pick the display and a supported resolution or window size. Borderless does not offer a separate resolution selection; show the effective desktop resolution. Godot 4.7.2's portable DisplayServer API reports the current desktop resolution but has no hardware video-mode catalog or native mode-switch API. Fullscreen therefore exposes that verified desktop resolution only, using the exclusive fullscreen window mode; no fake or unsupported resolution is listed. Proposed landscape presets are 1280 × 720, 1600 × 900, 1920 × 1080, 2560 × 1440 and 3840 × 2160. Also offer portrait windows such as 540 × 720, 720 × 960 and 900 × 1200 when they fit. Show the effective size after applying. |
| Frame pacing | VSync toggle and a frame-limit choice of 30, 60, 120 or Unlimited. Preserve the existing default behavior on upgrade. Frame pacing leaves gameplay timing fixed. |
| Playfield | **Classic** 720 × 960 and **Wide** 864 × 960. Select for the next sortie in Options or at the briefing. Show the selected field on briefing and Results. |
| Readability | UI and HUD scale at 100%, 125%, 150% and 175%, plus larger warning outlines, a High Contrast palette and Background Brightness. Brightness dims scenery only, not the ship, HUD, projectiles or warnings. Essential warnings combine shape, position and color. |
| Motion and comfort | Keep Reduced Flash and Reduced Shake. Add a Background Motion toggle and **Gameplay Effects: Low / Standard** for decorative particles and trails. Standard preserves the existing presentation; Low does not remove essential tells or change gameplay. Reduced Flash and Reduced Shake remain independent, and cues that used flashing keep a steady alternative. |
| Controls | Retain keyboard and mouse remapping with visible conflict and reset behavior. Add **Hold** and **Toggle** for primary fire and clear the toggle on pause, focus loss, restart and sortie exit. Retain the active shield and secondary inputs. |
| Audio | Retain Music and Effects volume and add a separate Warning Signals control for selected rail, ambush and boss cues. Each essential signal has a visual equivalent. |

Preserve the playfield’s proportions as the window changes. Fit the full usable rectangle and use the remaining space as margins. Map mouse input through that same rectangle so aiming remains predictable under resizing, maximization and display moves. Ship only resolutions the selected screen and mode can use. In windowed mode filter against the work area, including room for window controls.

Show **Keep Display Settings** and **Revert** for 15 seconds after a risky display change. Start with Revert focused and support keyboard, mouse and Escape. Persist only after the player keeps the change. On timeout, failed save or monitor disconnect, restore the last valid display mode or a safe window the connected display can fit. Preserve the saved accessibility choices during display recovery. From Pause, changing options leaves the sortie paused until Resume.

### Visual preview

Use the same rail warning over the same busy scenery to preview brightness, motion, warning outlines, contrast and decorative effects. Show the safe gap and the unchanged gameplay geometry as settings change, without launching a sortie or writing a profile on preview.

### Straight steering and a wider playfield

Resolution is the size of the game window or display mode. **Wide changes the actual space where the Vanguard can move and where encounters take place.** The proposed 864 × 960 field adds 72 logical units per side over Classic and keeps the existing height. Begin with the existing ship and projectile sizes, edge clearance and lateral speed as the reference. Record the resulting time to cross the wider field. Use measured dodge reach and aiming to tune spawn positions and warning windows only where necessary.

Use the existing Flat path for live campaign and remix sorties on both fields. The Vanguard travels horizontally at a fixed height and aims straight up at either flank. Keep Classic's 0.55-second starter center-to-flank time and the Engine Accelerator tradeoff for the first pass. Do not add drift or acceleration. Keyboard movement should start, stop and reverse on the next physics step; mouse tracking should not teleport the ship or reuse a stale target after keyboard steering, pause or focus loss. Retain curved player paths in internal comparison fixtures and leave authored enemy projectile curves intact.

| System | Design rule |
| --- | --- |
| World bounds | Use one playfield definition for input mapping, flight path, spawn bounds, projectile expiry, drawing, and edge markers. Keep two explicit presets. Capture the selected preset at launch and keep it through Retry. |
| Encounter layout | Keep Classic layouts and timings unless a measured problem from the new ship height or aim requires a targeted correction. Author Wide placements for formations, flanks, rail and mine boundaries, curve landings and boss openings. Keep announced lanes attached to the exact geometry used for damage. |
| Reachability | Measure time to reach the intended safe area from the worst supported starting position at starter speed. Check aim access to a stationary carrier, every exposed boss part and required salvage. Validate paths and cue lead times for the chosen field. |
| Campaign and records | Both playfields use normal progression and equipment unlock rules. Preserve existing route scores as Classic records and track Wide personal bests per route. Store the field in the captured result and label it in the briefing and Results. |
| Rollout | Classic is the initial default and upgrade fallback. Offer Wide on routes with recorded validation. The release target is coverage of the full campaign and all shipped remixes. |

Use a steering and aiming fixture first, then test a representative ordinary wave, a heavy lane overlap and a boss with edge openings. Compare keyboard and mouse at the center and both flanks on each field. In the full validation pass, test both field profiles with starter gear and add rendered checks for the densest wave and terminal warnings. Rerun the six Phase L mastery routes on Classic after the steering change; also verify mastery on each Wide remix before offering that layout.

### Combat feedback and retry

Treat readability and primary-fire input as separate changes. UI scaling, cue styling, pickup/damage feedback and wave-clear hints must work with the existing Hold default before Toggle is added. Toggle gets its own change so control behavior can be revised independently of the visual work. The packaged candidate checks both together.

- **Explain what connected.** Shield absorption, a successful reflect and a lost life get distinct short cues. On life loss, mark where the contact happened and identify the attack when the game can attribute it reliably. The cue remains readable with audio and shake off, and never covers the next live warning.
- **Retry without friction.** Put Retry in focus on defeat and reuse the captured route, playfield and loadout. Require a fresh press after defeat: a held shot or button repeat must not launch or fire for the player.
- **Show what changed and what was saved.** Put a short pickup confirmation beside the HUD when it takes effect, such as “Primary Tier 2” or “Shield refilled.” Don't imply an increase when already capped. On Results, label Pending, Saved and Already owned in text, not color alone. A failed write stays Pending and offers Save Retry; only a successful write shows Saved.

### Wave endings

Keep a little pressure on the player while a wave is still live. The last required enemy or hazard should still demand a choice: close in before a carrier fires, cross a lane while the gap is open, or let a committed hazard finish from a safe position. Keep a readable escape and allow brief breathing room once the wave ends. Pressure does not mean constant fire.

When checking existing encounters, play the last few seconds at starter speed with keyboard and mouse. If all that remains is chasing a harmless enemy, use existing placement, movement or attack timing to make the final beat matter, or let the wave end when its existing objective is done. A hint explains a meaningful blocker; it does not fix a dull chase. The hint itself never changes wave-clear logic. Do not add a cleanup timer, new enemy behavior or another wave for this pass.

Carry forward the paired J and K starter setups when moving to Flat steering. An encounter that is still beatable can nevertheless lose its good decision if a Guard opening is no longer reachable or a rail gap only works from one position. On Wide, preserve the two responses by moving the authored positions where needed, rather than stretching every timing window. Keep mastery tied to the same committed actions, with no change to ordinary clears or rewards.

### In-context help

- **Explain what is holding up a wave.** When a meaningful required encounter condition remains and the next action is unclear, show a compact hint from the same state that gates the wave clear, such as “Required carrier still active” or “Mine still active.” Mark the relevant object or hazard only when doing so would not reveal a hidden encounter early. Clear the hint when the condition resolves or the player retries. Keep it subordinate to live warnings.
- **Show the player's bindings.** Briefings, Pause and tutorial prompts use the current keyboard or mouse bindings, not hardcoded defaults. Update the labels after remap, reset and relaunch. If an action is unbound, say so plainly instead of displaying an obsolete key.

### Accessibility and release evidence

- Every screen and the display confirmation can be operated with keyboard alone. Show focus clearly and make Apply, Revert, reset and back predictable.
- At the smallest supported window with 175% UI scale and sound muted, players can navigate Options, read the shield and spot the safe gap in the example rail warning. Settings and the HUD remain readable and actionable. Let settings scroll and keep essential HUD information in view, including warning and recovery state.
- Compare full and reduced effects and high contrast with warning audio muted. Check representative rail, mine, ambush, linked-fire, curve and boss cues, using whichever of these have shipped by Phase L.
- Confirm saved preferences, warning volume and control choices on relaunch. Check old saves, a display disconnect, an invalid resolution and a failed settings write. Toggle Fire stays off after pause, focus loss, retry and exit.
- Run the current Windows reference-PC benchmark at 1080p on both fields and sample a higher supported output resolution. Report active frame times and usability separately. Recheck that the original route progression and old scores survive.

## Phase N proposal — Derelict Belt

Build one optional mission around the wider field. **Derelict Belt** opens from a banked Dead Colony clear and has its own briefing, best and recovery. Starting scope is four waves and one boss. Use Classic and Wide with authored layouts and starter-gear routes on each.

| Beat | Encounter idea |
| --- | --- |
| 1 · Graveyard Entry | Teach a marked debris passage with a visible gap and room to reposition. Once the passage clears, teach the jammer with one familiar Rook on its own. |
| 2 · Salvage Wake | A **Grappler** sweeps a short tether between two anchored points. An exposed anchor gives players an early way to open the route. |
| 3 · Broken Escort | A **Salvage Barge** sheds two visible escort pods in timed order. Show each release before the escort can fire. |
| 4 · Belt Crossing | Combine one tether with one staggered escort entry, with a measured starter escape. |
| 5 · Breaker Rig | A reclamation boss alternates an announced tether sweep with a core opening. Its exposed winch can be removed or preserved for salvage. |

### Signal jamming and enemy intent

Keep new encounter behavior and jamming in separate changes. Grappler and Salvage Barge first get their normal readable cues and authored behavior. The jammer then changes only how eligible intent is presented. A player should be able to compare a normal and jammed version of the same pattern without a change in timing or geometry.

Give every enemy that displays attack intent a consistent jammed presentation for later encounters. Teach each behavior with its normal overlay first. A ship with a visible jammer antenna can then suppress its own projected prediction, such as a future firing lane. The antenna silhouette and a small broken-signal icon explain why the overlay is missing; use a steady version with Reduced Flash. Start with one familiar Rook alone after the debris passage is clear. Its barrel charge remains visible before it shoots. The Rook is the teaching example, not the only eligible enemy. Review the cue inventory and the standard-versus-jammed Rook before broadening fixture coverage.

Keep the physical windup or other visible source cue for every jammed attack. Preserve essential danger boundaries, safe gaps, unblockable indicators and cues that explain whether an attack is still interruptible or already committed. This includes rails, mines, tether sweeps and boss attacks where a readable boundary is needed to dodge. If the projection is the only readable tell, keep it until an equivalent tell is verified. For each enemy, name what the jammer hides and what remains. Cues must work with sound off and without relying on color alone.

Enable jamming per authored enemy in later encounters, not globally by level. Normal enemies in the same wave keep their overlays. Jamming changes presentation only: no faster shots, new hitboxes or shortened reaction windows. No targetable antenna or formation-wide jamming in this pass.

### Wave-ending replay pilot

The Belt Crossing replay owns the Derelict Belt pacing comparison. Reuse the same evidence fields for any later Split Brood change (what still holds the clear, for how long, and whether it is still dangerous). Don't couple a new enemy's pacing check to changes in the existing Hive formation.

Start with Belt Crossing, where a tether and escort overlap. Use an internal fixture or repeatable scripted inputs to recreate three endings: the least threatening required enemy is last, the main threat dies early, and a required enemy survives with a committed hazard still active. Compare starter gear with one existing loadout that changes kill order. Run the first comparisons without jamming to isolate pacing. Then repeat one matched ending with jamming to see whether the remaining threat is still understood. These are test scenarios, not a player-facing mode.

Record which enemy or hazard still blocks the wave clear, how long it has been the only blocker, and whether it or a remaining hazard can still threaten the ship. Flag extended stretches where there is nothing to do but wait or chase. A brief lull is fine; a flag is a prompt to inspect the ending, not an automatic failure or proof that a wave is boring.

Replay flagged endings from the same setup. Look for an actual decision: move, change aim or time an approach, with an escape the player can read. Tune existing encounter placement or timing, then rerun the same case. Use a few full runs to catch endings the fixtures miss; keep human observations separate from scripted evidence.

Propose one **Anchor Shot** secondary earned by preserving the winch. It sets a short marked line ahead of the ship that arms briefly and hits the first eligible enemy or boss part to cross it. Spend one charge even if the line expires unused. This favors predicting an enemy’s route and gives up immediate burst. Use a visible fitted launcher and award one compatible livery on the first banked mission clear. Reuse normal victory, replay and save behavior.

## Phase O proposal — Loadout Trials

Add three short authored scenarios that let players compare equipment through play. Use existing enemies and compact runs with a fixed objective and an immediate retry. Each trial presents its loaner build and an owned-build option. Loaner gear is scoped to the run, with clear labels at briefing and Results. Keep personal bests by trial, playfield and loaner or owned category.

| Trial | What it teaches |
| --- | --- |
| **Hold the Line** | Compare sustained primary aim with broader coverage against a Mender and a staggered formation. |
| **Thread the Gap** | Use an interception or mobility-oriented build while a marked mine and side volley create a timed escape. |
| **Return Fire** | Compare standard and aimed reflection by returning a marked curved bolt during an exposed target window. |

Show the key outcome at Results and give a direct route to retry or compare the corresponding owned builds in the hangar. Bank cosmetic recognition for trial milestones. Use Phase N feedback to set the final trial set, measure whether players understand each trade-off and observe whether they take the build back into a campaign or remix.

### Bullet Hell shield comparison

Use the same trial launch and Retry snapshot for the comparison instead of creating a second trial path. The launch work owns the fixed loadout and rule identifier; the fixture work owns the three actual shield behaviors and their shared pattern. The separate gameplay follow-up can refer to this comparison but does not build its own.

Alongside the three loadout trials, propose an optional, short survival challenge using existing projectile patterns. Start with one authored sequence, roughly a minute: teach the gaps separately, combine two familiar patterns with one announced change in the safe gap from left to right, then give the player a short recovery beat. A starter ship must be able to finish without a shield on keyboard and mouse. Keep the existing warning and reduced-effects rules; dense fire should reward reading gaps, not guessing where a hit came from.

Use a fixed loaner and repeat the same authored pattern, starting position and playfield. Start with Classic; check Wide separately before offering it. Compare three trial-only rules:

| Shield rule | What changes |
| --- | --- |
| **Current** | The usual battery, recharge, absorption and timed reflect. |
| **One hit** | The first valid absorption or reflect spends the charge. The shield visibly breaks and does not recharge during the wave. A successful reflect still returns the shot. |
| **None** | No shield or reflect. Survive through positioning and dodging. |

Label the rule before launch and on Results. Retry repeats the same setup; a separate comparison choice changes only the shield rule. Keep pattern order fixed and vary which shield rule testers try first so practice does not favor the last one. Keep the emitters on the same schedule even if a shot is reflected; the reflect still resolves, but it does not shorten the comparison barrage. Record survival time, contacts, shield saves and deliberate reflects. At the crossing, distinguish reaching the next gap in time, spending the shield after moving late, and tanking the hit without crossing. Leave optional score pickups and flipped or jammed finales for separate follow-up tests, one at a time. Use scripted runs to verify fairness and consistent behavior; judge fun and dependence in human play.

If no shield feels better but a few moments would benefit from a recovery choice, compare it against one visible shield pickup at a fixed spot and time. Test whether reaching it is an interesting risk before considering random drops. Do not mix the pickup into the first comparison. Do not change the campaign shield or its fittings, progression, or reflect objectives. Decide after the comparison whether a public Bullet Hell trial is worth shipping and which one shield rule it should use.

## Parked exploration: authored wave variants

**Status: outside the current roadmap.** Revisit only after base gameplay is in place and repeat play still feels predictable. This proposal has no phase, PR ID, dates or implementation approval. Do not mix it into the Phase N pacing comparison or the Phase O shield comparison.

Start with one existing wave that already asks an interesting question. Keep the current authored wave as the baseline and sketch two or three authored alternatives that each change one element, such as the flank an escort enters from or the order of two known entries. Keep the essential tell and reachable escape, its required carrier and recovery, its mastery target and opportunity, and compatible enemy and hazard timing intact. Change a pairing only after isolated variants have proved readable; don’t assemble enemies or hazards freely from a pool.

If this is approved later, prototype selection in an internal replay fixture with a recorded seed and variant ID. Capture the selected variant at launch, use the exact setup on Retry, retain the baseline as a fallback, and check each allowed layout individually before combining variants. Compare baseline and alternatives with the same starter gear and input. Ask whether players make different sensible decisions and want another run, rather than whether they merely notice a difference. Drop any variant that makes a warning ambiguous, removes counterplay, creates harmless cleanup, or makes scores or rewards depend on an unreviewed lucky draw. No public shuffle, new progression or balance change is assumed.
