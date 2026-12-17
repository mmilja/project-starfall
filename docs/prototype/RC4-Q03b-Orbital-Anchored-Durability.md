# RC4 Q03b — Fixed Normal durability ladder by expected tier

Orbital Defense is the reference for tuning the base game, not another step in a blanket buff. Keep the introductory playfield and unmodified scouts/targets intact. The durable frontline comparison uses the selected Orbital Rook at 8 HP after Q03. Later sectors mark selected named frontline Rooks above that reference; more fragile enemies remain useful targets for movement and prioritization. Fixed enemy HP rungs are calibrated offline using expected weapon tiers. They do not follow the player's actual or equipped rank. Fixed values apply to the authored sector, independent of player skill, rank, gear, loot or hit history.

| Normal sector | Expected entry tier | Named frontline Rook | Fixed candidate HP |
|---|---:|---|---:|
| Orbital Defense | 3 | Entry Sweep relief (Q03 reference; unchanged here) | 8 |
| Dead Colony | 6 | Loading Rail relief | 9 |
| Crimson Nebula | 8 | Final tranche relay formation lead | 9 |
| The Hive | 8 | Late Hive assembly relief | 9 |
| Event Horizon | 9 | Late lens formation relief | 9 |
| Final Armada | 9 | Late fleet orders relief | 9 |

An upper comparison uses 16 HP (twice the reference hull), not twice the entire roster. Other ordinary HP, passive shields, boss durability and drops are unchanged. The source must retain a visible shooter, an eligible spot to dodge, a finite lifetime and a receipted quarter cost. An excessive increase that means waiting to finish the last target, or that stops a low-rank player from completing the sector, fails. Durability is not a substitute for better enemy tactics, Expert behaviors or Bullet Hell projectile cadence.

Q08–Q13 tune boss parts and core durability separately, testing baseline and higher boss HP candidates and rejecting damage-sponge outcomes. A blanket ×10 is not an implemented baseline.

## Why the ladder plateaus

The actual current firing paths were measured against the same target at three distances, two target widths, and held fire versus periodic release. Mean Pulse damage per second at expected tiers 3/6/8/9 was 22.50/28.86/28.90/29.15. Spreader's single-target figures were 3.75/4.08/4.12/4.12; that narrow comparison intentionally gives no credit for its coverage. Pulse gains about 28% from tier 3 to 6 against the 12.5% selected frontline HP step. The single-target Spreader gain is smaller than that step, so it remains a low-rank clear and wider-coverage watchpoint rather than proof of equal sidegrade scaling. Later gains are largely delivery, pierce or coverage, not another large single-target damage jump. Raising each later HP rung anyway would erase those gains. No weapon or boss stats change in this card.

Reproduce the controlled firing reference with `tools/q03b_weapon_reference.gd`; it measures scripted target damage rather than claiming human combat DPS.

## Verification to record before merge

Compare stock, the listed bands and the upper reference on the same live Normal source with low, expected and high rank. Record first-hit-to-defeat and the actual number of enemy attack commits, not just health arithmetic. Run the exact paid source eight-root sweep, low/high plus remaining Normal rank matrix, and verify carry. Require all exact fast checks and the established full-checkpoint policy. These checks do not replace playtest judgments about difficulty.

## Actual final candidate results

- All 48 source checks passed (eight roots per sector), including exact pricing and fixed gate values across roots. No authority or layout changes.
- Pulse Cannon: 40/40 current Normal cases in the five affected sectors, across low, expected, high and rare ranks with both controls. All 10 low-rank cases collected upgrades. Shortest 142.183s; worst quiet 4.000s. Eight accepted contacts, all in Dead Colony, matching Q03's count. The selected authored HP and source did not vary with live rank.
- Plasma Spreader: five expected-rank runs, 5/5 cleared. One accepted Dead Colony contact. Shortest 176.650s; worst quiet 3.600s. Narrow-target throughput remains a rationale not to escalate later HP.
