# Project Starfall — Phases J–L design and PR roadmap

Post-launch planning draft · 6 December 2026

## What these updates add

Phase I introduces the Crimson Nebula and Hive remixes, three sidegrades, two Vanguard styles and three loadout presets. These proposals continue that model. **J adds two remixes about controlling hazards. K adds two remixes about breaking formations. L adds optional mastery objectives to the remixes and makes it easier to find and compare equipment and looks.**

| Phase | Encounters | Equipment and appearance | Planned PRs |
| --- | --- | --- | --- |
| **J** | Dead Colony and Event Horizon remixes. Two enemies alter or create firing routes. | Sweep Disc, Vector Lens, navigation lights and engine trails. | J01–J05 |
| **K** | Orbital Defense and Final Armada remixes. Two enemies screen or reinforce formations. | Crossline Cannon, Signal Dart, Saffron Guard and Crimson Comet. | K01–K05 |
| **L** | Six authored mastery objectives layered onto the existing remixes. | Two earned liveries and a better layout for comparing owned modules and presets. | L01–L04 |

Use the Phase I route, profile and fitting contracts. Each remix is unlocked by its original sector’s banked clear. Campaign progression and best scores stay attached to their original routes. Every remix and mastery objective has a documented starter loadout solution. The remixes use three focused waves and a reused boss. Keep module rewards deterministic and bank them through the existing victory transaction. Use J and K starter-route evidence to verify the authored L thresholds. Human observations can inform later tuning; missing sessions do not delay implementation.

### Variety through player choices

Use the existing teach, recovery and combine beats to change what the player needs to do, not just how many enemies arrive. Teach a cue in isolation, then put it in a formation that makes two responses sensible. The player should be able to read both risks on starter gear. Neither response should leave a harmless cleanup lap. A late beat can be a timed crossing, a reachable carrier that will fire, or holding a safe position until a committed hazard finishes. Give the player a brief pause after the clear rather than filling it with more enemies.

The two starter routes are a minimum for these authored choices, not a balance claim. In J, the choice is stopping the hazard or dealing with it after commitment. In K, it is intercepting the Courier or using the Guard’s opening and handling the warned escorts. Preserve the route’s existing rewards and teach the interaction before combining it with another threat.

## Phase J — Control the hazard

**Player decision.** Spend a firing window on the enemy driving the next hazard, or save the shot for a formation and dodge the pattern as it was announced.

### New enemy roles

| Enemy | Behavior | Counterplay and cue |
| --- | --- | --- |
| **Rail Tender** | Attaches to one authored rail switch and charges one extra pulse. The pulse follows a fixed lane once its warning is committed. | The targetable Tender and switch show the same striped bracket during charging. Destroy the Tender before commitment to cancel the extra pulse. Once the stripe locks, follow the announced escape route. |
| **Drift Pylon** | Arms one tagged escort’s next curved volley. Once launched, each bolt follows its displayed curve for its whole flight. | A curved guide and landing marker show where the bolts will cross ship height. Take out the pylon before launch to remove the assisted volley, or take an open firing angle and use the incoming tangent for a reflect. |

Author targets by stable spawn or hazard ID. Each unit can control one source and one active attack at a time. Validate missing references and reachable escape routes. When an enemy is destroyed, record the correct remaining warning and damage states. Let launched projectiles and committed lanes finish through their existing rules.

### Remixes

| Beat | Dead Colony Remix | Event Horizon Remix |
| --- | --- | --- |
| 1 · Teach | **Switchyard.** Show an isolated Rail Tender with an exposed switch charge and a safe flank. Award a weapon-tier pickup. | **Arc Station.** Teach a Drift Pylon’s landing marker with one tagged escort. Preview the curve before adding straight fire. |
| 2 · Recovery | **Crossing Line.** Put a marked Rail Tender carrier on a reachable hold while Rooks cover the center. Stop the extra rail before commitment or use the striped gap. | **Relay Lens.** Put a Drift Pylon carrier within starter range and stagger an ordinary Rook line. Give the player time to reach either edge of the safe gap. |
| 3 · Combine | **Double Shift.** Sequence a rail and a Phase I Mine Layer so the mine’s arming lane leaves an escape before the rail locks. Save a secondary pickup near the reset. | **Bend and Brake.** Place a curve beside a marked rail window, then remove the overlap before the second volley. Give the player a shield pickup between beats. |
| 4 · Boss | **Foundry Sentinel**, with the original coil salvage. | **Gravity Custodian**, with the original regulator salvage. |

For each remix, keep a repeatable starter setup that shows two valid answers to the featured threat. In Dead Colony, stop the Tender or use the gap after it commits. In Event Horizon, dodge the assisted volley or reflect the specific bolt used by mastery. Begin each comparison from the same wave-entry position with the same gear. Neither approach should leave a harmless required enemy to chase.

### Sidegrades and customization

- **Sweep Disc, secondary.** Spend one charge to send a disc out in a shallow arc and back on an offset route. A normal enemy can take damage once per deployment, and contact with an eligible boss part ends the disc. Use the wider return route to hit moving escorts. The payoff is delayed, with a single stored charge and less immediate burst coverage than the starter. Bank it from the Rail Tender carrier after a Dead Colony Remix victory. Fit an arc launcher and show the outgoing side before discharge.
- **Vector Lens, utility.** A successful tap sends a returned shot along the Vanguard’s aim at contact. Trade a shorter reflection window for deliberate return-fire aim. Ordinary absorption remains available, and heavy lanes retain their existing rules. Bank it from the Drift Pylon carrier after an Event Horizon Remix victory. Fit a directional lens with a consistent aimed-reflect cue.
- **Navigation lights and engine trails.** Import the verified style-compatible `lights` and `trail` layers from the existing customization catalog. Add Stock choices, preview and persistence in the existing appearance system and presets. Keep trails and decorative light below projectile, weapon and hit signals. Capture a reduced-effects pass with the brightest combinations. [Vanguard customization catalog](https://github.com/mmilja/project-starfall/blob/main/assets/catalogs/vanguard-customization/customization_catalog.json)

### J implementation PRs

| PR | Scope | Merge check |
| --- | --- | --- |
| **J01** | Add Rail Tender and Drift Pylon control fields, cues and isolated combat fixtures. Depends on I05. | Destroy each controller before and after commitment. Verify the advertised lane or path agrees with damage timing. |
| **J02** | Author and tune both remixes through their reused bosses. Depends on J01. | Starter clears on keyboard and mouse. Record overlap escapes, boss salvage and independent route scores. |
| **J03** | Implement Sweep Disc and Vector Lens with fittings and carrier recovery. Depends on J02. | Verify hit ordering, one damage event per normal target, boss termination, aimed reflects and save retry. Replay an original sector with each module. |
| **J04** | Add lights and trails to Appearance and presets. Depends on I04; merge after J03 for the joint fitting pass. | Verify every shipped style, Stock fallback, visibility at combat scale and loading an older preset with default slots. |
| **J05** | Open both remixes and package a Windows candidate. Depends on J03 and J04. | Use a migrated profile and a fresh unlock, complete both reward paths, and observe whether players can distinguish an interrupted charge from a committed attack. |

## Phase K — Break the formation

**Player decision.** Choose what to shoot first when a screen protects the obvious route and a courier can strengthen the formation.

### New enemy roles

| Enemy | Behavior | Counterplay and cue |
| --- | --- | --- |
| **Screen Guard** | Angles a front plate to intercept player fire along one announced approach. Opposite and timed side openings expose its own target. It schedules a short open recovery beat after each shift. | The visible plate and opening markers show an available angle. Move to that angle, or wait for the recovery beat and use the starting cannon. |
| **Reinforcement Courier** | Runs toward a visible signal point. If it reaches the point alive, it calls one pre-authored escort pair on warned routes and exits. | A beacon marker shows where the courier is headed. Intercept it for an easier wave or clear the announced escort routes. The courier can make one call per wave. |

Use the existing target-query order for the physical screen plate. Its pose is part of the damage state and its art follows that state. Enforce at least one reachable opening on the starter route. Represent the courier’s possible reinforcement pair in the wave clear rules so either outcome reaches the same terminal wave. The marked wave-two carrier is required for the clear and stays reachable on its authored hold whether a call is stopped or completed. The call is optional to trigger; if it occurs, spawned escorts follow their ordinary clear and exit rules. Cancel an uncalled batch so it cannot block the next wave. Where a Courier and Guard appear together, give a starter ship time either to stop the call or to take the Guard’s opening and deal with the warned escorts afterward.

### Remixes

| Beat | Orbital Defense Remix | Final Armada Remix |
| --- | --- | --- |
| 1 · Teach | **Convoy Screen.** One Screen Guard covers a Rook approach. Hold fire through a visible plate shift, then take the open angle. | **Running Orders.** One Courier approaches a clear signal point. Teach its reinforcement cue with a single warned pair. |
| 2 · Recovery | **Signal Intercept.** A marked courier carrier reaches a holding point after its escort event. Its recoverable equipment stays reachable in both wave outcomes. | **Split Escort.** A marked Screen Guard carrier alternates two reachable openings while a separate Courier runs a staggered route. |
| 3 · Combine | **Defense Relay.** Space a Courier signal and a Phase I Broadside volley around a Screen Guard recovery. Place a secondary pickup before the boss. | **Command Screen.** Sequence formation reinforcements, a plate shift and one Gravity Custodian-style curve. Use distinct cues and a measured starter escape. |
| 4 · Boss | **Iron Warden**, with normal subsystem salvage. | **Command Bastion**, with its existing attack cycles and a remix-specific result. The original Final Armada victory remains the source of campaign completion and Glacier Stencil. |

### Sidegrades and styles

- **Crossline Cannon, primary.** Alternate shots through the left and right firing angles on a fixed cadence. It covers staggered formations if the pilot tracks the firing rhythm. Its central gaps make short, centered openings harder. Tier increases add power or widening while preserving the visible alternation. Bank it from the Orbital Remix carrier. Fit a split barrel and show the next side on the primary cue.
- **Signal Dart, secondary.** Spend one charge on a precise dart whose first eligible hit marks one target or boss part. The next eligible primary hit on that target consumes the mark for bonus damage. A missed follow-up or an expired opening wastes the mark. On a boss, keep the mark attached to the part that was actually hit and resolve damage through the existing step rules. Bank it from the Final Armada Remix carrier. Fit a directional launcher and show the brief mark separately from hostile tells.
- **Saffron Guard and Crimson Comet.** Use the existing catalog criteria. Saffron Guard follows a banked original Orbital Defense clear without losing a life. Crimson Comet follows an original Orbital clear with both Warden weapon modules in the launch snapshot. Use durable prior event evidence if present and otherwise evaluate the next qualifying sortie. Include new and prior module fittings on both hulls. [Vanguard style catalog](https://github.com/mmilja/project-starfall/blob/main/assets/catalogs/vanguard-styles/style_catalog.json)

### K implementation PRs

| PR | Scope | Merge check |
| --- | --- | --- |
| **K01** | Add Screen Guard, Courier and their ordered state transitions. Depends on J05. | Starter attack angles, courier kill and call branches, pause, simultaneous damage and retry all resolve consistently. |
| **K02** | Build both remixes with fixed carrier holds, clear conditions and reused bosses. Depends on K01. | Clear with and without reinforcement calls. Preserve original campaign unlocks, boss rewards and personal bests. |
| **K03** | Add Crossline Cannon and Signal Dart, fitted cues and recovery. Depends on K02. | Test tier rhythm, a hit on the first eligible target, mark expiry and consumption, boss-part isolation and reward retry. |
| **K04** | Finish Saffron Guard and Crimson Comet criteria, preview and fittings. Depends on K03. | Verify qualifying and nonqualifying original clears, a completed remix without a style award, and save recovery for both styles. |
| **K05** | Open both remixes and package the six-remix Windows build. Depends on K04. | Verify every remix unlock on a migrated profile and starter clears for both new ones. Recheck the campaign ending on the original Final Armada route. |

## Phase L — Mastery and the hangar

**Player decision.** Pick an achievable objective, compare equipment at the point where it matters, and select a build or style that suits the attempt.

Add one optional objective per remix. Show it as a briefing choice on the existing route. Capture the selected objective at launch, show its progress in combat and bank it on victory. Award cosmetic progress in a distinct record alongside the regular route result. A normal clear and best score still publish if the objective is missed.

| Remix | Draft objective | Fact to record from the run |
| --- | --- | --- |
| Dead Colony | **Disarmed.** Stop a Rail Tender’s extra pulse before commitment, then clear. | Interruption of the designated rail pulse at its simulation commitment boundary; the warning graphic is not the trigger. |
| Crimson Nebula | **Clean Approach.** Disable the Mender before its first repair and finish the route. | Mender defeat before the recorded repair event. |
| The Hive | **Clear Floor.** Defuse the designated mine before it arms and finish the route. | Player-caused defuse for the authored mine. |
| Event Horizon | **Return Path.** Reflect a tagged curved shot and clear. | Successful reflect from an eligible curved projectile. |
| Orbital Defense | **Cut the Signal.** Stop the wave-three Courier before it makes its call. | Designated courier stopped before its signal event. |
| Final Armada | **Clear Passage.** Use two authored Screen Guard openings to land hits, then clear. | Body damage in two distinct opening windows of the designated guard. Verify the guard survives a single starter shot in the first opening. |

Use exact authored targets instead of free-text rules. Qualify deliberate actions, not nearby outcomes: the Mender’s escort dying does not count as an interruption, a mine expiring is not a defuse, and two hits in one Guard opening are not two openings. Tell the player if the chance is missed without implying the normal run has failed. Document the starter build and route for each objective. Award two new livery options at three and six banked objectives as proposed thresholds. Validate the existing presets, tier previews and cosmetic layering with the new liveries. In the Hangar add a slot comparison showing each owned module’s use case and cost, source hints for missing gear, and preset summaries that show equipped modules and hull before Apply.

### L implementation PRs

| PR | Scope | Merge check |
| --- | --- | --- |
| **L01** | Define objective data, event snapshots and victory publication for the six authored targets. Depends on K05. | Verify correct event source, success and failure routes, absence of carryover after retry, and duplicate-proof publication. |
| **L02** | Add briefing selection, progress, Results and starter-route fixture checks. Depends on L01. | Clear all six objectives with starter gear. Also verify a normal win whose objective is missed and replay from the same route. |
| **L03** | Ship livery rewards and module and preset comparison in the Hangar. Depends on L02. | Verify three- and six-objective thresholds, preview and Apply, restricted input modes and a failed write retry. |
| **L04** | Measure replay behavior and package the candidate. Depends on L03. | Compare voluntary build switching, objective attempts and correct warning interpretation. Verify original and remix progression on the exact Windows build. |

## Decisions to review between releases

- After **I**, look for players trying a different build to answer a particular enemy. Use that result to choose J’s timing and the number of overlaps.
- After **J**, compare the cost of the new cues and fixtures against how much they change play. Keep K’s formations small enough for its new roles to read individually.
- After **K**, observe which remix waves invite repeated attempts and whether players reach the hangar with a specific idea for the next build. Use those observations to tune L’s objective thresholds and compare views.
- Across all updates, retain existing starter and upgraded campaign checks, validate every new module on every shipped style, and keep each candidate reference tied to its exact source SHA.
