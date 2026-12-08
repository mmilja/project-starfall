# Project Starfall — Phase I design

Post-launch design draft · 6 December 2026

## What Phase I adds

Phase I makes the campaign worth revisiting with a different ship build. Two new enemy roles and one elite variant change targeting, movement and defensive choices. Two optional encounter remixes put those enemies into existing sectors. Three sidegrades give players a new option for each equipment slot. Two hull styles, three cosmetic slots and three saved loadout presets let players make those builds their own.

The design builds on Phase H’s six-sector Windows release, its banked sector clears, the existing three equipment slots and the shared Vanguard fitting system. Every Phase I encounter has a starter-gear clear route. New modules have deterministic sources and work in the rest of the campaign. [Phases E–H design](https://github.com/mmilja/project-starfall/blob/main/docs/design/Project_Starfall_Phases_E_to_H_Design.md)

| Area | Phase I deliverable |
| --- | --- |
| Enemies | Mender, Mine Layer and Broadside Rook |
| Encounters | A short Crimson Nebula remix and a short Hive remix, each with three authored waves and its existing sector boss |
| Equipment | Threadbeam primary, Interceptor Pod secondary and Quick-Charge Cell utility |
| Appearance | Eclipse Wing and Prism Veil, plus style-compatible wingtip kits, exhaust shrouds and liveries |
| Loadout management | Three named presets, each saving a complete equipment and appearance combination |

## Enemy design

| Enemy | What it does | What the player can do | Readable tell |
| --- | --- | --- | --- |
| **Mender** | During a stationary repair window, restores a bounded amount of health to one authored ordinary escort. | Pick off the exposed Mender, finish the wounded escort before the pulse, or use sustained damage to break through. | A segmented tether points to the recipient. The ends close inward during the wind-up. |
| **Mine Layer** | Marks a lane and deploys a single destructible mine that arms after a warning, then occupies the lane briefly. | Hit the Layer before deployment, destroy the mine during arming, or take the marked route around it. | A ground bracket and shrinking fuse mark the mine. A solid striped boundary marks the active lane. |
| **Broadside Rook** | Alternates two fixed, reflectable side volleys. The first volley leaves the opposite side open. | Move to the quiet side early, tap-reflect a volley, or rush damage during the recovery beat. | A left or right barrel extends and lights together with an outlined firing lane. |

**Mender.** Give each Mender one eligible escort by stable spawn ID. Its first completed pulse restores up to 20% of the escort’s maximum health as an initial tuning value. Consume its single repair on a successful pulse. Resolve lethal damage before the repair releases. A dead, exited or out-of-range escort ends the attempt without a restore. The recipient stays targetable through the tether. The Mender remains exposed during wind-up and follows its existing route and clear behavior after the attempt. Give the fixture coverage for missing, undamaged and already healed targets. Use ordinary escorts for this batch so healing stays predictable around carriers and bosses.

**Mine Layer.** The Layer indicates placement before deploying. It keeps at most one unresolved mine per unit. During arming the mine takes normal player projectile damage and can be defused. Resolve eligible player hits before activating the lane on the transition step. Once active, the striped lane behaves as a heavy hazard and uses the existing damage and invulnerability rules. A deployed mine completes its own lifetime if the Layer dies. Its cue remains visible during that time. The wave waits for any remaining mine cues or active lanes to resolve before the next wave begins. Retry and departure clear the mine and timers with the run. Defusing awards no separate score. The encounter always leaves enough clear width and time to reach an escape at starter speed.

**Broadside Rook.** Build it on the existing Rook threat and projectile behavior. Author the order and lane widths per spawn. The lane locks when its tell starts and stays fixed through the volley. Give the player time to cross during recovery before the second lane locks. Its bolts use standard reflect and absorb rules. The unit stays targetable during both warnings and recovery.

Draw each cue above fog, background and ship cosmetics. Preserve its shape with reduced flash and shake. Record the worst intended starter position, time to the opening, and hit or dodge result for every mixed threat in the wave sheets.

## Remix encounter design

Each remix opens after the player banks the corresponding original sector clear. Sector Select shows the original campaign route and its **Remix** route as distinct entries within the sector briefing. Display a remix personal best, unlock hint and difficulty description. A remix win records its own completion and best and can bank existing salvage from its reused boss. Campaign prerequisites, original clears and original bests are driven by the original sector route. Retry, Hangar return and Results retain the chosen route. On failure or abandonment, clear the remix’s pending recoveries under the standard rules.

| Wave | Crimson Nebula Remix | The Hive Remix |
| --- | --- | --- |
| 1 · Teach | **Repair Beacon.** Reveal a single Mender and ordinary damaged escort from a marked exit. Give the player a clean shot at both. Award a weapon-tier pickup. | **Sporefield.** One visible Mine Layer places one isolated mine. Give the pilot time to defuse it or move around it. Award a weapon-tier pickup. |
| 2 · Recovery | **Crossfire Relay.** A marked, reachable Broadside Rook carries Threadbeam. Alternate its locked side lanes with a staggered ambush. Place an optional shield pickup near the recovery beat. | **Cut the Link.** A required Mine Layer carrier holds a reachable position. A Conductor schedules two escort volleys around the mine timing. Leave a safe flank and grant Interceptor Pod as pending salvage on carrier defeat. |
| 3 · Combine | **Double Exit.** Use sequential ambush exits. An exposed Mender supports one ordinary escort, then an elite Rook starts its warning after the previous opening is clear. Award a secondary pickup before the boss. | **Broken Comb.** Put one repair pair on a flank and one mine elsewhere. A later Broadside Rook pressures the previous escape after the mine clears. Give the pilot a secondary pickup before the boss. |
| 4 · Boss | **Veil Frigate.** Reuse the sector’s boss timings and existing emitter salvage. | **Brood Regent.** Reuse the sector’s boss timings and existing signal-organ salvage. |

The remixes are short replay routes. Time them separately from the original 5–10 minute campaign-sector target. Begin with one Mender group and one mine in a beat and use tested staggered overlaps before combining attacks. Use the same fixed scenario for keyboard and mouse testing. Score includes the usual eligible enemy and wave events, with distinct remix bests.

## Equipment sidegrades

| Module | Behavior and trade-off | Recovery and visible fitting |
| --- | --- | --- |
| **Threadbeam** · Primary | A narrow sustained beam ramps damage while it keeps hitting the same eligible target. Switching target, breaking contact or releasing fire resets the ramp. Weak opening damage and a single narrow line make it less effective against scattered formations and short openings. | Bank the marked Broadside carrier’s technology on a Crimson Nebula Remix victory. Fit an elongated emitter whose body details change at each tier, with a contained warm-up and steady-beam cue. |
| **Interceptor Pod** · Secondary | Spend one charge to clear up to four eligible hostile bolts in a short forward cone. Capacity is one, with normal charge pickups. The cone gives up the offensive effect and coverage of the starter launcher. | Bank the marked Mine Layer carrier’s technology on a Hive Remix victory. Fit a paired emitter with a visible cone pulse. |
| **Quick-Charge Cell** · Utility | Start with a smaller shield energy capacity and a shorter recharge delay. This favors repeated short defenses and gives up sustained absorption. Preserve the standard reflection window and per-contact costs. | Bank it when the profile records both remix clears. Fit a small twin-cell housing with a steady recharge-ready cue. |

**Threadbeam behavior.** Use fixed simulation-time hit ticks. Suggested starting point is a 0.6-second ramp, a low initial damage rate, and a capped sustained damage rate that can exceed the starter cannon against a single held target. Tune against the Mender’s escort and the Frigate’s short openings. Each of the three tiers changes the fitted emitter and increases damage while preserving one target line. Use the first eligible hit region on that line for the damage tick. Treat a boss part as a distinct target for ramp tracking so moving from an emitter to the core resets the ramp. Reset the beam and ramp on pause, run reset and equipment change. Keep the beam outcome independent of rendering and never credit the same kill twice.

**Interceptor Pod behavior.** Start by testing a 90° cone, about 160 logical units long. Use only hostile bolts marked as interceptable, including an eligible curved bolt within the actual cone. Heavy attacks and armed mine lanes keep their original rules. Remove eligible bolts in distance order with a deterministic tie break. Removal awards neither reflected-fire credit nor damage. Show the cone once per charge. Resolve the interception at the normal secondary update before that step’s hostile contact checks and keep the standard held-input protection against double spending.

**Quick-Charge Cell behavior.** Start at 80% of standard capacity and 65% of the standard post-release recharge delay. A fresh run fills to the effective cap, and every refill respects it. Show the available capacity and recharge state in the shield HUD. Use a single capped energy value throughout the existing run and shield systems. Tune cap and delay after comparing repeated Rook taps with a long absorb sequence.

**Run and save behavior.** Remixes use the same pending ledger and victory publication as the campaign. On the victory that completes the second remix, evaluate both clears from the candidate save and add Quick-Charge Cell before writing. Give each module one stable ownership ID. After a write failure, Results keeps the captured victory for a safe retry. After a restart, recover the last valid profile through the normal primary and backup rules. Classic campaign routes and rewards keep their existing IDs.

## Vanguard customization and presets

| Feature | Rule |
| --- | --- |
| **Eclipse Wing** | Unlock after banking all three Iron Warden modules. Evaluate existing ownership at upgrade and after a reward publication. |
| **Prism Veil** | Unlock after banking an Orbital Defense clear with Reflection Lens in the launch loadout and at least one successful reflect during that sortie. Track the reflect event in the run. Existing profiles qualify going forward because older saves lack that event history. |
| **Appearance slots** | Allow one wingtip kit, one exhaust shroud and one livery. Use the current catalog’s compatible IDs and per-style art, with a Stock choice in every slot. Owning a style makes its shipped overlays available. |
| **Preview and equip** | Preview a hull or overlay change before applying it. Apply writes the owned style and validated choices together. Cancel restores the saved appearance. Select stock for a missing overlay or one unsupported by the new style, with a message in the preview when a choice changed. |
| **Loadout presets** | Provide three nameable slots with explicit **Save Current** and **Apply** actions. Store primary, secondary, utility, hull style and overlay choices. Load a preset into the active build in one save, using the existing starter or stock fallback for an unavailable item and reporting the substitution. |

Use the authored **wingtips, exhaust and livery** categories for this batch. Only ship catalog entries whose art integrates with the hull and keeps the functional module visible. Imported layer art uses the existing offsets and pivot. The hangar and sortie resolve the same cosmetic parts, with equipment fittings above appearance overlays. Hull and overlay choices are cosmetic and share the same collision and muzzle definitions. Preserve recognizable tier changes and attack cues under both effects settings. [Vanguard styles](https://github.com/mmilja/project-starfall/blob/main/assets/catalogs/vanguard-styles/style_catalog.json) · [Customization catalog](https://github.com/mmilja/project-starfall/blob/main/assets/catalogs/vanguard-customization/customization_catalog.json)

Preset slots start empty for existing profiles. Manual equipment and appearance edits update the active build while keeping saved snapshots available. A save to an occupied slot uses the UI’s explicit overwrite action. Opening a preset preview leaves the active build intact until Apply succeeds. Keep the original gear, appearances, progress, scores and settings during migration. A write failure leaves the prior active build or preset intact and offers a retry. The launch snapshot is taken from the saved active build.

## Release criteria

1. Both remix routes clear with starter gear using keyboard and mouse and remain available alongside the original routes. Verify all recorded overlaps, both reused bosses, and the original and remix score histories independently.
2. Each new threat is recognizable with normal and reduced effects. After seeing each cue, players can describe what it signals and choose a workable response. Check whether at least two of five exploratory players voluntarily change a module or targeted recovery when replaying. Treat this as directional evidence.
3. Each sidegrade demonstrates an advantage and a cost in a remix and remains usable in the campaign. Reopen after saving and repeat the module, style and preset journey on a migrated Phase H profile.
4. The Windows candidate passes a fresh route, a migrated route, failure and retry of a reward write, and the densest remix performance capture against Phase H’s reference-PC baseline.

## Review decisions

- **Encounter scope.** Two three-wave remixes with reused bosses. Each remix introduces its new role in isolation before asking the player to manage a mixed threat.
- **Reward scope.** One sidegrade per slot, two existing catalog styles and three appearance slots. Use banked clears and authored carriers to make availability predictable.
- **Tuning.** Enemy health, wind-up times, mine lane widths, beam output and shield values are starting points for the internal fixtures. Lock them with recorded starter escape times and playtest observations before packaging the update.
