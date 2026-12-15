# R16 — Actual Core baseline after physical pickup / visual pass

Measured on Godot 4.7.2, local R15 tree `3c7e5ad53ceff23a64b910b3d8630fce240a1b5d`. These are **real Classic Core Lab sorties**, not Legacy, synthetic kill grants, or a claim about human skill. The director, authored routes, real weapon stream, boss geometry, input and swept contacts, physical_origin_v2 drops, full settlement and no-bank authority remain active.

## Method and evidence

[Baseline CSV](baseline.csv) contains all 72 actual rows: six sectors × five starting weapon tiers (1/3/5/8/10) × keyboard/mouse fast Pulse guide; both inputs use the same selected named source seed at each rank, alternating source variants across ranks. Two additional T8 comparisons per sector with mouse and second variant: Plasma Spreader using exposed alternate boss parts, and Pulse with deliberate periodic release. Those last two compare packages of guide behavior, not a pure weapon or one-knob experiment. Each test ends at actual boss victory, fatal or 160s diagnostic ceiling; the ceiling is not a game timer or a success. No injected upgrades, enemies, damage, boss kill or bank. Uses actual pickups/capsules and genuine terminal, and reports accepted contacts.

| Sector | Paid source q | T1 fast clear (s) | T5 fast (s) | T8–10 fast (s) | High tier active preboss (s) | Boss (s) | High tier longest quiet (s) | High tier visible-body/hazard occupied (s) |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Orbital | 365 | 93.63 | 84.92 | 83.38–83.40 | 74.42 | 8.97–8.98 | 3.20 | 46.57–46.68 |
| Dead Colony | 291 | 87.50 | 86.48 | 86.43–86.45 | 81.77–81.78 | 4.67 | 5.20 | 38.70–39.60 |
| Crimson | 106 | 49.40–52.97 | 51.85–52.15 | 51.03–51.53 | 39.00–39.05 | 12.02–12.53 | 5.00–5.03 | 14.40–14.45 |
| Hive | 235 | 19.93 | 18.52–18.58 | 17.92–18.52 | 14.28–14.88 | 3.53–3.63 | 2.00 | 11.23–11.90 |
| Event Horizon | 106 | 33.38 | 33.35 | 33.25–33.35 | 29.42 | 3.83–3.93 | 3.25–3.27 | 20.18–20.47 |
| Final Armada | 93 | 26.52 | 23.78 | 23.57–23.77 | 19.37–19.47 | 4.20–4.30 | 2.87–2.92 | 13.40–13.55 |

**71/72 cleared and zero accepted contacts** in all runs. All 24 fast high-tier clears were below the owner’s 120s minimum. This supports Marko's actual RC1 observation: progression is functioning but the combat is easy for a sufficiently informed guide even after a low-rank entry. Zero contacts is not proof every human can do this. The visible-body/hazard occupied metric is a proxy, not a guarantee of danger; it counts visible actors (including targets), curves, bolts, rails/mines, not player excitement or the size of safe corridors.

The selected Spreader Crimson experiment remained alive but did not clear by the diagnostic ceiling, so investigate aim/exposure and medium-width geometry rather than declaring the weapon unviable. The selected Spreader Orbital cleared in 122.13s, but cannot satisfy the duration rule for fast Pulse. On all other routes even deliberately interrupted firing remained well short of the target. T5 median time from first accepted damage to lethal is roughly 0.02–0.13s; high tiers are similarly very fast. This is measured *post-first-hit* latency, not total time to find or aim at a target. Later sector threat budgets are nonmonotone and much smaller, but BP alone cannot validate a difficulty ramp.

## Concrete redesign implications for R17–R30

- **Orbital:** fast clears need at least ~37 more real seconds including boss. Replace passive gaps with paid combinations of Scouts/Needles and lateral Rooks, test the actual warning before commitment; don't pad the 3.2s Rook-Lane gap.
- **Dead Colony:** ~34 more seconds. Current 81.8s preboss but only ~39s with visible threats, largest quiet 5.2s in Broken Conveyor. Earlier legal arrivals and real concurrent priced threats before wholesale enemy HP changes; maintain rail escape and real equipment carrier.
- **Crimson:** ~69 more seconds to minimum; owner’s ~135–155s active preboss remains the preferred provisional comparison. Rebuild ambiguous ambush timing into readable re-entry roles, test 2×/3×/4× with real paid encounters. Investigate Spreader opening before adjusting broad damage.
- **Hive:** needs ~102 additional seconds at fast high rank; most pressing duration/formation density deficit. Use real moving groups and coordinated threatened lanes, leverage payoff for leader kill/withdrawal, preserve no-chase behavior. The 235q budget is largely dispatched extremely quickly, so simply adding time between groups is not viable.
- **Horizon:** ~87 additional seconds. Existing curves/rails do occupy time, but only four actual kills per fast sample; introduce finite visible shield/emitter counterplay and simultaneous compatible guard movement, preserve committed geometry.
- **Armada:** ~96 more seconds. The 93q preboss budget and seven ordinary kills are far too short; build actual overlapping fleet roles and meaningful alternate routes, not longer waiting for the same boss opening.
- For bosses, actual high-tier opening and clear times justify a first movement/timing/art comparison before extra HP; retain viable low-rank counterplay and distinct salvage. For drops, preserve observed recovery and compare actual physical collection at the redesigned cadence before touching coefficients.

These are design directions, not calibrated final future BP allocations. Reprice actual source templates, fixed gates and overlapping roles in R17–R23, then separately measure high-tier active duration, safe corridor, quiet, pressure and low-rank viability. Expert and Bullet Hell must also meet the same complete-sector minimum in R30. Human fun/readability still need testing.

```
godot --headless --path game --fixed-fps 60 --script tools/r16_core_balance_baseline.gd res://rc/private_core_entry.tscn
```
