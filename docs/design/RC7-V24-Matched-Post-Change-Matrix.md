# RC7 V24 — matched post-change scripted matrix

432 identical case selectors on each version: 6 sectors × 4 modes × 2 roots × 3 rank bands × 3 policies. Source changed intentionally across versions, but seed, rank, input route, primary and policy match one-for-one. Within each version, all nine rows per root share the exact source signature and paid ledger. All clears settle full source and returns. These are scripted diagnostic policies, not human skill estimates. The simulation classification 'limit' is a bounded diagnostic outcome, not a workflow timeout.

Baseline pinned RC6 numerical tree: `ca32d159c4c3c339503d5addf158cc1a44de780b` / `7ac0bc44d7222e6fc720630a2bf5e077e9a49bb1`, engine `4.7.2.stable.official.ed1daf0bf`. Candidate is the local RC7 V22 source and late-flagship calibration, before the V25 Horizon intervention and V26 presentation-only fit change. Each completed shard independently checked its paid source and 48 source-root comparisons agree across the nine policy/rank rows. Raw logs are retained as diagnostic evidence rather than committed to the repository.

## Summary by mode and policy

| Mode | Policy | Clears (of 36) | Accepted contacts | Median clear s | Median boss s | Median openings | Median preboss bolt commits | Median quiet s |
|---|---|---|---|---|---|---|---|---|
| Normal | careful | 36 → 36 | 6 → 6 | 177.1 → 184.93 | 14.37 → 31.59 | 3.0 → 6.0 | 19.5 → 17.0 | 2.96 → 2.97 |
| Normal | n04_center | 0 → 0 | 100 → 88 | — → — | — → — | — → — | — → — | — → — |
| Normal | n04_priority | 36 → 36 | 6 → 6 | 173.08 → 180.91 | 7.87 → 16.62 | 1.0 → 3.5 | 19.5 → 17.0 | 2.96 → 2.97 |
| Expert | careful | 36 → 36 | 0 → 0 | 179.61 → 185.43 | 14.88 → 24.48 | 3.0 → 5.0 | 17.0 → 16.0 | 2.92 → 2.94 |
| Expert | n04_center | 2 → 6 | 124 → 96 | 329.43 → 331.71 | 25.46 → 28.51 | 4.0 → 5.0 | 145.0 → 157.0 | 2.03 → 2.03 |
| Expert | n04_priority | 36 → 36 | 0 → 0 | 179.48 → 188.62 | 10.07 → 20.81 | 3.0 → 5.5 | 17.0 → 16.0 | 2.92 → 2.94 |
| Bullet Hell | careful | 36 → 36 | 1 → 3 | 169.53 → 180.8 | 14.36 → 31.72 | 3.0 → 5.5 | 35.5 → 38.0 | 2.96 → 2.97 |
| Bullet Hell | n04_center | 0 → 0 | 96 → 84 | — → — | — → — | — → — | — → — | — → — |
| Bullet Hell | n04_priority | 36 → 36 | 1 → 3 | 162.4 → 173.57 | 7.88 → 16.67 | 1.0 → 3.5 | 38.0 → 39.5 | 2.96 → 2.97 |
| Expert Bullet Hell | careful | 36 → 36 | 1 → 0 | 191.55 → 201.88 | 14.83 → 24.68 | 3.0 → 5.0 | 48.5 → 52.5 | 2.93 → 2.95 |
| Expert Bullet Hell | n04_center | 2 → 6 | 124 → 96 | 332.49 → 334.77 | 25.41 → 28.48 | 4.5 → 5.0 | 253.0 → 277.0 | 2.03 → 2.03 |
| Expert Bullet Hell | n04_priority | 36 → 36 | 1 → 0 | 190.65 → 201.32 | 10.1 → 21.69 | 3.0 → 5.5 | 49.0 → 53.0 | 2.95 → 2.96 |

## Sector/mode cells: targeted policies

| Mode | Sector | Clears (of 12) | Contacts | Preboss s | Boss s | Openings | Bolt commits | Active p90 | Quiet s | End rank | Offers/collected |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Normal | orbital_defense | 12 → 12 | 0 → 0 | 135.67 → 135.48 | 12.32 → 26.57 | 1.5 → 3.0 | 21.0 → 21.0 | 1.0 → 1.0 | 2.93 → 2.93 | 8.0 → 8.0 | 5.5 → 5.5 / 5.0 → 5.0 |
| Normal | dead_colony | 12 → 12 | 12 → 12 | 164.88 → 161.17 | 12.79 → 25.83 | 3.0 → 6.0 | 16.0 → 17.0 | 0.0 → 0.0 | 2.95 → 2.94 | 7.0 → 7.0 | 8.0 → 8.0 / 2.0 → 2.0 |
| Normal | crimson_nebula | 12 → 12 | 0 → 0 | 167.93 → 165.32 | 7.75 → 23.6 | 2.0 → 5.5 | 33.0 → 30.0 | 2.0 → 2.0 | 3.73 → 3.73 | 11.0 → 10.0 | 3.5 → 3.0 / 3.0 → 2.5 |
| Normal | the_hive | 12 → 12 | 0 → 0 | 168.68 → 166.52 | 9.73 → 15.03 | 2.0 → 3.0 | 12.5 → 13.0 | 0.0 → 0.0 | 2.69 → 2.73 | 10.5 → 10.0 | 2.5 → 2.5 / 2.5 → 2.0 |
| Normal | event_horizon | 12 → 12 | 0 → 0 | 208.28 → 186.19 | 14.13 → 31.34 | 3.0 → 7.0 | 53.0 → 40.0 | 1.0 → 1.0 | 3.46 → 3.53 | 11.0 → 11.0 | 5.0 → 4.5 / 1.5 → 2.0 |
| Normal | final_armada | 12 → 12 | 0 → 0 | 144.22 → 136.29 | 9.65 → 21.15 | 2.0 → 4.0 | 13.0 → 11.0 | 0.0 → 0.0 | 2.95 → 3.02 | 11.0 → 11.0 | 5.0 → 3.5 / 2.0 → 2.0 |
| Expert | orbital_defense | 12 → 12 | 0 → 0 | 142.16 → 144.02 | 11.44 → 23.7 | 3.0 → 6.5 | 17.0 → 19.0 | 0.5 → 1.0 | 2.92 → 2.96 | 11.5 → 11.5 | 4.0 → 4.0 / 3.5 → 3.5 |
| Expert | dead_colony | 12 → 12 | 0 → 0 | 172.88 → 168.63 | 10.22 → 16.49 | 3.0 → 5.0 | 16.0 → 15.0 | 0.0 → 0.0 | 2.87 → 2.87 | 13.0 → 13.0 | 3.0 → 3.0 / 1.5 → 1.0 |
| Expert | crimson_nebula | 12 → 12 | 0 → 0 | 177.72 → 177.15 | 15.76 → 28.03 | 4.0 → 7.0 | 32.5 → 31.5 | 2.0 → 2.0 | 3.72 → 3.72 | 15.0 → 15.5 | 3.0 → 3.0 / 2.0 → 2.0 |
| Expert | the_hive | 12 → 12 | 0 → 0 | 169.27 → 165.52 | 9.01 → 23.27 | 2.0 → 5.0 | 8.5 → 9.5 | 0.0 → 0.0 | 2.38 → 2.35 | 16.5 → 17.0 | 3.0 → 3.5 / 2.5 → 3.0 |
| Expert | event_horizon | 12 → 12 | 0 → 0 | 221.47 → 201.15 | 17.27 → 29.69 | 3.0 → 5.0 | 56.0 → 42.0 | 1.0 → 1.0 | 3.33 → 3.35 | 15.5 → 16.0 | 4.5 → 3.5 / 1.5 → 2.5 |
| Expert | final_armada | 12 → 12 | 0 → 0 | 154.72 → 142.37 | 13.45 → 18.7 | 3.0 → 5.5 | 17.0 → 13.0 | 0.5 → 0.0 | 2.92 → 2.92 | 16.0 → 16.0 | 3.5 → 3.0 / 2.0 → 2.0 |
| Bullet Hell | orbital_defense | 12 → 12 | 0 → 0 | 128.49 → 128.65 | 12.3 → 26.57 | 1.5 → 3.0 | 23.0 → 22.5 | 2.0 → 1.5 | 2.92 → 2.93 | 8.0 → 8.0 | 5.0 → 5.0 / 4.5 → 4.5 |
| Bullet Hell | dead_colony | 12 → 12 | 0 → 0 | 161.27 → 163.43 | 12.75 → 25.73 | 3.0 → 6.0 | 38.0 → 42.0 | 2.0 → 2.0 | 3.46 → 3.08 | 8.5 → 8.5 | 4.5 → 5.5 / 2.5 → 2.5 |
| Bullet Hell | crimson_nebula | 12 → 12 | 0 → 0 | 156.32 → 157.57 | 7.77 → 23.61 | 2.0 → 5.5 | 37.0 → 41.0 | 2.0 → 2.0 | 3.7 → 3.71 | 10.5 → 10.5 | 3.0 → 3.0 / 2.5 → 2.5 |
| Bullet Hell | the_hive | 12 → 12 | 0 → 0 | 159.66 → 161.38 | 9.74 → 15.1 | 2.0 → 3.0 | 18.0 → 27.0 | 0.0 → 2.0 | 2.75 → 2.73 | 9.5 → 10.0 | 2.0 → 2.5 / 2.0 → 2.0 |
| Bullet Hell | event_horizon | 12 → 12 | 2 → 6 | 223.68 → 203.76 | 14.13 → 29.47 | 3.0 → 6.0 | 96.0 → 99.0 | 2.0 → 2.0 | 3.95 → 3.93 | 10.5 → 11.5 | 4.0 → 3.5 / 1.5 → 2.5 |
| Bullet Hell | final_armada | 12 → 12 | 0 → 0 | 146.62 → 143.13 | 9.62 → 21.23 | 2.0 → 4.0 | 37.0 → 37.0 | 2.0 → 2.0 | 2.92 → 2.93 | 11.5 → 10.5 | 2.5 → 2.0 / 2.5 → 1.5 |
| Expert Bullet Hell | orbital_defense | 12 → 12 | 0 → 0 | 152.28 → 157.55 | 11.38 → 23.6 | 3.0 → 6.5 | 36.0 → 43.5 | 2.0 → 2.0 | 2.95 → 2.95 | 12.0 → 12.0 | 4.0 → 4.0 / 3.5 → 3.5 |
| Expert Bullet Hell | dead_colony | 12 → 12 | 0 → 0 | 181.48 → 183.58 | 10.23 → 16.49 | 3.0 → 5.0 | 57.0 → 52.0 | 2.0 → 2.0 | 2.88 → 2.95 | 12.0 → 12.0 | 2.5 → 1.5 / 1.0 → 0.0 |
| Expert Bullet Hell | crimson_nebula | 12 → 12 | 0 → 0 | 178.58 → 178.85 | 15.57 → 28.06 | 4.0 → 7.0 | 36.5 → 45.0 | 2.0 → 2.0 | 3.73 → 3.73 | 15.0 → 15.5 | 3.5 → 3.5 / 1.5 → 1.5 |
| Expert Bullet Hell | the_hive | 12 → 12 | 0 → 0 | 182.39 → 186.28 | 9.01 → 23.17 | 2.0 → 5.0 | 39.0 → 82.0 | 2.0 → 2.0 | 2.0 → 2.0 | 17.0 → 18.0 | 4.0 → 4.5 / 3.0 → 4.0 |
| Expert Bullet Hell | event_horizon | 12 → 12 | 2 → 0 | 244.91 → 232.21 | 17.11 → 26.02 | 3.0 → 4.5 | 143.0 → 123.0 | 2.0 → 2.0 | 3.63 → 3.74 | 16.0 → 17.0 | 6.0 → 5.5 / 2.5 → 3.0 |
| Expert Bullet Hell | final_armada | 12 → 12 | 0 → 0 | 167.79 → 159.1 | 13.22 → 21.79 | 3.0 → 6.0 | 64.0 → 49.0 | 2.0 → 2.0 | 2.92 → 2.93 | 16.0 → 16.0 | 2.0 → 2.0 / 2.0 → 2.0 |

## Low-rank and failed targeted cases

- low: clears 96 → 96 / 96, contacts 4 → 6, offers 6.0 → 6.0, collected 4.0 → 4.0.
- expected: clears 96 → 96 / 96, contacts 8 → 6, offers 4.0 → 3.0, collected 2.0 → 2.0.
- high: clears 96 → 96 / 96, contacts 4 → 6, offers 1.0 → 1.0, collected 1.0 → 1.0.

## Interpretation and V25 intervention candidate

All 288 targeted cases cleared, including 96/96 low-rank and 96/96 high-rank. Accepted targeted contacts increased modestly, 16→18. Boss timings and distinct opening counts increased across all four modes, with no targeted boss below ten seconds; the shorter old boss fights were a clear deficiency. Median pre-boss projectile commitments rose in the dense modes, but not every individual sector or mode increased; the report deliberately preserves those differences. Quiet-time medians did not materially grow. The stationary center-fire control increased from 4/144 to 12/144 clears, all 12 in Event Horizon Expert or Expert Bullet. Those clears still take over five minutes, incur 11 accepted contacts and end at low ranks. This is a genuine localized target for investigation, not grounds for blanket health inflation or removal of recovery drops. V25 evaluates an independently legal physical tether sweep crossing the center with a readable side escape lane, same warnings, clocks and prices, then compares all 72 affected Horizon cases before accepting or rejecting it. Human challenge remains unproven.
