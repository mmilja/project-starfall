# RC4 Q03 — Normal campaign pressure ramp

## Intent

Keep sector lengths and the existing strategic gates. Add tactical pressure only where there is room for it. Never shorten a tell, add a second lockout or turn the enemy roster into damage sponges merely to force a rising total. This card does not touch boss durability, player damage, drop probability curves, Expert, or either Bullet Hell mode.

| Sector | Normal pressure decision |
|---|---|
| Orbital Defense | One selected Rook in Entry Sweep can survive long enough to shoot; the first shots, overall lane geometry, and reward-carrier HP stay unchanged. |
| Dead Colony | One selected Salvage Rail Rook reinforces the existing rail choice. The added overlap premium is explicitly paid. |
| Crimson Nebula | One Rook each in two separated existing packets, rather than extra health across the high-entry-rank sector. |
| The Hive | One existing, finite formation signals 0.45 s earlier. Its 0.8 s response window remains intact. Escort and coordinator hulls stay stock. |
| Event Horizon | Intentional plateau: preserve the existing long occupied periods and gravity-source choices. No hull or timing increase. |
| Final Armada | Give two authored Rooks an opportunity to contribute to the existing fleet pressure before the boss, without adding ships or delaying gates. |

The Normal campaign and current Normal Test Lab share the tuning. Historical Lab fixtures, qualification baselines and other modes retain their sources. The admission step uses explicit packet and actor IDs before equipment demo materialization. It rejects special sources and existing strategy, return and demo claims; duplicates only affected resources; regenerates the receipt from actual source and rechecks the Classic-space corridor. One added HP quarter may also add a quarter of simultaneous pressure. A source change that cannot pass pricing and geometry is not shipped. Wave IDs, gates, recovery identities and layout are unchanged.

## Verification

Run the opt-in exact eight-root source proof with the Godot editor and private Core scene, then re-run the Q01 Normal rank matrix at the same roots for per-sector matched comparisons. Verify genuine contiguous campaign carry via the full four-mode S19c smoke. The matrix and pilot are repeatable evidence of timing and source behavior, not a claim that human difficulty or readability is solved.

### Matched Normal results

All 48 rank/input sorties cleared (shortest 142.183 s, worst quiet 4.000 s). All 12 low-rank cases collected an upgrade. Across the complete matrix there were eight accepted contacts, unchanged from stock; all were in Dead Colony. Eight roots per sector passed exact repricing with fixed within-sector gate amounts. Numbers are source-derived quarter points, not subjective difficulty scores. Low/high comparisons matched the actual roots, ranks, controls and gear; median occupancy is an indicator of activity, not how difficult the player found it.

| Sector | Source q stock → tuned | Low/high clears | Low recovered | Median occupied (% pre-boss) | Max quiet | Contact stock → tuned |
|---|---:|---:|---:|---:|---:|---:|
| orbital_defense | 719 → 720 | 4/4 | 2/2 | 74.2 → 74.2 | 2.917s | 0 → 0 |
| dead_colony | 837 → 839 | 4/4 | 2/2 | 73.2 → 73.2 | 2.967s | 4 → 4 |
| crimson_nebula | 828 → 830 | 4/4 | 2/2 | 67.9 → 68.2 | 3.783s | 0 → 0 |
| the_hive | 1126 → 1126 | 4/4 | 2/2 | 79.8 → 79.3 | 2.767s | 0 → 0 |
| event_horizon | 1354 → 1354 | 4/4 | 2/2 | 91.7 → 91.7 | 3.133s | 0 → 0 |
| final_armada | 1469 → 1473 | 4/4 | 2/2 | 85.7 → 85.7 | 2.950s | 0 → 0 |

Crimson keeps a similar priced budget to Colony while changing the pattern, not stretching the sector. Horizon remains highly occupied and does not receive additional hull pressure. The Hive timing candidate does not increase shot capacity. No blanket increase is warranted from these scripted observations.

A separate expected-rank run per sector on stock and tuned sources observed actual muzzle signals with `tools/q03_probe_muzzles.gd`. The chosen Hive packet produced one linked escort bolt on the tuned run versus zero on stock. Orbital's selected Rook fired once in both; the other selected Rooks did not commit a shot against this one expected-rank policy. This is a conservative hull allowance and a demonstrated formation timing change, not evidence that the whole campaign is now harder. The broader Q02 controlled Orbital trials remain the evidence to prefer small hull allowances over doubling them.
