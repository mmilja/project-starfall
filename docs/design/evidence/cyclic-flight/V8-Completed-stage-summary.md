# V8 exact full-sector diagnostic

Run [52023384173](https://github.com/mmilja/project-starfall/actions/runs/52023384173), six route jobs completed successfully. Head `f7d87029ad2e34052db25a963a26e042ca3822e9`; game tree `d603a0e65cd82a32db172c6b3661321ed42fdd5b`. All 60 actual rows verified exact 18-tick latency without violations, source signature/seed/rank matching in each old/cyclic pair; zero source errors. Same native reference pilot holds primary during boss, no secondaries. Observation=2400 simulated seconds, design flag=1200. Technical completion is not difficulty success.

| Mode | Old clear/defeat/unfinished | Cyclic clear/defeat/unfinished | Old→cyclic contacts | Old→cyclic hostile bolts |
|---|---:|---:|---:|---:|
| Normal | 6/0/0 | 6/0/0 | 18→24 | 668→884 |
| Expert | 6/0/0 | 6/0/0 | 9→11 | 670→894 |
| Bullet Hell | 5/1/0 | 3/3/0 | 35→55 | 1099→1647 |
| Expert Bullet Hell | 6/0/0 | 6/0/0 | 27→32 | 1225→1913 |
| Bullet Hell ×2 | 4/1/1 | 1/4/1 | 41→52 | 8965→9627 |

| Sector | Mode | Old outcome / seconds / hits | Cyclic outcome / seconds / hits |
|---|---|---|---|
| orbital_defense | Normal | clear / 198.117 / 2 | clear / 323.283 / 4 |
| orbital_defense | Expert | clear / 187.633 / 1 | clear / 247.133 / 2 |
| orbital_defense | Bullet Hell | clear / 196.367 / 2 | defeat / 68.350 / 4 |
| orbital_defense | Expert Bullet Hell | clear / 200.300 / 1 | clear / 285.333 / 3 |
| orbital_defense | Bullet Hell ×2 | clear / 201.967 / 5 | defeat / 53.250 / 4 |
| dead_colony | Normal | clear / 226.817 / 1 | clear / 340.400 / 6 |
| dead_colony | Expert | clear / 215.933 / 1 | clear / 325.867 / 2 |
| dead_colony | Bullet Hell | clear / 289.017 / 5 | defeat / 390.717 / 10 |
| dead_colony | Expert Bullet Hell | clear / 224.400 / 2 | clear / 369.850 / 3 |
| dead_colony | Bullet Hell ×2 | clear / 291.367 / 5 | defeat / 199.867 / 6 |
| crimson_nebula | Normal | clear / 262.833 / 9 | clear / 427.483 / 10 |
| crimson_nebula | Expert | clear / 262.950 / 0 | clear / 409.883 / 1 |
| crimson_nebula | Bullet Hell | defeat / 272.950 / 12 | defeat / 450.367 / 16 |
| crimson_nebula | Expert Bullet Hell | clear / 274.100 / 4 | clear / 453.817 / 7 |
| crimson_nebula | Bullet Hell ×2 | defeat / 256.683 / 15 | defeat / 527.133 / 17 |
| the_hive | Normal | clear / 269.483 / 2 | clear / 375.267 / 1 |
| the_hive | Expert | clear / 251.117 / 2 | clear / 364.533 / 4 |
| the_hive | Bullet Hell | clear / 275.050 / 5 | clear / 411.433 / 3 |
| the_hive | Expert Bullet Hell | clear / 270.133 / 10 | clear / 395.617 / 4 |
| the_hive | Bullet Hell ×2 | unfinished / 2400.000 / 2 | unfinished / 2400.000 / 1 |
| event_horizon | Normal | clear / 265.033 / 3 | clear / 415.150 / 1 |
| event_horizon | Expert | clear / 289.233 / 4 | clear / 397.917 / 2 |
| event_horizon | Bullet Hell | clear / 288.767 / 8 | clear / 475.717 / 12 |
| event_horizon | Expert Bullet Hell | clear / 309.067 / 6 | clear / 527.200 / 9 |
| event_horizon | Bullet Hell ×2 | clear / 293.417 / 11 | defeat / 454.367 / 17 |
| final_armada | Normal | clear / 261.867 / 1 | clear / 393.350 / 2 |
| final_armada | Expert | clear / 272.650 / 1 | clear / 572.650 / 0 |
| final_armada | Bullet Hell | clear / 270.200 / 3 | clear / 463.817 / 10 |
| final_armada | Expert Bullet Hell | clear / 278.817 / 4 | clear / 634.100 / 6 |
| final_armada | Bullet Hell ×2 | clear / 267.450 / 3 | clear / 487.867 / 7 |

- Normal: full six-sector simulated total 1484.150→2274.933s (+53.3%). All six clear both versions.

- Expert: full six-sector simulated total 1479.516→2317.983s (+56.7%). All six clear both versions.

- Expert Bullet Hell: full six-sector simulated total 1556.817→2665.917s (+71.2%). All six clear both versions.

## Conclusions
Normal, Expert, Expert Bullet Hell all clear. Regular Bullet Hell fails three sectors; ×2 four defeats plus one alive unfinished. This is a fixed single-primary full-route seed sample, not the matched isolated per-primary loss target. Hive ×2 old and cyclic stall on same stationary Rook; this inflates bolt totals, so do not equate aggregate shots with ordinary successful play. Local instrumented replay shows old reference pilot sets desired x360 but safety chooses x408 because two straight bolts land at x351 and x369 every ~0.633s, shorter than 0.7s avoidance horizon. No rail; primary held. A local bounded forced aim witness advanced the wave with two real hits. No production balance changes.

Raw row archive SHA-256: 66ee93bae92631553f66abe69fb2625928c336f293d978c2428a46720859be69
