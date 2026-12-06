# Project Starfall — Phases E–H design

Campaign design for review · 6 December 2026

## Roadmap

Phase D establishes a two-sector campaign with Orbital Defense and Dead Colony, a sector selector, recoverable saves, and visibly fitted Vanguard parts. This roadmap uses the remaining destinations from the original design. **E adds Crimson Nebula, F adds The Hive, G adds Event Horizon and the shorter Final Armada, and H prepares the Windows release.** H carries the release work labeled Phase E in the original plan. Scope and production estimates should use the measured effort and playtest results from Dead Colony. [Original game design](https://github.com/mmilja/project-starfall/blob/9730c67cec3336cbb1174a7a55d15dc069deb6fd/docs/design/Project_Starfall_Game_Design_Plan.pdf)

| Phase | Sector or milestone | What the player learns or does | Proposed content |
| --- | --- | --- | --- |
| E | Crimson Nebula | Read where ambushers will emerge, then choose a good firing angle before they appear. | Five waves and a boss, one primary, one style. |
| F | The Hive | Pick off an exposed coordinator or dodge the linked formation’s timed volleys. | Five waves and a boss, one secondary, one style. |
| G | Event Horizon and Final Armada | Read curved hostile shots, then apply the campaign’s earlier lessons against the command fleet. | Five waves and a boss in Event Horizon, three waves and a finale boss in Final Armada, one utility and one campaign-completion style. |
| H | Campaign finish and Windows release | Play and replay the complete six-sector campaign, with consistent controls, readable warnings and reliable progress. | Campaign balancing, accessibility and performance verification, save compatibility and a release candidate. |

Campaign order runs **Orbital Defense → Dead Colony → Crimson Nebula → The Hive → Event Horizon → Final Armada**. Each banked sector clear opens the next briefing, including a victory without boss salvage. Cleared sectors remain selectable with their own best scores. The campaign follows the command signal from the orbital defense fleet to the foundry, through a nebula relay and the Hive, then through a gravity gate to the command fleet.

Keep the Vanguard’s three equipment slots and the existing steering, reflect and damage rules. Require a starter clear in every sector. Give each new module an upside and a cost, a fitted part in the hangar and sortie, and a distinct action cue. Continue banking salvage only on victory. Preserve sector, module and style IDs across releases. Use the existing replay loop of target selection, recovery, fitting and another sortie.

## Phase E — Crimson Nebula

**Player decision.** Commit early to the side where an ambush will emerge, or stay central to keep both escape routes available. Nebula banks obscure the bodies of staged enemies. Their entry markers and attack warnings stay visible above the effect. Each ambusher becomes fully visible and targetable before it can fire or make contact. Start with one marked exit and teach its edge symbol before introducing paired exits.

| Beat | Encounter |
| --- | --- |
| 1 · Red inlet | One marked exit and a pair of Needle scouts. Reward the first clear with a weapon-tier pickup. |
| 2 · Split signal | Two exits are marked in sequence. Rooks enter on one side while Needles enter from the other after the first attack ends. |
| 3 · Escort blind | A Relay emerges with a Rook escort. Give the player time to target the Relay before protection begins. Place a shield pickup when the wave clears. |
| 4 · Crosswind | A Wraith crosses after a clearly marked flank warning. Stagger the second emergence so the central escape is usable. |
| 5 · Beacon approach | Alternate a staged ambush and an exposed Bastion. Give the player a secondary pickup before the boss warning. |
| 6 · Veil Frigate | A roaming command relay alternates covered movement, a marked emergence and an exposed core pass. |

**Veil Frigate.** Two beacon markers announce the routes, then the active exit gets a directional marker before the frigate appears. During the exposed pass the core and veil emitter have distinct hit regions. Destroy the emitter to curtail covered movement and lengthen later openings. Preserve it for salvage and keep reading the approach routes. Its opening sequence is fixed, with a central shot during the first cycle.

**Recovery.** The **Flare Cannon** fires a central bolt that splits once at a fixed distance. It can cover two distant formation lanes, while the split leaves a gap for small targets at long range. The primary tiers strengthen the pattern while keeping its split readable. Recover the cannon by leaving the veil emitter intact. The cannon body and fork cue identify the fitted module at all three tiers.

**Style.** **Carbon Circuit** unlocks on the first banked Crimson Nebula clear, using the existing style catalog art. Show the unlock on Results beside the next sector. [Vanguard style catalog](https://github.com/mmilja/project-starfall/blob/9730c67cec3336cbb1174a7a55d15dc069deb6fd/assets/catalogs/vanguard-styles/style_catalog.json)

**Exit criteria.** A starter pilot clears with the emitter alive and after destroying it. Human players can point to the marked exit before the frigate fires using both effects settings. Verify the Flare Cannon’s distant spread and precision cost in the hangar preview and a prior sector. Successful E migration opens Crimson Nebula for an existing Dead Colony clear.

**Proposed PRs.** E01 ambush warning and test fixture. E02 five authored waves and sector art pass. E03 Veil Frigate and both salvage outcomes. E04 Flare Cannon, Carbon Circuit, campaign wiring and Windows candidate checks.

## Phase F — The Hive

**Player decision.** Stay on the best firing angle to dismantle a coordinator, or break away early to dodge its formation’s scheduled volleys. A **Conductor** links a small group of escorts and lights each in firing order. Linked ships retain their own health and remain targetable. Destroying the Conductor stops future linked volleys. Shots already fired complete their paths. Use a single readable firing sequence per formation and a short pause before any new sequence.

| Beat | Encounter |
| --- | --- |
| 1 · Outer comb | One marked Conductor and two escorts. Teach which escort is next using a visible sequence cue. |
| 2 · Split brood | Two small packs enter on opposite sides in succession. A weapon-tier pickup follows the second pack. |
| 3 · Feeding lane | Rook bolts occupy the center while the Conductor points to one flank. Offer a route through the other flank. |
| 4 · Shedding chamber | Linked escorts alternate with Needle dives. Leave a reset after the dive and place a shield pickup. |
| 5 · Queen’s corridor | A protected Conductor starts outside a Bastion lane, then becomes reachable before the next synchronized sequence. |
| 6 · Brood Regent | The exposed signal organ coordinates outer fire. The core opens after each completed attack cycle. |

**Brood Regent.** Alternate a firing-order demonstration, a short volley sequence and a core opening. The signal organ remains independently targetable during its lit windows. Destroying it removes linked volleys from later cycles. Keeping it alive retains the attack and offers salvage. A player can disable the outer attack assembly separately to simplify dodges while leaving the organ intact.

**Recovery.** The **Relay Pod** is a secondary that anchors ahead of the ship and emits a short, delayed volley in the launch direction. Spend one charge at deployment. It rewards setting up a firing angle early and gives moving enemies time to leave it. Use a visible arming cue and a fitted launcher. The volley applies hits to the first eligible target along each shot’s path so the pilot can still aim around a boss module.

**Style.** **Heatbloom Titanium** unlocks on the first banked Hive clear. Adapt the existing material study and keep the module silhouettes legible over the hull finish. [Vanguard style catalog](https://github.com/mmilja/project-starfall/blob/9730c67cec3336cbb1174a7a55d15dc069deb6fd/assets/catalogs/vanguard-styles/style_catalog.json)

**Exit criteria.** In a starter clear, the pilot can break the linked formation early or dodge a complete sequence. A removed Conductor stops later linked attacks and leaves already-fired shots deterministic. Both Brood Regent salvage outcomes work. Check whether pilots understand the Relay Pod’s delay and can use it in another sector.

**Proposed PRs.** F01 Conductor behavior, firing-order cue and fixture. F02 five waves and formation balance. F03 Brood Regent and salvage. F04 Relay Pod, Heatbloom Titanium, campaign wiring and Windows candidate checks.

## Phase G — Event Horizon and Final Armada

### Event Horizon

**Player decision.** Dodge where a shot will land after it bends, or reflect it from a position with a useful return angle. Gravity equipment bends marked hostile projectiles along a deterministic path. Preview the curve and its landing lane before launch. The Vanguard keeps its normal movement and aim. A successful reflect sends the shot back along its incoming direction at contact, using the standard reflected-shot collision rules.

| Beat | Encounter |
| --- | --- |
| 1 · Gate rim | One marked curved bolt and ample time to move. Repeat it with the opposite bend. |
| 2 · Flyby | Use two sequential curves and a single Rook formation. Award a weapon-tier pickup. |
| 3 · Lagrange pocket | Send ordinary straight fire while preparing a marked curved shot. Leave a reachable gap and place a shield pickup. |
| 4 · Lens array | Give a targetable emitter a chance to fire from each flank. Return fire can end the threat. |
| 5 · Anchor bridge | Mix a rail lane from Dead Colony with one curved attack. Telegraph the combined safe route and keep it open for the overlap. |
| 6 · Gravity Custodian | Alternate bent shots, an exposed field regulator, and a central core opening. |

**Gravity Custodian.** The first cycle teaches one curve followed by an open core. Later cycles alternate bend direction. The field regulator can be removed to simplify the pattern or left intact for salvage. Keep the regulator target separate from the core so starter gear can intentionally preserve it.

**Recovery.** The **Flux Regulator** utility returns a small amount of shield energy on release after the first successful reflection of an activation. Regular recharge starts later than with the standard shield. Cap the refund at the shield maximum and use a release cue to show that it was earned. Its reflect-and-release loop gives it value in earlier sectors.

### Final Armada

**Player decision.** Identify the strongest threat in a familiar combination and decide whether to remove it or spend the opening damaging the command core. Use three waves and a boss as the campaign capstone. Build this sector from tested enemy families and hazard cues, with one new flagship silhouette and attack schedule.

| Beat | Encounter |
| --- | --- |
| 1 · Picket line | Read a nebula arrival and a staggered Rook formation. Advance through the visible escape lane after the arrival. |
| 2 · Relay wall | Remove a Conductor or follow an established firing order while a Bastion holds center. Reward a secondary pickup. |
| 3 · Fleet gate | Use a rail warning and angled gravity fire in distinct beats, then clear the field for the flagship warning. |
| 4 · Command Bastion | Three readable cycles revisit ambushes, linked fire and curved shots. Each cycle includes a core opening. Outer assemblies can be disabled to simplify their associated cycle. |

**Ending.** Saving the flagship victory records Final Armada’s sector best and campaign completion together. Results show the completed campaign and **Glacier Stencil**, the final-clear style. Give the player direct routes to Sector Select and Hangar, with every cleared sector available for replay. The flagship can be cleared with starter gear and the ending is independent of every optional salvage choice. A failed save keeps the ending reward pending until retry succeeds.

**Exit criteria.** Starter gear clears Event Horizon and Final Armada. A rendered capture shows the curved warning matching the actual landing lane. Verify every overlapping pattern on starter steering speed from the relevant starting positions. Complete a fresh profile from Orbital Defense to Final Armada while passing up optional boss salvage, then replay earlier sectors after the ending. Confirm the final style, sector best and completion publish together and survive relaunch.

**Proposed PRs.** G01 curved projectile, warning and reflection validation. G02 Event Horizon waves and Gravity Custodian. G03 Flux Regulator, fitted parts and Event Horizon progression. G04 Final Armada waves. G05 Command Bastion, ending and Glacier Stencil. G06 integrated campaign and Windows candidate.

## Phase H — Campaign finish and Windows release

Phase H brings the six sectors to a consistent quality bar. Use fresh and upgraded profiles to check sector pacing, threat readability and replay choices. Tune clear times against the existing 5–10 minute target per sector, with the shorter finale paced through its boss and Results. Record active time separately from menus and pauses. Use measured run times before locking wave health, spawn timing or campaign length.

| Workstream | Release evidence |
| --- | --- |
| Campaign balance | A fresh starter profile can clear all six sectors. Check representative recovered builds across the campaign and confirm every functional reward has a useful situation and a trade-off. Human players can explain how to open the next sector, keep boss salvage intact and tell a temporary tier change from a permanent module. |
| Replay and customization | Replay from Results or Sector Select after the ending. Show every shipped module on every shipped style, including each tier of every primary. Check relaunch, fallback art, reduced effects, and undoing a pending change in the hangar. The proposed six launch styles include the three from Phase D and one earned in each of E, F and G. |
| Accessibility and performance | Verify keyboard and mouse controls and remapping on the full campaign. Preserve tells through reduced flash and shake, with visual cues that work at low effects volume. On the documented Windows reference PC, record presented frame times against 60 FPS at 1080p for the densest wave and boss warnings in each sector. Compare full and reduced effects. |
| Saves and distribution | Test upgrades from v1 and the Phase D and later save versions, equipment fallback, a damaged primary, and interrupted victory or ending writes. Verify all unlocked sectors, scores, styles and settings survive. Package and smoke-test the exact Windows candidate from a clean install and from a prior save. Include the build SHA, controls, credits, licenses and release notes. |
| Playtest review | Observe five players and record voluntary replays and different build or salvage choices using the existing signals of three of five and two of five. Record where participants stopped, which tells they misread and whether they understood unlocks. Keep these results directional. |

**Exit criteria.** Release from a verified Windows artifact after the campaign, save, accessibility and performance checks are recorded. Review remaining defects with reproduction steps and a release decision. A progression blocker, lost profile, inaccessible required control, or unavoidable starter-gear attack needs a fix and a retest on the candidate.

**Proposed PRs.** H01 campaign balance and onboarding cues. H02 accessibility, visual consistency and audio mix. H03 save and install compatibility. H04 performance fixes and packaging. H05 candidate verification, credits and release notes.

## Review decisions

- **Release size.** Six sectors are the proposed campaign, with a short Final Armada to concentrate the finale. Use the E and F authoring costs and replay results to confirm G’s size before producing its final art. If G needs to shrink, cut repeated waves before cutting the ending or its starter-route verification.
- **Functional progression.** One new module per content phase gives E, F and G each a reason to revisit the hangar. All three are optional salvage. The finale resolves the campaign with a cosmetic reward.
- **Style progression.** The six proposed launch styles preserve the original criteria for Eclipse Wing, Saffron Guard, Crimson Comet and Prism Veil as candidates for a later batch. Check all runtime fitting costs before pulling more styles forward. Modes such as Boss Rush and Survival can use the completed campaign as a basis for a separate phase.
