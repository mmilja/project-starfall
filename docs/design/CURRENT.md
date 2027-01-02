# Current gameplay and design decisions

**Gameplay decision snapshot: 27 December 2026; engineering evidence through PR #607 on 1 January 2027.** This is a navigation and reconciliation layer, not a new game design or balance approval. Read source-specific specifications and exact commit receipts for details. The current published Windows playtest is described in [Windows candidates](../Windows-Candidates.md); newer experimental work is not automatically part of the ordinary Core profile.

Read the [product](../high-level/Decisions-and-Restrictions.md), [system](../mid-level/Decisions-and-Restrictions.md) and [technical](../low-level/Decisions-and-Restrictions.md) decision registers for numbered decisions and restrictions at each level, and the [system map](../mid-level/README.md) or [implementation map](../low-level/README.md) for detail.

## Game identity and scope

Starfall is a Classic top-down arcade shooter where firepower is survivability, player decisions about what to shoot matter, and recovered enemy technology changes the available fitting choices. The six current sectors are vertical slices, not the final campaign length. Prove fun, readability and meaningful challenge before adding further regions, a branching star map or a longer campaign.

The [RC7 combat design](RC7-Combat-Vertical-Slice-Design.md) and [implementation plan](RC7-Vertical-Slice-Implementation-Plan.md) cover the six distinct sector experiences and the 24 actual nonboss enemy models. The [production roster and recognition evidence](RC7-V23-Production-Roster-and-Recognition.md) supersedes the earlier census of hulls alone. Every model needs a distinct readable silhouette and gameplay behavior; an art reskin does not qualify as a new model.

## Active decisions

| Area | Current rule | Detail or evidence |
| --- | --- | --- |
| Field and controls | Classic only for current Core. A/D or mouse steering; left click/Space primary; right click/X secondary; passive shields, no active shield button. Hold and tapping respect the same weapon timing. | [Core rules](Starfall-Core-Rules-Design.md), [Core retirement](Starfall-RC2-Core-Only-Retirement.md), [RC4 tier mechanics](RC4-Mechanical-Weapon-Tiers-and-Hold-Setpoint.md) |
| Survival and rank | Up to three passive shields. An accepted unshielded hit loses one primary tier; at tier 1 without a shield the next accepted hit is fatal. Normal/Bullet Hell cap 20, Expert variants cap 30; intended typical upper reach around 10/15, not automatic ceilings at those ranks. | [Extended tiers](Starfall-RC2-Extended-Weapon-Tiers.md), [RC7 design](RC7-Combat-Vertical-Slice-Design.md) |
| Campaign progression | Six original sectors; eligible continuous campaigns carry the higher earned tier or sector entry floor. Standalones use their fixed entry tier. Records and unlocks stay mode-specific. No adaptive enemy HP tied to actual player tier. | [Campaign progression](Starfall-Campaign-Progression-Design.md), [RC7 equipment entry](RC7-V16-Sector-Equipment-Entry-Audit.md) |
| Equipment | Six primaries, eight secondaries and six selectable utilities, plus two Rig recovery components in the recovery catalogue; 22 entries including starters. Persistent owned fitting and valid A/B choices are independent of temporary weapon tiers. Physical recovery and legitimate settlement are required. | [Utilities](RC6-Utility-Extension.md), [persistent fittings/discovery](RC6-Persistent-Fittings-and-Discovery.md), [recovery audit](RC7-V17-Recovery-and-Progression-Audit.md) |
| Enemy behavior | Every danger has an actual source and a readable commitment or interruption window. Independent enemies in the newer cyclic experiment stay alive and repeat their full flight path; only authored formation withdrawals and explicitly finite demonstration mechanisms may depart. No duplicate health resets or rewards. | [Cyclic flight contract](RC7-Cyclic-Flight-Paths.md), [arrival evidence](RC7-Arrival-Outcomes.md) |
| Threat overlap | Cyclic revision starts with five eligible concurrent hazard channels; a qualifying survivor beyond its first circuit can unlock one more each at 15, 30 and 45 seconds, up to eight, with proof of a safe route. These are simultaneous threat allowances, not fixed spawn lanes or a cap on living enemies. | [Cyclic flight contract](RC7-Cyclic-Flight-Paths.md) |
| Modes | Normal emphasizes priority and readable danger; Expert adds bounded tactical decisions; Bullet Hell adds projectile pressure; Expert Bullet Hell combines both. Bullet Hell ×2 is a nonbanking diagnostic stress profile, not a fifth campaign. | [Expert tactics](RC7-V20-Expert-Tactical-Pressure.md), [Bullet pressure](RC7-V21-Bullet-Projectile-Pressure.md), [Expert Bullet hybrid](RC7-V22-Expert-Bullet-Hybrid.md), [stress methodology](L12-Bullet-Stress-Calibrating-Difficulty.md) |
| Balance | Tune the shared base, derive modes from it, preserve fixed sector progression and avoid sector-specific calibration holds. The target is all Normal and regular Bullet Hell clears, with 50–60% genuine defeats **per primary** in ×2 at actual sector entry tier using the 300 ms pilot. A timeout is not a defeat. | [Shared base design](L20-Shared-Base-Difficulty-Design.md), [L42](L42-Uniform-Next-Round.md), [reaction model](L40-Human-Reaction-Pilot.md), [latest matched isolated outcomes](evidence/cyclic-flight/V9-Completed-entry-summary.md) |
| Presentation | Ceramics/hard-surface top-down identity, meaningful silhouettes, coherent mounted equipment, unobtrusive warnings and distinct drops. Generated-only media; trace actual shipped source assets before any public release. | [Art and audio index](../art/README.md), [published origin receipts](../Windows-Candidates.md) |

## Current build identities and evidence

Choose the build that matches the behavior you want to test. Record the exact source or package identity with each result.

| Entry | Campaign pressure | Save and certification |
| --- | --- | --- |
| Ordinary Core (F5 from this repository) | Base revision 0; no L42 cyclic feature | Ordinary Core saves under `user://core/`; no certified graph admission. |
| Published RC7 L42 Cyclic Windows playtest | Revision 20, isolated cyclic campaign | Separate application data directory; two admitted roots per route and mode. The first eligible root is selected. An eligible combat Retry excludes the previous root. The public ZIP is frozen to its qualified source. |
| Later certified L42 engineering export | Revision 20, same admitted roots | Shares settings and campaign saves with the published cyclic build, with prebuilt graphs authenticated against its own source, engine and package. A graph mismatch invokes the original independent compiler for that same attempt; no unverified seed or graph is accepted. |

Both cyclic Windows builds use `%APPDATA%/Godot/app_userdata/Project Starfall RC7 L42 Cyclic/` in the same Windows profile. Separate extraction folders still share these saves. An eligible retry of a sortie can select the other admitted root. Retry Save keeps the existing result and does not start a sortie. See the [runtime identity source](../../game/rc/private_scope.gd), [certified runtime registry](../../game/rc/certified_source_registry.gd) and [certified package integration](../low-level/RC7-Certified-Package-Integration.md). Ordinary source and diagnostic builds must not be reported as native candidate runs. Follow the [human playtest brief](RC7-Human-Playtest-Brief.md) for the published candidate and record the precise identity used.

The ordinary source title still displays `Classic · RC5`, the retained packaging baseline label, even on newer engineering commits. Use `git rev-parse HEAD` for precise source identity; isolated exports substitute the candidate and abbreviated commit in their title.

[PR #607](https://github.com/mmilja/project-starfall/pull/607) closed the measurable improvement phase with [C13–15 qualification](../low-level/Starfall-15-Measurable-Cycle-Register.md#final-hosted-qualification-and-merge) and verified 43/43 jobs, including 24 full Windows jobs. Its tested head and merge `82edaa09c37fc37ae0d6e860f99ca1b4a133a6ea` share tree `dc8aea59776ff8f611d9f79625854d00fac2fb51`. This was engineering qualification. The public ZIP is still sourced from `ce59c95793b1e68ed25870a6572e30959dd8ca00`. The [25 integrated cycles](../low-level/Starfall-25-Integrated-Cycle-Register.md) closed separately. See the [independent review snapshot](evidence/2027-01-01-independent-reviews.md) for evidence and limitations.

## Known issues and open goals

| Item | Current state |
| --- | --- |
| G-01 Human playtest | Owner playtest remains the prerequisite for expansion. Use the [human playtest brief](RC7-Human-Playtest-Brief.md) to record readability, controls, equipment, sound and replay observations. |
| G-02 Balance | The isolated calibration goal remains open. Further scalar tuning is paused pending owner playtest. |
| G-04 Responsiveness | The sub-second startup and transition goal remains open. In the [#607 hosted Windows job](https://github.com/mmilja/project-starfall/actions/runs/53157696986/job/164610945415), median graphical title markers were 4.266 s fresh and 4.109 s populated. Certified Final Armada entry took 1.900–2.768 s across the four modes using graphical probes of the packaged handlers. Physical Windows hardware remains unverified. |
| BF-001 Warden Rack tracking indicator | Readability concern. The proposed correction remains outside main. Real-play severity remains open. |
| BF-002 Restart after a banked standalone clear | Earlier tests observed changes to extended rank state in Expert, Bullet Hell and Expert Bullet Hell. The bank and profile were unchanged in the reproduction. The proposed correction remains outside main. |

See the [blocked-fix register](../low-level/Starfall-Blocked-Fix-Register.md) for review status and verification requirements, and [GitHub issues](https://github.com/mmilja/project-starfall/issues) for community reports.

## Current evidence is not final balance

L42 and cyclic flight paths are implemented and merged. The matched cyclic 300 ms entry comparison contains 1,296 isolated fights: 432 per Normal, Bullet Hell and Bullet Hell ×2. Normal cleared 419 (7 defeats, 6 unfinished), Bullet Hell cleared 421 (9 defeats, 2 unfinished) and ×2 cleared 414 (16 defeats, 2 unfinished). The agreed balance target is **not met**. A separate full-sector ×2 repeat sample recorded 8 defeats in 12 runs; its denominator is not interchangeable with the isolated per-primary benchmark.

The [RC7 L42 cyclic Windows/audio candidate](https://github.com/mmilja/project-starfall/releases/tag/rc7-l42-cyclic-ce59c95793b1) is published and verified. Its [qualification receipt](RC7-L42-Cyclic-Windows-Qualification.md) records 24/24 real exported campaign clears and all 20 progression links. Its owner-approved [RC-specific pacing acceptance](RC7-L42-Cyclic-Pacing-Acceptance.md) retains 2–20 minute per-sector clearance, with up to 25% paired-mode duration difference and 6 seconds without counted pre-boss threats. This does not measure boss downtime or useful targets, and does not replace ordinary regression thresholds. Use [Windows candidates](../Windows-Candidates.md) for the exact download and origin evidence.

No further scalar tuning or campaign expansion before the requested owner playtest of the current candidate. Read [human playtest questions](RC7-Human-Playtest-Brief.md) for what automation cannot establish: enjoyment, actual reaction/readability, controls, sound balance and real-PC performance.

## Deferred / historical

- [Optional weapon evolution proposal](Starfall-Optional-Weapon-Evolution-Proposal.md) is a design idea only. A future implementation needs a deliberate pickup and fitting progression redesign.
- Older Wide, active shield/reflection, trial/legacy progression and fixed three-tier guides are historical, not current Core instructions.
- Earlier art studies and numerical experiments remain evidence of their own revision; they neither authorize new gameplay nor override the current Ceramic visual style and the latest explicit design decisions.
