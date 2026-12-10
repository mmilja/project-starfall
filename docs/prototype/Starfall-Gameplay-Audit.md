# Starfall gameplay audit

Source: [GitHub main at `24625b46`](https://github.com/mmilja/project-starfall/commit/24625b46e469dd34b7d7e8a2201c9f0f45749499). Read-only review of the six original campaign sectors, both shipped remixes and six distinct bosses. Covers 33 ordinary campaign waves, six ordinary remix waves and eight boss encounters across those routes. No game runs, balance verdicts, or implementation changes. Clock values are relative to wave entry, not measured idle time. Names below are readable forms of authored IDs.

This is the single place to add future gameplay audits. Record the source revision, separate authored behavior from observed results, and leave the implementation order in the existing plans.

## What to check first

1. **Dead Colony, Furnace Approach.** The opener starts at 0 s, but the next rail warning is at 21.5 s and the Wraith at 24 s. Fast kills may be punished with waiting. Check this first, then compare the four other Dead Colony waves with a late entry at 22–25 s. If confirmed, favor an earlier existing entry or overlap over another enemy, an unexplained timer or randomization.
2. **The Hive, Split Brood and Outer Comb.** Coordinator-first can be the right choice and still leave stationary escorts without linked fire. Check how long it takes to resolve the escorts without sacrificing the reward for a smart kill. Look for the same pattern in Relay Wall and Escort Blind.
3. **Orbital Defense, Wraith Sweeps into Center Flanks.** The same pair appears in waves 6, 7 and 9 with the same spawn timings. Judge whether the supporting fire changes where you want to go or what you want to shoot first. Preserve Bastion Lane as a contrast.
4. **Event Horizon, Lens Array.** A prelaunch emitter kill can suppress a curve while its authored end still gates the wave. Later distinguish a real, committed curve (keep it) from waiting for a curve that never fired. Preserve Gate Rim and Anchor Bridge as useful changes of pace.

[Wave Director](https://github.com/mmilja/project-starfall/blob/24625b46e469dd34b7d7e8a2201c9f0f45749499/game/combat/wave_director.gd#L370-L395) waits for scheduled spawns, survivors, active mines, and authored hazard windows. Non-carrier flyers may exit; holding enemies still need a kill. Required carriers do not leave on route completion. The original Event Horizon Lens waves use an emitter check for spawning a curve, while clear uses the authored end time. The J01 controller-specific cancellation path is separate.

## Wave-by-wave notes

### Orbital Defense ([encounter data](https://github.com/mmilja/project-starfall/blob/24625b46e469dd34b7d7e8a2201c9f0f45749499/game/combat/encounters/opening_waves.tres))

| Wave | Player decision to look for | Clear blocker or repetition risk |
| --- | --- | --- |
| Scout Entries | Read the first pair of mirrored dives, then switch sides for the second pair. | Second pair starts at 11.0 s; early kills can leave a gap before the same decision repeats. |
| Rook Lanes | Line up a shot on the marked carrier while another Rook and a later diver threaten the lane. | Carrier kill plus all scheduled/live entries; the diver still enters at 7.0 s. |
| Staggered Dives | Respond to alternating dives, then prioritize the Needle carrier. | Carrier enters at 9.0 s; it must die, while the two earlier divers can leave. |
| Relay Formation | Kill the Relay early or deal with the Rooks once protection ends. | Relay carrier must die; surviving Rooks can keep the wave open until exit or defeat. |
| Bastion Lane | Get out of the warned lane, then punish the open core. | One Bastion; its repeat attack and opening keep a surviving target relevant. |
| Wraith Sweeps | Intercept a sweep or stay out of its pass, then mirror the response. | Second Wraith scheduled at 7.0 s; first can naturally exit around 6.0 s, earlier if killed. |
| Center Flanks | Handle Rook fire while working around the two known flanking sweeps. | Same Wraith spawn definitions as Wraith Sweeps; late sweep still due at 7.0 s. |
| Guarded Dives | Remove protection from the Bastion or play its window while the divers cross. | Two divers can exit; a surviving Relay can require a kill after its protected target dies. |
| Offset Passes | Choose whether to take the shield-carrying Rook or the Bastion opening first. | Reuses the same Wraith pair again; surviving Rook fire or Bastion lanes are stronger pressure than the repeated pass by itself. |
| Iron Warden | Read the boss tells and decide which subsystem to spare for salvage. | Boss defeat; this is a different loop from ordinary wave cleanup. |

### Dead Colony ([encounter data](https://github.com/mmilja/project-starfall/blob/24625b46e469dd34b7d7e8a2201c9f0f45749499/game/combat/encounters/dead_colony.tres))

| Wave | Player decision to look for | Clear blocker or repetition risk |
| --- | --- | --- |
| Approach | Take the marked rail gap while Rooks cover different approaches. | First rail ends at 8.3 s; third Rook is scheduled at 23.0 s. The second Rook can still be active; 14.7 s is the authored interval, not measured downtime. |
| Salvage Line | Go for the required carrier or break the Relay-protected escort first. | An additional patrol Rook is scheduled at 22.0 s regardless of earlier kills. |
| Broken Conveyor | Move between alternating rail gaps while Needles dive. | Second rail ends at 20.3 s; another Needle enters at 25.0 s. |
| Loading Bay | Decide whether to cross for the timed charge after the sweep, then punish a Bastion opening. | The timed charge at 5.0 s offers a transition; Bastion enters at 8.0 s and stays until defeat. |
| Relay Gantry | Get through the central rail gap while dismantling a protected Rook pair. | Rail ends at 9.3 s; patrol Rook due at 22.0 s. Earlier survivors may still exert pressure. |
| Furnace Approach | Handle a patrol Rook, then read a late rail warning and Wraith crossing together. | Rook enters at 0; rail warning at 21.5 s, Wraith entry at 24.0 s. Fast Rook defeat cannot advance the scheduled beat. |
| Foundry Sentinel | Use the gap and exposed opening; choose whether to spare the coil. | Boss defeat, with a different positional and salvage decision than ordinary waves. |

### Crimson Nebula ([encounter data](https://github.com/mmilja/project-starfall/blob/24625b46e469dd34b7d7e8a2201c9f0f45749499/game/combat/encounters/crimson_nebula.tres))

| Wave | Player decision to look for | Clear blocker or repetition risk |
| --- | --- | --- |
| Red Inlet | Read one marked ambush and handle the follow-up diver. | Both Needles must resolve; distinguishes teaching from the later overlapping marks. |
| Split Signal | Read a Rook entry and change approach as the later Needle ambush arrives. | Needle pair starts at 8–9 s; check whether early Rook kills leave a lull before the second read. |
| Escort Blind | Prioritize the protecting Relay or handle a shot before protection changes. | Both hold. If the Rook dies first, the unsupported Relay can remain as cleanup. |
| Crosswind | Read the announced sweep then reposition for the marked Rook. | Wraith at 2 s, Rook at 9 s. Wraith’s route is 5.5 s after its reveal clock starts; a fast kill can expose a gap before the Rook. |
| Beacon Approach | Choose whether to grab the timed missile pickup before the Bastion opening. | Pickup at 6 s, Bastion at 7 s; compare with Loading Bay’s similar sweep-to-heavy recovery rhythm. |
| Veil Frigate | Use marked exits and decide whether to spare the emitter. | Boss defeat; emitter preservation creates a clear reason to change target priority. |

### The Hive ([encounter data](https://github.com/mmilja/project-starfall/blob/24625b46e469dd34b7d7e8a2201c9f0f45749499/game/combat/encounters/hive.tres))

| Wave | Player decision to look for | Clear blocker or repetition risk |
| --- | --- | --- |
| Outer Comb | Read one formation’s firing order, or kill its signal ship to cancel future launches. | The formation members hold; killing the signal ship does not clear both escorts. |
| Split Brood | Choose which side’s firing order to interrupt as the second group joins. | Two holding formations. Removing both coordinators early can leave several escorts without future linked shots. |
| Feeding Lane | Pick between the center Rook’s immediate pressure and the later linked order. | The Rook can sustain pressure; check the escort tail after both Rook and coordinator are gone. |
| Shedding Chamber | Dodge the independent dive while reading the linked order and considering the shield pickup. | Diver adds a distinct movement demand; after it and the signal ship are gone, escorts remain on hold. |
| Queen’s Corridor | Choose whether to break the Relay protection, cross the Bastion lane, or split the firing order. | Strong combination. The unsupported Relay or escorts can still hold the ordinary clear after active threats are gone. |
| Brood Regent | Use firing-order cues to plan a core opening and a salvage choice. | Boss defeat; carries the formation lesson into a different ruleset. |

### Event Horizon ([encounter data](https://github.com/mmilja/project-starfall/blob/24625b46e469dd34b7d7e8a2201c9f0f45749499/game/combat/encounters/event_horizon.tres))

| Wave | Player decision to look for | Clear blocker or repetition risk |
| --- | --- | --- |
| Gate Rim | Learn mirrored curve previews without needing to shoot an enemy. | Two authored curves; the ending is an evasion beat rather than an enemy hunt. |
| Flyby | Decide whether to line up on the moving Rook or cross for the weapon pickup while curves pass. | Rook defeat/exit plus the curve schedule. The last curve can still require movement after the Rook leaves. |
| Lagrange Pocket | Use the familiar Rook pass and read a single curve while choosing whether to take the shield. | Same Rook route and first attack timing as Flyby; fewer curves and a different pickup may read as relief or repetition. |
| Lens Array | Stop an emitter or use the preview to dodge its curve, then reassess from the other flank. | Lens ships can exit. Clear still waits for the authored curve window if the emitter dies before launch; this is a possible wait with no matching attack. |
| Anchor Bridge | Move through the marked rail gap while planning around a curve; no enemy hunting. | Rail and curve clocks drive the ending. Preserve this varied hazard-only beat. |
| Gravity Custodian | Read the curved attack and take a core opening, with a regulator salvage decision. | Boss defeat; validates whether earlier previews taught a transferable response. |

### Final Armada ([encounter data](https://github.com/mmilja/project-starfall/blob/24625b46e469dd34b7d7e8a2201c9f0f45749499/game/combat/encounters/final_armada.tres))

| Wave | Player decision to look for | Clear blocker or repetition risk |
| --- | --- | --- |
| Picket Line | Quickly read a marked ambush and reposition for the wing Rook. | The two Rooks can exit. A useful recap, though near the familiar Crimson opening rather than a new decision. |
| Relay Wall | Interrupt the escort firing order or handle the Bastion lane and punish its opening. | Bastion can sustain pressure. Coordinator-first can expose an escort cleanup once Bastion is also gone. |
| Fleet Gate | Cross a rail gap, then choose whether to kill the Lens before its curve or handle both curve directions. | Lens-linked curve can be suppressed, but the independent mirrored curve remains authored; still a dodge decision after an early kill. |
| Command Bastion | Read the combined boss cues and take the flagship core opening. | Boss defeat; preserve the finale’s distinct timing and salvage routing. |

## Shipped remixes

These two Phase I remixes are playable from the corresponding sector briefing after the original clear. They add six ordinary waves and reuse two campaign bosses; the four planned remixes are excluded. Both remixes retain independent route records. Their optional Phase L goals are not present in this build.

| Route and wave | What changes the player's choice? | Where could pressure fall away? |
| --- | --- | --- |
| [Crimson: Repair Beacon](https://github.com/mmilja/project-starfall/blob/24625b46e469dd34b7d7e8a2201c9f0f45749499/game/combat/encounters/crimson_nebula_remix.tres) | Read the marked flanker, then choose the Mender or its already damaged escort. Interrupting repair and racing the repaired target are different decisions. | Both ships enter at 2 s and hold. The Mender has one repair attempt; killing its escort first can leave a holding Mender with nothing to repair, while killing the Mender first can leave a plain escort. Check both tails independently. |
| Crimson: Crossfire Relay | Approach the required Broadside carrier around its locked lane, or move for the opposite marked exit. The carrier earns Threadbeam on victory. | The carrier holds and fires its authored lane; the flanker enters at 3 s and can leave. An early carrier kill still leaves the planned ambush, which is short and readable on paper. |
| Crimson: Double Exit | Read alternating marked exits, then decide when to interrupt a second repair pair before the separate elite Broadside threat. | Entries at 0, 5, 6 and 11 s. Check that the second repair asks something new after Repair Beacon; the late 11 s arrival can become the only blocker if the repair pair is handled quickly. |
| Crimson: Veil Frigate | The same marked exits and choice to spare the emitter as in the campaign. | A familiar boss can make the new entry gear easier to compare; do not score it as a new pattern. |
| [Hive: Sporefield](https://github.com/mmilja/project-starfall/blob/24625b46e469dd34b7d7e8a2201c9f0f45749499/game/combat/encounters/the_hive_remix.tres) | Deny mine deployment, defuse the placed mine before it arms, or take an open lane. Those outcomes should remain distinct. | The Mine Layer holds after its single deployment. A surviving mine can keep the wave open until defused or expired. Don't mistake intentional mine pressure for enemy cleanup. |
| Hive: Cut the Link | Prioritize the required Mine Layer for Interceptor Pod or stop the Conductor before linked fire. | The stationary escorts don't leave when the signal ship dies. If the mine was prevented or cleared, check how long the remaining escorts take to resolve without a linked threat. |
| Hive: Broken Comb | Handle a repair pair and decide whether to deny the mine as the Broadside arrives later. | The Broadside arrives at 6 s; it may keep the decision alive where earlier enemies stop creating pressure. Check whether fast removal of the earlier threats leaves a clear setup for the lane or just a wait. |
| Hive: Brood Regent | The original firing order and choice to spare the organ, now reached after a mine and repair route. | Reused boss; compare player decisions, not a purported new boss moveset. |

## Boss variety and disabled attacks

The common rhythm is **read the tell, survive the attack, take the core opening**. That is useful consistency, but the fights should differ in which subsystem the player wants to break or preserve. A repeatable risk is successfully removing danger only to sit through the same cycle. This is separate from chasing a surviving ordinary enemy.

| Boss | Distinct player decision | Focused follow-up if it feels repetitive |
| --- | --- | --- |
| [Iron Warden](https://github.com/mmilja/project-starfall/blob/24625b46e469dd34b7d7e8a2201c9f0f45749499/game/combat/iron_warden.gd) | Pick among shield, missiles and plasma rather than treating every part as a mandatory target. Surviving parts matter for salvage. | Compare core-first with one subsystem removed; keep this as the reference for whether a subsystem changes the next decision. |
| [Foundry Sentinel](https://github.com/mmilja/project-starfall/blob/24625b46e469dd34b7d7e8a2201c9f0f45749499/game/combat/foundry_sentinel.gd) | Break the rail controller for safety or keep reading bays; preserving the coil keeps a salvage option as well as a bolt threat. | Its warning, pulse, bolts and opening are on the same phase clock even if a part is gone. Check whether a disabled beat reads as earned relief or a dead stretch. |
| [Veil Frigate](https://github.com/mmilja/project-starfall/blob/24625b46e469dd34b7d7e8a2201c9f0f45749499/game/combat/veil_frigate.gd) | Use the marked exit or remove the emitter for shorter covered time and longer openings, giving up its salvage. | Good comparison case: a subsystem kill visibly changes the rhythm. Compare both routes before touching the cycle, especially because it is reused in Crimson Remix. |
| [Brood Regent](https://github.com/mmilja/project-starfall/blob/24625b46e469dd34b7d7e8a2201c9f0f45749499/game/combat/brood_regent.gd) | Pick off an outer assembly or keep the signal organ for salvage and read the firing order. | When a show/fire beat is suppressed, verify the next opening is still obvious; compare how long the player waits in campaign and remix. |
| [Gravity Custodian](https://github.com/mmilja/project-starfall/blob/24625b46e469dd34b7d7e8a2201c9f0f45749499/game/combat/gravity_custodian.gd) | Preserve the regulator and plan around the curve, or disable it and simplify the approach. | The core-open time still keys off the curve window even when the regulator can no longer fire. Check whether the player can tell why the core is still sealed. |
| [Command Bastion](https://github.com/mmilja/project-starfall/blob/24625b46e469dd34b7d7e8a2201c9f0f45749499/game/combat/command_bastion.gd) | Choose which familiar threat to suppress: ambush, linked fire, or curvature. | The fixed cycle still visits a missing attack's slot. A player with multiple parts already down may face several quiet beats. Check whether this rewards prioritization or just delays the ending. |

## What to check when testing resumes

These are hypotheses for existing verification, not new implementation items. Compare matched starter gear and the same entry state. Track the **last consequential threat, remaining clear blocker, and time to the next wave** separately. Where an extra hold is observed, distinguish a healthy breather, scheduled enemy, quiet survivor, suppressed hazard, and committed hazard. Do not equate any fixed interval in the source with measured downtime.

1. **Check the earliest win first:** Dead Colony’s Furnace Approach, fast Rook kill versus leaving it alive and dodging. If the fast route goes quiet until the rail, review that timing before considering new enemy variants.
2. **Check smart kills across routes:** Hive Split Brood and Hive Remix Cut the Link, coordinator first versus dodging one linked volley. Compare the escort-only tail without making the successful interruption less valuable.
3. **Check canceled versus committed attacks:** Event Horizon Lens Array and Gravity Custodian. Leave a fired curve intact; inspect what remains when it never launches. On the boss, separate the opening warning from actual hazard duration.
4. **Protect variety already present:** keep Gate Rim and Anchor Bridge as hazard-only beats, Bastion Lane as a single active threat, and the Veil Frigate emitter as a reference for a part kill that changes the rhythm.
5. **Leave the queue alone:** if a result confirms a pacing problem, prefer an existing spawn time, route or narrow clear condition. Do not turn this evidence log into a PR list. Phase O remains the roadmap endpoint, and seeded wave variants remain a parked proposal.
