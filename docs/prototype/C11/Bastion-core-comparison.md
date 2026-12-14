# C11 — matched CoreV1 Command Bastion comparison

[Playability PR plan](../../design/Starfall-Playability-PR-Plan.md) C11, [Core Rules](../../design/Starfall-Core-Rules-Design.md) and [enemy/boss rebalance draft](../../design/Starfall-Enemy-Boss-Balance-Design.md). Internal technical evidence only. No public cap, normal-route configuration, boss rebalance or design approval. The control and experimental route use the real Final Armada wave resources and real terminal without a simulator.

## Setup

- Classic, game actions for keyboard and actual mouse-motion path, same centered firing line, two GF05 primaries identified as C06 mechanical comparisons, equal zero battery/secondary and matched tiers 1/3/6/8/10. Compare Legacy lives versus Core Tier Health at S0; then Core S2 intentionally crosses the real Ambush bolt and uses the same center attack afterward. S2 seeded through two actual fixture shield pickup collisions. Control and variant do not give health or shields when a rank is gained.
- The one candidate from the documented exposure direction shortens only the **first** core window from 3.10–5.50 to 3.10–4.15 s. It uses the existing live CORE OPEN/SEALED readout. Subsequent windows and actual attacks, parts, HP, fire directions, geometry, missile rules and boss phase order are unchanged. Only the C11 internal configuration can request it, and Legacy cannot activate it. Leave public behavior unchanged.
- Track tick to core defeat, attack families **actually emitted**, core damage per observed opening, surviving part HP, accepted contacts and cause, crossing distance, tier and shield start/end. No combined score or AI aim assumption; tests are matched scripted feasibility, not actual player perception.
- Natural-entry evidence uses real Picket, Relay, Fleet and the existing Relay Wall missile refill. Start at matching rank 3 and no shield (direct Legacy comparison can only use comparable tier because current normal campaign starts at rank 1). Do not use GF06 protected-floor/automatic earning; C04/05 adaptive tokens are authored for Orbital, not ready for Final Armada. A separate bounded recovery test puts an actual ordinary weapon pickup in the path after a real accepted hit, without claiming naturally collectible Finale recovery.

## Measured outcome (Godot 4.7.2)

The fixed zero-contact Legacy and unchanged Core paths agree on defeat tick, core damage per window, emitted families and part HP. Both actual keyboard and mouse controls produced the same centered source route outcomes.

| Primary | T | Baseline: tick / core damage by opening | Short first: tick / core damage by opening |
|---|---:|---|---|
| Pulse | 1 | 612 / 15+9 | 912 / 4+15+5 |
| Pulse | 3 | 275 / 24 | 575 / 12+12 |
| Pulse | 6 | 257 / 24 | 562 / 15+9 |
| Pulse | 8 | 258 / 24 | 562 / 16+8 |
| Pulse | 10 | 257 / 24 | 554 / 17+7 |
| Spreader | 1 | 1311 / 6+6+6+6 | 1626 / 1+6+6+6+5 |
| Spreader | 3 | 1311 / 6+6+6+6 | 1626 / 1+6+6+6+5 |
| Spreader | 6 | 1308 / 6+6+6+6 | 1623 / 1+6+6+6+5 |
| Spreader | 8 | 1306 / 6+6+6+6 | 1622 / 1+6+6+6+5 |
| Spreader | 10 | 1263 / 7+7+7+3 | 1579 / 1+7+7+7+2 |

- Centered Pulse T6/T8/T10 controls still end in one opening. The shortened first window shifts T3–10 to two separated openings and exposes Linked Fire, but not a third family on high-rank Pulse. T10 saves just eight ticks over T8 under the variant; even from the first opening, this is only about 2%, not the proposed meaningful 10% gain or one fewer opening.
- Spreader pays an extra full window at every tested tier, about 5.25 seconds. Actual spread contact removes Linked Fire parts at T6/8 and the Ambush/Curve parts at T10, so attack-family counts record what the real boss emitted; no artificial replacement attack is added. T1 S0 remains viable under the tested safe center path, but punishing Spreader without creating another useful choice is not a satisfying fix.
- Across all 20 real S2 fixed flights, holding the first Ambush line made exactly one accepted hit spend one charge, did not lower rank, and left one charge. This proves an absorption boundary, not a many-contact tanking limit. In the 4 separate recovery controls, the actual bolt took Tier 3 to 2 with no shield; the fixture-authored actual pickup restored it to 3. Retry and saved ownership unchanged.
- Eight natural-route traces (two rules × two primaries × two inputs) cleared the three original waves at [3,3,3], actually spent one secondary and carried two into the boss after the authored refill. Terminal arrival: about 25.58 s Pulse, 26.00 s Spreader. No Finale-specific adaptive recovery or reaching expected rank 8–10 is proved; adding that belongs to a separately reviewed route integration.

**Measured hold:** do not select the shortened first window for public or wider testing as settled balance. It adds a second required Pulse attack cycle but disproportionately slows Spreader and barely distinguishes high Pulse tiers. Keep the candidate internal for exact replay. Compare a future local flank/target opportunity only after approving that specific choice; do not inflate boss HP, add threats, or silently change the progression budget. Physical/human/rights gates remain separate.
