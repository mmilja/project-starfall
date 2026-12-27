# Mid-level decisions and restrictions

**Decision snapshot: 27 December 2026.** System-level decisions define precise mechanics, relationships between systems, and player-visible restrictions. They refine the [high-level decisions](../high-level/Decisions-and-Restrictions.md); they are not merely technical choices.

## Approved system decisions

| ID | Decision / restriction | Applies to | Why and detailed source |
| --- | --- | --- | --- |
| D-03 | **Firepower is survivability.** Three passive shield slots at most; an unshielded hit removes a tier above tier 1, and is fatal at tier 1. No hidden life buffer; no extra shield/secondary capacity or unearned auto-refill. | Combat and fitting system | Meaningful recovery without obscuring danger. [Core rules](../design/Starfall-Core-Rules-Design.md), [utility scope](../design/RC6-Utility-Extension.md). |
| D-04 | **Use fixed progression.** Keep authored sector entry floors and a fixed enemy progression ladder; earned higher rank carries on eligible continuous campaigns. Enemy strength does not scale with actual player rank. Twenty Normal/Bullet Hell and thirty Expert/Expert Bullet Hell primary tiers; intended ordinary reach around 10/15. | Progression and difficulty | The player should feel stronger as they progress. [Extended tiers](../design/Starfall-RC2-Extended-Weapon-Tiers.md), [RC7 design](../design/RC7-Combat-Vertical-Slice-Design.md), [rank carry evidence](../design/RC7-V16-Sector-Equipment-Entry-Audit.md). |
| D-05 | **Gear must be earned and choices meaningful.** Equipment recovered from actual enemy or boss sources, banked only through eligible completion. Loaned Lab gear cannot confer ownership. A/B choices must describe a real tradeoff; holding primary fire must not be weaker than tapping. | Recovery, weapons, fitting | Fair ownership and readable differentiation. [RC4 tier mechanics](../design/RC4-Mechanical-Weapon-Tiers-and-Hold-Setpoint.md), [RC6 fittings](../design/RC6-Persistent-Fittings-and-Discovery.md), [RC7 recovery audit](../design/RC7-V17-Recovery-and-Progression-Audit.md). |
| D-07 | **Cyclic experimental enemies do not simply disappear.** Independent hulls repeat their flight path with persistent health/identity. Only legitimate formation withdrawal and explicitly finite demonstration mechanisms may depart. Start with five concurrent hazard allowances; unlock six, seven and eight at qualifying 15/30/45s stalls only when the safe-path proof admits them. | L42 cyclic playtest only | Increased threat persistence without unfair, untraceable overlap. [Cyclic contract](../design/RC7-Cyclic-Flight-Paths.md). |
| D-08 | **Base-first balance.** Change shared base properties and derive modes from them, without new sector-specific calibration holds. Keep exact per-encounter geometry, source, warning and safe-route constraints even though the old sector-wide budget ceiling was removed. | Difficulty tuning | Measurable comparisons and clear rules. [L42 calibration](../design/L42-Uniform-Next-Round.md). |

## Parent decision traceability

| System decision | Parent decision | Refinement |
| --- | --- | --- |
| D-03 (survival) | D-02, D-09 | Defines one Classic survivability contract across modes. |
| D-04 (progression) | D-01, D-09 | Fixes entry floors, eligible carry and power progression for meaningful campaign growth. |
| D-05 (equipment) | D-01, D-06 | Connects actual enemy behavior and physical rewards to purposeful player choices. |
| D-07 (persistence) | D-06, D-09 | Makes independent threats persistent without losing source readability or mode identity. |
| D-08 (balance derivation) | D-01, D-09 | Defines a shared-base calibration strategy instead of per-sector/mode workarounds. |

## System goals and proposals

| ID | Goal or proposal | Status / acceptance |
| --- | --- | --- |
| G-02 | Normal and Bullet Hell all clear in matched testing; ×2 yields 50–60% genuine defeats **per primary** at actual sector entry tier, with 300 ms reaction delay. | Not met in the latest isolated benchmark. Never count unfinished cases as deaths. [V9 evidence](../design/evidence/cyclic-flight/V9-Completed-entry-summary.md). Further tuning paused for owner playtest. |
| P-01 | Optional weapon evolution with temporary power tradeoff and greater future potential. | Deferred proposal, not implementation scope. Requires redesign of item drops, upgrades and sidegrades. [Proposal](../design/Starfall-Optional-Weapon-Evolution-Proposal.md). |

System specifications and tests are indexed at [mid-level](README.md) and [low-level](../low-level/README.md). If a mechanic needs a new restriction or a change to an approved one, document its parents, scope, rationale and observable acceptance before changing implementation. Keep deferred proposals separate from the current contract.
