# Shooter Design Lessons for Starfall

**Decision draft · 10 December 2026 · Not approved for implementation**

This proposal compares the four numbered Star Defender games, Strayfire on Windows, and Retro Force on PlayStation. It turns their useful differences into three small Starfall experiments. It does not amend the current implementation plans, add a phase or PR, or authorize a build. Phase O remains the roadmap endpoint. The original campaign shield, authored warning rules, existing rewards, and planned N and O comparisons stay as they are.

**Recommendation for the next review:** consider the Dead Colony timing comparison first. Consider escort withdrawal only if the baseline confirms a meaningful cleanup problem. Run the weapon comparison on the current Hive Remix before proposing any tuning.

| Candidate | Question | Smallest change worth considering |
| --- | --- | --- |
| A. Furnace Approach | Does killing the opener quickly earn an advantage or a wait? | Move the existing rail and Wraith beat earlier together in one wave. |
| B. Split Brood | Does stopping a linked volley end the threat, or just start cleanup? | Let the defeated coordinator’s eligible escorts visibly withdraw in this one encounter. |
| C. Cut the Link | Does a different primary weapon make a different sensible decision attractive? | Compare three existing primary choices on the same wave before changing anything. |

[Jump to the concrete mechanics and design decisions](#7-mechanics-and-design-decisions-for-review).

## 1. Shooter comparisons

The best-supported comparison is between Awem’s four numbered games and named editions. PC footage and screenshots show a particular build; later Mac and mobile versions are useful corroboration, not a basis for a universal removal claim. Awem’s [studio retrospective](https://awem.com/en/history) identifies 2 as its breakthrough. It does not say why individual mechanics were added or cut. The judgments below are design readings, not inferred developer testimony or proof that later games were more fun for every player.

### Star Defender 1: the foundation

The original uses mouse steering on the bottom line, a primary shot and rockets when stocked. Up to five power levels tie survival and firepower together; a hit removes one level. Enemy waves culminate in bosses. One archived Windows playthrough records passwords between stages. [Original shareware description](https://software.ivertech.com/software/3172/star-defender) · [Recorded PC campaign](https://www.youtube.com/watch?v=S6_2OM2ylGc)

- **What worked:** one steering axis and two fire inputs kept the distinction between movement and firing easy to understand. One pickup could make its value immediately felt, and one meter explained a lot.
- **What the same simplicity cost:** a damaging mistake also weakened the player’s ability to clear the next wave. Recovery could become harder precisely when the player needed it most. Passwords worked as a return mechanism but put a task outside the moment-to-moment game.
- **Keep for Starfall:** direct movement, visible reward feedback and a useful starter build. Keep lives, permanent equipment and temporary upgrades distinct rather than importing a single health-and-firepower meter.

### Star Defender 2: the strongest step forward

Two retained bottom-line mouse steering and the primary-plus-secondary split. Its PC materials emphasize enemies with different behaviors, attacks and lifetimes, plus distinct missions and bosses. Screens from the Windows game show a level selector, moving strike formations and hardened stationary turrets. The wider pickup and missile choices give the player additional ways to answer them. [Awem’s PC shareware description](https://software.ivertech.com/software/3175/star-defender-ii) · [Windows screens](https://www.mobygames.com/game/32096/star-defender-ii/screenshots/) · [PC edition listing](https://www.gamefools.com/pc-games/star-defender-2.html)

- **What improved:** learn the controls once, then use them differently. Tracking a formation and finding time to deal with a fixed turret are different problems even if the player only moves left and right.
- **What it displaced:** the documented selector reduces the need to use the original’s password method to return to a point in the game. That is a useful quality-of-life change. It does not prove that every release removed every password option. The richer pickup set also dilutes the original’s very legible power loop. Bigger saves can sometimes replace an encounter decision rather than make it richer. The materials do not establish that the sequel eliminated hit-related firepower loss.
- **Why I prefer it to 1:** it gets more distinct decisions out of nearly the same controls. The number of waves is not the reason.
- **Keep for Starfall:** each formation should ask for a different action; each scheduled enemy should have a purpose, including what happens if the player acts early.

### Star Defender 3: the best reference for sidegrades

Three retained missiles while promoting progressive bonuses and a much wider set of secondary tools: mines, lasers, homing options, the Infector and others. The recorded Windows Infector example shows the useful difference: how enemies are grouped matters, not just how much damage a weapon does. Boss-target markings are another useful example of making the next decision visible amid a busier screen. [Awem’s announcement](https://www.gamespress.com/Awem-studio-launches-Star-Defender-3-HD-App-for-iPad) · [Windows Infector capture](https://www.mobygames.com/game/32824/star-defender-iii/screenshots/windows/282985/) · [Windows boss marking](https://www.mobygames.com/game/32824/star-defender-iii/screenshots/windows/282964/)

- **What improved:** some weapons change target order or the position from which the player wants to shoot. There is a reason to try a different tool on the same formation.
- **What was de-emphasized:** 2’s simpler missile-centered decision space. Missiles stayed; the added options made it harder to judge how much a good run was skill versus access to a strong pickup. Exact one-for-one removals from the PC sequel are not established here.
- **What not to borrow:** using a bigger pool of random high-impact pickups to make predictable waves feel different. Keep a deterministic starter solution and use sidegrades to change preferences, not requirements.
- **Version caveat:** the [documented PC run](https://www.youtube.com/watch?v=1FQXO8rP5gg) shows seven missions, while Awem’s iPad announcement and a [PC distributor listing](https://www.gamefools.com/pc-games/star-defender-3.html) describe eight. The sources differ; they do not justify calling a mission either added or cut without identifying the build.

### Star Defender 4: refinement and replacements

Four puts unusual attack behavior up front and advertises a partly refreshed arsenal, including the saw, flamethrower, acid bomb and cutter. It explicitly retains recognizable options such as the Infector, homing laser and barriers. Three’s Lightning and Nuclear Bomb appear in the earlier materials but not in Four’s advertised carry-over list. Those are sensible replacement candidates to verify, not a confirmed complete list of cuts or proof of the design team’s motive. [Awem’s Star Defender 4 description](https://www.kongregate.com/en/games/awem/star-defender-4) · [Lightning in the Windows version of 3](https://www.mobygames.com/game/32824/star-defender-iii/screenshots/windows/282980/) · [Star Defender 4 PC recording](https://www.youtube.com/watch?v=RtVz7PLW_eA)

- **What likely adds value:** a new pattern that changes the safe space or a weapon that changes how the player uses a formation. Recognizable carry-overs reduce how much the player has to relearn.
- **Where value can be lost:** replacing a distinctive tool with one that does the same job from the same position is novelty without depth. Replacing a broad rescue tool with a more positional one could improve decision-making but also reduce recovery from a bad setup. Do not call either trade good without comparing actual placement, use and counterplay.
- **Keep for Starfall:** protect the clearest option for each job. Avoid copying an arsenal or assuming a new hazard is valuable because its animation or name is different.

### Strayfire: defense as an active decision

**Reference:** Gradient Studios’ Windows shooter, released in 2002. Kurt Miller’s December 2001 beta announcement is a development reference, not the release build. The contemporary Japanese PC demo report describes the original vertical shooter’s recovery and shield behavior, including the dedicated shield control and score attack. [Developer’s beta note](https://www.flipcode.com/archives/12-14-2001.shtml) · [Contemporary v1.0 hands-on](https://www.4gamer.net/patch/demo/data/strayfire.html) · [Recorded Windows gameplay](https://www.youtube.com/watch?v=Aeyrhr3U5qs)

- **What works:** Shield use trades a reserve that recovers when not in use for an immediate advantage. It deals with incoming fire and can turn dangerous proximity into an offensive opportunity through contact. The player can prepare for a dangerous beat, spend the reserve deliberately, then make room to recover. Some sections demand obstacle navigation, not just better aim. That is meaningful variety using the existing controls. The compact campaign and separate score attack give a player reasons to revisit familiar material without assuming more stages are the only answer. [Contemporary demo report](https://www.4gamer.net/patch/demo/data/strayfire.html) · [Hands-on account of obstacles and campaign size](https://homeoftheunderdogs.net/game.php?id=3483)
- **What I would not borrow:** The contemporary tester found the ship hard to thread through tight spaces and described situations where timing the shield mattered because dodging alone was not a reliable answer. That can suit a game that teaches shield timing. It would be a bad fit for a Starfall run or comparison that promises a viable no-shield route. A shield that permits contact attacks can also turn a deliberate risk into the fastest routine answer if the reserve is too generous. That second point is a Starfall design risk, not a measured flaw in Strayfire. Preserve readable player contact geometry and avoid letting bright hit or shield effects obscure the next escape. [Contemporary demo report](https://www.4gamer.net/patch/demo/data/strayfire.html)
- **What to transfer:** Give defense a clear opportunity cost rather than importing shield ramming, regenerating hull health or unavoidable attacks. Starfall already has absorption, timed reflection and deliberate dodge routes. In the existing Phase O comparison, distinguish choosing a gap early, spending the shield to cover a late move, and taking a hit without moving. A deliberate reflect can have value without bypassing the pattern or collapsing the no-shield route. Read Gate Rim and Anchor Bridge as useful navigation-first equivalents; neither needs a new obstacle mechanic. Existing shield rules and the trial variants stay unchanged.
- **Production lesson:** In his postmortem, Miller credits practical authoring tools and building against representative hardware. He also says hard-coding encounter logic made enemy, weapon and sequence changes harder than they needed to be. Favor Starfall’s existing authored encounter data for one-wave experiments. This is a reason to use the current tools well, not to commission an editor, scripting layer or broad rewrite. [Developer postmortem](https://flipcode.com/archives/Strayfire_Writing_A_Simple_Game.shtml)

### Retro Force: give each stage a different positional problem

**Reference:** Psygnosis’ original European PlayStation release, March 1999. The box advertises four selectable pilots and varied settings. The published review documents vertical sections, camera shifts, switchable laser and bomb options, and altitude changes that let the player attack ground targets in different ways. The November 1998 demo differs in level layout from retail and is not the reference for the shipped routes. [Retail packaging and controls](https://psxdatacenter.com/games/P/R/SLES-01661.html) · [Hands-on PlayStation review](https://www.maniac.de/tests/retro-force-im-klassik-test-ps/) · [Recorded retail campaign](https://www.youtube.com/watch?v=_fTzHpXWFWI) · [Demo build notes](https://hiddenpalace.org/Retro_Force_(Nov_12,_1998_demo))

- **What works:** Air and ground targets make target access part of the decision. At times the player can use altitude or the type of fire to engage a ground target, rather than shooting every enemy from the same comfortable position. Changing terrain, target planes and transforming bosses can make a level feel distinct when they actually change where the player wants to be or which target matters. The useful idea is changing the reach of a shot, not necessarily introducing a third axis. [Hands-on PlayStation review](https://www.maniac.de/tests/retro-force-im-klassik-test-ps/)
- **What I would not borrow:** Moving or zooming the camera makes the action look different, but may also shift the view right when the player needs to judge a gap. Additional controls for altitude, weapon range and fire type are only valuable if the payoff is visible. Four named pilots establish personality, but the available materials do not settle how large their mechanical differences are. I would not count a choice of ship as gameplay variety unless it changes a sensible response. Those are design judgments for Starfall, not universal claims about Retro Force’s reception. [Retail presentation and controls](https://psxdatacenter.com/games/P/R/SLES-01661.html) · [Hands-on PlayStation review](https://www.maniac.de/tests/retro-force-im-klassik-test-ps/)
- **What to transfer:** Keep a stable camera, explicit collision lanes and Flat steering. Use existing target placements and opening windows to create the same kind of positional decision. Furnace Approach should move you toward a known gap while the Wraith gives you a reason to pick a side. Cut the Link should give a wide fan and a precise beam different good places to stand, without requiring an altitude control. On bosses, treat the Veil Frigate as the useful analogue: disabling a part can change the next beat, rather than just changing the sprite or making the same clock quieter. Do not copy camera mode shifts, new pilot kits or collectible systems.

### What these references change in the review

| Reference | Ask this about the existing Starfall candidates | Resist this shortcut |
| --- | --- | --- |
| Star Defender 2 | Do successive waves ask for different actions even with starter gear? | More waves or bigger formations with the same answer. |
| Star Defender 3 | Does changing a primary change target order or positioning? | A larger catalog of replacements that all win the same way. |
| Strayfire | Does defensive timing reward a deliberate choice without making a dodge impossible? | Mandatory shield use, automatic contact damage or effects that hide the route. |
| Retro Force | Does the next setup change which target is reachable or which position is safe? | Camera movement or a new control layer that only makes the same fight harder to read. |

These references sharpen how to evaluate the three candidates below. They do not add a candidate or change the current Phase N/O scope, the wave-variant parking decision, or implementation order.

## 2. Starfall baseline and design rules

The [Starfall Gameplay Audit](https://github.com/mmilja/project-starfall/blob/79de7338fd130c8031ed6a3b6b0c43c417d67bae/docs/prototype/Starfall-Gameplay-Audit.md) traces the existing campaign, two shipped remixes and their bosses. It flags scheduled gaps, surviving formation members and hazard clocks that can outlast an interruption. This proposal starts at that same established baseline: authored behavior, not measured fun or idle time.

1. **Keep the good pause.** Breathing space after a resolved fight is useful. Waiting for an unannounced entry or clearing an inert survivor is a different problem.
2. **Make early, smart play pay in time or position.** Never add a hidden wait because a player interrupted the encounter well. Never remove an attack already committed simply because its owner died.
3. **Keep at least two readable answers in the comparison.** Players should be able to describe why either worked; the same answer need not be optimal for every loadout.
4. **Preserve the learning curve.** Change timing or a formation’s ending before adding behaviors, rewards or effects. Keep warnings reliable and the route solvable with starter gear.

## 3. Candidate A: Furnace Approach timing

**Baseline.** In Dead Colony’s Furnace Approach, the patrol Rook enters at 0 s, the rail warns at 21.5 s, and the Wraith enters at 24.0 s. The rail uses a 4.0 s warning followed by 0.8 s of activity. A fast Rook kill cannot bring those authored entries forward. That establishes a potential gap, not its observed duration. [Encounter resource](https://github.com/mmilja/project-starfall/blob/79de7338fd130c8031ed6a3b6b0c43c417d67bae/game/combat/encounters/dead_colony.tres)

**Proposed player experience.** Kill the Rook early and you have a positional head start for the rail, not a longer quiet wait. Leave the Rook alive and you can still read the warned crossing and survive the Wraith pass. The Wraith remains part of the closing movement problem.

**Future prototype, only if approved:**

| Version | Rail warning starts | Wraith enters | Rail becomes active |
| --- | ---: | ---: | ---: |
| Baseline | 21.5 s | 24.0 s | 25.5 s |
| Earlier candidate | 17.5 s | 20.0 s | 21.5 s |
| Earlier candidate, only if needed | 13.5 s | 16.0 s | 17.5 s |

These offsets are starting hypotheses, not accepted tuning. Keep the 2.5 s spacing between warning start and Wraith entry. Keep the Rook’s entry and route, rail lead and duration, lane geometry and escape, Wraith path, reward, enemies, and Sentinel handoff. No kill-triggered spawn, new timer, extra enemy, global pacing rule or change to the original clear logic.

**Comparison.** Start each run from the same setup. On keyboard and mouse with starter gear, compare early Rook removal with a later or no early kill. Record Rook defeat/exit, last consequential pressure, rail warning and activation, Wraith entry, chosen safe lane, contact, final blocker and wave transition. Include a slower starter route after an early positioning mistake; an earlier hazard cannot assume a clean opener. Check the warned corridor in normal and low effects. Later preserve the same answer on Flat/Wide if that layout is offered; do not make current controls wait on M to evaluate the baseline.

**Decision.** Prefer the smallest earlier shift that measurably reduces quiet time on a fast kill without collapsing a safe lane or forcing a particular target order. If the Rook already supplies pressure for most of the interval, or shifting the beat makes the slow route unfair, keep the baseline. Do not apply a blanket time cut to the other four late-entry waves without separate comparisons.

## 4. Candidate B: Split Brood withdrawal

**Baseline.** The Hive’s Split Brood brings in one three-ship formation immediately and another at 3 s. The escorts are holding targets, not naturally departing flyers. The existing group resolver stops future linked shots when the coordinator is absent, but surviving enemies can still keep the wave open. One group ending must not cancel the other. [Hive encounter](https://github.com/mmilja/project-starfall/blob/79de7338fd130c8031ed6a3b6b0c43c417d67bae/game/combat/encounters/hive.tres) · [Group and clear rules](https://github.com/mmilja/project-starfall/blob/79de7338fd130c8031ed6a3b6b0c43c417d67bae/game/combat/wave_director.gd)

**Proposed player experience.** Stop a coordinator and see its remaining escorts break away. You can take a parting shot if useful; you never need to pursue them to finish. Leave the coordinator alive and you can dodge the announced fire in order and fight the formation normally.

**Future prototype, only if approved:**

- Author the behavior on the two Split Brood groups only. Trigger at confirmed coordinator defeat, once per group. Do not treat a missing, not-yet-spawned, or unrelated target as a defeat. Ignore already dead or departed escorts; the other formation stays on its existing clock.
- For eligible live escorts, begin a short visible withdrawal toward their authored side from their current position. Start the prototype around 1–1.5 s as a review window, not a final spec. Release each escort on exit. Do not require chase, fade on top of the player, or let withdrawing escorts shed new hazards. Keep the transition deterministic and pause-safe.
- Use the existing resolve order as the reference: if the coordinator is already dead when a linked shot’s emission is resolved, cancel that unlaunched shot; a shot already emitted continues independently. Verify earlier, same-step and after-emission cases. Withdrawal must not clear, redirect or hide a bolt already in flight.
- Do not silently grant a kill, score or drop on exit. Real optional kills use existing accounting. Never withdraw a required carrier, objective target or authored reward dependency. Keep the current wave completion contract for other enemies and hazards; the bounded exit replaces the chase, not the rest of the wave.
- Keep the fallback small: if the moving exit adds unreadable motion or undesirable score behavior, do not roll this out. Consider a shorter existing exit or overlapping existing pressure before a generic retreat system.

**Comparison.** Match gear and starting position. Try coordinator first, escort first, and surviving a linked volley before a late coordinator kill. Repeat for each side; include one side still active, both coordinators defeated, a projectile that survives the withdrawal, and pause/Retry. Observe whether a player can tell why the escorts are leaving and whether the no-kill exit affects a meaningful scoring choice. Check the actual last blocker and any incoming next-wave overlap.

**Decision.** Keep it only if interruption pays off in both visible behavior and earlier useful progression, without making the alternate route feel pointless. The candidate is not permission to change Relay Wall, Cut the Link, salvage, mastery, other coordinator classes or global scoring.

## 5. Candidate C: Cut the Link loadout comparison

**Baseline.** The Hive Remix’s Cut the Link starts a required Mine Layer carrier, a Conductor and two escorts. The mine deployment is scheduled at 1 s; the group’s first cue is at 3 s with a 1 s lead. The same wave supports carrier-first, coordinator-first and mine avoidance. Ordinary projectiles and Threadbeam can both defuse an eligible mine, so Threadbeam is **not** an exclusive key. Its line aim and reset when a mine intercepts the beam give it a plausible trade-off against the wider, slower Plasma Spreader shots. [Remix encounter](https://github.com/mmilja/project-starfall/blob/79de7338fd130c8031ed6a3b6b0c43c417d67bae/game/combat/encounters/the_hive_remix.tres) · [Beam and mine contact](https://github.com/mmilja/project-starfall/blob/79de7338fd130c8031ed6a3b6b0c43c417d67bae/game/combat/sortie.gd) · [Primary projectile behavior](https://github.com/mmilja/project-starfall/blob/79de7338fd130c8031ed6a3b6b0c43c417d67bae/game/shared/pulse_cannon.gd)

**Compare the unmodified encounter first:**

| Primary | Plausible answer to evaluate | Check for a misleading win |
| --- | --- | --- |
| Starter Pulse Cannon | Kill the carrier before deployment, defuse if it deploys, or cross outside the marked column. | Do all recorded starter successes rely on an unrealistic fast kill? Confirm a recoverable dodge route too. |
| Threadbeam | Line up on the arming mine and return to a single priority target. | Does beam aim or ramp reset make it meaningfully different, or is it simply best at everything? |
| Plasma Spreader | Cover several targets while choosing a path outside the mine column; defuse if a projectile catches the arming mine. | Does broad coverage erase the whole overlap from one safe position, or is dodging still meaningful? |

Hold primary tier, secondary, utility, wave-entry position and field constant. Record each input separately. Keep secondary use controlled in the initial comparison, then confirm normal unrestricted runs. For each primary, include a real placed-mine run, not only predeployment prevention. Log first target, actual mine result, lane crossing, engagements, hits, clear time and last blocker. Keep the normal carrier reward, route record, save behavior and boss handoff intact. Do not use the Phase L mastery objective as a substitute for this comparison.

**Only if a problem is confirmed:** with a separate approval, try one local spacing or timing adjustment to an existing escort or mine/volley overlap. Leave both weapons’ global damage and behavior intact. Do not bundle the Split Brood withdrawal in this test, so any difference is attributable to loadout and positioning. If the present build already leads to different viable decisions, accept the current encounter with no change. If one primary dominates both answers, tighten the encounter first rather than adding a drop or buffing the other weapon globally.

## 6. Shared evidence and the next review

**Order:** If approved later, capture A’s baseline and one timing candidate first. C can start as a comparison with no source change. B is last because it changes how an encounter resolves and has more opportunities to affect scores, existing shots, and conditional targets. Do not package all three as a single balance change.

Use one record per attempt: build revision; route and wave; baseline or candidate; input, field, primary tier, gear and entry position; order and timestamps of meaningful actions; contacts and outcome; last consequential threat; remaining blocker; time to next wave; score/recovery outcome. Distinguish quiet time before the next threat from brief recovery after the clear. For any proposed change retain isolated source checks and an exact-build normal-entry regression; subjective fun, clarity and replay preference require human observations and should be recorded separately, not inferred from scripts.

At the decision pass, take each candidate independently:

- **A:** approve a timing experiment if the early-kill branch actually goes quiet; otherwise keep the authored wave.
- **B:** approve an isolated experiment only if cleanup persists and we accept the optional kill/score trade-off. Stop if preserving committed shots or reward rules is unclear.
- **C:** approve evidence collection before any tuning. Keep the wave unchanged if all three primaries already have distinct, readable roles.
- **Not part of this proposal:** randomized waves, new weapons and modes, a global formation exit rule, campaign shield changes, or any expansion past Phase O. Any later randomization should start with a small authored variant set and repeatable Retry only if the base encounters already work.

No candidate is on the implementation queue. The next pass decides what, if anything, warrants a prototype.

## 7. Mechanics and design decisions for review

This is the proposed decision list, not an implementation schedule. A review can approve, narrow or reject each row independently. Numbers are either labeled as the existing baseline or proposed review values.

| Decision | Specific proposal | Recommended disposition |
| --- | --- | --- |
| Wave pacing | A: move Furnace Approach’s rail warning and Wraith entrance earlier together by 4 s first. Keep their 2.5 s spacing, the 4 s warning, the 0.8 s active rail and the existing safe lane. Consider 8 s earlier only if the first shift does not address a measured gap. | First timing prototype if the early-kill wait is confirmed. No new spawns or global timer. |
| Formation endings | B: when a Split Brood coordinator is defeated, its remaining eligible escorts visibly peel away over a proposed 1–1.5 s. Preserve anything already fired, leave the other group’s schedule alone, and never withdraw a required target or grant score for an exit. | Prototype only if the quiet escort tail is observed and the optional-score trade-off is acceptable. |
| Sidegrades and tiers | One starter plus **three featured alternatives per slot** as the first comparison set, drawn from existing or separately planned gear. Use the current **three temporary primary tiers** as the comparison baseline. See the [separate thirty-tier proposal](#8-thirty-temporary-weapon-tiers) for an unapproved alternative. No new currency or automatic gear creation. | Compare the three existing Cut the Link primaries first. Review the rest as examples become available. |
| Active defense | Keep the campaign shield unchanged. In the already proposed internal Phase O comparison, test **Current battery / One hit / No shield** on the same pattern and starting state. | Use the existing post-M review; this proposal neither starts nor expands Phase O. |
| Positional variety | Keep a fixed camera and one lateral movement axis for campaign play. In each target wave, compare a nearby useful shot, an alternate safe lane, and a reason to choose one before the other. Use existing hazard and target positions. | Apply as a check to A and C, not a separate mechanic, camera mode or layout rollout. |

### Sidegrades: a concrete first comparison set

The shipped catalog has **5 primary, 5 secondary and 7 utility modules**, including one starter per slot. The numbers below are a proposal to **feature and compare** three alternatives, not cap or delete the catalog. Owners keep every existing recovery and preset. A selectable alternative must have a distinct job, an explicit cost, and a case where the starter is the easier answer. [Shipped module catalog](https://github.com/mmilja/project-starfall/blob/196308316e215390c139b0b7396f58ecaedd2ea3/game/profile/module_catalog.gd)

| Slot and starter | Three alternatives to compare | Job and cost to demonstrate |
| --- | --- | --- |
| Primary · Pulse Cannon | **Plasma Spreader**, **Threadbeam**, **Crossline Cannon** (already planned in K) | Spreader covers offset enemies with a slower, wider fan; Threadbeam rewards staying on a precise target and loses ramp when the target changes; Crossline covers alternating flanks but leaves a weak center. Pulse remains the straightforward answer for a short centered opening. Until Crossline exists, C uses only Pulse, Spreader and Threadbeam. |
| Secondary · Missile Burst | **Warden Missile Rack**, **Interceptor Pod**, **Sweep Disc** (already planned in J) | Rack commits to one tracking target with one stored charge; Pod trades damage burst for bolt interception; Disc trades immediate impact for a delayed return path. Burst remains useful when the threat needs to die now. |
| Utility · Standard Shield | **Engine Accelerator**, **Reflection Lens**, **Warden Shield Core** | Accelerator favors reaching the escape sooner; Lens rewards a timed return shot; Warden Core favors a longer hold. Compare repositioning, precision and protection rather than scaling the same shield strength three ways. Keep existing trade-offs and balance values until evidence supports a change. |

For a primary, use **Tier I as the complete role**, Tier II as more capacity or damage in that role, and Tier III as the cap. A tier must not erase the weapon’s cost or unlock its basic usefulness. Examples: Pulse already fires **1 → 2 → 3** shots per volley; Spreader already fires **3 → 4 → 5** while retaining its slower fan. Threadbeam gains damage through the current tier and aim ramp, rather than adding parallel beams or an upgrade tree. Preserve the existing temporary pickup, tier loss, starting-tier and save rules. Secondary charges and shield energy remain their existing resources, not parallel three- or five-tier ladders. [Primary fire implementation](https://github.com/mmilja/project-starfall/blob/196308316e215390c139b0b7396f58ecaedd2ea3/game/shared/pulse_cannon.gd) · [Temporary tier rules](https://github.com/mmilja/project-starfall/blob/196308316e215390c139b0b7396f58ecaedd2ea3/game/combat/run_state.gd) · [Already-planned J and K modules](https://github.com/mmilja/project-starfall/blob/196308316e215390c139b0b7396f58ecaedd2ea3/docs/design/Project_Starfall_Phases_J_to_L_Roadmap.md)

In the existing Hangar comparison, a meaningful option should be describable in one sentence: **use this to do X; give up Y**. Confirm that at equal tier with matched starter secondary and utility. Start with one authored ordinary wave and one contrasting beat, such as a center-only opening versus an offset formation. For each alternative, record at least one setup where it makes a different position or target order preferable, and at least one setup where its drawback matters. If no such pair exists, don't add more branches or raw power to disguise it. A deeper permanent progression tree would be a separate proposal after the current roadmap, not a default outcome of this review.

### Shield: a decision with three outcomes

The campaign baseline stays intact, including existing fittings and reflection objectives. The [existing Phase O design](https://github.com/mmilja/project-starfall/blob/196308316e215390c139b0b7396f58ecaedd2ea3/docs/design/Project_Starfall_Phases_M_to_O_Design.md#bullet-hell-shield-comparison) already gives us the controlled test: same Classic starting position, kit, warning, emitter schedule, and announced left-to-right crossing.

- **Current:** the normal shield battery, recharge and timed reflect are available.
- **One hit:** the first valid block or reflect spends the charge, including a reflect that hits an enemy. It visibly breaks and does not recharge during the comparison wave. A successful reflect still returns the projectile. A second same-step contact does not get a free block.
- **None:** no block or reflect. Keep the same attack clock and a verified starter dodge on keyboard and mouse. Wide needs its own validation before being offered.

Record whether the player crossed early, moved late and used the charge, or did not cross and took the hit. Label purposeful reflection separately. If a valid reflect can shorten the barrage, the comparison is no longer matched. If no-shield cannot clear, fix the escape and tells before drawing a balance conclusion. Do not mix in random drops, shield ramming, or a stronger campaign shield. Only consider the already parked **one fixed, visible recovery pickup** after the three-way comparison shows a need; no pickup belongs in the first test.

**Recommended review order:** (1) compare the existing C loadouts and confirm A’s baseline, (2) decide whether to test the single-wave A timing shift, (3) consider B only if cleanup is still a measurable problem, and (4) leave the internal shield decision at the existing Phase O checkpoint. The first approval should name the candidate and the evidence to collect, not approve the whole list.

## 8. Thirty temporary weapon tiers

**Status: separate design proposal for later review.** Thirty is a design target, not a balance change or a new roadmap item. The current three-tier game remains the control. Sidegrades select *how* a weapon plays; this long ladder determines *how far it evolves during one run*. The normal campaign must not require high tiers, and permanent recoveries or mastery rewards must not depend on them.

### Player promise and proposed rules

- Every selectable **primary and secondary weapon** eventually gets a real Tier 1–30 profile. Every promotion makes a recognizable change in firing behavior: count, angle, spacing, cadence, aiming rhythm, range, guidance, or a conditional projectile effect. Damage may be adjusted with it, but a damage-only rung does not count. Utilities, including shields, do not get an automatic weapon ladder.
- Start at Tier 1 on a fresh sortie. For the first comparison, use **one temporary rank for the equipped primary and secondary** rather than making players split upgrade pickups between two inventories. Rank selects each weapon’s own profile. Secondary capacity, refill, and charge spending remain separate; leveling does not give a free shot. Test independent ranks separately only if a shared rank makes one slot feel like an afterthought.
- Keep this power in the run. A retry or new sortie starts at Tier 1 with the selected equipment; no power carry into the next sector, purchased levels, gear loss, save migration or profile grind. For the prototype, ordinary results and permanent gear remain unaffected.
- **A damaging hit costs one tier**, clamped at Tier 1. Start with the existing accepted life-loss event so duplicate overlap or invulnerability frames cannot remove multiple tiers. A block, reflect, grace-period contact, or harmless bump does not lower your tier. Do not retroactively downgrade shots already fired; the next shot uses the new tier. Keep weapon charge, health/lives and current hazard commit rules independent. If the hit and a promotion coincide, count base credit once, suppress any stretch requirement that the hit invalidates, then apply the single tier loss. Show the final tier and the loss clearly rather than flashing contradictory gains. If the ordinary branch becomes a loss spiral, adjust recovery and headroom before increasing the penalty.
- Keep the next step visible and the top-end surprise intact. Show **Tier 8**, the next earned step and a brief readable description such as “Tier 9: staggered wing shot.” On a downgrade, say which feature was lost when useful. A visual and text cue must still work with muted audio and reduced effects. A short in-game comparison should distinguish neighboring tiers without relying on particles or sound alone.

### Make Tier 30 rare, not imaginary

My starting model is **ten authored progression windows** in one representative scored comparison route, using existing encounters rather than adding a new public mode. A window is a designated encounter beat rather than necessarily a whole wave. Each supports one ordinary promotion and up to two optional promotions. Tier receipts are finite and unique by authored window and reason. No farming stationary survivors, extending a defeated wave, repeating an objective, random jackpot or paid shortcut.

| Credit in each window | What earns it | Why it exists |
| --- | --- | --- |
| Ordinary, +1 | Finish the designated beat and secure its ordinary upgrade credit. | A normal survivor can see repeated evolution. Use the existing pickup presentation where appropriate; do not make a late pickup a hidden requirement to keep playing. |
| Stretch A, +1 | Resolve the marked decision without taking a hit in the window. | A clean decision pays, not merely waiting out a timer or staying offscreen. |
| Stretch B, +1 | In the same window, carry out an explicit additional action under pressure, for example use the exposed lane and hit the marked target before the opening closes. | Near-perfect survival alone is not the whole climb. Author a starter-solvable route, validate compatibility of both awards, and allow all supported loadouts a legitimate answer. |

Ten ordinary promotions from Tier 1 give Tier 11 before losses; one to three damaging hits leave **Tier 8–10** before stretch credits. With all ten ordinary credits, **19 of 20 stretch credits** reach Tier 30 with no damage; a perfect run has one step of spare headroom. Resolve and record rank after the net award for the beat; a result that touches Tier 30 then loses it can be distinguished from finishing there. These numbers specify a reachable sandbox, not a prediction about real players. If a sector lacks ten meaningful windows, first use an internal sequence or author a verified opportunity budget; don't quietly make Tier 30 unreachable in content that claims to support it.

Tune to two distributions, not one: **typical tier before the boss** and **highest tier reached at any point**. Start with Tier 8–10 as the ordinary experience, above 10 as exceptional (roughly one run in a hundred is an ambition, not an observed rate), and 25–30 as rarer still. If many ordinary clears cruise past 10, make stretch criteria more discriminating or tighten the opportunity budget; don't force extra hits or increase enemy HP to chase the new ceiling. If only a specific gun can climb, fix the eligible actions. Document multi-beat paths to each milestone and never market unavailable tiers as real.

### Behavior bands and a worked thirty-rung example

This table is a **design sketch** for starter Pulse and Plasma Spreader. Each cell describes the *new behavior relative to the prior tier*, not an independent mode or a tuned damage number. Where a cadence, cap or pattern changes, it can replace the prior version rather than stacking without limit. At low tiers players should notice rapid changes; at upper tiers the strongest moments can be conditional on positioning or aim so the game retains counterplay.

| Tier | Pulse Cannon: precise straight bursts | Plasma Spreader: broad lateral coverage |
| ---: | --- | --- |
| 1 | Single repeatable straight shot. | Three slow, fanned shots. |
| 2 | Every second trigger produces a close follow-up shot. | A fourth outer pellet alternates sides. |
| 3 | Follow-up becomes a steady two-shot pulse. | Symmetric five-pellet fan. |
| 4 | Narrow the inter-shot pause inside each pulse. | Outer pellets branch after a short flight. |
| 5 | Add a short-range center pulse every third burst. | Add a staggered second outer pair every third volley. |
| 6 | Longest pause shifts between bursts rather than inside one. | Tighten the inner pair while keeping the outer arc. |
| 7 | Center pulse travels faster than its followers. | Outermost pellets travel more slowly, increasing lane coverage over time. |
| 8 | At steady aim, every fourth pulse sends one piercing center shot. | Every fourth volley opens an extra shallow pair for flank approach. |
| 9 | After a brief release, the next pulse opens with two close shots. | A brief release arms a tighter opening fan without removing its outer pair. |
| 10 | Finish every third burst with an extended-range center follow-up. | Alternate broad sweep with a slightly narrower, denser fan. |
| 11 | Center follow-up carries through one small target when lined up. | Denser fan gets a distinct second traveling row. |
| 12 | Steady aim earns a faster second burst before the usual pause. | Broad sweep leaves delayed outer shots that cover the second row. |
| 13 | Lead and follow-up swap pacing to favor keeping the same lane. | Lead edges curl outward after passing the inner half of the field. |
| 14 | A repeated straight line adds a narrow trailing projectile. | Opposite wing leads alternate so a pilot can time the busier side. |
| 15 | The aligned third burst reaches slightly past the usual center sustain window. | Add a timed wide echo every third volley. |
| 16 | A brief release now arms a center burst with two different flight speeds. | Release-armed fan launches its inner pair before its outer pair. |
| 17 | The piercing pulse carries through a second aligned light target, then stops. | Outermost travel produces a short second spread at the sides. |
| 18 | Sustained alignment adds a short center after-pulse. | Outer spread and dense fan alternate their timing, leaving a deliberate transition beat. |
| 19 | A steady sequence skips one ordinary inter-burst gap, then returns to cadence. | A sustained volley can launch one extra staggered outer pair before the regular reset. |
| 20 | Cycle ends in a conspicuous long-range three-shot center burst. | Cycle ends in a conspicuous sustained fan with a long outer reach. |
| 21 | A clean aim hold primes one faster center finish. | Sustained fire primes a long outer sweep from one side, then the other. |
| 22 | The long-range finish gains a staggered trailing shot on the same axis. | The long outer sweep leaves a delayed inner volley along each flank. |
| 23 | After a careful re-aim, one clean shot starts a fresh short burst without the full wait. | After a brief release, the next fan covers both edges first, center second. |
| 24 | Center piercing moves to the start of the strongest earned burst. | Wings can split on a preset travel distance, with a fixed projectile budget. |
| 25 | A complete steady sequence earns two tightly spaced finish shots, then cooling. | A complete fan sequence earns one strong second sweep, then cooling. |
| 26 | The first finish shot is faster; its slower follower controls the same line later. | Outer split timing follows the alternating flank cue, not frame rate. |
| 27 | A held precision line has a shorter recovery once per cycle. | The next wide fan arrives earlier after a clean sequence. |
| 28 | A clean line earns a second brief piercing burst before the full reset. | The strongest fan releases a second shallow crossing from the wings. |
| 29 | Launch one final long-range center pulse if alignment holds through the finish. | Add one last staggered wide echo if the full fan sequence completes. |
| 30 | A conspicuous sustained, multi-pulse center finish followed by a clear reset. Off-axis coverage remains weak. | A conspicuous maximum coverage sweep followed by a clear reset. Focused distant damage remains the trade-off. |

The examples intentionally stop short of turning Pulse into a shotgun or giving Spreader dominant center-lane damage. The exact cooldowns, distances, aim tolerances, projectile counts and brightness caps are tuning parameters to author later. Drop a proposed rung if adjacent tiers are not distinguishable in a matched scene, if the higher tier makes its role worse without compensation, or if it deletes the intended drawback.

**Other weapon families use the same design contract, not the same effects.** Threadbeam evolves through acquisition, uninterrupted aim, ramp timing and capped overcharge; it must still prefer a single target and lose its advantage on a forced switch. Missile Burst evolves through spacing, first-impact versus staggered follow-up and limited trajectory choices; an emergency shot remains understandable and still costs a charge. An Interceptor evolves through cone shape, sequencing or priority rules; it does not become an all-screen delete. For each weapon, author one profile for every tier, one sentence players can understand, one drawback that survives at Tier 30, and a return-to-previous-tier check. The table above proves the design has enough meaningful rungs to sketch, not that every weapon’s final tuning is specified.

### Prototype and decision gates

1. **Keep the three-tier build as the comparison.** If approved later, start in an internal encounter with Pulse and Spreader. Implement the whole profile and promotion contract for those two first, then use Threadbeam and one secondary to check that the model works for sustained aim and charge-limited behavior. Don't convert the whole roster until those four are coherent.
2. **Verify the climb without basing balance on a perfect run.** Test the authored path to 30, a typical starter route, early and late hits, recovery from Tier 1, clamping, repeated events, same-step damage/promotion, shield saves, pause and retry. Record highest and terminal tier, tiers gained/lost, first useful upgrade, recovery time, and where a hit changed the player's next decision. Capture keyboard and mouse at the same encounter entry and gear.
3. **Keep the screen and rewards honest.** Put a ceiling on live projectiles and secondary effects as a design constraint; verify the densest Tier 30 case with muted audio and reduced effects. Essential warnings must remain readable and collision timing must agree with the cue. Avoid a feedback loop where high-tier power makes earning new tiers effortless. Keep the existing Phase O three-shield comparison on identical fixed gear and power, not variable earned tiers. Never allow a tier to erase an essential hazard or bank extra permanent gear by accident.
4. **Use observations to decide scope.** Fixed-input checks establish that all advertised tiers work and are reachable; real runs establish what “rare” feels like. Separate ordinary, experienced and exceptional runs when reading the data. Use a staged review at tiers 1–10, then 11–20, then 21–30, and on each family. Reject a rung if players cannot identify a change, ordinary play becomes a punishment for taking one hit, or high tiers turn every weapon into the same best option. If the ladder and current campaign pacing don't fit, keeping it internal is better than warping the campaign.

**Next review:** choose the pilot route and whether the shared temporary rank is the right first setup. The only approval requested later is for a bounded prototype. No current implementation plan, weapon values, queue, shield design or release scope is changed by this section.
