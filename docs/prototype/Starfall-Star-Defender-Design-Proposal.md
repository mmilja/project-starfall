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
| Sidegrades and tiers | One starter plus **three featured alternatives per slot** as the first comparison set, drawn from existing or separately planned gear. Use the current **three temporary primary tiers** as the comparison baseline. See the [separate weapon progression proposal](#8-weapon-progression-regular-and-expert) for an unapproved alternative. No new currency or automatic gear creation. | Compare the three existing Cut the Link primaries first. Review the rest as examples become available. |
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

## 8. Weapon progression regular and expert

**Decision draft, not approved for implementation.** Tier 30 was an example of a long runway, not a requirement. The revised proposal is a **Tier 10 regular cap, with regular encounters balanced through Tier 8**. An extraordinary run in a separately approved expert challenge could go to **Tier 15**. The point of the upper tiers is to recognize mastery, not to make ordinary players grind for a viable gun. The current three-tier game remains the control. This does not change the roadmap, queue, campaign shield or approved Phase O trial scope.

| Context | Proposed player power | What it means for encounters |
| --- | --- | --- |
| Regular campaign | Start at Tier 1. Tier 8 is the upper balance reference; Tier 10 is the cap and an attainable target near the finale for a normal, solid run. | Build the hardest required encounter around a Tier 8 clear. At Tier 10 the player can feel ahead of the curve: more damage during a good opening, fewer repetitions of it, or easier threat cleanup. No boss HP scaling to cancel the reward. |
| Regular final boss | Expect a healthy run to arrive near Tier 10. Prove a reference clear at 8, and a recoverable path at 6–7 after a small number of misses or hits. | Tier 10 is the expected arrival power, **not** an entry requirement or hidden damage check. Keep warning leads, gaps and usable openings sound at 8. Adjust the arena or pickup placement if an otherwise sound damaged run becomes a dead end. |
| Optional future expert challenge | Use the same readable 1–10 foundation and offer earned tiers **11–15**. A skilled, clean run should have a demonstrated path to 15. | If an expert Bullet Hell challenge is later approved, high-tier play can be an expectation there. It must not be required for campaign progression, existing salvage, Phase L mastery, or entry to the already proposed Phase O shield comparison. No public expert mode is authorized here. |

### How the ladder works

- **Sidegrades choose the job. Tiers develop it for the current sortie.** Each selectable primary and secondary would get a real Tier 1–10 behavior profile in regular play. Further author Tier 11–15 only for weapons and challenges actually offered at that power. Every rung should change something visible or felt: projectile shape, count, angle, spacing, cadence, range, guidance, or a timed effect. Damage may change with it, but a damage-only rung does not meet the goal. The best Spreader is still a Spreader, not a beam. Utilities and campaign shield fittings do not get a parallel ladder by default.
- **Start with one temporary rank for both weapon slots.** A promotion selects each equipped weapon’s own behavior profile; secondary capacity, charge use and refills are separate. A promotion is not a free missile. Try independent ranks only if the shared system makes one slot an afterthought. Rank resets on Retry and a fresh sortie; owned equipment, records, cosmetics and presets persist unchanged. No permanent grind-to-power or credit shop is part of this proposal.
- **One real damaging hit costs one tier**, clamped at Tier 1 in the base comparison, using the existing accepted life-loss event as the first prototype boundary. The [protected-floor variant](#9-protected-weapon-floor-and-fragile-power) separately tests raising that clamp at earned milestones. Blocked, reflected or ignored contacts do not count. A single overlap or invulnerability window cannot charge twice. Shots already emitted retain their original profile. When a hit and a promotion coincide, count base credit once, suppress an optional clean award invalidated by that hit, and resolve the one loss before presenting the final tier. Do not silently reset the weapon, drain its other resources, or restore the lost tier by resetting a checkpoint.
- **Show the next change, not a tree to memorize.** Show current tier and one brief message about the new behavior, for example “Tier 9: quicker opening burst.” Downgrades show the actual new tier. Keep it readable without audio or flashes and below essential attack warnings. Compare adjacent rungs using the same weapon and firing input; the effect should not rely on new particle noise.

### Make regular power attainable and expert power earned

Use authored opportunities, not a rare drop or endless repetition. As a **first internal calibration**, put **nine ordinary +1 opportunities** on a representative campaign route or matched sequence; Tier 1 plus eight reaches Tier 9, and all nine reach Tier 10. One or two damaging hits before the last opportunity usually pull that clean path back by one or two steps, before any recovery. These are sample counts, not a demand to add nine pickups to every sector. Preserve current pickups and economy unless a later prototype is approved. A marked useful position or completion of a meaningful beat is better than granting power for stalling.

- **Regular:** aim to offer the late ordinary opportunity before the final boss and leave one clearly authored recovery opportunity where a post-hit run can regain one step, without needing to farm a survivor. At cap, an extra reward does not add Tier 11. Do not create another enemy or wait timer solely to deliver it. Capture both the boss entry and the best tier seen in the run; someone touching 10 and finishing lower is not a failed player.
- **Expert:** a separately approved pilot could attach **five +1 stretch awards** to five existing encounter windows. Example actions: cross an announced gap without damage and make a shot during the opening; interrupt a named threat and clear the remaining pressure; preserve an intended target while taking an alternate route. Each award is signaled, earned once, and possible using a legitimate starter/loaner route. From Tier 10, all five bring a clean run to 15. Losing a tier after a legitimate stretch award can lower the final result; no farming, repeated checkpoint awards or silent auto-promotion. Design for expert reachability and a clear ordinary path rather than a made-up percentage of players.
- **Reward investment:** learning timing, routing, positioning and a weapon’s drawbacks earns expert power. More hours can make the choices easier to execute; hours alone are not a stats gate. If later we want a visible skill mark, consider a non-power badge or a record, not another required unlock. Leave randomization and such rewards out of the first prototype.

### Worked firing profiles through Tier 15

Each cell describes the behavior added or revised at that rung, not a final DPS number. A new pattern can replace the prior timing rather than adding limitless pulses. **Rows 1–10 are regular; 11–15 require the separate expert scope.**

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

**Keep identities at the cap.** Pulse stays strong on a precise line; Spreader still trades focus and travel time for coverage. A Threadbeam ladder should change target acquisition, aim ramp and an overcharge window, not add independent beams that remove the need to hold aim. Missile Burst can change spacing and follow-up timing without refilling charges. Interceptor can change sequence or priority without becoming a screen-clear. Author each weapon's cap, readable differences and enduring drawback after the two primary examples prove the idea. These are example profiles, not final tuning or completed specifications for the whole roster.

### Review before implementation

1. **Check the regular benchmark first.** Compare current three-tier play with an internal Tier 1–10 version of Pulse and Spreader. Verify clean and hit-and-recover runs using keyboard and mouse; record entry and peak tier, time to recover, and safe choices. Compare the same final boss at Tier 8 and 10; check that a 6–7 run is still recoverable without a contrived starter speedrun. If only Tier 10 makes the boss fair, adjust the encounter or lower-tier role rather than declaring the higher tier mandatory.
2. **Check implementation boundaries.** Test damage and promotion on the same step, repeated milestone evaluation, caps, existing shield and reflection cases, projectile snapshots, secondary charges, pause, Retry and no permanent power carryover. Check max-tier cues and collisions with audio muted and effects reduced. Use a fixed projectile/effects budget so visually exciting power does not hide essential tells.
3. **Prove the upside before adding expert content.** Human sessions should tell us whether late regular upgrades feel like praise for good play, whether losing one tier is motivating rather than crushing, and what players first notice about their chosen weapon. If the regular ladder is worthwhile, separately decide whether an expert 11–15 challenge should exist. Keep the existing Phase O shield trial on its fixed shared power and patterns so it can still isolate shield differences.

**Review choices:** approve only a comparison, approve a bounded regular pilot, or defer. Tier 15 is a ceiling to explore, not approval of a new mode; Tier 30 is not the plan.

## 9. Protected weapon floor and fragile power

**Decision draft for after the initial designs.** Try this only as a later decision within the weapon-progression proposal. Neither the current three-tier game nor the Phase O shield comparison changes. This is not a permanent progression tree, a checkpoint system, or permission to add a miniboss or start implementation.

### The two kinds of progress

**Clearing a milestone raises what you cannot lose. Strong play builds what you can keep.** A player who struggles still earns a stronger baseline for reaching the next part of the sortie. A player who avoids damage benefits from using better firing profiles earlier and holding them for longer. Neither player receives different enemies, more health, or hidden difficulty scaling as a consequence.

| State | Start | How it changes | What it controls |
| --- | --- | --- | --- |
| Protected floor | 1 | Increases to a specific authored value when an eligible required encounter is fully cleared. Does not decrease during the sortie. | Lowest weapon tier after damage. |
| Effective tier | 1 | Ordinary upgrade credit raises it by one, up to the regular cap. An accepted damaging hit removes one tier if above the floor. If a new floor exceeds current tier, effective tier rises to match it. | Selects the primary and secondary firing profiles for future shots. |
| Fragile headroom | 0 | Always effective tier minus floor. It is not a second inventory or an extra grant. | Indicates how much power can be lost one step at a time. |

Use **one gameplay tier plus a floor**, not “floor + a second independently earned level.” Raising the floor to 2 while already firing at 4 keeps the weapon at 4: one step that used to be fragile is now protected. Raising it from 1 to 2 while firing at 1 *does* get the player a stronger weapon immediately. This distinction prevents a clean run getting extra power from every floor milestone on top of the conventional upgrade budget.

| Example | Floor | Effective tier | Why |
| --- | ---: | ---: | --- |
| Begin the run, then take a hit at starter power | 1 | 1 | The life cost still applies; no rank below starter. |
| Clear the first required milestone while at starter power | 2 | 2 | Protected progression raises the usable floor. The next wave begins at least at 2. |
| Take a normal weapon pickup, then take one hit | 2 | 3 → 2 | The one fragile step is what the player risks. |
| Clean route is already at 4 when the first milestone clears | 1 → 2 | 4 | Same firing profile, now more of it is protected. |
| Take repeated hits at the protected floor | 2 | 2 | Lives can still run out; protection is not armor or an extra life. |
| Earn the next protected milestone while firing at 2 | 3 | 3 | The lower-power route keeps evolving by clearing. |
| Retry or start a new sortie | 1 | 1 | Temporary floor and headroom reset; equipment, records and permanent unlocks retain existing rules. |

### Make the protected upgrade a clear reward

Attach a milestone to an existing required wave or miniboss clear, not a particular kill animation, a random drop, an optional salvage choice, or the pickup itself. The first proposed sample is a visible reward after **Bastion Lane** in Orbital Defense. It can look like a miniboss drop, but is credited on the completed wave rather than requiring the player to chase it during transition. A player must not miss the safety floor because a pickup drifted offscreen. Credit once for the authored route and wave on the current run. If a clear includes an active required hazard or pending enemy, wait for the real clear. A terminal defeat or abandonment does not grant a milestone.

Start with these **candidates for one representative route**, not a blanket map for every sector:

| Point in Orbital Defense | Candidate floor | Purpose |
| --- | ---: | --- |
| Fresh launch through the opening lessons | 1 | Let the player learn the starter shot before protecting a higher pattern. |
| Wave 5, Bastion Lane, after the verified clear; effective by Wave 6 | 2 | First visible example of clearing a threat making some power permanent for the rest of the run. |
| Wave 7, Center Flanks, after clear | 3 | Keep a player who lost power early from spending the whole middle section at the starter tier. |
| Wave 9, Offset Passes, after clear and before Iron Warden | 4 | Preserve a modest safety net, not automatic boss-ready power. |

[Orbital Defense wave order and clear conditions](https://github.com/mmilja/project-starfall/blob/bd162ff47951da90cfb6b49a8efae86cb0167e2d/game/combat/encounters/opening_waves.tres)

Use absolute floor targets rather than incrementing whenever an event fires; duplicate events are harmless and later targets can be checked in review. Shorter routes may need fewer milestones. Place them where the player has completed a real lesson or threat, not after a fixed elapsed time. The 1 → 2 → 3 → 4 ladder is intentionally below the **Tier 8 tuning reference and Tier 10 regular cap**. A floor-4 player needs a demonstrated path to regain 6–7 before or during a readable recovery opportunity, or an alternate safe boss clear at lower power. If the example cannot provide that without padding or a grind, move or change a recovery opportunity or retune the boss. Do not silently jump the entire audience to 8. An expert extension above 10 would still be earned separately; the regular floor may not grant Tier 11.

**Keep the opportunity budget honest.** In the first comparison, leave the same ordinary upgrade opportunities at the same places and timings as the no-floor reference. A floor milestone is not another guaranteed +1 for a player already above the new floor. When an ordinary pickup is nearby, distinguish the two rewards and measure whether their timing causes the cap to arrive too soon. Keep the existing cap/score behavior unless separately reviewed. Do not add recovery spawns simply because the new system allows them.

### Ordering, feedback and edge cases

1. **Resolve damage and eligible ordinary credit once** using the shared tier proposal’s order. Loss is at most one for an accepted hit and clamps to the pre-clear floor. Ignore absorbed, reflected or invulnerable contacts for weapon loss. A simultaneous invalidated clean award remains invalidated.
2. **Finish the clear**, then, if the player is still alive and the milestone is newly eligible, apply the floor: use the maximum of old and authored floor, then the maximum of that floor and the resolved firing tier. If a player at Tier 2 on floor 1 takes a hit and clears the first milestone in that same step, the accepted hit still costs a life, but the next wave begins at floor and tier 2. A fatal hit gets no protected advancement. Do not delete fired player shots, skip an active committed hazard, spend a secondary charge, or cancel an enemy attack to make the achievement look clean.
3. **Present the result once.** At the clear, show “Weapon floor raised to 2.” If effective tier also changed, identify the new fire behavior, for example “Tier 2: follow-up shot.” If already higher, say “Tier 4 unchanged; 2 protected.” On a hit, show “Tier 4 → 3” or “Tier 2 protected.” Keep the floor and effective tier legible with text or shapes, not color alone. Do not interrupt a new wave, cover the safe edge, or hide incoming warnings even with audio off and low effects.
4. **Preserve boundaries.** Pause, focus loss and its return, and reopening Options do not change either value. Normal wave and boss handoffs retain floor/tier; a fresh Retry or new sortie does not. Replaying a frame cannot issue a second opportunity. Save retries only bank the existing result and never replay temporary progression. Existing salvage awards, route clears and mastery checks retain their own rules. A floor does not become an accessibility toggle or a difficulty-scaled secret bonus.

### What would justify keeping it

If later approved, compare **the same proposed Tier 1–10 ladder with floor always 1** versus **that ladder with authored floors**, using identical setups and ordinary credits. The current three-tier game remains a separate baseline. Start with two existing primaries, Pulse and Spreader; test a secondary only to verify charge and firing snapshots. Report protected power separately from lives lost and actual recovery.

- **Clean route:** compare rank at the same milestones, time at cap and finale pacing. A clean run should see no bonus tier from a floor below its current tier and should still have a reason to dodge or secure optional safe upgrades.
- **Struggling but alive:** take two accepted hits, one early and one after the first milestone, and deliberately miss a normal pickup. Check the floor grants a visible net improvement, protects the next firing pattern, and leaves a credible regain path. Repeat with keyboard and mouse and reduced effects. The third accepted hit is a separate fatal-boundary case; keep existing same-step core-kill victory and salvage.
- **Boundary cases:** duplicate clear, ordinary pickup plus hit plus milestone, fatal hit on milestone, capped tier, hit while already on floor, pause/Retry, ordinary carry through the boss, and shield/reflect contacts. Check that clearing a required carrier or earning existing salvage still behaves the same.
- **Human review:** ask whether a player can explain the two numbers unaided, whether a hit feels worth avoiding when already at the floor, and whether a late bad stretch feels recoverable. Compare the number of openings needed and the quality of choices at the finale, not just survival. Don't claim a fun or fairness win from scripts alone.

**Keep only if** struggling runs retain more useful forward progress without flattening the benefit of a clean run, and the player understands which upgrades are safe. Prefer the lowest useful floor schedule. If protection makes dodging feel optional, or prompts a useless two-number HUD, trim the milestones or simplify presentation before adding a harder penalty. The later decision is whether to authorize one isolated comparison and which milestones it includes.

## 10. Final Armada: earning power before Command Bastion

**Paper design only.** Keep fresh sorties and Retry at Tier 1. In the current route, Picket Line, Relay Wall and Fleet Gate lead into Command Bastion. Relay Wall already awards a missile refill; there is no authored weapon pickup on this route. Orbital Defense's proposed floors cannot carry here. All weapon credits and floors in this section are hypothetical. [Final Armada encounter](https://github.com/mmilja/project-starfall/blob/fc2f81994cda27dc734066d660bedcf278dd5ec3/game/combat/encounters/final_armada.tres#L201-L238) · [Current reset and damage rules](https://github.com/mmilja/project-starfall/blob/fc2f81994cda27dc734066d660bedcf278dd5ec3/game/combat/run_state.gd#L35-L71)

### Candidate credit budget

Start with **two automatic +1 credits and one optional +1 per pre-boss wave**, not nine physical drops. Each credit is earned once per sortie. The first automatic credit belongs to a required beat inside the wave; the second belongs to the actual clear. The optional credit has a visible position and an expiry at the transition. Place it where a player already has a reason to move. A miss cannot delay the next wave. Tie exact event IDs and pickup positions to the encounter only if a later review approves a prototype.

| Wave | In-wave +1, automatic | Optional +1 | Clear +1 and protected floor |
| --- | --- | --- | --- |
| Picket Line | Resolve the marked Rook threat. Either existing clear path must be eligible; no bonus for waiting for an attack to fire. | A short lateral pickup line beside the normal approach after the reveal, with a readable return path. | Award on the real wave clear; floor 2. |
| Relay Wall | Resolve the first formation pressure beat, whether intercepted or survived. Do not require escort cleanup to unlock this credit. | Use the reposition after the formation beat. Keep it separate from the existing missile refill in both position and feedback. | Award on the real wave clear; floor 4. The missile refill still works as it does today. |
| Fleet Gate | Resolve the first rail/curve pressure beat. Preserve the existing safe gap; never reward walking into a warning lane the player could not have read. | Put the offer near a viable exit from that crossing, not on the only safe path or behind a harmless survivor. | Award at the last true clear before Command Bastion; floor 6. This is the last reliable chance to regain a step. No additional wave or boss delay. |

The beat names are placement cues, not requirements to add an enemy, let a threat fire, wait out a timer or follow a special kill order. If a valid fast clear skips the selected mid-wave event, settle that credit at clear rather than holding the wave open; likewise, if a proposed optional pickup cannot be offered in time on a valid clear route, move it earlier. When both automatic credits settle together, show one combined result. Resolve accepted damage first, then eligible credits, then the absolute floor. No extra tier if already above the floor; no floor advancement after a fatal hit. Shielded and ignored contacts don't count as tier losses. Existing simultaneous core-kill and fatal-contact victory/salvage handling stays intact.

### Three run traces

Each row enters at Tier 1 and follows the same offered schedule. Numbers are **effective firing tiers after each wave's clear**, including its floor. A hit in these examples occurs above the current floor. These are arithmetic examples, not measured player outcomes.

| Run | Picket Line | Relay Wall | Fleet Gate / boss entry | Lives left |
| --- | ---: | ---: | ---: | ---: |
| Clean, all three optional credits collected | 4 | 7 | **10** | 3 |
| One miss (skip Relay Wall's optional credit), no hits | 4 | 6 | **9** | 3 |
| Same miss, one accepted hit in Relay Wall and one in Fleet Gate | 4 | 5 | **7** | 1 |

In the last row, Relay Wall runs **4 → 5 (beat) → 4 (hit) → 5 (clear)**. Fleet Gate runs **5 → 6 (beat) → 7 (optional) → 6 (hit) → 7 (clear)**. The player regains a tier without turning back for a pickup. These three traces never need a floor boost. To check the insurance separately, skip all three optional credits with one hit each in Relay Wall and Fleet Gate: the same path ends at **3 → 4 → 6 with floors**, versus **3 → 4 → 5 without them**. The protected Tier 6 still costs the player two lives. A third accepted hit is a separate defeat case, outside the existing same-step victory rule.

### Decision before any implementation

- **Tune at Tier 8, check Tier 6–7 recovery, and leave Tier 10 as headroom.** Match gear, lives, missile charge, and shield state across fixed-tier Command Bastion runs. Tier 6–7 must be able to finish through readable openings without requiring a lucky pickup. Tier 10 should feel stronger without erasing the boss's main pattern. Also check the natural Tier 7 entry at one life; a full-health seeded run does not answer whether the battered route feels recoverable.
- **Measure access separately from feel.** On the actual route, log offers, collections and misses, accepted hits, clear credits, floor boosts, first point at Tier 10, time spent there, boss entry tier, lives and openings needed. With this schedule, Tier 10 is first reached at the last clear on the clean example, and a single miss leaves Tier 9. It is not a predicted typical entry tier or a requirement. If later observations say ordinary players should routinely reach 10, this budget is too strict; change the distribution and recheck the boss, rather than calling a perfect trace typical.
- **Keep the smallest useful test.** Orbital Defense answers whether the floor helps recovery; fixed-tier Command Bastion answers whether those tiers feel different; normal Final Armada entry answers whether players can earn them. If the route needs filler or a mandatory dangerous pickup to reach a fair fight, adjust encounter tuning or retime an existing guaranteed credit before adding drops. Leave expert tiers, Phase O's fixed-tier shield comparison, and the implementation queue alone.

## 11. Staged follow-up against the current game

Proceed in this order **after the current implementation work**, using separate, reversible comparisons. This section does not move a task into the current queue, alter the Phase O finish line, or authorize a campaign-wide rollout. Recheck the exact build and published plans at the handoff so an already-shipped change is not repeated. The first useful result can be a better wave even if the progression project stops.

| Stage | Smallest useful change | Evidence to bring to review |
| --- | --- | --- |
| 1A. Furnace Approach | Change only this authored wave: rail warning **21.5 → 17.5 s**, Wraith pass **24 → 20 s**. Keep the 4 s warning lead, 0.8 s active window, safe gap, Rook and weapon reward. | Match the current and earlier timings with starter gear on keyboard and mouse. Record the last meaningful threat, gap entry, early Rook defeat and a late Rook still alive. Keep the timing only if it reduces dead time without removing a fair route. |
| 1B. Cut the Link | No content change first. Compare the current Pulse Cannon, Threadbeam and Plasma Spreader at the same tier, with the same secondary, shield and entry positions. | Compare carrier-first and coordinator-first; record mine defuse or avoidance, first useful shot, repositioning and whether the carrier remains reachable. Both the beam and standard projectiles can already defuse an eligible mine. Tune the encounter only if there is no useful choice between the jobs; don't add gear to fix it. |
| 1C. Split Brood | Separate from the timing change. Author retreat for only the eligible escorts of the defeated coordinator's group. Give them a short visible exit without making the player chase them. | Check both group kill orders; the other formation, fired bolts, existing clear reward and any protected or required carrier must behave as before. No kill score or salvage from a retreat alone. |
| 2. Orbital floor alone | In one isolated comparison, keep the current three firing tiers and fixed pickup offers. Compare floor 1 against floor 2 after Bastion Lane; try floor 3 after Center Flanks only if floor 2 is not enough. Do not copy the full ladder's floor 4 into a three-tier build. | Run a matched clean trace and a two-hit plus missed-pickup trace. Show whether the safer floor gives real recovery without making clean play or dodging irrelevant. If floor 3 removes all fragile headroom for too much of the sortie, drop that milestone rather than changing the gun. |
| 3. Deeper ranks and finale | Only if the floor comparison is worth keeping, author explicit, internal Pulse and Spreader profiles. Preserve their current first three profiles for the comparison. Keep secondaries, charges, utility, the campaign cap and permanent saves on the current rules. | Check promotions and losses while shots are in flight, then compare fixed Tier 6–7, 8 and 10 Command Bastion. Run the separate natural-entry traces in section 10 before claiming those tiers are attainable without perfect play. Do not add expert tiers or level every weapon before that review. |

**Preserve the combat order.** The current nonterminal sortie can acknowledge a wave clear before resolving an incoming bolt on the same step. Record the new credit at clear, then settle it after accepted damage, without moving the base combat events. Use stable route, wave and credit IDs so each award can be applied once. Preserve the final core kill's existing precedence, salvage and score; no floor award at zero lives. Keep any per-shot damage, movement and split behavior in the shot that was fired so later tier changes cannot rewrite it. A continuous beam would need its own clear rule if it enters a later pilot.

**Keep Phase O separate.** Current, one-hit and no shield still use the same fixed power and fixed pattern clock in the internal shield comparison. No campaign shield change, random drops, wider rollout, or new public mode follows from these pilots.
