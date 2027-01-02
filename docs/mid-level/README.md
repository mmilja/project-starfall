# Mid-level: system design

**Read this level to design or modify a feature.** A system contract explains the player-visible behavior, state transitions, choices, constraints and acceptance criteria. The [high-level decision register](../high-level/Decisions-and-Restrictions.md) defines its boundaries; the [low-level index](../low-level/README.md) points to code and validation.

The [mid-level decision and restriction register](Decisions-and-Restrictions.md) contains the actual system decisions, with links to their high-level parents.

System decisions cover mechanics and player-visible acceptance. Apply the current contract to the appropriate [build identity](../design/CURRENT.md#current-build-identities-and-evidence). In eligible continuous campaigns, earned rank carries above the next sector floor; standalone play uses its authored entry tier. Normal and Bullet Hell support 20 tiers, and Expert and Expert Bullet Hell support 30. See D-04 in the [system register](Decisions-and-Restrictions.md).

## Active system map

| System | Decisions | Read the current specification |
| --- | --- | --- |
| Campaign, modes, and unlocks | D-01, D-04, D-09 | [Current gameplay](../design/CURRENT.md), [campaign progression](../design/Starfall-Campaign-Progression-Design.md), [RC7 sector design](../design/RC7-Combat-Vertical-Slice-Design.md), [Bullet Hell campaign](../design/Starfall-Bullet-Hell-Campaign-Design.md) |
| Survival, weapons, tiers, and recovery | D-02–D-05 | [Core rules](../design/Starfall-Core-Rules-Design.md), [extended tiers](../design/Starfall-RC2-Extended-Weapon-Tiers.md), [mechanical tiers](../design/RC4-Mechanical-Weapon-Tiers-and-Hold-Setpoint.md), [RC7 progression audit](../design/RC7-V17-Recovery-and-Progression-Audit.md) |
| Fitting, utilities, secondaries, equipment discovery | D-03–D-05 | [Utility extension](../design/RC6-Utility-Extension.md), [persistent fittings](../design/RC6-Persistent-Fittings-and-Discovery.md), [sector equipment](../design/RC7-V16-Sector-Equipment-Entry-Audit.md) |
| Enemy types, cooperation and encounter lifecycle | D-06–D-08 | [Vertical-slice design and roster](../design/RC7-Combat-Vertical-Slice-Design.md), [strategic waves](../design/Starfall-RC3-Strategic-Waves-Design.md), [production model recognition](../design/RC7-V23-Production-Roster-and-Recognition.md), [cyclic flight](../design/RC7-Cyclic-Flight-Paths.md) |
| Difficulty, sector pacing, Expert tactics and Bullet Hell | D-04, D-08, D-09; G-02, G-03 | [Shared-base difficulty](../design/L20-Shared-Base-Difficulty-Design.md), [latest increment](../design/L42-Uniform-Next-Round.md), [Expert tactics](../design/RC7-V20-Expert-Tactical-Pressure.md), [Bullet pressure](../design/RC7-V21-Bullet-Projectile-Pressure.md), [hybrid](../design/RC7-V22-Expert-Bullet-Hybrid.md) |
| Art, menus, visual warnings and audio | D-06, D-10 | [Art and audio index](../art/README.md), [art bible](../art/Starfall-Art-Direction-Bible.md), [Ceramic reset](../art/Ceramic-Reset-Plan.md) |
| Human usability and playtest | G-01–G-03 | [Human playtest brief](../design/RC7-Human-Playtest-Brief.md) |

A system design begins with the purpose and the applicable decision IDs; defines terms once; states intended behavior, invariants, failure handling and player feedback; then lists observable acceptance criteria and links to the implementation. Older phase/RC specifications preserve their date and status. Reconcile contradictions in the current index rather than applying a historical contract indiscriminately.
