# Starfall — Technology Hunt campaign proposal

**Status: design proposal for review; not an implementation decision.** RC6 qualification and its two approved convenience additions continue separately. The existing six-sector campaign, four modes, Classic field, physical rewards and tier survival remain the foundation.

## 1. Identity

**Player promise:** *Steal their technology. Your firepower is your life.*

Starfall is a vertically scrolling shooter where every unshielded hit costs a weapon tier, and an unshielded hit at tier one ends the sortie. Build power through physical pickups. Study how enemies use unfamiliar equipment, then recover that technology yourself. Destroying a boss component can make a fight easier while forfeiting its intact salvage. You decide what to shoot, what to spare, and when to move.

The pitch must be felt in the first two minutes, not merely written on the title screen. An early player should experience a four-step story: see a dangerous enemy attack, work out a counter, receive a tangible opportunity to take its technology, feel the improvement while preserving their fragile rank. We deliberately avoid promising that every enemy weapon can be equipped; only actual defined salvage is recoverable.

### Existing strengths, current weakness

RC6 already has distinct long primary ladders, eight secondary paths, six utilities, visible physical drops, authored source protection and actual boss-part salvage, randomized legal encounters with fixed gates, retreat and reinforcement consequences. Its numerical evidence confirms useful target priority and accessible low-entry recovery; it does not prove fun. The missing ingredient is a longer **sequence of evolving decisions** within each sector, rather than a larger number of similar formations. We should combine existing systems into authored miniature stories, with each sector giving the player a reason to remember and replay it.

## 2. A longer campaign is an outcome, not the design metric

Target Normal 45–60 minutes for a successful campaign, inclusive of boss fights but excluding menus and deaths. Expert ~60–80 minutes. Bullet Hell and Expert Bullet Hell retain approximately the length of their corresponding mode, but change the challenge. These are proposed ordinary-player targets, not verified clear durations or hard timers. Expert players can finish more quickly if decisive; never force them to wait on an empty screen. RC6 currently has six sectors of at least two minutes and substantially shorter runs.

| Sector | Normal ordinary clear target | Central question |
|---|---:|---|
| Orbital Defense | 6.5–7.5 min | Do you interrupt the attacker or collect the first new technology? |
| Dead Colony | 7–8 min | Which machine or route do you disable before crossing a constricted industrial lane? |
| Crimson Nebula | 7.5–8.5 min | Which target is genuine, and when do you change firing lanes? |
| The Hive | 8–9 min | Do you break the command chain now or eliminate the units that could return? |
| Event Horizon | 8–10 min | Which visible field emitter creates the dangerous path, and when can it be interrupted? |
| Final Armada | 9–11 min | Can you dismantle the fleet and preserve the boss technology you actually want? |
| **Total** | **46–54 min** | Six distinct escalating lessons, not six copies |

A sector has four authored acts plus its boss. A typical 8-minute route might use opening 50–70s, first strategic encounter 70–95s, protected elite / recovery demonstration 75–110s, a mixed finale with reserve consequences 95–145s, then a boss of roughly 60–110s. These are content lengths, not enforced timers; actual time emerges from player clearance and finite source behavior.

### Pacing rules

1. A tactical episode has a known threat source, a readable opening, a player response, a consequence, and a short payoff. Story through play, no mid-fight explanatory panels.
2. Keep fixed authored gates inside the current non-linear threat-budget system. Widen legal encounter libraries within each act, rather than repeat a fixed sequence or arbitrarily multiply the existing budget. Each enemy has its calibrated base threat; overlapping threats include interaction cost and legal dodge corridors. Determine per-act q values from the actual source grammar before implementation (do not assume that triple duration requires triple q).
3. When a formation is resolved, start its successor as soon as entry/warning safety allows. Never lengthen a sector by delaying the next decision, forcing cleanup of harmless enemies, or holding an invulnerable boss with no meaningful dodge.
4. Escaped enemies may contribute to a finite, pre-budgeted later reinforcement. They never multiply endlessly or cause a fatal spiral. Preserve physically visible entry/exit. Every major hazard still has a visible interacting source.
5. Pressure rises across acts, with deliberate brief recovery beats and varied peaks. A plateau is acceptable if choices get harder through grouping rather than HP. Keep Classic unless later human evidence justifies changing it.

A **meaningful decision** is a choice where a player action changes a subsequent measurable outcome: a firing channel disabled, a later reinforcement avoided, a different safe route opened, a salvage source preserved, or a physical pickup collected. Killing the same targets in different order without an actual consequence is not a meaningful decision. Aim for a new meaningful choice roughly every 15–25 seconds during active sections, not a compulsory countdown or a constant barrage. The standard is no prolonged empty-screen intervals and no redundant filler.

## 3. Make every sector a technology hunt

Not a new game mode or quest screen. The existing enemy-demonstration, source and recovery systems become an authored sequence: **witness → learn → encounter a harder version → recover → apply**. An optional Hangar recovery focus can highlight an existing reachable target using its actual icon and source, not create new loot odds or alter manifest selection. Only the already-authenticated carrier/boss part can bank the item. Existing equipment discovery is sufficient to support this; no new permanent equipment is required to prove the concept.

### Example: an Orbital technology hunt

- **Witness:** a protected attacker reveals the unfamiliar firing pattern in a safe readable window. Player evades it or sees a clear shield interaction; the demo is not bypassed by holding fire before the enemy arrives.
- **Learn:** the same attack returns with a second threat, so the player must reposition or choose which attacker to interrupt.
- **Interception:** a later genuine field carrier offers a physical equipment recovery. The carrier's source must be readable, finishable and eligible only through existing proof. A player chooses to pursue the capsule at risk of crossing a shot lane, or concentrate on survival.
- **Boss:** an Iron Warden with distinct, visually integrated functioning weapons and protection. Destroying a dangerous component removes its future attacks but loses its intact salvage opportunity. Leaving it intact means enduring those attacks while dismantling other obstacles. Select one valid intact component after victory under existing rules; no claim that a destroyed component still drops intact gear.
- **Payoff:** the equipment arrives in the Hangar with a depiction of the same pattern witnessed during combat. Replaying a cleared sector can pursue another eligible component or field recovery, without bypassing the originals-first campaign unlock rule.

### Sector treatment, all six

**Orbital Defense — Learn to read and recover.**  
Act 1: Scout paths, slow gunner and a single protected opening. Act 2: two objects requiring a coordinated reposition, early demo enemy introduces recoverable gear. Act 3: relay-coordinated carrier interception; a bounded elite formation can retreat and return later. Act 4: a mixed Rook/Scout/Relay sequence asks the player to choose interception versus the most immediate threat. Boss: Iron Warden, its independently functioning cannon/rack/core; a choice of preserved component. Beginner mistakes should be survivable through pickups, not hidden lives.

**Dead Colony — The industrial gauntlet.**  
Act 1: rail machinery and source-visible charging beam, slow armoured Rooks. Act 2: gantry formation opens and closes safe lanes. Act 3: a mobile Rail Tender/relay escort elite introduces/recalls rail, disc and anchor behaviors with visible placement and actual later carrier sources. Act 4: escaped formation reappears around a narrower conveyor route; neutralize the firing source or intercept the carrier. Boss: Foundry Sentinel, moving machinery and two meaningful part-opening windows; preserving the coil competes with interruption. Exact source origins and safe gaps are shown through the emitter, not text overlays.

**Crimson Nebula — Deception and commitment.**  
Act 1: distinguish real attacks from decoys by silhouette and movement. Act 2: moving jammer and split-fire formations force lane selection; no unavoidable invisible fire. Act 3: protected elite presents a Threadbeam tracking threat and later legitimate recovery, with paths to break line of contact. Act 4: delayed split/fork pressure and return of escaped attackers reward moving while retaining target contact. Boss: Veil Frigate, an emitter with a clear firing window and a distinct intact recovery choice. The test is identifying and committing to a target, not simply higher enemy HP.

**The Hive — Cut the chain or clean up.**  
Act 1: carrier flies a formation into position, escorts protect/deploy. Act 2: coordinator gives real orders; commander-first relief versus escort-first prevention of return. Act 3: an elite protected brood deployment presents the secondary recovery sequence, with an explicit opportunity to collect the real capsule. Act 4: retreat reserve returns as a visible mixed formation, with one cap and no endless chase. Boss: Brood Regent, independent parts and supporting signal organ; attacks change when a part is disabled. A player can intentionally preserve the signal organ for recovery, at the cost of a harder fight.

**Event Horizon — Reclaim the field.**  
Act 1: emitter moves into field while visibly protected; projectiles collide with its shield. Act 2: timed vulnerability or repositioning opens a path. Act 3: connected emitters and the west Lens recovery create a choice between retaking safe space and interception. Act 4: overlapping curved attacks and source-visible beam charging, never arbitrary rectangles from nowhere. Boss: Gravity Custodian with functional regulator and independent lens attacks; priority and intact Flux component are meaningful. Preserve existing source interactions and readable dodge corridors.

**Final Armada — Break the fleet.**  
Act 1: distant ships advance as scenery until a genuine active combat source enters; distinguish decorative from dangerous ships. Act 2: command/escort pairs combine familiar patterns, reinforcing escaped enemy groups at a bounded gate. Act 3: a protected elite battery demonstrates signature attacks and later Signal Dart recovery. Act 4: fleet gauntlet combines previously learned roles and forces target priority without simultaneous unreadable channels. Boss: Command Bastion, layered but integrated parts, mobile attack windows, tactical choices and clear payoff. Final fight should test all earlier skills, not merely be the longest HP bar.

Mini-boss candidate in each act-three is an existing elite-sized encounter/role combination with a finite special attack cycle; use actual current roster first. A new named boss/ship is a separate art/content decision if existing roles cannot deliver the mechanic. No placeholder shapes or unexplained attacks.

## 4. Progression and replay

Keep the existing rank survival rule and fixed progression identity. We should not automatically scale enemy HP to the player's current rank or increase the global damage curve. A longer run means more opportunities and more exposure to contacts, not automatic maximum tier.

- Design around the approved expected Normal ~10 and Expert ~15, with hard headroom 20/30; the existing actual baseline may exceed those depending on collection. Calibrate per-act recovery tokens and target curve against real observed distributions after content changes, rather than introduce new arbitrary drop percentages. Preserve adaptive recovery for low ranks and diminishing chance for high ranks.
- Separate weapon rank from permanent technology. Weapon tier increases current sortie power; unshielded contact at >T1 removes one tier, fatal at T1, and shield pickups absorb a hit up to cap 3. Gear unlocks persist only through authenticated field recovery + clear or intact boss selection.
- An optional target recovery highlight points to actual attainable gear. Choosing to chase a capsule costs movement and exposes the player to threats; not every resource should be pursued. No extra collection reward or automatic luck manipulation.
- Keep six authored originals-first sectors and existing standalone replays. Longer campaign requires **suspend/resume at sector boundaries**. Save a versioned authenticated campaign origin, ordered banked receipts, next sector and accepted carry fitting/rank atomically after a successful clear. Resume exactly the next legitimate sector; no restarting mid-wave, no ability to repeat an earlier checkpoint to mint progression, no hidden extra resource grant, no standalone unlock bypass. User can still abandon/start from original Sector 1 or retry current eligible sector with fresh variation. Existing full-campaign authority and four distinct mode records remain; this requires explicit design/implementation verification before extending campaign length.

| Mode | Content difference | Duration direction |
|---|---|---|
| Normal | Baseline six hunts and their strategic forks | 45–60 min target |
| Expert | Smarter defensive windows, active coordinated plans and extra act/unique boss; not just more health | 60–80 min target |
| Bullet Hell | Corresponding Normal encounter acts but denser readable projectile patterns and movement decisions | Same approximate Normal length |
| Expert Bullet Hell | Expert tactical decisions plus projectile pressure | Same approximate Expert length |

Gear hunting and rerollable legal formations make standalone sectors meaningful for replay. Do not make every player finish all four long campaigns to obtain a useful basic build. New optional long-mode content, achievements or evolution trees are not part of this design.

## 5. How we tell whether it is more fun

Automated tests can rule out filler and broken authority before human testing. They cannot establish enjoyment. Compare pinned RC6 and the proposed expanded route using the same fitted gear and actual source observation.

- **Activity:** time spent under active readable threat / time waiting for next meaningful decision; max quiet interval, time between resolved formations and next intended action. Report real measurements rather than infer length from wave count.
- **Choice:** matched policies commander-first vs escort-first, threat-source-first vs carrier-first, disable vs preserve boss part. Measure actual changes in future reserve and available salvage, hits, time, return behavior. Center-hold shouldn't gain the same results for free in tactical scenes, while valid fast clearing remains a mastery reward.
- **Recovery:** match low/expected/high ranks and shield state across all modes, plus finite pickup reach/misses and conditional end ranks. No forced damage merely to balance a long campaign, no invisible rescue and no training-only grant.
- **Pressure:** actual calibrated q per act, source count, simultaneous channel duration, projectile counts, legal dodge paths at Classic geometry, boss windows, no artificial waiting. Increase interaction before HP. Keep usual skill-based weapon growth greater than later sector enemy health growth.
- **Player perception later:** ask whether they can name a decision they made, remember each sector's identity, want to replay for specific gear, understood how to obtain the technology, and felt a run rewarded mastery rather than lasted too long. Avoid equating survival or automated clears with fun. If an act fails to create a memorable new situation, cut it, even if the campaign gets shorter.

## 6. Proposed implementation sequencing (not authorized yet)

1. **D01 — Encounter/story inventory.** Pin RC6 exact source, measure actual per-sector durations, pressure, existing authored source/loot opportunities. Build act-level content manifest and budget/calibration table for all six sectors, four modes. No mechanical edits yet.
2. **D02 — Campaign resume authority.** Design and verify sector-boundary atomic checkpoint, all four modes, old save migration, interrupted save and retry, independent mode records and no authority bypass. This prevents a long campaign from becoming a time burden.
3. **D03 — Shared act director.** Extend existing legal budget/gate framework for four acts plus boss, finite return reserve, transition rules, and optional source-recovery cue. No new randomized system that bypasses current manifests. Reuse existing enemy role grammar and actual source signals.
4. **D04–D09 — Six sector content packets**, one per sector with signature act and source/recovery treatment as above; real measured encounter costs and legal warnings. Every sector implemented before candidate review, not a single-sector-only prototype. Independently authored chapter content can be developed in parallel; shared authority changes remain sequential.
5. **D10 — Mode-specific variants** across all six sectors; tactical Expert extension, projectile-focused Bullet modes matching duration, no blanket multiplier. Keep fixed HP/rank ladders unless evidence justifies scoped changes.
6. **D11 — Actual numerical recovery/boss calibration** across all routes, four modes, three rank bands and multiple roots; demonstrate measurable tactical payoff, correct source origins and carry, compare RC6. Document deliberate no-op decisions instead of gratuitous balance edits.
7. **D12 — Presentation and player pitch** using existing Ceramic Patrol art, source-visible entrance/charge/attack, gear witness/learn/recover cues and concise briefing; add new art only for approved content.
8. **D13 — Full integrated qualification and private candidate** if owner requests. Preserve focused CI every PR, full checkpoint every fifth/high risk/release. Final human playtest determines whether length and identity actually land.

Do not queue code until the owner reviews this proposal. The existing RC6 implementation and next test archive remain independently qualified. Our real priority is a campaign where every additional minute creates a decision the player remembers.
