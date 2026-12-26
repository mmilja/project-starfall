# Cyclic flight verification: diagnostic failures and corrections

Frozen baseline: #480 at `8ec1639f23b9852cc5c22212c1d2ca8f9e0dc65b`; full staged run 52018350489, isolated preflight run 52018345153. All findings use the authored revision 20 sources at the same seed/rank and a fixed 18-frame (300 ms) input FIFO. No scalar health, cadence, enemy-count, danger allowance, attack or reward tuning is changed in this correction.

## Boss reference pilot

The existing full-sector native reference fires only while it observes an exposed core. Expert Orbital has a 0.8-second committed core window; the 300 ms command delay and approximately 0.67-second projectile journey exceed that window. In the unchanged old and cyclic replays the center stays at 130 HP throughout 700 simulated seconds despite nearly 100 seconds of fire commands; both are alive. Dead Colony Normal likewise stays at 98 core HP with its moving vent, despite destroying the coil. This is not a genuine difficulty defeat.

Owner requested continuous primary fire through bosses. Add explicit `--boss-fire=hold` to the full-sector harness, retaining the earlier gated-fire default for unrelated fixtures. The existing movement and input FIFO are unchanged; no secondary introduced. Matched local replays:

| Route / mode | Old source, hold fire | Cyclic, hold fire | Cyclic boss duration |
|---|---:|---:|---:|
| Orbital Expert | 187.633s clear | 247.133s clear | 15.250s |
| Dead Colony Normal | 226.817s clear | 340.400s clear | 33.567s |

These are full-sector native-policy diagnostics, not the matched isolated entry calibration. Keep the original artifacts and run the new policy across the entire route matrix. Add actual accepted contact events and boss HP to the staged report.

## Exact finite proof reconstruction

For Orbital regular and ×2 Bullet Hell, `r18_entry_patrol` and `r18_relay_patrol` are admitted by StrategyGrammar with an explicit strategy rule `early=false` overriding the reprise default `early=true`. V7 incorrectly ORed those values, imposing the 2-channel teaching cap instead of the original 3-channel non-teaching cap. Direct reconstruction with the original rule, full 14-pixel collection tail and actual safe corridor x=648 passes the identical original finite validator for all four wave/mode pairs. No hazard removed, no original gate relaxed. V8 corrects precedence and preserves the independent staged recurring proof.

Local full exact route V8 proof succeeds for both Orbital Bullet Hell modes. The cyclic actual 300ms pilot still suffers genuine preboss defeats in `r18_entry_sweep`: regular 68.350s, ×2 53.250s, four accepted hits each. These losses are separate from the proof rejection and boss waiting defect; the regular loss is outside the owner acceptance target. No production activation or merge qualification asserted. Remaining mode/seed results, contact details and pilot behavior investigation must be reviewed before tuning. Full observation cap remains 2400s, design limit 1200s.

Dead Colony regular Bullet Hell same-source local contact replay reproduced the 390.717s defeat exactly: 7 incoming-shot hits, 2 body contacts, 1 enemy secondary; zero rail contact hits. The old control took 4 incoming shots and 1 enemy secondary (reached boss at tier 1). The cyclic flight lost tiers progressively while keeping independent targets alive; fatal contact was incoming shot at 390.717s. Hive ×2 old and cyclic both remain alive against the same stationary `center` Rook at full 6 HP, at x=360/y=540 while the policy stays around x=408; this is a separate aiming/avoidance stall, not a defeat. Full native policy still needs repeated-attack awareness assessment, not stronger stats.
