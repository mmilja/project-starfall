# Encounter matrix — descriptive balance evidence

**Complete independently planned matrix; human playtest still required.**

This report compares actual isolated encounter runs. The authored packet and source identity, starting rank, gear/path and policy are experimental controls. Packet duration/contacts cannot stand in for full campaign flow or human enjoyment. Clear-time statistics condition on clears; nonclear/survival results are reported separately. Center-policy defeat is an observed outcome, not a harness error; alive nonclear is unfinished.

*Med kill s is the median of run-level first-damage-to-kill medians (only runs with observations), not an enemy-weighted median. Commit rate is physical commits divided by measured elapsed seconds; occupancy is the recorded bolt occupancy metric. Losses can shorten exposure. Contact and other all-run comparisons include this caveat.

## Baseline cycle

- Rows: **4752**; valid: **4752**; planned: 4752; missing: 0; harness errors: 0.
- Distinct selected situations: **198**; observed enemy model IDs: **24**; planned focus models: 24.

| Policy aggregate | Cases | Clear | Loss | Unfinished | Median clear s | Med contacts | Med kill s* | Med commits/s | Med peak bolts | Med occupancy s | Med shields | Pickups got/offered | Med secondary spent | Capsules |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| overall | 4752 | 4592/4752 | 16 | 144 | 8.00 | 0.00 | 0.27 | 0.40 | 2.00 | 5.83 | 0.00 | 373/687 | 1.00 | 12 |
| targeted | 3564 | 3492/3564 | 0 | 72 | 6.63 | 0.00 | 0.20 | 0.36 | 2.00 | 3.00 | 0.00 | 313/559 | 1.00 | 0 |
| center | 1188 | 1100/1188 | 16 | 72 | 9.55 | 0.00 | 0.88 | 0.64 | 4.00 | 9.40 | 0.00 | 60/128 | 0.00 | 12 |

### Sector and mode context

| Sector | Mode | Cases | Clear | Loss | Unfinished | Median clear s | Med contacts | Med kill s* | Med commits/s | Med peak bolts | Med occupancy s | Med shields | Pickups got/offered | Med secondary spent | Capsules |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| crimson_nebula | Bullet Hell | 96 | 96/96 | 0 | 0 | 8.23 | 0.00 | 0.08 | 1.10 | 6.00 | 15.50 | 0.00 | 8/10 | 1.00 | 0 |
| crimson_nebula | Expert | 96 | 96/96 | 0 | 0 | 8.23 | 0.00 | 0.02 | 0.73 | 3.00 | 9.00 | 0.00 | 2/2 | 1.00 | 0 |
| crimson_nebula | Expert Bullet Hell | 96 | 96/96 | 0 | 0 | 8.60 | 0.00 | 0.00 | 0.97 | 6.00 | 12.00 | 0.00 | 1/5 | 1.00 | 0 |
| crimson_nebula | Normal | 192 | 192/192 | 0 | 0 | 9.30 | 0.00 | 0.00 | 0.38 | 2.00 | 7.17 | 0.00 | 2/2 | 1.00 | 0 |
| dead_colony | Bullet Hell | 192 | 192/192 | 0 | 0 | 8.23 | 0.00 | 0.52 | 0.50 | 4.00 | 5.93 | 0.00 | 8/8 | 1.00 | 0 |
| dead_colony | Expert | 240 | 240/240 | 0 | 0 | 5.55 | 0.00 | 0.39 | 0.12 | 1.00 | 1.47 | 0.00 | 18/30 | 1.00 | 0 |
| dead_colony | Expert Bullet Hell | 192 | 192/192 | 0 | 0 | 8.50 | 0.00 | 0.58 | 0.34 | 2.00 | 5.12 | 0.00 | 16/16 | 1.00 | 0 |
| dead_colony | Normal | 336 | 336/336 | 0 | 0 | 7.73 | 0.00 | 0.37 | 0.17 | 1.00 | 0.95 | 0.00 | 27/40 | 1.00 | 0 |
| event_horizon | Bullet Hell | 192 | 192/192 | 0 | 0 | 5.75 | 0.00 | 0.92 | 0.52 | 2.00 | 5.93 | 0.00 | 11/20 | 0.00 | 0 |
| event_horizon | Expert | 192 | 192/192 | 0 | 0 | 5.43 | 0.00 | 0.47 | 0.00 | 0.00 | 0.00 | 0.00 | 0/21 | 0.00 | 0 |
| event_horizon | Expert Bullet Hell | 192 | 192/192 | 0 | 0 | 6.10 | 0.00 | 0.87 | 0.50 | 2.00 | 5.70 | 0.00 | 9/28 | 0.00 | 0 |
| event_horizon | Normal | 192 | 192/192 | 0 | 0 | 5.58 | 0.00 | 0.47 | 0.00 | 0.00 | 0.00 | 0.00 | 1/37 | 0.00 | 0 |
| final_armada | Bullet Hell | 240 | 240/240 | 0 | 0 | 8.10 | 0.00 | 0.22 | 0.63 | 3.00 | 10.90 | 0.00 | 18/41 | 1.00 | 0 |
| final_armada | Expert | 240 | 240/240 | 0 | 0 | 8.10 | 0.00 | 0.20 | 0.54 | 2.00 | 7.93 | 0.00 | 15/36 | 1.00 | 0 |
| final_armada | Expert Bullet Hell | 240 | 240/240 | 0 | 0 | 8.10 | 0.00 | 0.20 | 0.92 | 4.00 | 13.62 | 0.00 | 22/38 | 1.00 | 0 |
| final_armada | Normal | 240 | 240/240 | 0 | 0 | 8.38 | 0.00 | 0.22 | 0.54 | 3.00 | 8.90 | 0.00 | 17/41 | 1.00 | 0 |
| orbital_defense | Bullet Hell | 96 | 84/96 | 6 | 6 | 8.08 | 0.00 | 0.42 | 0.23 | 1.50 | 2.97 | 0.00 | 9/36 | 2.00 | 0 |
| orbital_defense | Expert | 96 | 90/96 | 0 | 6 | 6.50 | 0.00 | 0.42 | 0.13 | 1.00 | 1.23 | 0.00 | 50/61 | 2.00 | 0 |
| orbital_defense | Expert Bullet Hell | 144 | 138/144 | 0 | 6 | 6.84 | 0.00 | 0.44 | 0.41 | 2.00 | 4.95 | 0.00 | 27/50 | 2.00 | 0 |
| orbital_defense | Normal | 240 | 224/240 | 10 | 6 | 8.23 | 0.00 | 0.57 | 0.20 | 1.00 | 3.00 | 0.00 | 12/38 | 2.00 | 0 |
| the_hive | Bullet Hell | 240 | 210/240 | 0 | 30 | 8.00 | 0.00 | 0.22 | 0.75 | 4.00 | 9.43 | 0.00 | 18/26 | 1.00 | 0 |
| the_hive | Expert | 192 | 162/192 | 0 | 30 | 8.00 | 0.00 | 0.23 | 0.40 | 2.00 | 6.47 | 0.00 | 28/31 | 1.00 | 0 |
| the_hive | Expert Bullet Hell | 336 | 306/336 | 0 | 30 | 8.70 | 0.00 | 0.27 | 0.66 | 4.00 | 11.87 | 0.00 | 37/45 | 1.00 | 0 |
| the_hive | Normal | 240 | 210/240 | 0 | 30 | 9.55 | 0.00 | 0.23 | 0.33 | 2.00 | 6.40 | 0.00 | 17/25 | 1.00 | 12 |

### Rank band summaries

| band | Cases | Clear | Loss | Unfinished | Median clear s | Med contacts | Med kill s* | Med commits/s | Med peak bolts | Med occupancy s | Med shields | Pickups got/offered | Med secondary spent | Capsules |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| expected | 1584 | 1536/1584 | 0 | 48 | 8.00 | 0.00 | 0.27 | 0.40 | 2.00 | 5.93 | 0.00 | 80/145 | 1.00 | 4 |
| high | 1584 | 1536/1584 | 0 | 48 | 7.93 | 0.00 | 0.27 | 0.39 | 2.00 | 5.17 | 0.00 | 30/45 | 1.00 | 4 |
| low | 1584 | 1520/1584 | 16 | 48 | 8.10 | 0.00 | 0.26 | 0.43 | 2.00 | 5.93 | 0.00 | 263/497 | 1.00 | 4 |

### Target policy summaries

| policy | Cases | Clear | Loss | Unfinished | Median clear s | Med contacts | Med kill s* | Med commits/s | Med peak bolts | Med occupancy s | Med shields | Pickups got/offered | Med secondary spent | Capsules |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| center | 1188 | 1100/1188 | 16 | 72 | 9.55 | 0.00 | 0.88 | 0.64 | 4.00 | 9.40 | 0.00 | 60/128 | 0.00 | 12 |
| commander | 1188 | 1164/1188 | 0 | 24 | 6.62 | 0.00 | 0.22 | 0.35 | 2.00 | 3.00 | 0.00 | 103/181 | 1.00 | 0 |
| escort | 1188 | 1164/1188 | 0 | 24 | 6.65 | 0.00 | 0.20 | 0.35 | 2.00 | 3.00 | 0.00 | 98/188 | 1.00 | 0 |
| threat | 1188 | 1164/1188 | 0 | 24 | 6.62 | 0.00 | 0.20 | 0.36 | 2.00 | 3.00 | 0.00 | 112/190 | 1.00 | 0 |

### Packet summaries

| route | mode | packet | Cases | Clear | Loss | Unfinished | Median clear s | Med contacts | Med kill s* | Med commits/s | Med peak bolts | Med occupancy s | Med shields | Pickups got/offered | Med secondary spent | Capsules |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| crimson_nebula | Bullet Hell | r20_1_1 | 48 | 48/48 | 0 | 0 | 9.30 | 0.00 | 0.08 | 1.29 | 6.00 | 18.93 | 0.00 | 8/10 | 1.00 | 0 |
| crimson_nebula | Bullet Hell | r20_1_4 | 48 | 48/48 | 0 | 0 | 8.23 | 0.00 | 0.78 | 0.97 | 6.00 | 12.00 | 0.00 | 0/0 | 1.00 | 0 |
| crimson_nebula | Expert | r20_1_4 | 48 | 48/48 | 0 | 0 | 8.23 | 0.00 | 0.99 | 0.73 | 4.00 | 9.00 | 0.00 | 0/0 | 1.00 | 0 |
| crimson_nebula | Expert | r20_4_3 | 48 | 48/48 | 0 | 0 | 9.30 | 0.00 | 0.02 | 0.59 | 2.50 | 8.82 | 0.00 | 2/2 | 1.00 | 0 |
| crimson_nebula | Expert Bullet Hell | r20_1_4 | 48 | 48/48 | 0 | 0 | 8.23 | 0.00 | 1.04 | 1.10 | 6.00 | 14.93 | 0.00 | 0/0 | 1.00 | 0 |
| crimson_nebula | Expert Bullet Hell | r20_2_1 | 48 | 48/48 | 0 | 0 | 8.60 | 0.00 | 0.00 | 0.93 | 6.00 | 12.00 | 0.00 | 1/5 | 1.00 | 0 |
| crimson_nebula | Normal | r20_1_2 | 48 | 48/48 | 0 | 0 | 10.80 | 0.00 | 0.00 | 0.37 | 2.00 | 7.17 | 0.00 | 0/0 | 1.00 | 0 |
| crimson_nebula | Normal | r20_1_4 | 48 | 48/48 | 0 | 0 | 8.23 | 0.00 | 0.66 | 0.61 | 3.00 | 7.80 | 0.00 | 1/1 | 1.00 | 0 |
| crimson_nebula | Normal | r20_4_2 | 48 | 48/48 | 0 | 0 | 9.55 | 0.00 | 0.05 | 0.73 | 4.00 | 8.48 | 0.00 | 0/0 | 1.00 | 0 |
| crimson_nebula | Normal | r20_4_3 | 48 | 48/48 | 0 | 0 | 9.30 | 0.00 | 0.00 | 0.43 | 2.00 | 6.07 | 0.00 | 1/1 | 1.00 | 0 |
| dead_colony | Bullet Hell | r19_furnace_flank | 48 | 48/48 | 0 | 0 | 9.32 | 0.00 | 0.50 | 0.32 | 3.00 | 5.17 | 0.00 | 8/8 | 1.00 | 0 |
| dead_colony | Bullet Hell | r19_gantry_dive | 48 | 48/48 | 0 | 0 | 7.98 | 0.00 | 0.44 | 0.50 | 4.00 | 5.93 | 0.00 | 0/0 | 1.00 | 0 |
| dead_colony | Bullet Hell | r19_gantry_rail | 48 | 48/48 | 0 | 0 | 8.23 | 0.00 | 0.52 | 0.88 | 4.00 | 11.38 | 0.00 | 0/0 | 1.00 | 0 |
| dead_colony | Bullet Hell | r19_salvage_dive | 48 | 48/48 | 0 | 0 | 7.98 | 0.00 | 0.72 | 0.50 | 4.00 | 5.93 | 0.00 | 0/0 | 1.00 | 0 |
| dead_colony | Expert | r19_furnace_flank | 48 | 48/48 | 0 | 0 | 4.88 | 0.00 | 0.38 | 0.62 | 3.00 | 5.03 | 0.00 | 12/24 | 1.00 | 0 |
| dead_colony | Expert | r19_gantry_dive | 48 | 48/48 | 0 | 0 | 5.42 | 0.00 | 0.42 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 1.00 | 0 |
| dead_colony | Expert | r19_gantry_rail | 48 | 48/48 | 0 | 0 | 10.67 | 1.00 | 0.37 | 0.17 | 1.00 | 2.63 | 0.00 | 0/0 | 1.00 | 0 |
| dead_colony | Expert | r19_salvage_dive | 48 | 48/48 | 0 | 0 | 5.42 | 0.00 | 0.47 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 1.00 | 0 |
| dead_colony | Expert | r19_salvage_link | 48 | 48/48 | 0 | 0 | 4.93 | 0.00 | 0.67 | 0.13 | 1.00 | 1.47 | 0.00 | 6/6 | 1.00 | 0 |
| dead_colony | Expert Bullet Hell | r19_furnace_flank | 48 | 48/48 | 0 | 0 | 9.45 | 0.00 | 0.51 | 0.34 | 3.00 | 5.37 | 0.00 | 16/16 | 1.00 | 0 |
| dead_colony | Expert Bullet Hell | r19_gantry_dive | 48 | 48/48 | 0 | 0 | 8.33 | 0.00 | 0.58 | 0.24 | 2.00 | 2.97 | 0.00 | 0/0 | 1.00 | 0 |
| dead_colony | Expert Bullet Hell | r19_gantry_rail | 48 | 48/48 | 0 | 0 | 10.67 | 1.00 | 0.91 | 0.37 | 2.00 | 5.80 | 0.00 | 0/0 | 1.00 | 0 |
| dead_colony | Expert Bullet Hell | r19_salvage_dive | 48 | 48/48 | 0 | 0 | 8.33 | 0.00 | 0.65 | 0.24 | 2.00 | 2.97 | 0.00 | 0/0 | 1.00 | 0 |
| dead_colony | Normal | r19_approach_patrol | 48 | 48/48 | 0 | 0 | 5.95 | 0.00 | 0.26 | 0.31 | 2.00 | 2.87 | 0.00 | 0/0 | 1.00 | 0 |
| dead_colony | Normal | r19_approach_rail | 48 | 48/48 | 0 | 0 | 8.23 | 0.00 | 0.50 | 0.36 | 2.00 | 3.92 | 0.00 | 0/1 | 1.00 | 0 |
| dead_colony | Normal | r19_furnace_flank | 48 | 48/48 | 0 | 0 | 4.89 | 0.00 | 0.38 | 0.62 | 3.00 | 5.10 | 0.00 | 12/24 | 1.00 | 0 |
| dead_colony | Normal | r19_gantry_dive | 48 | 48/48 | 0 | 0 | 5.42 | 0.00 | 0.42 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 1.00 | 0 |
| dead_colony | Normal | r19_gantry_rail | 48 | 48/48 | 0 | 0 | 8.23 | 0.00 | 0.37 | 0.24 | 2.00 | 2.97 | 0.00 | 0/0 | 1.00 | 0 |
| dead_colony | Normal | r19_salvage_dive | 48 | 48/48 | 0 | 0 | 10.39 | 0.00 | 0.36 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 1.00 | 0 |
| dead_colony | Normal | r19_salvage_link | 48 | 48/48 | 0 | 0 | 7.91 | 1.00 | 0.67 | 0.00 | 0.00 | 0.00 | 0.00 | 15/15 | 1.00 | 0 |
| event_horizon | Bullet Hell | r22_1_1 | 48 | 48/48 | 0 | 0 | 7.63 | 0.00 | 0.82 | 0.52 | 2.00 | 5.93 | 0.00 | 9/12 | 1.00 | 0 |
| event_horizon | Bullet Hell | r22_4_2 | 48 | 48/48 | 0 | 0 | 5.63 | 0.00 | 0.92 | 0.67 | 4.00 | 5.93 | 0.00 | 0/0 | 0.00 | 0 |
| event_horizon | Bullet Hell | r22_4_4 | 48 | 48/48 | 0 | 0 | 5.58 | 0.00 | 1.14 | 0.70 | 4.00 | 5.93 | 0.00 | 0/6 | 0.00 | 0 |
| event_horizon | Bullet Hell | r22_5_2 | 48 | 48/48 | 0 | 0 | 5.68 | 0.00 | 1.10 | 0.69 | 4.00 | 6.03 | 0.00 | 2/2 | 0.00 | 0 |
| event_horizon | Expert | r22_3_1 | 48 | 48/48 | 0 | 0 | 5.75 | 0.00 | 0.47 | 0.35 | 1.00 | 3.00 | 0.00 | 0/14 | 0.50 | 0 |
| event_horizon | Expert | r22_4_2 | 48 | 48/48 | 0 | 0 | 5.31 | 0.00 | 0.85 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 0.00 | 0 |
| event_horizon | Expert | r22_4_4 | 48 | 48/48 | 0 | 0 | 4.08 | 0.00 | 1.12 | 0.00 | 0.00 | 0.00 | 0.00 | 0/7 | 0.00 | 0 |
| event_horizon | Expert | r22_5_2 | 48 | 48/48 | 0 | 0 | 4.19 | 0.00 | 1.03 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 0.00 | 0 |
| event_horizon | Expert Bullet Hell | r22_3_1 | 48 | 48/48 | 0 | 0 | 6.30 | 0.00 | 0.62 | 0.35 | 1.00 | 3.00 | 0.00 | 9/14 | 1.00 | 0 |
| event_horizon | Expert Bullet Hell | r22_4_2 | 48 | 48/48 | 0 | 0 | 5.97 | 0.00 | 1.34 | 0.68 | 4.00 | 6.20 | 0.00 | 0/0 | 0.00 | 0 |
| event_horizon | Expert Bullet Hell | r22_4_4 | 48 | 48/48 | 0 | 0 | 5.98 | 0.00 | 1.38 | 0.46 | 3.00 | 4.45 | 0.00 | 0/14 | 0.00 | 0 |
| event_horizon | Expert Bullet Hell | r22_5_2 | 48 | 48/48 | 0 | 0 | 6.58 | 0.00 | 1.03 | 0.30 | 2.00 | 2.97 | 0.00 | 0/0 | 0.00 | 0 |
| event_horizon | Normal | r22_3_1 | 48 | 48/48 | 0 | 0 | 5.75 | 0.00 | 0.47 | 0.35 | 1.00 | 3.00 | 0.00 | 0/24 | 1.00 | 0 |
| event_horizon | Normal | r22_4_2 | 48 | 48/48 | 0 | 0 | 5.45 | 0.00 | 1.02 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 0.00 | 0 |
| event_horizon | Normal | r22_4_4 | 48 | 48/48 | 0 | 0 | 3.94 | 0.00 | 0.98 | 0.00 | 0.00 | 0.00 | 0.00 | 0/12 | 0.00 | 0 |
| event_horizon | Normal | r22_5_2 | 48 | 48/48 | 0 | 0 | 4.93 | 0.00 | 1.08 | 0.00 | 0.00 | 0.00 | 0.00 | 1/1 | 0.00 | 0 |
| final_armada | Bullet Hell | r23_1_4 | 48 | 48/48 | 0 | 0 | 8.53 | 0.00 | 0.31 | 0.54 | 2.00 | 7.40 | 0.00 | 12/15 | 1.00 | 0 |
| final_armada | Bullet Hell | r23_1_7 | 48 | 48/48 | 0 | 0 | 8.10 | 0.00 | 0.20 | 1.66 | 6.00 | 20.63 | 0.00 | 0/7 | 1.00 | 0 |
| final_armada | Bullet Hell | r23_2_4 | 48 | 48/48 | 0 | 0 | 10.90 | 0.00 | 0.23 | 1.28 | 6.00 | 22.77 | 0.00 | 0/0 | 1.00 | 0 |
| final_armada | Bullet Hell | r23_3_1 | 48 | 48/48 | 0 | 0 | 7.94 | 0.00 | 0.95 | 0.54 | 2.00 | 6.47 | 0.00 | 0/12 | 1.00 | 0 |
| final_armada | Bullet Hell | r23_3_8 | 48 | 48/48 | 0 | 0 | 9.57 | 0.00 | 0.20 | 1.30 | 6.00 | 20.38 | 0.00 | 6/7 | 1.00 | 0 |
| final_armada | Expert | r23_1_4 | 48 | 48/48 | 0 | 0 | 8.53 | 0.00 | 0.28 | 0.35 | 2.00 | 4.43 | 0.00 | 14/17 | 1.00 | 0 |
| final_armada | Expert | r23_1_7 | 48 | 48/48 | 0 | 0 | 7.94 | 0.00 | 0.20 | 0.88 | 4.00 | 11.12 | 0.00 | 0/8 | 1.00 | 0 |
| final_armada | Expert | r23_2_4 | 48 | 48/48 | 0 | 0 | 9.68 | 0.00 | 0.27 | 0.73 | 4.00 | 11.12 | 0.00 | 0/0 | 1.00 | 0 |
| final_armada | Expert | r23_3_1 | 48 | 48/48 | 0 | 0 | 8.34 | 0.00 | 0.95 | 0.59 | 3.00 | 7.68 | 0.00 | 0/9 | 1.00 | 0 |
| final_armada | Expert | r23_3_8 | 48 | 48/48 | 0 | 0 | 10.50 | 0.00 | 0.20 | 1.01 | 5.50 | 16.60 | 0.00 | 1/2 | 1.00 | 0 |
| final_armada | Expert Bullet Hell | r23_1_7 | 48 | 48/48 | 0 | 0 | 7.94 | 0.00 | 0.20 | 1.38 | 6.00 | 17.05 | 0.00 | 18/23 | 1.00 | 0 |
| final_armada | Expert Bullet Hell | r23_2_4 | 48 | 48/48 | 0 | 0 | 9.68 | 0.00 | 0.27 | 1.10 | 6.00 | 17.05 | 0.00 | 0/0 | 1.00 | 0 |
| final_armada | Expert Bullet Hell | r23_3_1 | 48 | 48/48 | 0 | 0 | 8.34 | 0.00 | 0.20 | 0.59 | 3.00 | 7.68 | 0.00 | 0/9 | 1.00 | 0 |
| final_armada | Expert Bullet Hell | r23_3_7 | 48 | 48/48 | 0 | 0 | 8.34 | 0.00 | 0.13 | 0.82 | 4.00 | 8.70 | 0.00 | 0/0 | 1.00 | 0 |
| final_armada | Expert Bullet Hell | r23_3_8 | 48 | 48/48 | 0 | 0 | 9.57 | 0.00 | 0.20 | 1.51 | 6.00 | 23.34 | 0.00 | 4/6 | 1.00 | 0 |
| final_armada | Normal | r23_1_2 | 48 | 48/48 | 0 | 0 | 12.00 | 0.00 | 0.93 | 0.50 | 3.00 | 8.83 | 0.00 | 8/8 | 1.00 | 0 |
| final_armada | Normal | r23_1_7 | 48 | 48/48 | 0 | 0 | 8.10 | 0.00 | 0.20 | 0.88 | 4.00 | 11.27 | 0.00 | 0/8 | 1.00 | 0 |
| final_armada | Normal | r23_2_4 | 48 | 48/48 | 0 | 0 | 9.57 | 0.00 | 0.27 | 0.73 | 4.00 | 11.12 | 0.00 | 0/1 | 1.00 | 0 |
| final_armada | Normal | r23_3_1 | 48 | 48/48 | 0 | 0 | 7.94 | 0.00 | 0.95 | 0.54 | 2.00 | 6.47 | 0.00 | 0/13 | 1.00 | 0 |
| final_armada | Normal | r23_3_8 | 48 | 48/48 | 0 | 0 | 9.57 | 0.00 | 0.20 | 1.08 | 5.50 | 17.46 | 0.00 | 9/11 | 1.00 | 0 |
| orbital_defense | Bullet Hell | guarded_dives | 48 | 40/48 | 2 | 6 | 6.50 | 0.00 | 0.22 | 0.15 | 1.00 | 1.23 | 0.00 | 9/24 | 2.00 | 0 |
| orbital_defense | Bullet Hell | r18_entry_sweep | 48 | 44/48 | 4 | 0 | 8.23 | 0.00 | 1.37 | 0.61 | 3.00 | 6.92 | 0.00 | 0/12 | 2.00 | 0 |
| orbital_defense | Expert | guarded_dives | 48 | 42/48 | 0 | 6 | 6.52 | 0.00 | 0.28 | 0.15 | 1.00 | 1.23 | 0.00 | 26/33 | 2.00 | 0 |
| orbital_defense | Expert | r18_entry_patrol | 48 | 48/48 | 0 | 0 | 5.40 | 0.00 | 0.83 | 0.00 | 0.00 | 0.00 | 0.00 | 24/28 | 2.00 | 0 |
| orbital_defense | Expert Bullet Hell | guarded_dives | 48 | 42/48 | 0 | 6 | 6.52 | 0.00 | 0.28 | 0.15 | 1.00 | 1.23 | 0.00 | 18/24 | 2.00 | 0 |
| orbital_defense | Expert Bullet Hell | r18_entry_patrol | 48 | 48/48 | 0 | 0 | 7.30 | 0.00 | 1.07 | 0.45 | 3.00 | 4.95 | 0.00 | 9/14 | 2.00 | 0 |
| orbital_defense | Expert Bullet Hell | r18_entry_sweep | 48 | 48/48 | 0 | 0 | 8.23 | 0.00 | 0.69 | 0.73 | 3.00 | 7.90 | 0.00 | 0/12 | 2.00 | 0 |
| orbital_defense | Normal | guarded_dives | 48 | 40/48 | 2 | 6 | 6.50 | 0.00 | 0.22 | 0.15 | 1.00 | 1.23 | 0.00 | 6/24 | 2.00 | 0 |
| orbital_defense | Normal | r18_dive_screen | 48 | 44/48 | 4 | 0 | 9.15 | 0.00 | 0.45 | 0.12 | 1.00 | 0.98 | 0.00 | 6/7 | 2.00 | 0 |
| orbital_defense | Normal | r18_entry_patrol | 48 | 44/48 | 4 | 0 | 6.17 | 0.00 | 1.21 | 0.58 | 3.00 | 7.45 | 0.00 | 0/5 | 2.00 | 0 |
| orbital_defense | Normal | r18_last_sweep | 48 | 48/48 | 0 | 0 | 8.23 | 0.00 | 1.17 | 0.36 | 2.00 | 4.30 | 0.00 | 0/2 | 2.00 | 0 |
| orbital_defense | Normal | r18_relay_patrol | 48 | 48/48 | 0 | 0 | 10.48 | 0.00 | 0.77 | 0.20 | 1.00 | 3.00 | 0.00 | 0/0 | 2.00 | 0 |
| the_hive | Bullet Hell | queens_corridor | 48 | 18/48 | 0 | 30 | 3.57 | 0.00 | 0.07 | 0.28 | 1.00 | 19.07 | 0.00 | 12/18 | 1.00 | 0 |
| the_hive | Bullet Hell | r21_2_2 | 48 | 48/48 | 0 | 0 | 9.02 | 0.00 | 0.42 | 0.77 | 4.00 | 9.43 | 0.00 | 6/8 | 1.00 | 0 |
| the_hive | Bullet Hell | r21_4_3 | 48 | 48/48 | 0 | 0 | 9.02 | 0.00 | 0.36 | 0.89 | 4.50 | 12.63 | 0.00 | 0/0 | 1.00 | 0 |
| the_hive | Bullet Hell | r21_5_3 | 48 | 48/48 | 0 | 0 | 8.00 | 0.00 | 0.47 | 0.98 | 6.00 | 9.10 | 0.00 | 0/0 | 1.00 | 0 |
| the_hive | Bullet Hell | r21_5_4 | 48 | 48/48 | 0 | 0 | 9.19 | 0.00 | 0.44 | 0.85 | 4.00 | 12.60 | 0.00 | 0/0 | 1.00 | 0 |
| the_hive | Expert | queens_corridor | 48 | 18/48 | 0 | 30 | 3.57 | 1.00 | 0.07 | 0.28 | 1.00 | 19.07 | 0.00 | 28/31 | 1.00 | 0 |
| the_hive | Expert | r21_4_3 | 48 | 48/48 | 0 | 0 | 11.15 | 0.00 | 0.23 | 0.54 | 3.00 | 9.40 | 0.00 | 0/0 | 1.00 | 0 |
| the_hive | Expert | r21_5_3 | 48 | 48/48 | 0 | 0 | 8.00 | 0.00 | 0.58 | 0.74 | 4.00 | 5.93 | 0.00 | 0/0 | 1.00 | 0 |
| the_hive | Expert | r21_5_4 | 48 | 48/48 | 0 | 0 | 9.19 | 0.00 | 0.41 | 0.63 | 3.00 | 9.63 | 0.00 | 0/0 | 1.00 | 0 |
| the_hive | Expert Bullet Hell | queens_corridor | 48 | 18/48 | 0 | 30 | 3.57 | 0.00 | 0.07 | 0.28 | 1.00 | 19.07 | 0.00 | 12/18 | 1.00 | 0 |
| the_hive | Expert Bullet Hell | r21_1_1 | 48 | 48/48 | 0 | 0 | 8.70 | 0.00 | 0.34 | 0.71 | 4.00 | 11.01 | 0.00 | 17/17 | 1.00 | 0 |
| the_hive | Expert Bullet Hell | r21_2_2 | 48 | 48/48 | 0 | 0 | 9.02 | 0.00 | 0.66 | 0.81 | 4.00 | 12.40 | 0.00 | 8/10 | 1.00 | 0 |
| the_hive | Expert Bullet Hell | r21_3_3 | 48 | 48/48 | 0 | 0 | 12.40 | 0.00 | 0.52 | 0.66 | 4.00 | 12.33 | 0.00 | 0/0 | 1.00 | 0 |
| the_hive | Expert Bullet Hell | r21_4_3 | 48 | 48/48 | 0 | 0 | 11.15 | 0.00 | 0.67 | 0.54 | 3.00 | 8.85 | 0.00 | 0/0 | 1.00 | 0 |
| the_hive | Expert Bullet Hell | r21_5_3 | 48 | 48/48 | 0 | 0 | 8.00 | 0.00 | 0.72 | 1.07 | 6.00 | 8.90 | 0.00 | 0/0 | 1.00 | 0 |
| the_hive | Expert Bullet Hell | r21_5_4 | 48 | 48/48 | 0 | 0 | 9.19 | 0.00 | 0.41 | 0.96 | 4.00 | 12.40 | 0.00 | 0/0 | 1.00 | 0 |
| the_hive | Normal | queens_corridor | 48 | 18/48 | 0 | 30 | 3.57 | 0.00 | 0.07 | 0.28 | 1.00 | 19.07 | 0.00 | 8/14 | 1.00 | 12 |
| the_hive | Normal | r21_1_1 | 48 | 48/48 | 0 | 0 | 8.53 | 0.00 | 0.16 | 0.36 | 2.00 | 5.72 | 0.00 | 8/10 | 1.00 | 0 |
| the_hive | Normal | r21_1_3 | 48 | 48/48 | 0 | 0 | 11.74 | 0.00 | 0.21 | 0.26 | 2.00 | 4.68 | 0.00 | 1/1 | 1.00 | 0 |
| the_hive | Normal | r21_4_3 | 48 | 48/48 | 0 | 0 | 9.08 | 0.00 | 0.22 | 0.64 | 3.00 | 5.67 | 0.00 | 0/0 | 1.00 | 0 |
| the_hive | Normal | r21_5_4 | 48 | 48/48 | 0 | 0 | 9.22 | 0.00 | 0.44 | 0.63 | 3.00 | 9.63 | 0.00 | 0/0 | 1.00 | 0 |

### Fitting summaries

| route | mode | packet | fit | Cases | Clear | Loss | Unfinished | Median clear s | Med contacts | Med kill s* | Med commits/s | Med peak bolts | Med occupancy s | Med shields | Pickups got/offered | Med secondary spent | Capsules |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| crimson_nebula | Bullet Hell | r20_1_1 | A | 24 | 24/24 | 0 | 0 | 9.30 | 0.00 | 0.69 | 1.61 | 7.00 | 24.45 | 0.00 | 0/2 | 1.00 | 0 |
| crimson_nebula | Bullet Hell | r20_1_1 | B | 24 | 24/24 | 0 | 0 | 6.08 | 0.00 | 0.06 | 0.14 | 1.00 | 1.53 | 0.00 | 8/8 | 1.00 | 0 |
| crimson_nebula | Bullet Hell | r20_1_4 | A | 24 | 24/24 | 0 | 0 | 8.23 | 0.00 | 2.30 | 1.10 | 6.00 | 15.50 | 0.00 | 0/0 | 1.00 | 0 |
| crimson_nebula | Bullet Hell | r20_1_4 | B | 24 | 24/24 | 0 | 0 | 5.49 | 0.00 | 0.00 | 0.73 | 4.00 | 5.93 | 0.00 | 0/0 | 1.00 | 0 |
| crimson_nebula | Expert | r20_1_4 | A | 24 | 24/24 | 0 | 0 | 8.23 | 0.00 | 2.29 | 0.73 | 4.00 | 9.00 | 0.00 | 0/0 | 1.00 | 0 |
| crimson_nebula | Expert | r20_1_4 | B | 24 | 24/24 | 0 | 0 | 5.30 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 1.00 | 0 |
| crimson_nebula | Expert | r20_4_3 | A | 24 | 24/24 | 0 | 0 | 9.30 | 0.00 | 0.67 | 0.75 | 3.00 | 11.57 | 0.00 | 0/0 | 1.00 | 0 |
| crimson_nebula | Expert | r20_4_3 | B | 24 | 24/24 | 0 | 0 | 5.07 | 0.00 | 0.02 | 0.00 | 0.00 | 0.00 | 0.00 | 2/2 | 1.00 | 0 |
| crimson_nebula | Expert Bullet Hell | r20_1_4 | A | 24 | 24/24 | 0 | 0 | 8.23 | 0.00 | 2.50 | 1.21 | 6.00 | 14.97 | 0.00 | 0/0 | 1.00 | 0 |
| crimson_nebula | Expert Bullet Hell | r20_1_4 | B | 24 | 24/24 | 0 | 0 | 5.50 | 0.00 | 0.00 | 0.73 | 4.00 | 5.93 | 0.00 | 0/0 | 1.00 | 0 |
| crimson_nebula | Expert Bullet Hell | r20_2_1 | A | 24 | 24/24 | 0 | 0 | 8.60 | 0.00 | 1.63 | 1.28 | 6.00 | 17.52 | 0.00 | 0/1 | 1.00 | 0 |
| crimson_nebula | Expert Bullet Hell | r20_2_1 | B | 24 | 24/24 | 0 | 0 | 8.60 | 0.00 | 0.00 | 0.93 | 6.00 | 12.00 | 0.00 | 1/4 | 1.00 | 0 |
| crimson_nebula | Normal | r20_1_2 | A | 24 | 24/24 | 0 | 0 | 10.80 | 0.00 | 0.89 | 0.37 | 2.00 | 7.17 | 0.00 | 0/0 | 1.00 | 0 |
| crimson_nebula | Normal | r20_1_2 | B | 24 | 24/24 | 0 | 0 | 9.08 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 1.00 | 0 |
| crimson_nebula | Normal | r20_1_4 | A | 24 | 24/24 | 0 | 0 | 8.23 | 0.00 | 2.20 | 0.73 | 4.00 | 9.00 | 0.00 | 1/1 | 1.00 | 0 |
| crimson_nebula | Normal | r20_1_4 | B | 24 | 24/24 | 0 | 0 | 5.30 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 1.00 | 0 |
| crimson_nebula | Normal | r20_4_2 | A | 24 | 24/24 | 0 | 0 | 9.55 | 0.00 | 5.27 | 0.73 | 4.00 | 8.48 | 0.00 | 0/0 | 1.00 | 0 |
| crimson_nebula | Normal | r20_4_2 | B | 24 | 24/24 | 0 | 0 | 7.88 | 0.00 | 0.02 | 0.39 | 2.00 | 2.52 | 0.00 | 0/0 | 1.00 | 0 |
| crimson_nebula | Normal | r20_4_3 | A | 24 | 24/24 | 0 | 0 | 9.30 | 0.00 | 0.49 | 0.75 | 3.00 | 11.58 | 0.00 | 0/0 | 1.00 | 0 |
| crimson_nebula | Normal | r20_4_3 | B | 24 | 24/24 | 0 | 0 | 5.22 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 1/1 | 1.00 | 0 |
| dead_colony | Bullet Hell | r19_furnace_flank | A | 24 | 24/24 | 0 | 0 | 9.86 | 0.00 | 1.10 | 0.42 | 3.00 | 6.60 | 0.00 | 4/4 | 2.00 | 0 |
| dead_colony | Bullet Hell | r19_furnace_flank | B | 24 | 24/24 | 0 | 0 | 9.32 | 0.00 | 0.13 | 0.32 | 3.00 | 5.17 | 0.00 | 4/4 | 1.00 | 0 |
| dead_colony | Bullet Hell | r19_gantry_dive | A | 24 | 24/24 | 0 | 0 | 7.98 | 0.00 | 0.67 | 0.28 | 2.00 | 2.97 | 0.00 | 0/0 | 2.00 | 0 |
| dead_colony | Bullet Hell | r19_gantry_dive | B | 24 | 24/24 | 0 | 0 | 7.98 | 0.00 | 0.10 | 0.50 | 4.00 | 5.93 | 0.00 | 0/0 | 1.00 | 0 |
| dead_colony | Bullet Hell | r19_gantry_rail | A | 24 | 24/24 | 0 | 0 | 6.28 | 0.00 | 0.72 | 0.15 | 1.00 | 1.48 | 0.00 | 0/0 | 2.00 | 0 |
| dead_colony | Bullet Hell | r19_gantry_rail | B | 24 | 24/24 | 0 | 0 | 8.23 | 0.00 | 0.12 | 0.97 | 4.00 | 12.87 | 0.00 | 0/0 | 1.00 | 0 |
| dead_colony | Bullet Hell | r19_salvage_dive | A | 24 | 24/24 | 0 | 0 | 7.98 | 0.00 | 0.79 | 0.50 | 4.00 | 5.93 | 0.00 | 0/0 | 2.00 | 0 |
| dead_colony | Bullet Hell | r19_salvage_dive | B | 24 | 24/24 | 0 | 0 | 7.98 | 0.00 | 0.12 | 0.50 | 4.00 | 5.93 | 0.00 | 0/0 | 1.00 | 0 |
| dead_colony | Expert | r19_furnace_flank | A | 24 | 24/24 | 0 | 0 | 4.99 | 0.00 | 0.73 | 0.62 | 3.00 | 5.14 | 0.00 | 3/12 | 1.00 | 0 |
| dead_colony | Expert | r19_furnace_flank | B | 24 | 24/24 | 0 | 0 | 4.85 | 0.00 | 0.17 | 0.62 | 3.00 | 5.03 | 0.00 | 9/12 | 1.00 | 0 |
| dead_colony | Expert | r19_gantry_dive | A | 24 | 24/24 | 0 | 0 | 6.22 | 0.00 | 0.58 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 2.00 | 0 |
| dead_colony | Expert | r19_gantry_dive | B | 24 | 24/24 | 0 | 0 | 5.42 | 0.00 | 0.07 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 1.00 | 0 |
| dead_colony | Expert | r19_gantry_rail | A | 24 | 24/24 | 0 | 0 | 10.67 | 1.00 | 0.47 | 0.19 | 1.00 | 2.73 | 0.00 | 0/0 | 2.00 | 0 |
| dead_colony | Expert | r19_gantry_rail | B | 24 | 24/24 | 0 | 0 | 8.27 | 0.00 | 0.12 | 0.12 | 1.00 | 1.47 | 0.00 | 0/0 | 1.00 | 0 |
| dead_colony | Expert | r19_salvage_dive | A | 24 | 24/24 | 0 | 0 | 5.83 | 0.00 | 0.68 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 2.00 | 0 |
| dead_colony | Expert | r19_salvage_dive | B | 24 | 24/24 | 0 | 0 | 5.42 | 0.00 | 0.10 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 1.00 | 0 |
| dead_colony | Expert | r19_salvage_link | A | 24 | 24/24 | 0 | 0 | 5.15 | 0.00 | 1.03 | 0.37 | 2.00 | 2.97 | 0.00 | 3/3 | 2.00 | 0 |
| dead_colony | Expert | r19_salvage_link | B | 24 | 24/24 | 0 | 0 | 4.73 | 0.00 | 0.12 | 0.00 | 0.00 | 0.00 | 0.00 | 3/3 | 1.00 | 0 |
| dead_colony | Expert Bullet Hell | r19_furnace_flank | A | 24 | 24/24 | 0 | 0 | 9.47 | 0.00 | 1.10 | 0.33 | 3.00 | 5.28 | 0.00 | 8/8 | 2.00 | 0 |
| dead_colony | Expert Bullet Hell | r19_furnace_flank | B | 24 | 24/24 | 0 | 0 | 8.98 | 0.00 | 0.12 | 0.36 | 3.00 | 5.62 | 0.00 | 8/8 | 1.00 | 0 |
| dead_colony | Expert Bullet Hell | r19_gantry_dive | A | 24 | 24/24 | 0 | 0 | 7.00 | 0.00 | 0.73 | 0.12 | 1.00 | 1.37 | 0.00 | 0/0 | 2.00 | 0 |
| dead_colony | Expert Bullet Hell | r19_gantry_dive | B | 24 | 24/24 | 0 | 0 | 8.42 | 0.00 | 0.10 | 0.36 | 3.00 | 4.45 | 0.00 | 0/0 | 1.00 | 0 |
| dead_colony | Expert Bullet Hell | r19_gantry_rail | A | 24 | 24/24 | 0 | 0 | 10.67 | 1.50 | 0.94 | 0.46 | 3.00 | 7.18 | 0.00 | 0/0 | 2.00 | 0 |
| dead_colony | Expert Bullet Hell | r19_gantry_rail | B | 24 | 24/24 | 0 | 0 | 8.27 | 0.00 | 0.12 | 0.36 | 2.00 | 4.43 | 0.00 | 0/0 | 1.00 | 0 |
| dead_colony | Expert Bullet Hell | r19_salvage_dive | A | 24 | 24/24 | 0 | 0 | 7.78 | 0.00 | 0.68 | 0.24 | 2.00 | 2.97 | 0.00 | 0/0 | 2.00 | 0 |
| dead_colony | Expert Bullet Hell | r19_salvage_dive | B | 24 | 24/24 | 0 | 0 | 8.33 | 0.00 | 0.12 | 0.24 | 2.00 | 2.97 | 0.00 | 0/0 | 1.00 | 0 |
| dead_colony | Normal | r19_approach_patrol | A | 24 | 24/24 | 0 | 0 | 6.42 | 0.00 | 1.02 | 0.34 | 2.00 | 2.90 | 0.00 | 0/0 | 2.00 | 0 |
| dead_colony | Normal | r19_approach_patrol | B | 24 | 24/24 | 0 | 0 | 5.39 | 0.00 | 0.12 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 1.00 | 0 |
| dead_colony | Normal | r19_approach_rail | A | 24 | 24/24 | 0 | 0 | 6.28 | 0.00 | 0.82 | 0.17 | 1.00 | 0.95 | 0.00 | 0/1 | 2.00 | 0 |
| dead_colony | Normal | r19_approach_rail | B | 24 | 24/24 | 0 | 0 | 8.23 | 0.00 | 0.08 | 0.36 | 2.00 | 3.92 | 0.00 | 0/0 | 1.00 | 0 |
| dead_colony | Normal | r19_furnace_flank | A | 24 | 24/24 | 0 | 0 | 4.92 | 0.00 | 0.73 | 0.66 | 3.00 | 5.17 | 0.00 | 3/12 | 1.00 | 0 |
| dead_colony | Normal | r19_furnace_flank | B | 24 | 24/24 | 0 | 0 | 4.88 | 0.00 | 0.17 | 0.61 | 3.00 | 5.03 | 0.00 | 9/12 | 1.00 | 0 |
| dead_colony | Normal | r19_gantry_dive | A | 24 | 24/24 | 0 | 0 | 5.70 | 0.00 | 0.43 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 2.00 | 0 |
| dead_colony | Normal | r19_gantry_dive | B | 24 | 24/24 | 0 | 0 | 5.42 | 0.00 | 0.10 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 1.00 | 0 |
| dead_colony | Normal | r19_gantry_rail | A | 24 | 24/24 | 0 | 0 | 6.28 | 0.00 | 0.72 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 2.00 | 0 |
| dead_colony | Normal | r19_gantry_rail | B | 24 | 24/24 | 0 | 0 | 8.23 | 0.00 | 0.12 | 0.24 | 2.00 | 2.97 | 0.00 | 0/0 | 1.00 | 0 |
| dead_colony | Normal | r19_salvage_dive | A | 24 | 24/24 | 0 | 0 | 10.80 | 0.00 | 0.37 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 2.00 | 0 |
| dead_colony | Normal | r19_salvage_dive | B | 24 | 24/24 | 0 | 0 | 9.52 | 0.00 | 0.10 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 1.00 | 0 |
| dead_colony | Normal | r19_salvage_link | A | 24 | 24/24 | 0 | 0 | 8.18 | 1.00 | 1.07 | 0.24 | 2.00 | 2.97 | 0.00 | 6/6 | 2.00 | 0 |
| dead_colony | Normal | r19_salvage_link | B | 24 | 24/24 | 0 | 0 | 7.58 | 1.00 | 0.15 | 0.00 | 0.00 | 0.00 | 0.00 | 9/9 | 1.00 | 0 |
| event_horizon | Bullet Hell | r22_1_1 | A | 24 | 24/24 | 0 | 0 | 7.63 | 0.00 | 0.12 | 0.52 | 2.00 | 5.88 | 0.00 | 6/6 | 1.00 | 0 |
| event_horizon | Bullet Hell | r22_1_1 | B | 24 | 24/24 | 0 | 0 | 7.92 | 0.00 | 0.92 | 0.46 | 2.00 | 5.93 | 0.00 | 3/6 | 2.00 | 0 |
| event_horizon | Bullet Hell | r22_4_2 | A | 24 | 24/24 | 0 | 0 | 5.53 | 0.00 | 0.12 | 0.36 | 2.00 | 2.97 | 0.00 | 0/0 | 0.00 | 0 |
| event_horizon | Bullet Hell | r22_4_2 | B | 24 | 24/24 | 0 | 0 | 6.00 | 0.00 | 1.61 | 0.71 | 4.00 | 5.93 | 0.00 | 0/0 | 2.00 | 0 |
| event_horizon | Bullet Hell | r22_4_4 | A | 24 | 24/24 | 0 | 0 | 4.48 | 0.00 | 0.14 | 0.00 | 0.00 | 0.00 | 0.00 | 0/3 | 0.00 | 0 |
| event_horizon | Bullet Hell | r22_4_4 | B | 24 | 24/24 | 0 | 0 | 5.58 | 0.00 | 1.33 | 0.72 | 4.00 | 5.93 | 0.00 | 0/3 | 2.00 | 0 |
| event_horizon | Bullet Hell | r22_5_2 | A | 24 | 24/24 | 0 | 0 | 4.93 | 0.00 | 0.13 | 0.41 | 2.00 | 3.07 | 0.00 | 1/1 | 0.00 | 0 |
| event_horizon | Bullet Hell | r22_5_2 | B | 24 | 24/24 | 0 | 0 | 5.91 | 0.00 | 1.35 | 0.70 | 4.00 | 6.03 | 0.00 | 1/1 | 2.00 | 0 |
| event_horizon | Expert | r22_3_1 | A | 24 | 24/24 | 0 | 0 | 5.75 | 0.00 | 0.12 | 0.35 | 1.00 | 3.00 | 0.00 | 0/6 | 0.00 | 0 |
| event_horizon | Expert | r22_3_1 | B | 24 | 24/24 | 0 | 0 | 5.80 | 0.00 | 0.47 | 0.34 | 1.00 | 3.00 | 0.00 | 0/8 | 2.00 | 0 |
| event_horizon | Expert | r22_4_2 | A | 24 | 24/24 | 0 | 0 | 5.15 | 0.00 | 0.15 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 0.00 | 0 |
| event_horizon | Expert | r22_4_2 | B | 24 | 24/24 | 0 | 0 | 5.53 | 0.00 | 1.44 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 2.00 | 0 |
| event_horizon | Expert | r22_4_4 | A | 24 | 24/24 | 0 | 0 | 3.73 | 0.00 | 0.12 | 0.00 | 0.00 | 0.00 | 0.00 | 0/3 | 0.00 | 0 |
| event_horizon | Expert | r22_4_4 | B | 24 | 24/24 | 0 | 0 | 4.34 | 0.00 | 1.18 | 0.00 | 0.00 | 0.00 | 0.00 | 0/4 | 2.00 | 0 |
| event_horizon | Expert | r22_5_2 | A | 24 | 24/24 | 0 | 0 | 2.88 | 0.00 | 0.12 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 0.00 | 0 |
| event_horizon | Expert | r22_5_2 | B | 24 | 24/24 | 0 | 0 | 5.23 | 0.00 | 1.11 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 2.00 | 0 |
| event_horizon | Expert Bullet Hell | r22_3_1 | A | 24 | 24/24 | 0 | 0 | 7.93 | 0.00 | 0.12 | 0.50 | 2.00 | 5.69 | 0.00 | 6/6 | 0.50 | 0 |
| event_horizon | Expert Bullet Hell | r22_3_1 | B | 24 | 24/24 | 0 | 0 | 6.05 | 0.00 | 0.87 | 0.35 | 1.00 | 3.00 | 0.00 | 3/8 | 2.00 | 0 |
| event_horizon | Expert Bullet Hell | r22_4_2 | A | 24 | 24/24 | 0 | 0 | 5.78 | 0.00 | 0.20 | 0.69 | 4.00 | 6.20 | 0.00 | 0/0 | 0.00 | 0 |
| event_horizon | Expert Bullet Hell | r22_4_2 | B | 24 | 24/24 | 0 | 0 | 6.28 | 0.00 | 1.60 | 0.64 | 4.00 | 6.20 | 0.00 | 0/0 | 2.00 | 0 |
| event_horizon | Expert Bullet Hell | r22_4_4 | A | 24 | 24/24 | 0 | 0 | 4.48 | 0.00 | 0.18 | 0.00 | 0.00 | 0.00 | 0.00 | 0/6 | 0.00 | 0 |
| event_horizon | Expert Bullet Hell | r22_4_4 | B | 24 | 24/24 | 0 | 0 | 5.98 | 0.00 | 1.58 | 0.67 | 4.00 | 5.93 | 0.00 | 0/8 | 2.00 | 0 |
| event_horizon | Expert Bullet Hell | r22_5_2 | A | 24 | 24/24 | 0 | 0 | 4.05 | 0.00 | 0.12 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 0.00 | 0 |
| event_horizon | Expert Bullet Hell | r22_5_2 | B | 24 | 24/24 | 0 | 0 | 6.58 | 0.00 | 1.50 | 0.30 | 2.00 | 2.97 | 0.00 | 0/0 | 2.00 | 0 |
| event_horizon | Normal | r22_3_1 | A | 24 | 24/24 | 0 | 0 | 5.75 | 0.00 | 0.12 | 0.35 | 1.00 | 3.00 | 0.00 | 0/11 | 0.00 | 0 |
| event_horizon | Normal | r22_3_1 | B | 24 | 24/24 | 0 | 0 | 6.17 | 0.00 | 0.48 | 0.35 | 1.00 | 3.00 | 0.00 | 0/13 | 2.00 | 0 |
| event_horizon | Normal | r22_4_2 | A | 24 | 24/24 | 0 | 0 | 5.15 | 0.00 | 0.13 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 0.00 | 0 |
| event_horizon | Normal | r22_4_2 | B | 24 | 24/24 | 0 | 0 | 5.58 | 0.00 | 1.50 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 2.00 | 0 |
| event_horizon | Normal | r22_4_4 | A | 24 | 24/24 | 0 | 0 | 3.80 | 0.00 | 0.15 | 0.00 | 0.00 | 0.00 | 0.00 | 0/6 | 0.00 | 0 |
| event_horizon | Normal | r22_4_4 | B | 24 | 24/24 | 0 | 0 | 4.23 | 0.00 | 1.18 | 0.00 | 0.00 | 0.00 | 0.00 | 0/6 | 2.00 | 0 |
| event_horizon | Normal | r22_5_2 | A | 24 | 24/24 | 0 | 0 | 2.88 | 0.00 | 0.13 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 0.00 | 0 |
| event_horizon | Normal | r22_5_2 | B | 24 | 24/24 | 0 | 0 | 5.91 | 0.00 | 1.18 | 0.00 | 0.00 | 0.00 | 0.00 | 1/1 | 2.00 | 0 |
| final_armada | Bullet Hell | r23_1_4 | A | 24 | 24/24 | 0 | 0 | 6.96 | 0.00 | 0.15 | 0.12 | 1.00 | 1.48 | 0.00 | 9/12 | 1.00 | 0 |
| final_armada | Bullet Hell | r23_1_4 | B | 24 | 24/24 | 0 | 0 | 11.20 | 0.00 | 0.48 | 0.62 | 3.00 | 10.90 | 0.00 | 3/3 | 2.00 | 0 |
| final_armada | Bullet Hell | r23_1_7 | A | 24 | 24/24 | 0 | 0 | 3.98 | 0.00 | 0.20 | 0.51 | 2.00 | 2.97 | 0.00 | 0/6 | 1.00 | 0 |
| final_armada | Bullet Hell | r23_1_7 | B | 24 | 24/24 | 0 | 0 | 8.10 | 0.00 | 0.00 | 1.73 | 6.00 | 22.23 | 0.00 | 0/1 | 2.00 | 0 |
| final_armada | Bullet Hell | r23_2_4 | A | 24 | 24/24 | 0 | 0 | 5.27 | 0.00 | 0.23 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 1.00 | 0 |
| final_armada | Bullet Hell | r23_2_4 | B | 24 | 24/24 | 0 | 0 | 10.90 | 0.00 | 2.78 | 1.28 | 6.00 | 22.77 | 0.00 | 0/0 | 2.00 | 0 |
| final_armada | Bullet Hell | r23_3_1 | A | 24 | 24/24 | 0 | 0 | 2.41 | 0.00 | 0.20 | 0.00 | 0.00 | 0.00 | 0.00 | 0/12 | 1.00 | 0 |
| final_armada | Bullet Hell | r23_3_1 | B | 24 | 24/24 | 0 | 0 | 12.00 | 0.00 | 3.42 | 0.83 | 4.00 | 15.90 | 0.00 | 0/0 | 2.00 | 0 |
| final_armada | Bullet Hell | r23_3_8 | A | 24 | 24/24 | 0 | 0 | 5.08 | 0.00 | 0.20 | 0.40 | 2.00 | 2.97 | 0.00 | 6/6 | 1.00 | 0 |
| final_armada | Bullet Hell | r23_3_8 | B | 24 | 24/24 | 0 | 0 | 10.90 | 0.00 | 2.57 | 1.38 | 7.00 | 24.75 | 0.00 | 0/1 | 2.00 | 0 |
| final_armada | Expert | r23_1_4 | A | 24 | 24/24 | 0 | 0 | 6.17 | 0.00 | 0.10 | 0.00 | 0.00 | 0.00 | 0.00 | 8/11 | 1.00 | 0 |
| final_armada | Expert | r23_1_4 | B | 24 | 24/24 | 0 | 0 | 11.20 | 0.00 | 0.83 | 0.45 | 2.00 | 7.93 | 0.00 | 6/6 | 2.00 | 0 |
| final_armada | Expert | r23_1_7 | A | 24 | 24/24 | 0 | 0 | 3.92 | 0.00 | 0.20 | 0.00 | 0.00 | 0.00 | 0.00 | 0/6 | 1.00 | 0 |
| final_armada | Expert | r23_1_7 | B | 24 | 24/24 | 0 | 0 | 8.10 | 0.50 | 1.35 | 0.99 | 4.00 | 12.87 | 0.00 | 0/2 | 2.00 | 0 |
| final_armada | Expert | r23_2_4 | A | 24 | 24/24 | 0 | 0 | 5.00 | 0.00 | 0.27 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 1.00 | 0 |
| final_armada | Expert | r23_2_4 | B | 24 | 24/24 | 0 | 0 | 10.90 | 0.00 | 3.48 | 0.73 | 4.00 | 12.87 | 0.00 | 0/0 | 2.00 | 0 |
| final_armada | Expert | r23_3_1 | A | 24 | 24/24 | 0 | 0 | 1.70 | 0.00 | 0.20 | 0.00 | 0.00 | 0.00 | 0.00 | 0/8 | 1.00 | 0 |
| final_armada | Expert | r23_3_1 | B | 24 | 24/24 | 0 | 0 | 12.00 | 0.00 | 2.69 | 0.83 | 4.00 | 15.90 | 0.00 | 0/1 | 2.00 | 0 |
| final_armada | Expert | r23_3_8 | A | 24 | 24/24 | 0 | 0 | 4.98 | 0.00 | 0.20 | 0.40 | 2.00 | 2.97 | 0.00 | 1/1 | 1.00 | 0 |
| final_armada | Expert | r23_3_8 | B | 24 | 24/24 | 0 | 0 | 10.90 | 0.00 | 2.78 | 1.19 | 6.00 | 21.78 | 0.00 | 0/1 | 2.00 | 0 |
| final_armada | Expert Bullet Hell | r23_1_7 | A | 24 | 24/24 | 0 | 0 | 6.45 | 0.00 | 0.20 | 0.00 | 0.00 | 0.00 | 0.00 | 18/18 | 1.00 | 0 |
| final_armada | Expert Bullet Hell | r23_1_7 | B | 24 | 24/24 | 0 | 0 | 8.10 | 0.50 | 1.16 | 1.48 | 6.00 | 18.80 | 0.00 | 0/5 | 2.00 | 0 |
| final_armada | Expert Bullet Hell | r23_2_4 | A | 24 | 24/24 | 0 | 0 | 5.00 | 0.00 | 0.27 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 1.00 | 0 |
| final_armada | Expert Bullet Hell | r23_2_4 | B | 24 | 24/24 | 0 | 0 | 10.90 | 0.00 | 3.10 | 1.10 | 6.00 | 18.80 | 0.00 | 0/0 | 2.00 | 0 |
| final_armada | Expert Bullet Hell | r23_3_1 | A | 24 | 24/24 | 0 | 0 | 1.70 | 0.00 | 0.20 | 0.00 | 0.00 | 0.00 | 0.00 | 0/8 | 1.00 | 0 |
| final_armada | Expert Bullet Hell | r23_3_1 | B | 24 | 24/24 | 0 | 0 | 12.00 | 0.00 | 3.01 | 0.83 | 4.00 | 15.90 | 0.00 | 0/1 | 2.00 | 0 |
| final_armada | Expert Bullet Hell | r23_3_7 | A | 24 | 24/24 | 0 | 0 | 5.10 | 0.00 | 0.13 | 0.59 | 3.00 | 5.73 | 0.00 | 0/0 | 1.00 | 0 |
| final_armada | Expert Bullet Hell | r23_3_7 | B | 24 | 24/24 | 0 | 0 | 12.00 | 0.00 | 1.99 | 1.04 | 4.50 | 20.18 | 0.00 | 0/0 | 2.00 | 0 |
| final_armada | Expert Bullet Hell | r23_3_8 | A | 24 | 24/24 | 0 | 0 | 4.98 | 0.00 | 0.20 | 0.40 | 2.00 | 2.97 | 0.00 | 4/4 | 1.00 | 0 |
| final_armada | Expert Bullet Hell | r23_3_8 | B | 24 | 24/24 | 0 | 0 | 10.90 | 0.00 | 3.30 | 1.56 | 7.00 | 27.72 | 0.00 | 0/2 | 2.00 | 0 |
| final_armada | Normal | r23_1_2 | A | 24 | 24/24 | 0 | 0 | 9.63 | 0.00 | 0.93 | 0.21 | 1.00 | 2.43 | 0.00 | 8/8 | 1.00 | 0 |
| final_armada | Normal | r23_1_2 | B | 24 | 24/24 | 0 | 0 | 12.00 | 0.00 | 2.57 | 0.50 | 3.00 | 8.87 | 0.00 | 0/0 | 2.00 | 0 |
| final_armada | Normal | r23_1_7 | A | 24 | 24/24 | 0 | 0 | 3.98 | 0.00 | 0.20 | 0.00 | 0.00 | 0.00 | 0.00 | 0/6 | 1.00 | 0 |
| final_armada | Normal | r23_1_7 | B | 24 | 24/24 | 0 | 0 | 8.10 | 0.00 | 0.00 | 0.99 | 4.00 | 12.87 | 0.00 | 0/2 | 2.00 | 0 |
| final_armada | Normal | r23_2_4 | A | 24 | 24/24 | 0 | 0 | 5.07 | 0.00 | 0.27 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 1.00 | 0 |
| final_armada | Normal | r23_2_4 | B | 24 | 24/24 | 0 | 0 | 10.90 | 0.00 | 2.98 | 0.73 | 4.00 | 12.87 | 0.00 | 0/1 | 2.00 | 0 |
| final_armada | Normal | r23_3_1 | A | 24 | 24/24 | 0 | 0 | 2.41 | 0.00 | 0.20 | 0.00 | 0.00 | 0.00 | 0.00 | 0/12 | 1.00 | 0 |
| final_armada | Normal | r23_3_1 | B | 24 | 24/24 | 0 | 0 | 12.00 | 0.00 | 3.42 | 0.83 | 4.00 | 15.90 | 0.00 | 0/1 | 2.00 | 0 |
| final_armada | Normal | r23_3_8 | A | 24 | 24/24 | 0 | 0 | 5.14 | 0.00 | 0.20 | 0.40 | 2.00 | 2.97 | 0.00 | 9/9 | 1.00 | 0 |
| final_armada | Normal | r23_3_8 | B | 24 | 24/24 | 0 | 0 | 10.90 | 0.00 | 2.57 | 1.19 | 6.00 | 21.78 | 0.00 | 0/2 | 2.00 | 0 |
| orbital_defense | Bullet Hell | guarded_dives | A | 24 | 18/24 | 0 | 6 | 6.50 | 0.00 | 0.12 | 0.15 | 1.00 | 1.23 | 0.00 | 6/12 | 2.00 | 0 |
| orbital_defense | Bullet Hell | guarded_dives | B | 24 | 22/24 | 2 | 0 | 6.35 | 0.00 | 0.59 | 0.16 | 1.00 | 1.23 | 0.00 | 3/12 | 2.00 | 0 |
| orbital_defense | Bullet Hell | r18_entry_sweep | A | 24 | 22/24 | 2 | 0 | 8.23 | 0.00 | 0.25 | 0.58 | 2.50 | 5.93 | 0.00 | 0/9 | 2.00 | 0 |
| orbital_defense | Bullet Hell | r18_entry_sweep | B | 24 | 22/24 | 2 | 0 | 8.23 | 0.00 | 1.37 | 0.61 | 3.00 | 7.90 | 0.00 | 0/3 | 2.00 | 0 |
| orbital_defense | Expert | guarded_dives | A | 24 | 18/24 | 0 | 6 | 6.52 | 0.00 | 0.12 | 0.15 | 1.00 | 1.23 | 0.00 | 17/17 | 2.00 | 0 |
| orbital_defense | Expert | guarded_dives | B | 24 | 24/24 | 0 | 0 | 8.07 | 0.00 | 0.52 | 0.12 | 1.00 | 1.23 | 0.00 | 9/16 | 2.00 | 0 |
| orbital_defense | Expert | r18_entry_patrol | A | 24 | 24/24 | 0 | 0 | 5.40 | 0.00 | 0.12 | 0.00 | 0.00 | 0.00 | 0.00 | 12/12 | 2.00 | 0 |
| orbital_defense | Expert | r18_entry_patrol | B | 24 | 24/24 | 0 | 0 | 5.92 | 0.00 | 1.08 | 0.17 | 1.00 | 1.97 | 0.00 | 12/16 | 2.00 | 0 |
| orbital_defense | Expert Bullet Hell | guarded_dives | A | 24 | 18/24 | 0 | 6 | 6.51 | 0.00 | 0.12 | 0.15 | 1.00 | 1.23 | 0.00 | 12/12 | 2.00 | 0 |
| orbital_defense | Expert Bullet Hell | guarded_dives | B | 24 | 24/24 | 0 | 0 | 7.50 | 0.00 | 0.52 | 0.13 | 1.00 | 1.23 | 0.00 | 6/12 | 2.00 | 0 |
| orbital_defense | Expert Bullet Hell | r18_entry_patrol | A | 24 | 24/24 | 0 | 0 | 5.19 | 0.00 | 0.23 | 0.00 | 0.00 | 0.00 | 0.00 | 6/6 | 2.00 | 0 |
| orbital_defense | Expert Bullet Hell | r18_entry_patrol | B | 24 | 24/24 | 0 | 0 | 8.23 | 0.00 | 1.31 | 1.09 | 5.00 | 13.82 | 0.00 | 3/8 | 2.00 | 0 |
| orbital_defense | Expert Bullet Hell | r18_entry_sweep | A | 24 | 24/24 | 0 | 0 | 8.23 | 0.00 | 0.14 | 0.73 | 2.00 | 8.90 | 0.00 | 0/6 | 2.00 | 0 |
| orbital_defense | Expert Bullet Hell | r18_entry_sweep | B | 24 | 24/24 | 0 | 0 | 6.45 | 0.00 | 0.92 | 0.74 | 3.00 | 7.90 | 0.00 | 0/6 | 2.00 | 0 |
| orbital_defense | Normal | guarded_dives | A | 24 | 18/24 | 0 | 6 | 6.50 | 0.00 | 0.08 | 0.15 | 1.00 | 1.23 | 0.00 | 3/12 | 2.00 | 0 |
| orbital_defense | Normal | guarded_dives | B | 24 | 22/24 | 2 | 0 | 6.37 | 0.00 | 0.68 | 0.16 | 1.00 | 1.23 | 0.00 | 3/12 | 2.00 | 0 |
| orbital_defense | Normal | r18_dive_screen | A | 24 | 22/24 | 2 | 0 | 8.25 | 0.00 | 0.08 | 0.12 | 1.00 | 0.97 | 0.00 | 3/3 | 2.00 | 0 |
| orbital_defense | Normal | r18_dive_screen | B | 24 | 22/24 | 2 | 0 | 9.15 | 0.00 | 0.56 | 0.11 | 1.00 | 0.98 | 0.00 | 3/4 | 2.00 | 0 |
| orbital_defense | Normal | r18_entry_patrol | A | 24 | 22/24 | 2 | 0 | 5.18 | 0.00 | 0.20 | 0.58 | 3.00 | 7.45 | 0.00 | 0/3 | 2.00 | 0 |
| orbital_defense | Normal | r18_entry_patrol | B | 24 | 22/24 | 2 | 0 | 6.40 | 0.50 | 1.43 | 0.56 | 3.50 | 7.45 | 0.00 | 0/2 | 2.00 | 0 |
| orbital_defense | Normal | r18_last_sweep | A | 24 | 24/24 | 0 | 0 | 8.23 | 0.00 | 1.18 | 0.36 | 2.00 | 4.30 | 0.00 | 0/0 | 2.00 | 0 |
| orbital_defense | Normal | r18_last_sweep | B | 24 | 24/24 | 0 | 0 | 6.55 | 0.00 | 0.75 | 0.15 | 1.00 | 1.33 | 0.00 | 0/2 | 2.00 | 0 |
| orbital_defense | Normal | r18_relay_patrol | A | 24 | 24/24 | 0 | 0 | 10.10 | 0.00 | 0.20 | 0.20 | 1.00 | 3.00 | 0.00 | 0/0 | 2.00 | 0 |
| orbital_defense | Normal | r18_relay_patrol | B | 24 | 24/24 | 0 | 0 | 11.55 | 0.00 | 0.97 | 0.27 | 1.50 | 4.47 | 0.00 | 0/0 | 2.00 | 0 |
| the_hive | Bullet Hell | queens_corridor | A | 24 | 18/24 | 0 | 6 | 3.57 | 0.50 | 0.07 | 0.28 | 1.00 | 0.87 | 0.00 | 8/14 | 2.00 | 0 |
| the_hive | Bullet Hell | queens_corridor | B | 24 | 0/24 | 0 | 24 | — | 0.00 | 0.13 | 0.28 | 1.50 | 22.31 | 0.00 | 4/4 | 1.00 | 0 |
| the_hive | Bullet Hell | r21_2_2 | A | 24 | 24/24 | 0 | 0 | 5.33 | 0.00 | 0.20 | 0.49 | 2.00 | 4.45 | 0.00 | 6/6 | 2.00 | 0 |
| the_hive | Bullet Hell | r21_2_2 | B | 24 | 24/24 | 0 | 0 | 10.35 | 0.00 | 1.16 | 0.83 | 4.00 | 12.63 | 0.00 | 0/2 | 1.00 | 0 |
| the_hive | Bullet Hell | r21_4_3 | A | 24 | 24/24 | 0 | 0 | 5.78 | 0.00 | 0.20 | 0.93 | 4.50 | 9.38 | 0.00 | 0/0 | 2.00 | 0 |
| the_hive | Bullet Hell | r21_4_3 | B | 24 | 24/24 | 0 | 0 | 10.35 | 0.00 | 1.32 | 0.88 | 4.50 | 14.80 | 0.00 | 0/0 | 1.00 | 0 |
| the_hive | Bullet Hell | r21_5_3 | A | 24 | 24/24 | 0 | 0 | 5.43 | 0.00 | 0.20 | 1.10 | 6.00 | 8.90 | 0.00 | 0/0 | 2.00 | 0 |
| the_hive | Bullet Hell | r21_5_3 | B | 24 | 24/24 | 0 | 0 | 8.00 | 0.00 | 1.17 | 0.75 | 6.00 | 9.10 | 0.00 | 0/0 | 1.00 | 0 |
| the_hive | Bullet Hell | r21_5_4 | A | 24 | 24/24 | 0 | 0 | 3.33 | 0.00 | 0.21 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 1.00 | 0 |
| the_hive | Bullet Hell | r21_5_4 | B | 24 | 24/24 | 0 | 0 | 10.43 | 0.00 | 1.48 | 0.96 | 4.00 | 15.77 | 0.00 | 0/0 | 1.00 | 0 |
| the_hive | Expert | queens_corridor | A | 24 | 18/24 | 0 | 6 | 3.57 | 1.00 | 0.07 | 0.28 | 1.00 | 0.67 | 0.00 | 16/19 | 2.00 | 0 |
| the_hive | Expert | queens_corridor | B | 24 | 0/24 | 0 | 24 | — | 0.00 | 0.20 | 0.28 | 1.50 | 22.31 | 0.00 | 12/12 | 1.00 | 0 |
| the_hive | Expert | r21_4_3 | A | 24 | 24/24 | 0 | 0 | 7.72 | 0.00 | 0.23 | 0.26 | 1.50 | 2.95 | 0.00 | 0/0 | 2.00 | 0 |
| the_hive | Expert | r21_4_3 | B | 24 | 24/24 | 0 | 0 | 11.15 | 0.00 | 2.00 | 0.54 | 3.00 | 9.40 | 0.00 | 0/0 | 1.00 | 0 |
| the_hive | Expert | r21_5_3 | A | 24 | 24/24 | 0 | 0 | 5.43 | 0.00 | 0.17 | 0.74 | 4.00 | 5.93 | 0.00 | 0/0 | 2.00 | 0 |
| the_hive | Expert | r21_5_3 | B | 24 | 24/24 | 0 | 0 | 8.00 | 0.00 | 2.07 | 0.50 | 4.00 | 6.13 | 0.00 | 0/0 | 1.00 | 0 |
| the_hive | Expert | r21_5_4 | A | 24 | 24/24 | 0 | 0 | 2.73 | 0.00 | 0.23 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 1.00 | 0 |
| the_hive | Expert | r21_5_4 | B | 24 | 24/24 | 0 | 0 | 10.43 | 0.00 | 1.64 | 0.77 | 4.00 | 12.87 | 0.00 | 0/0 | 1.00 | 0 |
| the_hive | Expert Bullet Hell | queens_corridor | A | 24 | 18/24 | 0 | 6 | 3.57 | 0.50 | 0.07 | 0.28 | 1.00 | 0.87 | 0.00 | 8/14 | 2.00 | 0 |
| the_hive | Expert Bullet Hell | queens_corridor | B | 24 | 0/24 | 0 | 24 | — | 0.00 | 0.20 | 0.28 | 1.50 | 22.31 | 0.00 | 4/4 | 1.00 | 0 |
| the_hive | Expert Bullet Hell | r21_1_1 | A | 24 | 24/24 | 0 | 0 | 8.53 | 0.00 | 0.17 | 0.47 | 2.00 | 5.93 | 0.00 | 16/16 | 2.00 | 0 |
| the_hive | Expert Bullet Hell | r21_1_1 | B | 24 | 24/24 | 0 | 0 | 8.70 | 0.00 | 1.91 | 1.00 | 4.50 | 13.54 | 0.00 | 1/1 | 1.00 | 0 |
| the_hive | Expert Bullet Hell | r21_2_2 | A | 24 | 24/24 | 0 | 0 | 5.13 | 0.00 | 0.20 | 0.78 | 4.00 | 5.93 | 0.00 | 4/6 | 2.00 | 0 |
| the_hive | Expert Bullet Hell | r21_2_2 | B | 24 | 24/24 | 0 | 0 | 10.35 | 0.00 | 1.10 | 0.97 | 4.00 | 15.37 | 0.00 | 4/4 | 1.00 | 0 |
| the_hive | Expert Bullet Hell | r21_3_3 | A | 24 | 24/24 | 0 | 0 | 10.58 | 0.00 | 0.20 | 0.66 | 3.00 | 11.43 | 0.00 | 0/0 | 2.00 | 0 |
| the_hive | Expert Bullet Hell | r21_3_3 | B | 24 | 24/24 | 0 | 0 | 12.40 | 0.00 | 0.64 | 0.65 | 4.00 | 12.33 | 0.00 | 0/0 | 1.00 | 0 |
| the_hive | Expert Bullet Hell | r21_4_3 | A | 24 | 24/24 | 0 | 0 | 7.72 | 0.00 | 0.20 | 0.39 | 2.00 | 4.43 | 0.00 | 0/0 | 2.00 | 0 |
| the_hive | Expert Bullet Hell | r21_4_3 | B | 24 | 24/24 | 0 | 0 | 11.15 | 0.00 | 0.80 | 0.72 | 4.00 | 12.37 | 0.00 | 0/0 | 1.00 | 0 |
| the_hive | Expert Bullet Hell | r21_5_3 | A | 24 | 24/24 | 0 | 0 | 5.62 | 0.00 | 0.20 | 1.07 | 6.00 | 8.90 | 0.00 | 0/0 | 2.00 | 0 |
| the_hive | Expert Bullet Hell | r21_5_3 | B | 24 | 24/24 | 0 | 0 | 8.23 | 0.00 | 2.18 | 1.21 | 6.00 | 15.03 | 0.00 | 0/0 | 1.00 | 0 |
| the_hive | Expert Bullet Hell | r21_5_4 | A | 24 | 24/24 | 0 | 0 | 5.33 | 0.00 | 0.20 | 0.38 | 2.00 | 2.97 | 0.00 | 0/0 | 2.00 | 0 |
| the_hive | Expert Bullet Hell | r21_5_4 | B | 24 | 24/24 | 0 | 0 | 10.43 | 0.00 | 1.52 | 0.96 | 4.00 | 15.83 | 0.00 | 0/0 | 1.00 | 0 |
| the_hive | Normal | queens_corridor | A | 24 | 18/24 | 0 | 6 | 3.57 | 0.00 | 0.07 | 0.28 | 1.00 | 0.87 | 0.00 | 5/11 | 2.00 | 6 |
| the_hive | Normal | queens_corridor | B | 24 | 0/24 | 0 | 24 | — | 0.00 | 0.13 | 0.28 | 1.50 | 22.31 | 0.00 | 3/3 | 1.00 | 6 |
| the_hive | Normal | r21_1_1 | A | 24 | 24/24 | 0 | 0 | 5.40 | 0.00 | 0.10 | 0.00 | 0.00 | 0.00 | 0.00 | 6/8 | 2.00 | 0 |
| the_hive | Normal | r21_1_1 | B | 24 | 24/24 | 0 | 0 | 9.87 | 0.00 | 2.58 | 0.62 | 3.00 | 9.72 | 0.00 | 2/2 | 1.00 | 0 |
| the_hive | Normal | r21_1_3 | A | 24 | 24/24 | 0 | 0 | 9.77 | 0.00 | 0.20 | 0.00 | 0.00 | 0.00 | 0.00 | 1/1 | 2.00 | 0 |
| the_hive | Normal | r21_1_3 | B | 24 | 24/24 | 0 | 0 | 12.20 | 0.00 | 0.93 | 0.33 | 2.00 | 6.40 | 0.00 | 0/0 | 1.00 | 0 |
| the_hive | Normal | r21_4_3 | A | 24 | 24/24 | 0 | 0 | 7.80 | 0.00 | 0.20 | 0.51 | 3.00 | 4.18 | 0.00 | 0/0 | 2.00 | 0 |
| the_hive | Normal | r21_4_3 | B | 24 | 24/24 | 0 | 0 | 9.55 | 0.00 | 1.27 | 0.73 | 5.00 | 9.10 | 0.00 | 0/0 | 1.00 | 0 |
| the_hive | Normal | r21_5_4 | A | 24 | 24/24 | 0 | 0 | 2.74 | 0.00 | 0.24 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 1.00 | 0 |
| the_hive | Normal | r21_5_4 | B | 24 | 24/24 | 0 | 0 | 10.43 | 0.00 | 1.46 | 0.77 | 4.00 | 12.80 | 0.00 | 0/0 | 1.00 | 0 |

### Primary emission and accepted-hit context

Descriptive by primary and rank band across sampled sources/policies (not a controlled weapon-only comparison). Damage events per volley is not a hit probability: a volley can hit several actors or create follow-up damage; beam families have separate lock evidence. Rates are conditioned on actual emitted work, not nominal damage multipliers.

| Primary | Band | Cases | Clear | Med fire s | Med volleys | Med primary damage events | Med accepted enemy hits | Med events/volley | Events/volley rows | Med beam lock s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| crossline_cannon | expected | 240 | 240/240 | 9.55 | 85.00 | 8.00 | 8.00 | 0.08 | 240 | 0.00 |
| crossline_cannon | high | 240 | 240/240 | 9.33 | 85.00 | 8.00 | 8.00 | 0.08 | 240 | 0.00 |
| crossline_cannon | low | 240 | 240/240 | 10.18 | 86.00 | 8.00 | 8.00 | 0.09 | 240 | 0.00 |
| flare_cannon | expected | 168 | 136/168 | 10.43 | 77.00 | 12.00 | 12.00 | 0.17 | 168 | 0.00 |
| flare_cannon | high | 168 | 136/168 | 10.43 | 78.00 | 11.00 | 11.00 | 0.15 | 168 | 0.00 |
| flare_cannon | low | 168 | 136/168 | 10.43 | 77.00 | 12.00 | 12.00 | 0.17 | 168 | 0.00 |
| plasma_spreader | expected | 384 | 384/384 | 6.40 | 45.00 | 13.00 | 14.00 | 0.30 | 384 | 0.00 |
| plasma_spreader | high | 384 | 384/384 | 6.05 | 51.00 | 15.50 | 16.00 | 0.29 | 384 | 0.00 |
| plasma_spreader | low | 384 | 374/384 | 7.08 | 40.00 | 13.00 | 14.00 | 0.33 | 384 | 0.00 |
| pulse_cannon | expected | 384 | 376/384 | 7.98 | 156.00 | 14.50 | 15.00 | 0.09 | 384 | 0.00 |
| pulse_cannon | high | 384 | 376/384 | 7.98 | 193.00 | 14.50 | 15.00 | 0.09 | 384 | 0.00 |
| pulse_cannon | low | 384 | 370/384 | 7.93 | 138.00 | 14.50 | 15.00 | 0.11 | 384 | 0.00 |
| threadbeam | expected | 328 | 320/328 | 5.33 | 0.00 | 0.00 | 15.50 | — | 0 | 0.77 |
| threadbeam | high | 328 | 320/328 | 5.28 | 0.00 | 0.00 | 15.50 | — | 0 | 0.77 |
| threadbeam | low | 328 | 320/328 | 5.62 | 0.00 | 0.00 | 15.50 | — | 0 | 0.80 |
| warden_plasma_cannon | expected | 80 | 80/80 | 5.50 | 52.00 | 5.00 | 5.00 | 0.10 | 80 | 0.00 |
| warden_plasma_cannon | high | 80 | 80/80 | 5.52 | 52.00 | 5.00 | 5.00 | 0.09 | 80 | 0.00 |
| warden_plasma_cannon | low | 80 | 80/80 | 6.95 | 60.00 | 5.00 | 5.00 | 0.10 | 80 | 0.00 |

### Tactical family, model and source coverage

| Family | Situations | Cases | Clear | Loss | Unfinished | Median clear s | Med contacts | Med kill s* | Med commits/s | Med peak bolts | Med occupancy s | Med shields | Pickups got/offered | Med secondary spent | Capsules |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| area_denial | 42 | 1008 | 1008/1008 | 0 | 0 | 6.05 | 0.00 | 0.48 | 0.35 | 2.00 | 3.00 | 0.00 | 21/107 | 1.00 | 0 |
| armor_window | 96 | 2304 | 2148/2304 | 12 | 144 | 8.23 | 0.00 | 0.27 | 0.35 | 2.00 | 3.86 | 0.00 | 204/378 | 1.00 | 12 |
| carrier_deploy | 18 | 432 | 432/432 | 0 | 0 | 8.27 | 0.00 | 0.27 | 0.64 | 4.00 | 8.90 | 0.00 | 0/43 | 1.00 | 0 |
| commander_escorts | 16 | 384 | 264/384 | 0 | 120 | 8.53 | 0.00 | 0.13 | 0.32 | 2.00 | 9.03 | 0.00 | 111/140 | 1.00 | 12 |
| demo:anchor_shot | 2 | 48 | 48/48 | 0 | 0 | 7.91 | 1.00 | 0.67 | 0.00 | 0.00 | 0.00 | 0.00 | 15/15 | 1.00 | 0 |
| demo:crossline_cannon | 2 | 48 | 48/48 | 0 | 0 | 10.48 | 0.00 | 0.77 | 0.20 | 1.00 | 3.00 | 0.00 | 0/0 | 2.00 | 0 |
| demo:flare_cannon | 2 | 48 | 48/48 | 0 | 0 | 9.55 | 0.00 | 0.05 | 0.73 | 4.00 | 8.48 | 0.00 | 0/0 | 1.00 | 0 |
| demo:interceptor_pod | 2 | 48 | 48/48 | 0 | 0 | 11.74 | 0.00 | 0.21 | 0.26 | 2.00 | 4.68 | 0.00 | 1/1 | 1.00 | 0 |
| demo:plasma_spreader | 2 | 48 | 44/48 | 4 | 0 | 6.17 | 0.00 | 1.21 | 0.58 | 3.00 | 7.45 | 0.00 | 0/5 | 2.00 | 0 |
| demo:rail_capacitor | 2 | 48 | 48/48 | 0 | 0 | 8.23 | 0.00 | 0.50 | 0.36 | 2.00 | 3.92 | 0.00 | 0/1 | 1.00 | 0 |
| demo:relay_pod | 2 | 48 | 48/48 | 0 | 0 | 9.08 | 0.00 | 0.22 | 0.64 | 3.00 | 5.67 | 0.00 | 0/0 | 1.00 | 0 |
| demo:signal_dart | 2 | 48 | 48/48 | 0 | 0 | 12.00 | 0.00 | 0.93 | 0.50 | 3.00 | 8.83 | 0.00 | 8/8 | 1.00 | 0 |
| demo:sweep_disc | 2 | 48 | 48/48 | 0 | 0 | 10.39 | 0.00 | 0.36 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 1.00 | 0 |
| demo:threadbeam | 2 | 48 | 48/48 | 0 | 0 | 10.80 | 0.00 | 0.00 | 0.37 | 2.00 | 7.17 | 0.00 | 0/0 | 1.00 | 0 |
| demo:warden_missile_rack | 2 | 48 | 44/48 | 4 | 0 | 9.15 | 0.00 | 0.45 | 0.12 | 1.00 | 0.98 | 0.00 | 6/7 | 2.00 | 0 |
| demo:warden_plasma_cannon | 2 | 48 | 48/48 | 0 | 0 | 8.23 | 0.00 | 1.17 | 0.36 | 2.00 | 4.30 | 0.00 | 0/2 | 2.00 | 0 |
| deploys:brood_carrier→rook | 8 | 192 | 192/192 | 0 | 0 | 9.19 | 0.00 | 0.41 | 0.77 | 4.00 | 12.40 | 0.00 | 0/0 | 1.00 | 0 |
| deploys:courier→rook | 10 | 240 | 240/240 | 0 | 0 | 7.94 | 0.00 | 0.20 | 0.64 | 4.00 | 8.47 | 0.00 | 0/43 | 1.00 | 0 |
| direct_fire | 198 | 4752 | 4592/4752 | 16 | 144 | 8.00 | 0.00 | 0.27 | 0.40 | 2.00 | 5.83 | 0.00 | 373/687 | 1.00 | 12 |
| escort_release | 8 | 192 | 192/192 | 0 | 0 | 8.98 | 0.00 | 0.38 | 0.55 | 3.00 | 5.17 | 0.00 | 48/72 | 1.00 | 0 |
| evasive_crossing | 26 | 624 | 620/624 | 4 | 0 | 8.27 | 0.00 | 0.40 | 0.46 | 2.00 | 5.93 | 0.00 | 12/45 | 1.00 | 0 |
| hazard:curve | 16 | 384 | 384/384 | 0 | 0 | 5.80 | 0.00 | 0.47 | 0.35 | 1.00 | 3.00 | 0.00 | 21/67 | 0.00 | 0 |
| hazard:rail | 10 | 240 | 240/240 | 0 | 0 | 8.23 | 0.00 | 0.47 | 0.35 | 2.00 | 3.92 | 0.00 | 0/1 | 1.00 | 0 |
| hazard:tether | 8 | 192 | 192/192 | 0 | 0 | 4.48 | 0.00 | 1.10 | 0.00 | 0.00 | 0.00 | 0.00 | 0/39 | 0.00 | 0 |
| heavy_artillery | 16 | 384 | 384/384 | 0 | 0 | 8.10 | 0.00 | 0.20 | 0.99 | 4.00 | 12.87 | 0.00 | 38/72 | 1.00 | 0 |
| interception | 62 | 1488 | 1448/1488 | 16 | 24 | 7.98 | 0.00 | 0.22 | 0.24 | 2.00 | 2.97 | 0.00 | 128/282 | 1.00 | 0 |
| linked_protection | 46 | 1104 | 956/1104 | 4 | 144 | 7.95 | 0.00 | 0.23 | 0.32 | 2.00 | 4.43 | 0.00 | 162/234 | 1.00 | 12 |
| mine_deployment | 8 | 192 | 192/192 | 0 | 0 | 8.33 | 0.00 | 0.37 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 1.00 | 0 |
| mixed_roles | 114 | 2736 | 2584/2736 | 8 | 144 | 7.98 | 0.00 | 0.22 | 0.36 | 2.00 | 5.02 | 0.00 | 251/493 | 1.00 | 12 |
| multi_gunner | 96 | 2304 | 2296/2304 | 8 | 0 | 8.23 | 0.00 | 0.27 | 0.67 | 4.00 | 7.92 | 0.00 | 145/273 | 1.00 | 0 |
| orders:coordinator→escort | 16 | 384 | 264/384 | 0 | 120 | 8.53 | 0.00 | 0.13 | 0.32 | 2.00 | 9.03 | 0.00 | 111/140 | 1.00 | 12 |
| protects:bulwark→rook | 8 | 192 | 192/192 | 0 | 0 | 10.90 | 0.00 | 0.27 | 0.73 | 4.00 | 12.87 | 0.00 | 0/1 | 1.00 | 0 |
| protects:relay→bastion | 8 | 192 | 164/192 | 4 | 24 | 6.50 | 0.00 | 0.23 | 0.15 | 1.00 | 1.23 | 0.00 | 59/105 | 2.00 | 0 |
| protects:relay→coordinator | 8 | 192 | 72/192 | 0 | 120 | 3.57 | 0.00 | 0.07 | 0.28 | 1.00 | 19.07 | 0.00 | 60/81 | 1.00 | 12 |
| protects:relay→rook | 22 | 528 | 528/528 | 0 | 0 | 9.55 | 0.00 | 0.60 | 0.50 | 3.00 | 6.43 | 0.00 | 43/47 | 1.00 | 0 |
| raised_cadence | 24 | 576 | 572/576 | 4 | 0 | 7.98 | 0.00 | 0.47 | 0.67 | 4.00 | 6.03 | 0.00 | 10/49 | 1.00 | 0 |
| recurring_defense | 8 | 192 | 192/192 | 0 | 0 | 10.67 | 0.00 | 0.41 | 0.36 | 2.00 | 4.43 | 0.00 | 0/0 | 1.00 | 0 |
| repair | 8 | 192 | 192/192 | 0 | 0 | 7.18 | 0.00 | 0.42 | 0.23 | 2.00 | 2.73 | 0.00 | 0/0 | 1.00 | 0 |
| rule:bullet_cadence3 | 4 | 96 | 92/96 | 4 | 0 | 8.23 | 0.00 | 0.90 | 0.67 | 3.00 | 7.90 | 0.00 | 0/24 | 2.00 | 0 |
| rule:bullet_volatile_late | 4 | 96 | 96/96 | 0 | 0 | 9.43 | 0.00 | 0.50 | 0.33 | 3.00 | 5.27 | 0.00 | 24/24 | 1.00 | 0 |
| rule:bullet_volatile_tail | 2 | 48 | 48/48 | 0 | 0 | 12.40 | 0.00 | 0.52 | 0.66 | 4.00 | 12.33 | 0.00 | 0/0 | 1.00 | 0 |
| rule:commander_alternate | 8 | 192 | 192/192 | 0 | 0 | 8.23 | 0.00 | 0.66 | 0.73 | 4.00 | 9.00 | 0.00 | 1/1 | 1.00 | 0 |
| rule:commander_sync | 8 | 192 | 192/192 | 0 | 0 | 8.00 | 0.00 | 0.30 | 0.75 | 4.00 | 8.90 | 0.00 | 0/0 | 1.00 | 0 |
| rule:evasive | 22 | 528 | 524/528 | 4 | 0 | 8.33 | 0.00 | 0.36 | 0.12 | 1.00 | 0.98 | 0.00 | 7/8 | 1.00 | 0 |
| rule:expert_defense | 4 | 96 | 96/96 | 0 | 0 | 10.67 | 1.00 | 0.37 | 0.26 | 1.50 | 3.68 | 0.00 | 0/0 | 1.00 | 0 |
| rule:expert_defense_tight | 4 | 96 | 96/96 | 0 | 0 | 11.15 | 0.00 | 0.48 | 0.54 | 3.00 | 8.87 | 0.00 | 0/0 | 1.00 | 0 |
| rule:expert_rook | 4 | 96 | 96/96 | 0 | 0 | 5.92 | 0.00 | 1.03 | 0.17 | 1.00 | 1.97 | 0.00 | 33/42 | 2.00 | 0 |
| rule:fleet_control | 8 | 192 | 192/192 | 0 | 0 | 7.94 | 0.00 | 0.20 | 0.54 | 2.00 | 6.47 | 0.00 | 0/43 | 1.00 | 0 |
| rule:hive_delivery | 6 | 144 | 144/144 | 0 | 0 | 8.53 | 0.00 | 0.20 | 0.36 | 2.00 | 5.72 | 0.00 | 34/42 | 1.00 | 0 |
| rule:hive_support | 2 | 48 | 48/48 | 0 | 0 | 8.70 | 0.00 | 0.34 | 0.71 | 4.00 | 11.01 | 0.00 | 17/17 | 1.00 | 0 |
| rule:lens_control | 8 | 192 | 192/192 | 0 | 0 | 6.13 | 0.00 | 0.47 | 0.35 | 1.00 | 3.00 | 0.00 | 18/64 | 1.00 | 0 |
| rule:support_control | 10 | 240 | 240/240 | 0 | 0 | 8.43 | 0.00 | 0.67 | 0.39 | 2.00 | 3.00 | 0.00 | 35/39 | 1.00 | 0 |
| rule:volatile_target | 8 | 192 | 192/192 | 0 | 0 | 5.60 | 0.00 | 0.25 | 0.66 | 3.00 | 5.24 | 0.00 | 24/48 | 1.00 | 0 |
| salvage_logistics | 8 | 192 | 192/192 | 0 | 0 | 8.98 | 0.00 | 0.38 | 0.55 | 3.00 | 5.17 | 0.00 | 48/72 | 1.00 | 0 |

- Expected models not planned: none declared/missing.
- Expected models not actually observed: none declared/missing.
- Expected tactical families not planned: none declared/missing.
- Expected tactical families not observed: none declared/missing.
- Source-identical situation groups: 42; packet-level signature used when provided, otherwise exact full-manifest signature + packet + variant + q only. Distinct seeds alone do not guarantee distinct scenarios.
- Identical A/B fitting situations: 0; not treated as distinct equipment comparisons.
- Actual model target gaps in 0 observed situations (details in machine JSON).
- Declared full-sector-only model IDs: none supplied. These require separate actual full-sector proof; they are not counted as isolated observations.
- Potential structural-duplicate clusters: 61; same family + authored model composition/presence does not imply equivalent geometry.
- Same route/packet/numeric seed with multiple mode sources: 0; this is mode variation disclosure, not an exact cross-mode match.

| Policy | Cases | Fallback cases | Fallback metadata provided | Effective policy counts |
| --- | --- | --- | --- | --- |
| center | 1188 | 0 | 1188 | {'center': 1188} |
| commander | 1188 | 996 | 1188 | {'threat': 996, 'commander': 192} |
| escort | 1188 | 588 | 1188 | {'escort': 600, 'threat': 588} |
| threat | 1188 | 0 | 1188 | {'threat': 1188} |

- Physical hostile bolt key namespace: model. Unknown or source IDs cannot prove model-level bolt absence.
- Declared projectile models: bastion, broadside, dreadnought, ghostwing, picket, rook. Visible declared projectile models with no attributable bolt commit: 0 (exposure gaps only; actual intentional observation opportunities needed for review). Shield, heal, deploy, tether, rail, demo and other nonprojectile behaviors are not penalized for lack of bolts.
- Separate actual source-action trace metadata: 0 case rows; counts not supplied. Pair with independent source audit.
- Physical source-kind trace metadata: 4752 case rows; counts {'0': 22342, '5': 738, '6': 96, '7': 144}. Source codes are retained as emitted, not renamed without a verified catalogue.

| Model | Visible instances | Seen runs | Physical bolts | Bolt runs | Seen runs with model attribution | Projectile role | Held opportunity situations | Planned target |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| barge | 192 | 192 | 0 | 0 | 192 | False | 0 | True |
| bastion | 624 | 624 | 2314 | 624 | 624 | True | 0 | True |
| broadside | 192 | 192 | 446 | 120 | 192 | True | 0 | True |
| brood_carrier | 192 | 192 | 0 | 0 | 192 | False | 0 | True |
| bulwark | 192 | 192 | 0 | 0 | 192 | False | 0 | True |
| coordinator | 768 | 768 | 0 | 0 | 768 | False | 0 | True |
| courier | 240 | 240 | 0 | 0 | 240 | False | 0 | True |
| dreadnought | 192 | 192 | 547 | 120 | 192 | True | 0 | True |
| escort | 1152 | 768 | 2642 | 410 | 768 | False | 0 | True |
| ghostwing | 192 | 192 | 249 | 83 | 192 | True | 0 | True |
| grappler | 192 | 192 | 0 | 0 | 192 | False | 0 | True |
| guard | 240 | 240 | 0 | 0 | 240 | False | 0 | True |
| lens | 576 | 384 | 412 | 220 | 384 | False | 0 | True |
| mender | 192 | 192 | 0 | 0 | 192 | False | 0 | True |
| mine | 192 | 192 | 0 | 0 | 192 | False | 0 | True |
| needle | 1242 | 1050 | 0 | 0 | 1050 | False | 0 | True |
| picket | 240 | 240 | 126 | 126 | 240 | True | 0 | True |
| pylon | 192 | 192 | 0 | 0 | 192 | False | 0 | True |
| rail | 192 | 192 | 0 | 0 | 192 | False | 0 | True |
| relay | 912 | 912 | 0 | 0 | 912 | False | 0 | True |
| rook | 9528 | 4212 | 16584 | 2932 | 4212 | True | 0 | True |
| scout | 192 | 192 | 0 | 0 | 192 | False | 0 | True |
| wellwright | 192 | 192 | 0 | 0 | 192 | False | 0 | True |
| wraith | 480 | 480 | 0 | 0 | 480 | False | 0 | True |

### Warnings and escape-route observations

- Warning events: 1540; observed safe rail ticks: 1404; rail-contact ticks: 1668. These are runtime observations, not proof of a reachable safe lane at every instant. A non-rail warning need not produce rail ticks; a contact can be chosen by the center policy. Pair with the independent source/geometry audit.

### Review candidates (not automatic balance verdicts)

Review flags by type: fitting_review=59, pressure_review=31, tier_review=160. Showing up to five per category (pressure: lowest clear rate; fitting: most discordant clear wins; tier: largest clear drop; demonstration: most seen runs). See the complete machine report for every flag.
- **Pressure review: the_hive/Expert/queens_corridor**: 6/12 clear, median clear 3.57s, median contacts 0.50, q median 65.00. expected-rank targeted clear rate below 80%; peer packet comparison is an outlier (different tactical source/cost; not a controlled comparison). Peers: r21_4_3 12/12 (q median 41.00, clear time 9.43s); r21_5_3 12/12 (q median 48.00, clear time 6.72s); r21_5_4 12/12 (q median 61.00, clear time 6.56s).
- **Pressure review: the_hive/Bullet Hell/queens_corridor**: 6/12 clear, median clear 3.57s, median contacts 0.00, q median 65.00. expected-rank targeted clear rate below 80%; peer packet comparison is an outlier (different tactical source/cost; not a controlled comparison). Peers: r21_2_2 12/12 (q median 53.00, clear time 7.43s); r21_4_3 12/12 (q median 88.00, clear time 8.12s); r21_5_3 12/12 (q median 68.00, clear time 6.72s); r21_5_4 12/12 (q median 84.00, clear time 6.86s).
- **Pressure review: the_hive/Expert Bullet Hell/queens_corridor**: 6/12 clear, median clear 3.57s, median contacts 0.00, q median 65.00. expected-rank targeted clear rate below 80%; peer packet comparison is an outlier (different tactical source/cost; not a controlled comparison). Peers: r21_1_1 12/12 (q median 84.00, clear time 8.62s); r21_2_2 12/12 (q median 72.00, clear time 7.73s); r21_3_3 12/12 (q median 86.00, clear time 11.48s); r21_4_3 12/12 (q median 80.00, clear time 9.43s); r21_5_3 12/12 (q median 93.00, clear time 6.81s); r21_5_4 12/12 (q median 107.00, clear time 7.86s).
- **Pressure review: the_hive/Normal/queens_corridor**: 6/12 clear, median clear 3.57s, median contacts 0.00, q median 65.00. expected-rank targeted clear rate below 80%; peer packet comparison is an outlier (different tactical source/cost; not a controlled comparison). Peers: r21_1_1 12/12 (q median 45.00, clear time 6.93s); r21_1_3 12/12 (q median 35.00, clear time 10.98s); r21_4_3 12/12 (q median 46.00, clear time 8.67s); r21_5_4 12/12 (q median 61.00, clear time 6.58s).
- **Pressure review: dead_colony/Normal/r19_salvage_link**: 12/12 clear, median clear 8.01s, median contacts 1.00, q median 47.00. peer packet comparison is an outlier (different tactical source/cost; not a controlled comparison). Peers: r19_furnace_flank 12/12 (q median 69.00, clear time 4.72s).
- **Fitting review: the_hive/Bullet Hell/queens_corridor**: A favored; A 18/18, B 0/18; common clears 0, measured wins A 0, B 0. A={'primary': 'threadbeam', 'secondary': 'anchor_shot', 'utility': 'engine_accelerator', 'secondary_path': 'A', 'utility_path': 'B'}, B={'primary': 'flare_cannon', 'secondary': 'sweep_disc', 'utility': 'reflection_lens', 'secondary_path': 'A', 'utility_path': 'B'}. Whole-fitting contrast only.
- **Fitting review: the_hive/Expert/queens_corridor**: A favored; A 18/18, B 0/18; common clears 0, measured wins A 0, B 0. A={'primary': 'threadbeam', 'secondary': 'anchor_shot', 'utility': 'engine_accelerator', 'secondary_path': 'A', 'utility_path': 'B'}, B={'primary': 'flare_cannon', 'secondary': 'sweep_disc', 'utility': 'reflection_lens', 'secondary_path': 'A', 'utility_path': 'B'}. Whole-fitting contrast only.
- **Fitting review: the_hive/Expert Bullet Hell/queens_corridor**: A favored; A 18/18, B 0/18; common clears 0, measured wins A 0, B 0. A={'primary': 'threadbeam', 'secondary': 'anchor_shot', 'utility': 'engine_accelerator', 'secondary_path': 'A', 'utility_path': 'B'}, B={'primary': 'flare_cannon', 'secondary': 'sweep_disc', 'utility': 'reflection_lens', 'secondary_path': 'A', 'utility_path': 'B'}. Whole-fitting contrast only.
- **Fitting review: the_hive/Normal/queens_corridor**: A favored; A 18/18, B 0/18; common clears 0, measured wins A 0, B 0. A={'primary': 'threadbeam', 'secondary': 'anchor_shot', 'utility': 'engine_accelerator', 'secondary_path': 'A', 'utility_path': 'B'}, B={'primary': 'flare_cannon', 'secondary': 'sweep_disc', 'utility': 'reflection_lens', 'secondary_path': 'A', 'utility_path': 'B'}. Whole-fitting contrast only.
- **Fitting review: crimson_nebula/Bullet Hell/r20_1_1**: B favored; A 18/18, B 18/18; common clears 18, measured wins A 0, B 18. A={'primary': 'crossline_cannon', 'secondary': 'sweep_disc', 'utility': 'reflection_lens', 'secondary_path': 'B', 'utility_path': 'B'}, B={'primary': 'warden_plasma_cannon', 'secondary': 'rail_capacitor', 'utility': 'induction_coil', 'secondary_path': 'Stock', 'utility_path': 'A'}. Whole-fitting contrast only.
- **Tier review: crimson_nebula/Normal/r20_1_4 T5→T8**: lower 12/12, higher 12/12; common clears 12, median higher/lower time change 16.51%, contact change 0.00. Higher starting band did not improve measured clear/time/contact endpoints; minimum clocks, roles, pickups and trade-offs may explain this. Not proof of a defective rung.
- **Tier review: dead_colony/Normal/r19_approach_patrol T3→T6**: lower 12/12, higher 12/12; common clears 12, median higher/lower time change 15.51%, contact change 0.50. Higher starting band did not improve measured clear/time/contact endpoints; minimum clocks, roles, pickups and trade-offs may explain this. Not proof of a defective rung.
- **Tier review: dead_colony/Normal/r19_gantry_dive T4→T7**: lower 12/12, higher 12/12; common clears 12, median higher/lower time change 14.40%, contact change 0.00. Higher starting band did not improve measured clear/time/contact endpoints; minimum clocks, roles, pickups and trade-offs may explain this. Not proof of a defective rung.
- **Tier review: orbital_defense/Normal/guarded_dives T3→T6**: lower 12/12, higher 12/12; common clears 12, median higher/lower time change 13.86%, contact change 0.00. Higher starting band did not improve measured clear/time/contact endpoints; minimum clocks, roles, pickups and trade-offs may explain this. Not proof of a defective rung.
- **Tier review: orbital_defense/Bullet Hell/guarded_dives T4→T7**: lower 12/12, higher 12/12; common clears 12, median higher/lower time change 13.78%, contact change 0.00. Higher starting band did not improve measured clear/time/contact endpoints; minimum clocks, roles, pickups and trade-offs may explain this. Not proof of a defective rung.

All paired fit/tier comparisons and source fingerprints are in the machine-readable report. Review candidates are deliberately not blanket HP/drop/cadence prescriptions.

## Post-change cycle

- Rows: **4752**; valid: **4752**; planned: 4752; missing: 0; harness errors: 0.
- Distinct selected situations: **198**; observed enemy model IDs: **24**; planned focus models: 24.

| Policy aggregate | Cases | Clear | Loss | Unfinished | Median clear s | Med contacts | Med kill s* | Med commits/s | Med peak bolts | Med occupancy s | Med shields | Pickups got/offered | Med secondary spent | Capsules |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| overall | 4752 | 4592/4752 | 16 | 144 | 8.00 | 0.00 | 0.27 | 0.40 | 2.00 | 5.90 | 0.00 | 536/862 | 1.00 | 12 |
| targeted | 3564 | 3492/3564 | 0 | 72 | 6.74 | 0.00 | 0.20 | 0.36 | 2.00 | 3.00 | 0.00 | 465/712 | 1.00 | 0 |
| center | 1188 | 1100/1188 | 16 | 72 | 9.55 | 0.00 | 0.88 | 0.64 | 4.00 | 9.40 | 0.00 | 71/150 | 0.00 | 12 |

### Sector and mode context

| Sector | Mode | Cases | Clear | Loss | Unfinished | Median clear s | Med contacts | Med kill s* | Med commits/s | Med peak bolts | Med occupancy s | Med shields | Pickups got/offered | Med secondary spent | Capsules |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| crimson_nebula | Bullet Hell | 96 | 96/96 | 0 | 0 | 8.23 | 0.00 | 0.08 | 1.10 | 6.00 | 15.50 | 0.00 | 8/10 | 1.00 | 0 |
| crimson_nebula | Expert | 96 | 96/96 | 0 | 0 | 8.23 | 0.00 | 0.02 | 0.73 | 3.00 | 9.00 | 0.00 | 12/15 | 1.00 | 0 |
| crimson_nebula | Expert Bullet Hell | 96 | 96/96 | 0 | 0 | 8.60 | 0.00 | 0.00 | 0.97 | 6.00 | 12.00 | 0.00 | 2/10 | 1.00 | 0 |
| crimson_nebula | Normal | 192 | 192/192 | 0 | 0 | 9.30 | 0.00 | 0.00 | 0.38 | 2.00 | 7.17 | 0.00 | 12/15 | 1.00 | 0 |
| dead_colony | Bullet Hell | 192 | 192/192 | 0 | 0 | 8.23 | 0.00 | 0.49 | 0.50 | 4.00 | 5.93 | 0.00 | 26/26 | 1.00 | 0 |
| dead_colony | Expert | 240 | 240/240 | 0 | 0 | 5.50 | 0.00 | 0.39 | 0.12 | 1.00 | 1.47 | 0.00 | 30/42 | 1.00 | 0 |
| dead_colony | Expert Bullet Hell | 192 | 192/192 | 0 | 0 | 8.50 | 0.00 | 0.58 | 0.34 | 3.00 | 5.27 | 0.00 | 28/29 | 1.00 | 0 |
| dead_colony | Normal | 336 | 336/336 | 0 | 0 | 7.88 | 0.00 | 0.37 | 0.17 | 1.00 | 0.95 | 0.00 | 57/72 | 1.00 | 0 |
| event_horizon | Bullet Hell | 192 | 192/192 | 0 | 0 | 5.75 | 0.00 | 0.92 | 0.52 | 2.00 | 5.93 | 0.00 | 24/37 | 0.00 | 0 |
| event_horizon | Expert | 192 | 192/192 | 0 | 0 | 5.43 | 0.00 | 0.47 | 0.00 | 0.00 | 0.00 | 0.00 | 6/35 | 0.00 | 0 |
| event_horizon | Expert Bullet Hell | 192 | 192/192 | 0 | 0 | 6.10 | 0.00 | 0.87 | 0.50 | 2.00 | 5.70 | 0.00 | 27/49 | 0.00 | 0 |
| event_horizon | Normal | 192 | 192/192 | 0 | 0 | 5.58 | 0.00 | 0.47 | 0.00 | 0.00 | 0.00 | 0.00 | 6/49 | 0.00 | 0 |
| final_armada | Bullet Hell | 240 | 240/240 | 0 | 0 | 8.10 | 0.00 | 0.22 | 0.63 | 3.00 | 10.90 | 0.00 | 15/25 | 1.00 | 0 |
| final_armada | Expert | 240 | 240/240 | 0 | 0 | 8.10 | 0.00 | 0.20 | 0.54 | 2.00 | 7.93 | 0.00 | 6/15 | 1.00 | 0 |
| final_armada | Expert Bullet Hell | 240 | 240/240 | 0 | 0 | 8.10 | 0.00 | 0.20 | 0.92 | 4.00 | 13.62 | 0.00 | 27/34 | 1.00 | 0 |
| final_armada | Normal | 240 | 240/240 | 0 | 0 | 8.38 | 0.00 | 0.22 | 0.54 | 3.00 | 8.90 | 0.00 | 15/27 | 1.00 | 0 |
| orbital_defense | Bullet Hell | 96 | 84/96 | 6 | 6 | 8.08 | 0.00 | 0.42 | 0.23 | 1.50 | 2.97 | 0.00 | 9/24 | 2.00 | 0 |
| orbital_defense | Expert | 96 | 90/96 | 0 | 6 | 6.50 | 0.00 | 0.42 | 0.13 | 1.00 | 1.23 | 0.00 | 50/61 | 2.00 | 0 |
| orbital_defense | Expert Bullet Hell | 144 | 138/144 | 0 | 6 | 6.84 | 0.00 | 0.44 | 0.41 | 2.00 | 4.95 | 0.00 | 27/38 | 2.00 | 0 |
| orbital_defense | Normal | 240 | 224/240 | 10 | 6 | 8.23 | 0.00 | 0.57 | 0.20 | 1.00 | 3.00 | 0.00 | 18/41 | 2.00 | 0 |
| the_hive | Bullet Hell | 240 | 210/240 | 0 | 30 | 8.00 | 0.00 | 0.22 | 0.75 | 4.00 | 9.43 | 0.00 | 24/47 | 1.00 | 0 |
| the_hive | Expert | 192 | 162/192 | 0 | 30 | 8.00 | 0.00 | 0.23 | 0.40 | 2.00 | 6.47 | 0.00 | 40/47 | 1.00 | 0 |
| the_hive | Expert Bullet Hell | 336 | 306/336 | 0 | 30 | 8.70 | 0.00 | 0.27 | 0.66 | 4.00 | 11.82 | 0.00 | 37/64 | 1.00 | 0 |
| the_hive | Normal | 240 | 210/240 | 0 | 30 | 9.55 | 0.00 | 0.23 | 0.33 | 2.00 | 6.40 | 0.00 | 30/50 | 1.00 | 12 |

### Rank band summaries

| band | Cases | Clear | Loss | Unfinished | Median clear s | Med contacts | Med kill s* | Med commits/s | Med peak bolts | Med occupancy s | Med shields | Pickups got/offered | Med secondary spent | Capsules |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| expected | 1584 | 1536/1584 | 0 | 48 | 8.00 | 0.00 | 0.27 | 0.40 | 2.00 | 5.93 | 0.00 | 113/181 | 1.00 | 4 |
| high | 1584 | 1536/1584 | 0 | 48 | 7.96 | 0.00 | 0.27 | 0.39 | 2.00 | 5.17 | 0.00 | 36/47 | 1.00 | 4 |
| low | 1584 | 1520/1584 | 16 | 48 | 8.10 | 0.00 | 0.26 | 0.44 | 2.00 | 5.93 | 0.00 | 387/634 | 1.00 | 4 |

### Target policy summaries

| policy | Cases | Clear | Loss | Unfinished | Median clear s | Med contacts | Med kill s* | Med commits/s | Med peak bolts | Med occupancy s | Med shields | Pickups got/offered | Med secondary spent | Capsules |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| center | 1188 | 1100/1188 | 16 | 72 | 9.55 | 0.00 | 0.88 | 0.64 | 4.00 | 9.40 | 0.00 | 71/150 | 0.00 | 12 |
| commander | 1188 | 1164/1188 | 0 | 24 | 6.68 | 0.00 | 0.22 | 0.35 | 2.00 | 3.00 | 0.00 | 155/233 | 1.00 | 0 |
| escort | 1188 | 1164/1188 | 0 | 24 | 6.75 | 0.00 | 0.20 | 0.36 | 2.00 | 3.03 | 0.00 | 147/238 | 1.00 | 0 |
| threat | 1188 | 1164/1188 | 0 | 24 | 6.68 | 0.00 | 0.20 | 0.36 | 2.00 | 3.00 | 0.00 | 163/241 | 1.00 | 0 |

### Packet summaries

| route | mode | packet | Cases | Clear | Loss | Unfinished | Median clear s | Med contacts | Med kill s* | Med commits/s | Med peak bolts | Med occupancy s | Med shields | Pickups got/offered | Med secondary spent | Capsules |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| crimson_nebula | Bullet Hell | r20_1_1 | 48 | 48/48 | 0 | 0 | 9.30 | 0.00 | 0.08 | 1.29 | 6.00 | 18.93 | 0.00 | 8/10 | 1.00 | 0 |
| crimson_nebula | Bullet Hell | r20_1_4 | 48 | 48/48 | 0 | 0 | 8.23 | 0.00 | 0.78 | 0.97 | 6.00 | 12.00 | 0.00 | 0/0 | 1.00 | 0 |
| crimson_nebula | Expert | r20_1_4 | 48 | 48/48 | 0 | 0 | 8.23 | 0.00 | 0.99 | 0.73 | 4.00 | 9.00 | 0.00 | 0/0 | 1.00 | 0 |
| crimson_nebula | Expert | r20_4_3 | 48 | 48/48 | 0 | 0 | 9.30 | 0.00 | 0.02 | 0.59 | 2.50 | 8.82 | 0.00 | 12/15 | 1.00 | 0 |
| crimson_nebula | Expert Bullet Hell | r20_1_4 | 48 | 48/48 | 0 | 0 | 8.23 | 0.00 | 1.04 | 1.10 | 6.00 | 14.93 | 0.00 | 0/0 | 1.00 | 0 |
| crimson_nebula | Expert Bullet Hell | r20_2_1 | 48 | 48/48 | 0 | 0 | 8.60 | 0.00 | 0.00 | 0.93 | 6.00 | 12.00 | 0.00 | 2/10 | 1.00 | 0 |
| crimson_nebula | Normal | r20_1_2 | 48 | 48/48 | 0 | 0 | 10.80 | 0.00 | 0.00 | 0.37 | 2.00 | 7.17 | 0.00 | 0/0 | 1.00 | 0 |
| crimson_nebula | Normal | r20_1_4 | 48 | 48/48 | 0 | 0 | 8.17 | 0.00 | 0.66 | 0.61 | 3.00 | 7.80 | 0.00 | 0/0 | 1.00 | 0 |
| crimson_nebula | Normal | r20_4_2 | 48 | 48/48 | 0 | 0 | 9.55 | 0.00 | 0.05 | 0.73 | 4.00 | 8.48 | 0.00 | 0/0 | 1.00 | 0 |
| crimson_nebula | Normal | r20_4_3 | 48 | 48/48 | 0 | 0 | 9.30 | 0.00 | 0.00 | 0.43 | 2.00 | 6.07 | 0.00 | 12/15 | 1.00 | 0 |
| dead_colony | Bullet Hell | r19_furnace_flank | 48 | 48/48 | 0 | 0 | 9.32 | 0.00 | 0.50 | 0.32 | 3.00 | 5.17 | 0.00 | 8/8 | 1.00 | 0 |
| dead_colony | Bullet Hell | r19_gantry_dive | 48 | 48/48 | 0 | 0 | 7.98 | 0.00 | 0.43 | 0.50 | 4.00 | 5.93 | 0.00 | 18/18 | 1.00 | 0 |
| dead_colony | Bullet Hell | r19_gantry_rail | 48 | 48/48 | 0 | 0 | 8.23 | 0.00 | 0.52 | 0.88 | 4.00 | 11.38 | 0.00 | 0/0 | 1.00 | 0 |
| dead_colony | Bullet Hell | r19_salvage_dive | 48 | 48/48 | 0 | 0 | 7.98 | 0.00 | 0.72 | 0.50 | 4.00 | 5.93 | 0.00 | 0/0 | 1.00 | 0 |
| dead_colony | Expert | r19_furnace_flank | 48 | 48/48 | 0 | 0 | 4.88 | 0.00 | 0.38 | 0.62 | 3.00 | 5.03 | 0.00 | 12/24 | 1.00 | 0 |
| dead_colony | Expert | r19_gantry_dive | 48 | 48/48 | 0 | 0 | 5.42 | 0.00 | 0.42 | 0.00 | 0.00 | 0.00 | 0.00 | 12/12 | 1.00 | 0 |
| dead_colony | Expert | r19_gantry_rail | 48 | 48/48 | 0 | 0 | 10.67 | 1.00 | 0.37 | 0.17 | 1.00 | 2.63 | 0.00 | 0/0 | 1.00 | 0 |
| dead_colony | Expert | r19_salvage_dive | 48 | 48/48 | 0 | 0 | 5.42 | 0.00 | 0.47 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 1.00 | 0 |
| dead_colony | Expert | r19_salvage_link | 48 | 48/48 | 0 | 0 | 4.93 | 0.00 | 0.67 | 0.13 | 1.00 | 1.47 | 0.00 | 6/6 | 1.00 | 0 |
| dead_colony | Expert Bullet Hell | r19_furnace_flank | 48 | 48/48 | 0 | 0 | 9.45 | 0.00 | 0.51 | 0.34 | 3.00 | 5.37 | 0.00 | 16/16 | 1.00 | 0 |
| dead_colony | Expert Bullet Hell | r19_gantry_dive | 48 | 48/48 | 0 | 0 | 7.78 | 0.00 | 0.57 | 0.47 | 4.00 | 5.93 | 0.00 | 12/13 | 1.00 | 0 |
| dead_colony | Expert Bullet Hell | r19_gantry_rail | 48 | 48/48 | 0 | 0 | 10.67 | 1.00 | 0.91 | 0.37 | 2.00 | 5.80 | 0.00 | 0/0 | 1.00 | 0 |
| dead_colony | Expert Bullet Hell | r19_salvage_dive | 48 | 48/48 | 0 | 0 | 8.33 | 0.00 | 0.65 | 0.24 | 2.00 | 2.97 | 0.00 | 0/0 | 1.00 | 0 |
| dead_colony | Normal | r19_approach_patrol | 48 | 48/48 | 0 | 0 | 6.42 | 0.00 | 0.26 | 0.30 | 2.00 | 2.87 | 0.00 | 24/27 | 1.00 | 0 |
| dead_colony | Normal | r19_approach_rail | 48 | 48/48 | 0 | 0 | 8.23 | 0.00 | 0.50 | 0.36 | 2.00 | 3.92 | 0.00 | 0/0 | 1.00 | 0 |
| dead_colony | Normal | r19_furnace_flank | 48 | 48/48 | 0 | 0 | 4.89 | 0.00 | 0.38 | 0.62 | 3.00 | 5.10 | 0.00 | 12/24 | 1.00 | 0 |
| dead_colony | Normal | r19_gantry_dive | 48 | 48/48 | 0 | 0 | 5.42 | 0.00 | 0.42 | 0.00 | 0.00 | 0.00 | 0.00 | 6/6 | 1.00 | 0 |
| dead_colony | Normal | r19_gantry_rail | 48 | 48/48 | 0 | 0 | 8.23 | 0.00 | 0.37 | 0.24 | 2.00 | 2.97 | 0.00 | 0/0 | 1.00 | 0 |
| dead_colony | Normal | r19_salvage_dive | 48 | 48/48 | 0 | 0 | 10.39 | 0.00 | 0.36 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 1.00 | 0 |
| dead_colony | Normal | r19_salvage_link | 48 | 48/48 | 0 | 0 | 7.91 | 1.00 | 0.67 | 0.00 | 0.00 | 0.00 | 0.00 | 15/15 | 1.00 | 0 |
| event_horizon | Bullet Hell | r22_1_1 | 48 | 48/48 | 0 | 0 | 7.63 | 0.00 | 0.82 | 0.52 | 2.00 | 5.93 | 0.00 | 9/12 | 1.00 | 0 |
| event_horizon | Bullet Hell | r22_4_2 | 48 | 48/48 | 0 | 0 | 5.63 | 0.00 | 0.92 | 0.67 | 4.00 | 5.93 | 0.00 | 15/19 | 0.00 | 0 |
| event_horizon | Bullet Hell | r22_4_4 | 48 | 48/48 | 0 | 0 | 5.58 | 0.00 | 1.14 | 0.70 | 4.00 | 5.93 | 0.00 | 0/6 | 0.00 | 0 |
| event_horizon | Bullet Hell | r22_5_2 | 48 | 48/48 | 0 | 0 | 5.68 | 0.00 | 1.10 | 0.69 | 4.00 | 6.03 | 0.00 | 0/0 | 0.00 | 0 |
| event_horizon | Expert | r22_3_1 | 48 | 48/48 | 0 | 0 | 5.75 | 0.00 | 0.47 | 0.35 | 1.00 | 3.00 | 0.00 | 0/14 | 0.50 | 0 |
| event_horizon | Expert | r22_4_2 | 48 | 48/48 | 0 | 0 | 5.31 | 0.00 | 0.85 | 0.00 | 0.00 | 0.00 | 0.00 | 6/14 | 0.00 | 0 |
| event_horizon | Expert | r22_4_4 | 48 | 48/48 | 0 | 0 | 4.08 | 0.00 | 1.12 | 0.00 | 0.00 | 0.00 | 0.00 | 0/7 | 0.00 | 0 |
| event_horizon | Expert | r22_5_2 | 48 | 48/48 | 0 | 0 | 4.19 | 0.00 | 1.03 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 0.00 | 0 |
| event_horizon | Expert Bullet Hell | r22_3_1 | 48 | 48/48 | 0 | 0 | 6.30 | 0.00 | 0.62 | 0.35 | 1.00 | 3.00 | 0.00 | 9/14 | 1.00 | 0 |
| event_horizon | Expert Bullet Hell | r22_4_2 | 48 | 48/48 | 0 | 0 | 5.97 | 0.00 | 1.34 | 0.71 | 4.00 | 6.20 | 0.00 | 18/21 | 0.00 | 0 |
| event_horizon | Expert Bullet Hell | r22_4_4 | 48 | 48/48 | 0 | 0 | 5.98 | 0.00 | 1.38 | 0.46 | 3.00 | 4.45 | 0.00 | 0/14 | 0.00 | 0 |
| event_horizon | Expert Bullet Hell | r22_5_2 | 48 | 48/48 | 0 | 0 | 6.58 | 0.00 | 1.03 | 0.30 | 2.00 | 2.97 | 0.00 | 0/0 | 0.00 | 0 |
| event_horizon | Normal | r22_3_1 | 48 | 48/48 | 0 | 0 | 5.75 | 0.00 | 0.47 | 0.35 | 1.00 | 3.00 | 0.00 | 0/25 | 1.00 | 0 |
| event_horizon | Normal | r22_4_2 | 48 | 48/48 | 0 | 0 | 5.45 | 0.00 | 1.02 | 0.00 | 0.00 | 0.00 | 0.00 | 6/12 | 0.00 | 0 |
| event_horizon | Normal | r22_4_4 | 48 | 48/48 | 0 | 0 | 3.94 | 0.00 | 0.98 | 0.00 | 0.00 | 0.00 | 0.00 | 0/12 | 0.00 | 0 |
| event_horizon | Normal | r22_5_2 | 48 | 48/48 | 0 | 0 | 4.93 | 0.00 | 1.08 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 0.00 | 0 |
| final_armada | Bullet Hell | r23_1_4 | 48 | 48/48 | 0 | 0 | 8.53 | 0.00 | 0.32 | 0.54 | 2.00 | 7.40 | 0.00 | 0/0 | 1.00 | 0 |
| final_armada | Bullet Hell | r23_1_7 | 48 | 48/48 | 0 | 0 | 8.10 | 0.00 | 0.20 | 1.66 | 6.00 | 20.63 | 0.00 | 0/7 | 1.00 | 0 |
| final_armada | Bullet Hell | r23_2_4 | 48 | 48/48 | 0 | 0 | 10.90 | 0.00 | 0.23 | 1.28 | 6.00 | 22.77 | 0.00 | 9/10 | 1.00 | 0 |
| final_armada | Bullet Hell | r23_3_1 | 48 | 48/48 | 0 | 0 | 7.94 | 0.00 | 0.95 | 0.54 | 2.00 | 6.47 | 0.00 | 0/0 | 1.00 | 0 |
| final_armada | Bullet Hell | r23_3_8 | 48 | 48/48 | 0 | 0 | 9.57 | 0.00 | 0.20 | 1.30 | 6.00 | 20.38 | 0.00 | 6/8 | 1.00 | 0 |
| final_armada | Expert | r23_1_4 | 48 | 48/48 | 0 | 0 | 8.53 | 0.00 | 0.28 | 0.35 | 2.00 | 4.43 | 0.00 | 0/0 | 1.00 | 0 |
| final_armada | Expert | r23_1_7 | 48 | 48/48 | 0 | 0 | 7.94 | 0.00 | 0.20 | 0.88 | 4.00 | 11.12 | 0.00 | 0/8 | 1.00 | 0 |
| final_armada | Expert | r23_2_4 | 48 | 48/48 | 0 | 0 | 9.68 | 0.00 | 0.27 | 0.73 | 4.00 | 11.12 | 0.00 | 3/3 | 1.00 | 0 |
| final_armada | Expert | r23_3_1 | 48 | 48/48 | 0 | 0 | 8.34 | 0.00 | 0.95 | 0.59 | 3.00 | 7.68 | 0.00 | 0/0 | 1.00 | 0 |
| final_armada | Expert | r23_3_8 | 48 | 48/48 | 0 | 0 | 10.50 | 0.00 | 0.20 | 1.01 | 5.50 | 16.60 | 0.00 | 3/4 | 1.00 | 0 |
| final_armada | Expert Bullet Hell | r23_1_7 | 48 | 48/48 | 0 | 0 | 7.94 | 0.00 | 0.20 | 1.38 | 6.00 | 17.05 | 0.00 | 18/23 | 1.00 | 0 |
| final_armada | Expert Bullet Hell | r23_2_4 | 48 | 48/48 | 0 | 0 | 9.68 | 0.00 | 0.27 | 1.10 | 6.00 | 17.05 | 0.00 | 3/3 | 1.00 | 0 |
| final_armada | Expert Bullet Hell | r23_3_1 | 48 | 48/48 | 0 | 0 | 8.34 | 0.00 | 0.20 | 0.59 | 3.00 | 7.68 | 0.00 | 0/0 | 1.00 | 0 |
| final_armada | Expert Bullet Hell | r23_3_7 | 48 | 48/48 | 0 | 0 | 8.34 | 0.00 | 0.13 | 0.82 | 4.00 | 8.70 | 0.00 | 0/0 | 1.00 | 0 |
| final_armada | Expert Bullet Hell | r23_3_8 | 48 | 48/48 | 0 | 0 | 9.57 | 0.00 | 0.20 | 1.51 | 6.00 | 23.34 | 0.00 | 6/8 | 1.00 | 0 |
| final_armada | Normal | r23_1_2 | 48 | 48/48 | 0 | 0 | 12.00 | 0.00 | 0.93 | 0.50 | 3.00 | 8.83 | 0.00 | 0/0 | 1.00 | 0 |
| final_armada | Normal | r23_1_7 | 48 | 48/48 | 0 | 0 | 8.10 | 0.00 | 0.20 | 0.88 | 4.00 | 11.27 | 0.00 | 0/8 | 1.00 | 0 |
| final_armada | Normal | r23_2_4 | 48 | 48/48 | 0 | 0 | 9.57 | 0.00 | 0.27 | 0.73 | 4.00 | 11.12 | 0.00 | 6/7 | 1.00 | 0 |
| final_armada | Normal | r23_3_1 | 48 | 48/48 | 0 | 0 | 7.94 | 0.00 | 0.95 | 0.54 | 2.00 | 6.47 | 0.00 | 0/0 | 1.00 | 0 |
| final_armada | Normal | r23_3_8 | 48 | 48/48 | 0 | 0 | 9.57 | 0.00 | 0.20 | 1.08 | 5.50 | 17.46 | 0.00 | 9/12 | 1.00 | 0 |
| orbital_defense | Bullet Hell | guarded_dives | 48 | 40/48 | 2 | 6 | 6.50 | 0.00 | 0.22 | 0.15 | 1.00 | 1.23 | 0.00 | 9/24 | 2.00 | 0 |
| orbital_defense | Bullet Hell | r18_entry_sweep | 48 | 44/48 | 4 | 0 | 8.23 | 0.00 | 1.03 | 0.61 | 3.00 | 6.92 | 0.00 | 0/0 | 2.00 | 0 |
| orbital_defense | Expert | guarded_dives | 48 | 42/48 | 0 | 6 | 6.52 | 0.00 | 0.28 | 0.15 | 1.00 | 1.23 | 0.00 | 26/33 | 2.00 | 0 |
| orbital_defense | Expert | r18_entry_patrol | 48 | 48/48 | 0 | 0 | 5.40 | 0.00 | 0.83 | 0.00 | 0.00 | 0.00 | 0.00 | 24/28 | 2.00 | 0 |
| orbital_defense | Expert Bullet Hell | guarded_dives | 48 | 42/48 | 0 | 6 | 6.52 | 0.00 | 0.28 | 0.15 | 1.00 | 1.23 | 0.00 | 18/24 | 2.00 | 0 |
| orbital_defense | Expert Bullet Hell | r18_entry_patrol | 48 | 48/48 | 0 | 0 | 7.30 | 0.00 | 1.07 | 0.45 | 3.00 | 4.95 | 0.00 | 9/14 | 2.00 | 0 |
| orbital_defense | Expert Bullet Hell | r18_entry_sweep | 48 | 48/48 | 0 | 0 | 8.23 | 0.00 | 0.69 | 0.73 | 3.00 | 7.90 | 0.00 | 0/0 | 2.00 | 0 |
| orbital_defense | Normal | guarded_dives | 48 | 40/48 | 2 | 6 | 6.50 | 0.00 | 0.22 | 0.15 | 1.00 | 1.23 | 0.00 | 6/24 | 2.00 | 0 |
| orbital_defense | Normal | r18_dive_screen | 48 | 44/48 | 4 | 0 | 9.15 | 0.00 | 0.45 | 0.12 | 1.00 | 0.98 | 0.00 | 0/0 | 2.00 | 0 |
| orbital_defense | Normal | r18_entry_patrol | 48 | 44/48 | 4 | 0 | 6.17 | 0.00 | 1.21 | 0.58 | 3.00 | 7.45 | 0.00 | 0/5 | 2.00 | 0 |
| orbital_defense | Normal | r18_last_sweep | 48 | 48/48 | 0 | 0 | 8.23 | 0.00 | 1.17 | 0.36 | 2.00 | 4.30 | 0.00 | 0/0 | 2.00 | 0 |
| orbital_defense | Normal | r18_relay_patrol | 48 | 48/48 | 0 | 0 | 10.48 | 0.00 | 0.77 | 0.20 | 1.00 | 3.00 | 0.00 | 12/12 | 2.00 | 0 |
| the_hive | Bullet Hell | queens_corridor | 48 | 18/48 | 0 | 30 | 3.57 | 0.00 | 0.07 | 0.28 | 1.00 | 19.07 | 0.00 | 12/18 | 1.00 | 0 |
| the_hive | Bullet Hell | r21_2_2 | 48 | 48/48 | 0 | 0 | 9.02 | 0.00 | 0.42 | 0.77 | 4.00 | 9.43 | 0.00 | 0/0 | 1.00 | 0 |
| the_hive | Bullet Hell | r21_4_3 | 48 | 48/48 | 0 | 0 | 9.02 | 0.00 | 0.36 | 0.89 | 4.00 | 11.60 | 0.00 | 8/10 | 1.00 | 0 |
| the_hive | Bullet Hell | r21_5_3 | 48 | 48/48 | 0 | 0 | 8.00 | 0.00 | 0.47 | 0.98 | 6.00 | 9.10 | 0.00 | 0/0 | 1.00 | 0 |
| the_hive | Bullet Hell | r21_5_4 | 48 | 48/48 | 0 | 0 | 9.19 | 0.00 | 0.44 | 0.85 | 4.00 | 12.60 | 0.00 | 4/19 | 1.00 | 0 |
| the_hive | Expert | queens_corridor | 48 | 18/48 | 0 | 30 | 3.57 | 1.00 | 0.07 | 0.28 | 1.00 | 19.07 | 0.00 | 28/31 | 1.00 | 0 |
| the_hive | Expert | r21_4_3 | 48 | 48/48 | 0 | 0 | 11.15 | 0.00 | 0.23 | 0.54 | 3.00 | 9.40 | 0.00 | 8/9 | 1.00 | 0 |
| the_hive | Expert | r21_5_3 | 48 | 48/48 | 0 | 0 | 8.00 | 0.00 | 0.58 | 0.74 | 4.00 | 5.93 | 0.00 | 0/0 | 1.00 | 0 |
| the_hive | Expert | r21_5_4 | 48 | 48/48 | 0 | 0 | 9.19 | 0.00 | 0.41 | 0.63 | 3.00 | 9.63 | 0.00 | 4/7 | 1.00 | 0 |
| the_hive | Expert Bullet Hell | queens_corridor | 48 | 18/48 | 0 | 30 | 3.57 | 0.00 | 0.07 | 0.28 | 1.00 | 19.07 | 0.00 | 12/18 | 1.00 | 0 |
| the_hive | Expert Bullet Hell | r21_1_1 | 48 | 48/48 | 0 | 0 | 8.70 | 0.00 | 0.34 | 0.71 | 4.00 | 11.01 | 0.00 | 17/17 | 1.00 | 0 |
| the_hive | Expert Bullet Hell | r21_2_2 | 48 | 48/48 | 0 | 0 | 9.02 | 0.00 | 0.66 | 0.78 | 4.00 | 9.43 | 0.00 | 0/0 | 1.00 | 0 |
| the_hive | Expert Bullet Hell | r21_3_3 | 48 | 48/48 | 0 | 0 | 12.40 | 0.00 | 0.52 | 0.66 | 4.00 | 12.33 | 0.00 | 0/15 | 1.00 | 0 |
| the_hive | Expert Bullet Hell | r21_4_3 | 48 | 48/48 | 0 | 0 | 11.15 | 0.00 | 0.67 | 0.54 | 3.00 | 8.85 | 0.00 | 0/0 | 1.00 | 0 |
| the_hive | Expert Bullet Hell | r21_5_3 | 48 | 48/48 | 0 | 0 | 8.00 | 0.00 | 0.72 | 1.07 | 6.00 | 8.90 | 0.00 | 0/0 | 1.00 | 0 |
| the_hive | Expert Bullet Hell | r21_5_4 | 48 | 48/48 | 0 | 0 | 9.19 | 0.00 | 0.41 | 0.96 | 4.00 | 12.40 | 0.00 | 8/14 | 1.00 | 0 |
| the_hive | Normal | queens_corridor | 48 | 18/48 | 0 | 30 | 3.57 | 0.00 | 0.07 | 0.28 | 1.00 | 19.07 | 0.00 | 8/14 | 1.00 | 12 |
| the_hive | Normal | r21_1_1 | 48 | 48/48 | 0 | 0 | 8.53 | 0.00 | 0.16 | 0.36 | 2.00 | 5.72 | 0.00 | 8/10 | 1.00 | 0 |
| the_hive | Normal | r21_1_3 | 48 | 48/48 | 0 | 0 | 11.74 | 0.00 | 0.21 | 0.26 | 2.00 | 4.68 | 0.00 | 9/12 | 1.00 | 0 |
| the_hive | Normal | r21_4_3 | 48 | 48/48 | 0 | 0 | 9.08 | 0.00 | 0.22 | 0.64 | 3.00 | 5.67 | 0.00 | 3/4 | 1.00 | 0 |
| the_hive | Normal | r21_5_4 | 48 | 48/48 | 0 | 0 | 9.22 | 0.00 | 0.44 | 0.63 | 3.00 | 9.63 | 0.00 | 2/10 | 1.00 | 0 |

### Fitting summaries

| route | mode | packet | fit | Cases | Clear | Loss | Unfinished | Median clear s | Med contacts | Med kill s* | Med commits/s | Med peak bolts | Med occupancy s | Med shields | Pickups got/offered | Med secondary spent | Capsules |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| crimson_nebula | Bullet Hell | r20_1_1 | A | 24 | 24/24 | 0 | 0 | 9.30 | 0.00 | 0.69 | 1.61 | 7.00 | 24.45 | 0.00 | 0/2 | 1.00 | 0 |
| crimson_nebula | Bullet Hell | r20_1_1 | B | 24 | 24/24 | 0 | 0 | 6.08 | 0.00 | 0.06 | 0.14 | 1.00 | 1.53 | 0.00 | 8/8 | 1.00 | 0 |
| crimson_nebula | Bullet Hell | r20_1_4 | A | 24 | 24/24 | 0 | 0 | 8.23 | 0.00 | 2.30 | 1.10 | 6.00 | 15.50 | 0.00 | 0/0 | 1.00 | 0 |
| crimson_nebula | Bullet Hell | r20_1_4 | B | 24 | 24/24 | 0 | 0 | 5.49 | 0.00 | 0.00 | 0.73 | 4.00 | 5.93 | 0.00 | 0/0 | 1.00 | 0 |
| crimson_nebula | Expert | r20_1_4 | A | 24 | 24/24 | 0 | 0 | 8.23 | 0.00 | 2.29 | 0.73 | 4.00 | 9.00 | 0.00 | 0/0 | 1.00 | 0 |
| crimson_nebula | Expert | r20_1_4 | B | 24 | 24/24 | 0 | 0 | 5.30 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 1.00 | 0 |
| crimson_nebula | Expert | r20_4_3 | A | 24 | 24/24 | 0 | 0 | 9.30 | 0.00 | 0.67 | 0.75 | 3.00 | 11.57 | 0.00 | 0/3 | 1.00 | 0 |
| crimson_nebula | Expert | r20_4_3 | B | 24 | 24/24 | 0 | 0 | 6.61 | 0.00 | 0.01 | 0.14 | 1.00 | 1.53 | 0.00 | 12/12 | 1.00 | 0 |
| crimson_nebula | Expert Bullet Hell | r20_1_4 | A | 24 | 24/24 | 0 | 0 | 8.23 | 0.00 | 2.50 | 1.21 | 6.00 | 14.97 | 0.00 | 0/0 | 1.00 | 0 |
| crimson_nebula | Expert Bullet Hell | r20_1_4 | B | 24 | 24/24 | 0 | 0 | 5.50 | 0.00 | 0.00 | 0.73 | 4.00 | 5.93 | 0.00 | 0/0 | 1.00 | 0 |
| crimson_nebula | Expert Bullet Hell | r20_2_1 | A | 24 | 24/24 | 0 | 0 | 8.60 | 0.00 | 1.63 | 1.28 | 6.00 | 17.52 | 0.00 | 0/2 | 1.00 | 0 |
| crimson_nebula | Expert Bullet Hell | r20_2_1 | B | 24 | 24/24 | 0 | 0 | 8.60 | 0.00 | 0.00 | 0.93 | 6.00 | 12.00 | 0.00 | 2/8 | 1.00 | 0 |
| crimson_nebula | Normal | r20_1_2 | A | 24 | 24/24 | 0 | 0 | 10.80 | 0.00 | 0.89 | 0.37 | 2.00 | 7.17 | 0.00 | 0/0 | 1.00 | 0 |
| crimson_nebula | Normal | r20_1_2 | B | 24 | 24/24 | 0 | 0 | 9.08 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 1.00 | 0 |
| crimson_nebula | Normal | r20_1_4 | A | 24 | 24/24 | 0 | 0 | 8.23 | 0.00 | 2.08 | 0.73 | 4.00 | 9.00 | 0.00 | 0/0 | 1.00 | 0 |
| crimson_nebula | Normal | r20_1_4 | B | 24 | 24/24 | 0 | 0 | 5.30 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 1.00 | 0 |
| crimson_nebula | Normal | r20_4_2 | A | 24 | 24/24 | 0 | 0 | 9.55 | 0.00 | 5.27 | 0.73 | 4.00 | 8.48 | 0.00 | 0/0 | 1.00 | 0 |
| crimson_nebula | Normal | r20_4_2 | B | 24 | 24/24 | 0 | 0 | 7.88 | 0.00 | 0.02 | 0.39 | 2.00 | 2.52 | 0.00 | 0/0 | 1.00 | 0 |
| crimson_nebula | Normal | r20_4_3 | A | 24 | 24/24 | 0 | 0 | 9.30 | 0.00 | 0.49 | 0.75 | 3.00 | 11.58 | 0.00 | 0/3 | 1.00 | 0 |
| crimson_nebula | Normal | r20_4_3 | B | 24 | 24/24 | 0 | 0 | 6.61 | 0.00 | 0.00 | 0.14 | 1.00 | 1.53 | 0.00 | 12/12 | 1.00 | 0 |
| dead_colony | Bullet Hell | r19_furnace_flank | A | 24 | 24/24 | 0 | 0 | 9.86 | 0.00 | 1.10 | 0.42 | 3.00 | 6.60 | 0.00 | 4/4 | 2.00 | 0 |
| dead_colony | Bullet Hell | r19_furnace_flank | B | 24 | 24/24 | 0 | 0 | 9.32 | 0.00 | 0.13 | 0.32 | 3.00 | 5.17 | 0.00 | 4/4 | 1.00 | 0 |
| dead_colony | Bullet Hell | r19_gantry_dive | A | 24 | 24/24 | 0 | 0 | 7.98 | 0.00 | 0.62 | 0.50 | 4.00 | 5.93 | 0.00 | 9/9 | 2.00 | 0 |
| dead_colony | Bullet Hell | r19_gantry_dive | B | 24 | 24/24 | 0 | 0 | 7.98 | 0.00 | 0.12 | 0.50 | 4.00 | 5.93 | 0.00 | 9/9 | 1.00 | 0 |
| dead_colony | Bullet Hell | r19_gantry_rail | A | 24 | 24/24 | 0 | 0 | 6.28 | 0.00 | 0.72 | 0.15 | 1.00 | 1.48 | 0.00 | 0/0 | 2.00 | 0 |
| dead_colony | Bullet Hell | r19_gantry_rail | B | 24 | 24/24 | 0 | 0 | 8.23 | 0.00 | 0.12 | 0.97 | 4.00 | 12.87 | 0.00 | 0/0 | 1.00 | 0 |
| dead_colony | Bullet Hell | r19_salvage_dive | A | 24 | 24/24 | 0 | 0 | 7.98 | 0.00 | 0.79 | 0.50 | 4.00 | 5.93 | 0.00 | 0/0 | 2.00 | 0 |
| dead_colony | Bullet Hell | r19_salvage_dive | B | 24 | 24/24 | 0 | 0 | 7.98 | 0.00 | 0.12 | 0.50 | 4.00 | 5.93 | 0.00 | 0/0 | 1.00 | 0 |
| dead_colony | Expert | r19_furnace_flank | A | 24 | 24/24 | 0 | 0 | 4.99 | 0.00 | 0.73 | 0.62 | 3.00 | 5.14 | 0.00 | 3/12 | 1.00 | 0 |
| dead_colony | Expert | r19_furnace_flank | B | 24 | 24/24 | 0 | 0 | 4.85 | 0.00 | 0.17 | 0.62 | 3.00 | 5.03 | 0.00 | 9/12 | 1.00 | 0 |
| dead_colony | Expert | r19_gantry_dive | A | 24 | 24/24 | 0 | 0 | 5.67 | 0.00 | 0.58 | 0.00 | 0.00 | 0.00 | 0.00 | 6/6 | 2.00 | 0 |
| dead_colony | Expert | r19_gantry_dive | B | 24 | 24/24 | 0 | 0 | 5.40 | 0.00 | 0.07 | 0.00 | 0.00 | 0.00 | 0.00 | 6/6 | 1.00 | 0 |
| dead_colony | Expert | r19_gantry_rail | A | 24 | 24/24 | 0 | 0 | 10.67 | 1.00 | 0.47 | 0.19 | 1.00 | 2.73 | 0.00 | 0/0 | 2.00 | 0 |
| dead_colony | Expert | r19_gantry_rail | B | 24 | 24/24 | 0 | 0 | 8.27 | 0.00 | 0.12 | 0.12 | 1.00 | 1.47 | 0.00 | 0/0 | 1.00 | 0 |
| dead_colony | Expert | r19_salvage_dive | A | 24 | 24/24 | 0 | 0 | 5.83 | 0.00 | 0.68 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 2.00 | 0 |
| dead_colony | Expert | r19_salvage_dive | B | 24 | 24/24 | 0 | 0 | 5.42 | 0.00 | 0.10 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 1.00 | 0 |
| dead_colony | Expert | r19_salvage_link | A | 24 | 24/24 | 0 | 0 | 5.15 | 0.00 | 1.03 | 0.37 | 2.00 | 2.97 | 0.00 | 3/3 | 2.00 | 0 |
| dead_colony | Expert | r19_salvage_link | B | 24 | 24/24 | 0 | 0 | 4.73 | 0.00 | 0.12 | 0.00 | 0.00 | 0.00 | 0.00 | 3/3 | 1.00 | 0 |
| dead_colony | Expert Bullet Hell | r19_furnace_flank | A | 24 | 24/24 | 0 | 0 | 9.47 | 0.00 | 1.10 | 0.33 | 3.00 | 5.28 | 0.00 | 8/8 | 2.00 | 0 |
| dead_colony | Expert Bullet Hell | r19_furnace_flank | B | 24 | 24/24 | 0 | 0 | 8.98 | 0.00 | 0.12 | 0.36 | 3.00 | 5.62 | 0.00 | 8/8 | 1.00 | 0 |
| dead_colony | Expert Bullet Hell | r19_gantry_dive | A | 24 | 24/24 | 0 | 0 | 7.78 | 0.00 | 0.73 | 0.25 | 2.00 | 2.97 | 0.00 | 6/7 | 2.00 | 0 |
| dead_colony | Expert Bullet Hell | r19_gantry_dive | B | 24 | 24/24 | 0 | 0 | 8.33 | 0.00 | 0.11 | 0.49 | 4.00 | 5.93 | 0.00 | 6/6 | 1.00 | 0 |
| dead_colony | Expert Bullet Hell | r19_gantry_rail | A | 24 | 24/24 | 0 | 0 | 10.67 | 1.50 | 0.94 | 0.46 | 3.00 | 7.18 | 0.00 | 0/0 | 2.00 | 0 |
| dead_colony | Expert Bullet Hell | r19_gantry_rail | B | 24 | 24/24 | 0 | 0 | 8.27 | 0.00 | 0.12 | 0.36 | 2.00 | 4.43 | 0.00 | 0/0 | 1.00 | 0 |
| dead_colony | Expert Bullet Hell | r19_salvage_dive | A | 24 | 24/24 | 0 | 0 | 7.78 | 0.00 | 0.68 | 0.24 | 2.00 | 2.97 | 0.00 | 0/0 | 2.00 | 0 |
| dead_colony | Expert Bullet Hell | r19_salvage_dive | B | 24 | 24/24 | 0 | 0 | 8.33 | 0.00 | 0.12 | 0.24 | 2.00 | 2.97 | 0.00 | 0/0 | 1.00 | 0 |
| dead_colony | Normal | r19_approach_patrol | A | 24 | 24/24 | 0 | 0 | 6.63 | 0.00 | 1.02 | 0.39 | 2.00 | 2.90 | 0.00 | 12/15 | 2.00 | 0 |
| dead_colony | Normal | r19_approach_patrol | B | 24 | 24/24 | 0 | 0 | 5.63 | 0.00 | 0.12 | 0.00 | 0.00 | 0.00 | 0.00 | 12/12 | 1.00 | 0 |
| dead_colony | Normal | r19_approach_rail | A | 24 | 24/24 | 0 | 0 | 6.28 | 0.00 | 0.82 | 0.17 | 1.00 | 0.95 | 0.00 | 0/0 | 2.00 | 0 |
| dead_colony | Normal | r19_approach_rail | B | 24 | 24/24 | 0 | 0 | 8.23 | 0.00 | 0.08 | 0.36 | 2.00 | 3.92 | 0.00 | 0/0 | 1.00 | 0 |
| dead_colony | Normal | r19_furnace_flank | A | 24 | 24/24 | 0 | 0 | 4.92 | 0.00 | 0.73 | 0.66 | 3.00 | 5.17 | 0.00 | 3/12 | 1.00 | 0 |
| dead_colony | Normal | r19_furnace_flank | B | 24 | 24/24 | 0 | 0 | 4.88 | 0.00 | 0.17 | 0.61 | 3.00 | 5.03 | 0.00 | 9/12 | 1.00 | 0 |
| dead_colony | Normal | r19_gantry_dive | A | 24 | 24/24 | 0 | 0 | 5.70 | 0.00 | 0.43 | 0.00 | 0.00 | 0.00 | 0.00 | 3/3 | 2.00 | 0 |
| dead_colony | Normal | r19_gantry_dive | B | 24 | 24/24 | 0 | 0 | 5.42 | 0.00 | 0.10 | 0.00 | 0.00 | 0.00 | 0.00 | 3/3 | 1.00 | 0 |
| dead_colony | Normal | r19_gantry_rail | A | 24 | 24/24 | 0 | 0 | 6.28 | 0.00 | 0.72 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 2.00 | 0 |
| dead_colony | Normal | r19_gantry_rail | B | 24 | 24/24 | 0 | 0 | 8.23 | 0.00 | 0.12 | 0.24 | 2.00 | 2.97 | 0.00 | 0/0 | 1.00 | 0 |
| dead_colony | Normal | r19_salvage_dive | A | 24 | 24/24 | 0 | 0 | 10.80 | 0.00 | 0.37 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 2.00 | 0 |
| dead_colony | Normal | r19_salvage_dive | B | 24 | 24/24 | 0 | 0 | 9.52 | 0.00 | 0.10 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 1.00 | 0 |
| dead_colony | Normal | r19_salvage_link | A | 24 | 24/24 | 0 | 0 | 8.18 | 1.00 | 1.07 | 0.24 | 2.00 | 2.97 | 0.00 | 6/6 | 2.00 | 0 |
| dead_colony | Normal | r19_salvage_link | B | 24 | 24/24 | 0 | 0 | 7.58 | 1.00 | 0.15 | 0.00 | 0.00 | 0.00 | 0.00 | 9/9 | 1.00 | 0 |
| event_horizon | Bullet Hell | r22_1_1 | A | 24 | 24/24 | 0 | 0 | 7.63 | 0.00 | 0.12 | 0.52 | 2.00 | 5.88 | 0.00 | 6/6 | 1.00 | 0 |
| event_horizon | Bullet Hell | r22_1_1 | B | 24 | 24/24 | 0 | 0 | 7.92 | 0.00 | 0.92 | 0.46 | 2.00 | 5.93 | 0.00 | 3/6 | 2.00 | 0 |
| event_horizon | Bullet Hell | r22_4_2 | A | 24 | 24/24 | 0 | 0 | 5.53 | 0.00 | 0.12 | 0.36 | 2.00 | 2.97 | 0.00 | 9/9 | 0.00 | 0 |
| event_horizon | Bullet Hell | r22_4_2 | B | 24 | 24/24 | 0 | 0 | 6.00 | 0.00 | 1.61 | 0.71 | 4.00 | 5.93 | 0.00 | 6/10 | 2.00 | 0 |
| event_horizon | Bullet Hell | r22_4_4 | A | 24 | 24/24 | 0 | 0 | 4.48 | 0.00 | 0.14 | 0.00 | 0.00 | 0.00 | 0.00 | 0/3 | 0.00 | 0 |
| event_horizon | Bullet Hell | r22_4_4 | B | 24 | 24/24 | 0 | 0 | 5.58 | 0.00 | 1.33 | 0.72 | 4.00 | 5.93 | 0.00 | 0/3 | 2.00 | 0 |
| event_horizon | Bullet Hell | r22_5_2 | A | 24 | 24/24 | 0 | 0 | 4.93 | 0.00 | 0.13 | 0.41 | 2.00 | 3.07 | 0.00 | 0/0 | 0.00 | 0 |
| event_horizon | Bullet Hell | r22_5_2 | B | 24 | 24/24 | 0 | 0 | 5.91 | 0.00 | 1.35 | 0.70 | 4.00 | 6.03 | 0.00 | 0/0 | 2.00 | 0 |
| event_horizon | Expert | r22_3_1 | A | 24 | 24/24 | 0 | 0 | 5.75 | 0.00 | 0.12 | 0.35 | 1.00 | 3.00 | 0.00 | 0/6 | 0.00 | 0 |
| event_horizon | Expert | r22_3_1 | B | 24 | 24/24 | 0 | 0 | 5.80 | 0.00 | 0.47 | 0.34 | 1.00 | 3.00 | 0.00 | 0/8 | 2.00 | 0 |
| event_horizon | Expert | r22_4_2 | A | 24 | 24/24 | 0 | 0 | 5.15 | 0.00 | 0.15 | 0.00 | 0.00 | 0.00 | 0.00 | 6/6 | 0.00 | 0 |
| event_horizon | Expert | r22_4_2 | B | 24 | 24/24 | 0 | 0 | 5.53 | 0.00 | 1.44 | 0.00 | 0.00 | 0.00 | 0.00 | 0/8 | 2.00 | 0 |
| event_horizon | Expert | r22_4_4 | A | 24 | 24/24 | 0 | 0 | 3.73 | 0.00 | 0.12 | 0.00 | 0.00 | 0.00 | 0.00 | 0/3 | 0.00 | 0 |
| event_horizon | Expert | r22_4_4 | B | 24 | 24/24 | 0 | 0 | 4.34 | 0.00 | 1.18 | 0.00 | 0.00 | 0.00 | 0.00 | 0/4 | 2.00 | 0 |
| event_horizon | Expert | r22_5_2 | A | 24 | 24/24 | 0 | 0 | 2.88 | 0.00 | 0.12 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 0.00 | 0 |
| event_horizon | Expert | r22_5_2 | B | 24 | 24/24 | 0 | 0 | 5.23 | 0.00 | 1.11 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 2.00 | 0 |
| event_horizon | Expert Bullet Hell | r22_3_1 | A | 24 | 24/24 | 0 | 0 | 7.93 | 0.00 | 0.12 | 0.50 | 2.00 | 5.69 | 0.00 | 6/6 | 0.50 | 0 |
| event_horizon | Expert Bullet Hell | r22_3_1 | B | 24 | 24/24 | 0 | 0 | 6.05 | 0.00 | 0.87 | 0.35 | 1.00 | 3.00 | 0.00 | 3/8 | 2.00 | 0 |
| event_horizon | Expert Bullet Hell | r22_4_2 | A | 24 | 24/24 | 0 | 0 | 5.78 | 0.00 | 0.18 | 0.72 | 4.00 | 6.20 | 0.00 | 9/9 | 0.00 | 0 |
| event_horizon | Expert Bullet Hell | r22_4_2 | B | 24 | 24/24 | 0 | 0 | 6.28 | 0.00 | 1.60 | 0.68 | 4.00 | 6.20 | 0.00 | 9/12 | 2.00 | 0 |
| event_horizon | Expert Bullet Hell | r22_4_4 | A | 24 | 24/24 | 0 | 0 | 4.48 | 0.00 | 0.18 | 0.00 | 0.00 | 0.00 | 0.00 | 0/6 | 0.00 | 0 |
| event_horizon | Expert Bullet Hell | r22_4_4 | B | 24 | 24/24 | 0 | 0 | 5.98 | 0.00 | 1.58 | 0.67 | 4.00 | 5.93 | 0.00 | 0/8 | 2.00 | 0 |
| event_horizon | Expert Bullet Hell | r22_5_2 | A | 24 | 24/24 | 0 | 0 | 4.05 | 0.00 | 0.12 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 0.00 | 0 |
| event_horizon | Expert Bullet Hell | r22_5_2 | B | 24 | 24/24 | 0 | 0 | 6.58 | 0.00 | 1.50 | 0.30 | 2.00 | 2.97 | 0.00 | 0/0 | 2.00 | 0 |
| event_horizon | Normal | r22_3_1 | A | 24 | 24/24 | 0 | 0 | 5.75 | 0.00 | 0.12 | 0.35 | 1.00 | 2.87 | 0.00 | 0/12 | 0.50 | 0 |
| event_horizon | Normal | r22_3_1 | B | 24 | 24/24 | 0 | 0 | 6.17 | 0.00 | 0.48 | 0.35 | 1.00 | 3.00 | 0.00 | 0/13 | 2.00 | 0 |
| event_horizon | Normal | r22_4_2 | A | 24 | 24/24 | 0 | 0 | 5.15 | 0.00 | 0.13 | 0.00 | 0.00 | 0.00 | 0.00 | 6/6 | 0.00 | 0 |
| event_horizon | Normal | r22_4_2 | B | 24 | 24/24 | 0 | 0 | 5.58 | 0.00 | 1.50 | 0.00 | 0.00 | 0.00 | 0.00 | 0/6 | 2.00 | 0 |
| event_horizon | Normal | r22_4_4 | A | 24 | 24/24 | 0 | 0 | 3.80 | 0.00 | 0.15 | 0.00 | 0.00 | 0.00 | 0.00 | 0/6 | 0.00 | 0 |
| event_horizon | Normal | r22_4_4 | B | 24 | 24/24 | 0 | 0 | 4.23 | 0.00 | 1.18 | 0.00 | 0.00 | 0.00 | 0.00 | 0/6 | 2.00 | 0 |
| event_horizon | Normal | r22_5_2 | A | 24 | 24/24 | 0 | 0 | 2.88 | 0.00 | 0.13 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 0.00 | 0 |
| event_horizon | Normal | r22_5_2 | B | 24 | 24/24 | 0 | 0 | 5.91 | 0.00 | 1.18 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 2.00 | 0 |
| final_armada | Bullet Hell | r23_1_4 | A | 24 | 24/24 | 0 | 0 | 5.37 | 0.00 | 0.15 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 1.00 | 0 |
| final_armada | Bullet Hell | r23_1_4 | B | 24 | 24/24 | 0 | 0 | 11.20 | 0.00 | 0.48 | 0.62 | 3.00 | 10.90 | 0.00 | 0/0 | 2.00 | 0 |
| final_armada | Bullet Hell | r23_1_7 | A | 24 | 24/24 | 0 | 0 | 3.98 | 0.00 | 0.20 | 0.51 | 2.00 | 2.97 | 0.00 | 0/6 | 1.00 | 0 |
| final_armada | Bullet Hell | r23_1_7 | B | 24 | 24/24 | 0 | 0 | 8.10 | 0.00 | 0.00 | 1.73 | 6.00 | 22.23 | 0.00 | 0/1 | 2.00 | 0 |
| final_armada | Bullet Hell | r23_2_4 | A | 24 | 24/24 | 0 | 0 | 8.23 | 0.00 | 0.23 | 0.24 | 2.00 | 2.97 | 0.00 | 9/9 | 1.00 | 0 |
| final_armada | Bullet Hell | r23_2_4 | B | 24 | 24/24 | 0 | 0 | 10.90 | 0.00 | 2.78 | 1.28 | 6.00 | 22.77 | 0.00 | 0/1 | 2.00 | 0 |
| final_armada | Bullet Hell | r23_3_1 | A | 24 | 24/24 | 0 | 0 | 2.41 | 0.00 | 0.20 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 1.00 | 0 |
| final_armada | Bullet Hell | r23_3_1 | B | 24 | 24/24 | 0 | 0 | 12.00 | 0.00 | 3.42 | 0.83 | 4.00 | 15.90 | 0.00 | 0/0 | 2.00 | 0 |
| final_armada | Bullet Hell | r23_3_8 | A | 24 | 24/24 | 0 | 0 | 5.08 | 0.00 | 0.20 | 0.40 | 2.00 | 2.97 | 0.00 | 6/6 | 1.00 | 0 |
| final_armada | Bullet Hell | r23_3_8 | B | 24 | 24/24 | 0 | 0 | 10.90 | 0.00 | 2.57 | 1.38 | 7.00 | 24.75 | 0.00 | 0/2 | 2.00 | 0 |
| final_armada | Expert | r23_1_4 | A | 24 | 24/24 | 0 | 0 | 5.30 | 0.00 | 0.10 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 1.00 | 0 |
| final_armada | Expert | r23_1_4 | B | 24 | 24/24 | 0 | 0 | 11.20 | 0.00 | 0.83 | 0.45 | 2.00 | 7.93 | 0.00 | 0/0 | 2.00 | 0 |
| final_armada | Expert | r23_1_7 | A | 24 | 24/24 | 0 | 0 | 3.92 | 0.00 | 0.20 | 0.00 | 0.00 | 0.00 | 0.00 | 0/6 | 1.00 | 0 |
| final_armada | Expert | r23_1_7 | B | 24 | 24/24 | 0 | 0 | 8.10 | 0.50 | 1.35 | 0.99 | 4.00 | 12.87 | 0.00 | 0/2 | 2.00 | 0 |
| final_armada | Expert | r23_2_4 | A | 24 | 24/24 | 0 | 0 | 5.00 | 0.00 | 0.27 | 0.00 | 0.00 | 0.00 | 0.00 | 3/3 | 1.00 | 0 |
| final_armada | Expert | r23_2_4 | B | 24 | 24/24 | 0 | 0 | 10.90 | 0.00 | 3.48 | 0.73 | 4.00 | 12.87 | 0.00 | 0/0 | 2.00 | 0 |
| final_armada | Expert | r23_3_1 | A | 24 | 24/24 | 0 | 0 | 1.70 | 0.00 | 0.20 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 1.00 | 0 |
| final_armada | Expert | r23_3_1 | B | 24 | 24/24 | 0 | 0 | 12.00 | 0.00 | 2.69 | 0.83 | 4.00 | 15.90 | 0.00 | 0/0 | 2.00 | 0 |
| final_armada | Expert | r23_3_8 | A | 24 | 24/24 | 0 | 0 | 4.98 | 0.00 | 0.20 | 0.40 | 2.00 | 2.97 | 0.00 | 3/3 | 1.00 | 0 |
| final_armada | Expert | r23_3_8 | B | 24 | 24/24 | 0 | 0 | 10.90 | 0.00 | 2.78 | 1.19 | 6.00 | 21.78 | 0.00 | 0/1 | 2.00 | 0 |
| final_armada | Expert Bullet Hell | r23_1_7 | A | 24 | 24/24 | 0 | 0 | 6.45 | 0.00 | 0.20 | 0.00 | 0.00 | 0.00 | 0.00 | 18/18 | 1.00 | 0 |
| final_armada | Expert Bullet Hell | r23_1_7 | B | 24 | 24/24 | 0 | 0 | 8.10 | 0.50 | 1.16 | 1.48 | 6.00 | 18.80 | 0.00 | 0/5 | 2.00 | 0 |
| final_armada | Expert Bullet Hell | r23_2_4 | A | 24 | 24/24 | 0 | 0 | 5.00 | 0.00 | 0.27 | 0.00 | 0.00 | 0.00 | 0.00 | 3/3 | 1.00 | 0 |
| final_armada | Expert Bullet Hell | r23_2_4 | B | 24 | 24/24 | 0 | 0 | 10.90 | 0.00 | 3.10 | 1.10 | 6.00 | 18.80 | 0.00 | 0/0 | 2.00 | 0 |
| final_armada | Expert Bullet Hell | r23_3_1 | A | 24 | 24/24 | 0 | 0 | 1.70 | 0.00 | 0.20 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 1.00 | 0 |
| final_armada | Expert Bullet Hell | r23_3_1 | B | 24 | 24/24 | 0 | 0 | 12.00 | 0.00 | 3.01 | 0.83 | 4.00 | 15.90 | 0.00 | 0/0 | 2.00 | 0 |
| final_armada | Expert Bullet Hell | r23_3_7 | A | 24 | 24/24 | 0 | 0 | 5.10 | 0.00 | 0.13 | 0.59 | 3.00 | 5.73 | 0.00 | 0/0 | 1.00 | 0 |
| final_armada | Expert Bullet Hell | r23_3_7 | B | 24 | 24/24 | 0 | 0 | 12.00 | 0.00 | 1.99 | 1.04 | 4.50 | 20.18 | 0.00 | 0/0 | 2.00 | 0 |
| final_armada | Expert Bullet Hell | r23_3_8 | A | 24 | 24/24 | 0 | 0 | 5.06 | 0.00 | 0.20 | 0.40 | 2.00 | 2.97 | 0.00 | 6/6 | 1.00 | 0 |
| final_armada | Expert Bullet Hell | r23_3_8 | B | 24 | 24/24 | 0 | 0 | 10.90 | 0.00 | 3.30 | 1.56 | 7.00 | 27.72 | 0.00 | 0/2 | 2.00 | 0 |
| final_armada | Normal | r23_1_2 | A | 24 | 24/24 | 0 | 0 | 9.63 | 0.00 | 0.93 | 0.21 | 1.00 | 2.43 | 0.00 | 0/0 | 1.00 | 0 |
| final_armada | Normal | r23_1_2 | B | 24 | 24/24 | 0 | 0 | 12.00 | 0.00 | 2.57 | 0.50 | 3.00 | 8.87 | 0.00 | 0/0 | 2.00 | 0 |
| final_armada | Normal | r23_1_7 | A | 24 | 24/24 | 0 | 0 | 3.98 | 0.00 | 0.20 | 0.00 | 0.00 | 0.00 | 0.00 | 0/6 | 1.00 | 0 |
| final_armada | Normal | r23_1_7 | B | 24 | 24/24 | 0 | 0 | 8.10 | 0.00 | 0.00 | 0.99 | 4.00 | 12.87 | 0.00 | 0/2 | 2.00 | 0 |
| final_armada | Normal | r23_2_4 | A | 24 | 24/24 | 0 | 0 | 5.19 | 0.00 | 0.27 | 0.00 | 0.00 | 0.00 | 0.00 | 6/6 | 1.00 | 0 |
| final_armada | Normal | r23_2_4 | B | 24 | 24/24 | 0 | 0 | 10.90 | 0.00 | 2.98 | 0.73 | 4.00 | 12.87 | 0.00 | 0/1 | 2.00 | 0 |
| final_armada | Normal | r23_3_1 | A | 24 | 24/24 | 0 | 0 | 2.41 | 0.00 | 0.20 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 1.00 | 0 |
| final_armada | Normal | r23_3_1 | B | 24 | 24/24 | 0 | 0 | 12.00 | 0.00 | 3.42 | 0.83 | 4.00 | 15.90 | 0.00 | 0/0 | 2.00 | 0 |
| final_armada | Normal | r23_3_8 | A | 24 | 24/24 | 0 | 0 | 5.14 | 0.00 | 0.20 | 0.40 | 2.00 | 2.97 | 0.00 | 9/9 | 1.00 | 0 |
| final_armada | Normal | r23_3_8 | B | 24 | 24/24 | 0 | 0 | 10.90 | 0.00 | 2.57 | 1.19 | 6.00 | 21.78 | 0.00 | 0/3 | 2.00 | 0 |
| orbital_defense | Bullet Hell | guarded_dives | A | 24 | 18/24 | 0 | 6 | 6.50 | 0.00 | 0.12 | 0.15 | 1.00 | 1.23 | 0.00 | 6/12 | 2.00 | 0 |
| orbital_defense | Bullet Hell | guarded_dives | B | 24 | 22/24 | 2 | 0 | 6.35 | 0.00 | 0.59 | 0.16 | 1.00 | 1.23 | 0.00 | 3/12 | 2.00 | 0 |
| orbital_defense | Bullet Hell | r18_entry_sweep | A | 24 | 22/24 | 2 | 0 | 8.23 | 0.00 | 0.25 | 0.58 | 2.50 | 5.93 | 0.00 | 0/0 | 2.00 | 0 |
| orbital_defense | Bullet Hell | r18_entry_sweep | B | 24 | 22/24 | 2 | 0 | 8.23 | 0.00 | 1.37 | 0.61 | 3.00 | 7.90 | 0.00 | 0/0 | 2.00 | 0 |
| orbital_defense | Expert | guarded_dives | A | 24 | 18/24 | 0 | 6 | 6.52 | 0.00 | 0.12 | 0.15 | 1.00 | 1.23 | 0.00 | 17/17 | 2.00 | 0 |
| orbital_defense | Expert | guarded_dives | B | 24 | 24/24 | 0 | 0 | 8.07 | 0.00 | 0.52 | 0.12 | 1.00 | 1.23 | 0.00 | 9/16 | 2.00 | 0 |
| orbital_defense | Expert | r18_entry_patrol | A | 24 | 24/24 | 0 | 0 | 5.40 | 0.00 | 0.12 | 0.00 | 0.00 | 0.00 | 0.00 | 12/12 | 2.00 | 0 |
| orbital_defense | Expert | r18_entry_patrol | B | 24 | 24/24 | 0 | 0 | 5.92 | 0.00 | 1.08 | 0.17 | 1.00 | 1.97 | 0.00 | 12/16 | 2.00 | 0 |
| orbital_defense | Expert Bullet Hell | guarded_dives | A | 24 | 18/24 | 0 | 6 | 6.51 | 0.00 | 0.12 | 0.15 | 1.00 | 1.23 | 0.00 | 12/12 | 2.00 | 0 |
| orbital_defense | Expert Bullet Hell | guarded_dives | B | 24 | 24/24 | 0 | 0 | 7.50 | 0.00 | 0.52 | 0.13 | 1.00 | 1.23 | 0.00 | 6/12 | 2.00 | 0 |
| orbital_defense | Expert Bullet Hell | r18_entry_patrol | A | 24 | 24/24 | 0 | 0 | 5.19 | 0.00 | 0.23 | 0.00 | 0.00 | 0.00 | 0.00 | 6/6 | 2.00 | 0 |
| orbital_defense | Expert Bullet Hell | r18_entry_patrol | B | 24 | 24/24 | 0 | 0 | 8.23 | 0.00 | 1.31 | 1.09 | 5.00 | 13.82 | 0.00 | 3/8 | 2.00 | 0 |
| orbital_defense | Expert Bullet Hell | r18_entry_sweep | A | 24 | 24/24 | 0 | 0 | 8.23 | 0.00 | 0.14 | 0.73 | 2.00 | 8.90 | 0.00 | 0/0 | 2.00 | 0 |
| orbital_defense | Expert Bullet Hell | r18_entry_sweep | B | 24 | 24/24 | 0 | 0 | 6.45 | 0.00 | 0.92 | 0.74 | 3.00 | 7.90 | 0.00 | 0/0 | 2.00 | 0 |
| orbital_defense | Normal | guarded_dives | A | 24 | 18/24 | 0 | 6 | 6.50 | 0.00 | 0.08 | 0.15 | 1.00 | 1.23 | 0.00 | 3/12 | 2.00 | 0 |
| orbital_defense | Normal | guarded_dives | B | 24 | 22/24 | 2 | 0 | 6.37 | 0.00 | 0.68 | 0.16 | 1.00 | 1.23 | 0.00 | 3/12 | 2.00 | 0 |
| orbital_defense | Normal | r18_dive_screen | A | 24 | 22/24 | 2 | 0 | 8.25 | 0.00 | 0.08 | 0.12 | 1.00 | 0.97 | 0.00 | 0/0 | 2.00 | 0 |
| orbital_defense | Normal | r18_dive_screen | B | 24 | 22/24 | 2 | 0 | 9.15 | 0.00 | 0.56 | 0.11 | 1.00 | 0.98 | 0.00 | 0/0 | 2.00 | 0 |
| orbital_defense | Normal | r18_entry_patrol | A | 24 | 22/24 | 2 | 0 | 5.18 | 0.00 | 0.20 | 0.58 | 3.00 | 7.45 | 0.00 | 0/3 | 2.00 | 0 |
| orbital_defense | Normal | r18_entry_patrol | B | 24 | 22/24 | 2 | 0 | 6.40 | 0.50 | 1.43 | 0.56 | 3.50 | 7.45 | 0.00 | 0/2 | 2.00 | 0 |
| orbital_defense | Normal | r18_last_sweep | A | 24 | 24/24 | 0 | 0 | 8.23 | 0.00 | 1.18 | 0.36 | 2.00 | 4.30 | 0.00 | 0/0 | 2.00 | 0 |
| orbital_defense | Normal | r18_last_sweep | B | 24 | 24/24 | 0 | 0 | 6.55 | 0.00 | 0.75 | 0.15 | 1.00 | 1.33 | 0.00 | 0/0 | 2.00 | 0 |
| orbital_defense | Normal | r18_relay_patrol | A | 24 | 24/24 | 0 | 0 | 10.10 | 0.00 | 0.20 | 0.20 | 1.00 | 3.00 | 0.00 | 6/6 | 2.00 | 0 |
| orbital_defense | Normal | r18_relay_patrol | B | 24 | 24/24 | 0 | 0 | 10.80 | 0.00 | 1.42 | 0.28 | 1.50 | 4.47 | 0.00 | 6/6 | 2.00 | 0 |
| the_hive | Bullet Hell | queens_corridor | A | 24 | 18/24 | 0 | 6 | 3.57 | 0.50 | 0.07 | 0.28 | 1.00 | 0.87 | 0.00 | 8/14 | 2.00 | 0 |
| the_hive | Bullet Hell | queens_corridor | B | 24 | 0/24 | 0 | 24 | — | 0.00 | 0.13 | 0.28 | 1.50 | 22.31 | 0.00 | 4/4 | 1.00 | 0 |
| the_hive | Bullet Hell | r21_2_2 | A | 24 | 24/24 | 0 | 0 | 4.55 | 0.00 | 0.20 | 0.45 | 2.00 | 2.97 | 0.00 | 0/0 | 2.00 | 0 |
| the_hive | Bullet Hell | r21_2_2 | B | 24 | 24/24 | 0 | 0 | 10.35 | 0.00 | 1.16 | 0.83 | 4.00 | 12.63 | 0.00 | 0/0 | 1.00 | 0 |
| the_hive | Bullet Hell | r21_4_3 | A | 24 | 24/24 | 0 | 0 | 6.03 | 0.00 | 0.20 | 0.93 | 4.50 | 9.58 | 0.00 | 6/6 | 2.00 | 0 |
| the_hive | Bullet Hell | r21_4_3 | B | 24 | 24/24 | 0 | 0 | 10.35 | 0.00 | 1.30 | 0.88 | 4.00 | 13.87 | 0.00 | 2/4 | 1.00 | 0 |
| the_hive | Bullet Hell | r21_5_3 | A | 24 | 24/24 | 0 | 0 | 5.43 | 0.00 | 0.20 | 1.10 | 6.00 | 8.90 | 0.00 | 0/0 | 2.00 | 0 |
| the_hive | Bullet Hell | r21_5_3 | B | 24 | 24/24 | 0 | 0 | 8.00 | 0.00 | 1.17 | 0.75 | 6.00 | 9.10 | 0.00 | 0/0 | 1.00 | 0 |
| the_hive | Bullet Hell | r21_5_4 | A | 24 | 24/24 | 0 | 0 | 3.33 | 0.00 | 0.21 | 0.00 | 0.00 | 0.00 | 0.00 | 4/16 | 1.00 | 0 |
| the_hive | Bullet Hell | r21_5_4 | B | 24 | 24/24 | 0 | 0 | 10.43 | 0.00 | 1.48 | 0.96 | 4.00 | 15.77 | 0.00 | 0/3 | 1.00 | 0 |
| the_hive | Expert | queens_corridor | A | 24 | 18/24 | 0 | 6 | 3.57 | 1.00 | 0.07 | 0.28 | 1.00 | 0.67 | 0.00 | 16/19 | 2.00 | 0 |
| the_hive | Expert | queens_corridor | B | 24 | 0/24 | 0 | 24 | — | 0.00 | 0.20 | 0.28 | 1.50 | 22.31 | 0.00 | 12/12 | 1.00 | 0 |
| the_hive | Expert | r21_4_3 | A | 24 | 24/24 | 0 | 0 | 7.72 | 0.00 | 0.23 | 0.26 | 1.50 | 2.95 | 0.00 | 6/6 | 2.00 | 0 |
| the_hive | Expert | r21_4_3 | B | 24 | 24/24 | 0 | 0 | 11.15 | 0.00 | 2.00 | 0.54 | 3.00 | 9.40 | 0.00 | 2/3 | 1.00 | 0 |
| the_hive | Expert | r21_5_3 | A | 24 | 24/24 | 0 | 0 | 5.43 | 0.00 | 0.17 | 0.74 | 4.00 | 5.93 | 0.00 | 0/0 | 2.00 | 0 |
| the_hive | Expert | r21_5_3 | B | 24 | 24/24 | 0 | 0 | 8.00 | 0.00 | 2.07 | 0.50 | 4.00 | 6.13 | 0.00 | 0/0 | 1.00 | 0 |
| the_hive | Expert | r21_5_4 | A | 24 | 24/24 | 0 | 0 | 2.73 | 0.00 | 0.23 | 0.00 | 0.00 | 0.00 | 0.00 | 1/4 | 1.00 | 0 |
| the_hive | Expert | r21_5_4 | B | 24 | 24/24 | 0 | 0 | 10.43 | 0.00 | 1.64 | 0.77 | 4.00 | 12.87 | 0.00 | 3/3 | 1.00 | 0 |
| the_hive | Expert Bullet Hell | queens_corridor | A | 24 | 18/24 | 0 | 6 | 3.57 | 0.50 | 0.07 | 0.28 | 1.00 | 0.87 | 0.00 | 8/14 | 2.00 | 0 |
| the_hive | Expert Bullet Hell | queens_corridor | B | 24 | 0/24 | 0 | 24 | — | 0.00 | 0.20 | 0.28 | 1.50 | 22.31 | 0.00 | 4/4 | 1.00 | 0 |
| the_hive | Expert Bullet Hell | r21_1_1 | A | 24 | 24/24 | 0 | 0 | 8.53 | 0.00 | 0.17 | 0.47 | 2.00 | 5.93 | 0.00 | 16/16 | 2.00 | 0 |
| the_hive | Expert Bullet Hell | r21_1_1 | B | 24 | 24/24 | 0 | 0 | 8.70 | 0.00 | 1.91 | 1.00 | 4.50 | 13.54 | 0.00 | 1/1 | 1.00 | 0 |
| the_hive | Expert Bullet Hell | r21_2_2 | A | 24 | 24/24 | 0 | 0 | 5.13 | 0.00 | 0.20 | 0.78 | 4.00 | 5.93 | 0.00 | 0/0 | 2.00 | 0 |
| the_hive | Expert Bullet Hell | r21_2_2 | B | 24 | 24/24 | 0 | 0 | 10.35 | 0.00 | 0.97 | 0.97 | 4.00 | 15.37 | 0.00 | 0/0 | 1.00 | 0 |
| the_hive | Expert Bullet Hell | r21_3_3 | A | 24 | 24/24 | 0 | 0 | 10.58 | 0.00 | 0.20 | 0.66 | 3.00 | 11.43 | 0.00 | 0/12 | 2.00 | 0 |
| the_hive | Expert Bullet Hell | r21_3_3 | B | 24 | 24/24 | 0 | 0 | 12.40 | 0.00 | 0.64 | 0.65 | 4.00 | 12.33 | 0.00 | 0/3 | 1.00 | 0 |
| the_hive | Expert Bullet Hell | r21_4_3 | A | 24 | 24/24 | 0 | 0 | 7.72 | 0.00 | 0.20 | 0.39 | 2.00 | 4.43 | 0.00 | 0/0 | 2.00 | 0 |
| the_hive | Expert Bullet Hell | r21_4_3 | B | 24 | 24/24 | 0 | 0 | 11.15 | 0.00 | 0.80 | 0.72 | 4.00 | 12.37 | 0.00 | 0/0 | 1.00 | 0 |
| the_hive | Expert Bullet Hell | r21_5_3 | A | 24 | 24/24 | 0 | 0 | 5.62 | 0.00 | 0.20 | 1.07 | 6.00 | 8.90 | 0.00 | 0/0 | 2.00 | 0 |
| the_hive | Expert Bullet Hell | r21_5_3 | B | 24 | 24/24 | 0 | 0 | 8.23 | 0.00 | 2.18 | 1.21 | 6.00 | 15.03 | 0.00 | 0/0 | 1.00 | 0 |
| the_hive | Expert Bullet Hell | r21_5_4 | A | 24 | 24/24 | 0 | 0 | 5.33 | 0.00 | 0.20 | 0.38 | 2.00 | 2.97 | 0.00 | 2/8 | 2.00 | 0 |
| the_hive | Expert Bullet Hell | r21_5_4 | B | 24 | 24/24 | 0 | 0 | 10.43 | 0.00 | 1.52 | 0.96 | 4.00 | 15.83 | 0.00 | 6/6 | 1.00 | 0 |
| the_hive | Normal | queens_corridor | A | 24 | 18/24 | 0 | 6 | 3.57 | 0.00 | 0.07 | 0.28 | 1.00 | 0.87 | 0.00 | 5/11 | 2.00 | 6 |
| the_hive | Normal | queens_corridor | B | 24 | 0/24 | 0 | 24 | — | 0.00 | 0.13 | 0.28 | 1.50 | 22.31 | 0.00 | 3/3 | 1.00 | 6 |
| the_hive | Normal | r21_1_1 | A | 24 | 24/24 | 0 | 0 | 5.40 | 0.00 | 0.10 | 0.00 | 0.00 | 0.00 | 0.00 | 6/8 | 2.00 | 0 |
| the_hive | Normal | r21_1_1 | B | 24 | 24/24 | 0 | 0 | 9.87 | 0.00 | 2.58 | 0.62 | 3.00 | 9.72 | 0.00 | 2/2 | 1.00 | 0 |
| the_hive | Normal | r21_1_3 | A | 24 | 24/24 | 0 | 0 | 9.77 | 0.00 | 0.20 | 0.00 | 0.00 | 0.00 | 0.00 | 9/9 | 2.00 | 0 |
| the_hive | Normal | r21_1_3 | B | 24 | 24/24 | 0 | 0 | 12.20 | 0.00 | 0.93 | 0.33 | 2.00 | 6.40 | 0.00 | 0/3 | 1.00 | 0 |
| the_hive | Normal | r21_4_3 | A | 24 | 24/24 | 0 | 0 | 7.79 | 0.00 | 0.20 | 0.51 | 3.00 | 4.18 | 0.00 | 3/3 | 2.00 | 0 |
| the_hive | Normal | r21_4_3 | B | 24 | 24/24 | 0 | 0 | 9.55 | 0.00 | 1.27 | 0.73 | 5.00 | 9.10 | 0.00 | 0/1 | 1.00 | 0 |
| the_hive | Normal | r21_5_4 | A | 24 | 24/24 | 0 | 0 | 2.74 | 0.00 | 0.24 | 0.00 | 0.00 | 0.00 | 0.00 | 2/8 | 1.00 | 0 |
| the_hive | Normal | r21_5_4 | B | 24 | 24/24 | 0 | 0 | 10.43 | 0.00 | 1.46 | 0.77 | 4.00 | 12.80 | 0.00 | 0/2 | 1.00 | 0 |

### Primary emission and accepted-hit context

Descriptive by primary and rank band across sampled sources/policies (not a controlled weapon-only comparison). Damage events per volley is not a hit probability: a volley can hit several actors or create follow-up damage; beam families have separate lock evidence. Rates are conditioned on actual emitted work, not nominal damage multipliers.

| Primary | Band | Cases | Clear | Med fire s | Med volleys | Med primary damage events | Med accepted enemy hits | Med events/volley | Events/volley rows | Med beam lock s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| crossline_cannon | expected | 240 | 240/240 | 9.55 | 85.00 | 8.00 | 8.00 | 0.08 | 240 | 0.00 |
| crossline_cannon | high | 240 | 240/240 | 9.33 | 85.00 | 8.00 | 8.00 | 0.08 | 240 | 0.00 |
| crossline_cannon | low | 240 | 240/240 | 10.18 | 86.00 | 7.50 | 7.50 | 0.08 | 240 | 0.00 |
| flare_cannon | expected | 168 | 136/168 | 10.43 | 77.00 | 12.00 | 12.00 | 0.17 | 168 | 0.00 |
| flare_cannon | high | 168 | 136/168 | 10.43 | 78.00 | 11.00 | 11.00 | 0.15 | 168 | 0.00 |
| flare_cannon | low | 168 | 136/168 | 10.43 | 77.00 | 12.00 | 12.00 | 0.16 | 168 | 0.00 |
| plasma_spreader | expected | 384 | 384/384 | 6.40 | 45.00 | 13.00 | 14.00 | 0.30 | 384 | 0.00 |
| plasma_spreader | high | 384 | 384/384 | 6.05 | 51.00 | 15.50 | 16.00 | 0.29 | 384 | 0.00 |
| plasma_spreader | low | 384 | 374/384 | 7.24 | 39.00 | 13.00 | 14.00 | 0.33 | 384 | 0.00 |
| pulse_cannon | expected | 384 | 376/384 | 7.78 | 156.00 | 14.50 | 15.00 | 0.09 | 384 | 0.00 |
| pulse_cannon | high | 384 | 376/384 | 7.98 | 193.00 | 14.50 | 15.00 | 0.09 | 384 | 0.00 |
| pulse_cannon | low | 384 | 370/384 | 7.78 | 138.00 | 14.50 | 15.00 | 0.11 | 384 | 0.00 |
| threadbeam | expected | 328 | 320/328 | 5.35 | 0.00 | 0.00 | 15.50 | — | 0 | 0.77 |
| threadbeam | high | 328 | 320/328 | 5.28 | 0.00 | 0.00 | 15.50 | — | 0 | 0.77 |
| threadbeam | low | 328 | 320/328 | 5.43 | 0.00 | 0.00 | 15.50 | — | 0 | 0.80 |
| warden_plasma_cannon | expected | 80 | 80/80 | 6.95 | 64.00 | 5.00 | 5.00 | 0.09 | 80 | 0.00 |
| warden_plasma_cannon | high | 80 | 80/80 | 5.52 | 52.00 | 5.00 | 5.00 | 0.09 | 80 | 0.00 |
| warden_plasma_cannon | low | 80 | 80/80 | 6.95 | 66.00 | 5.00 | 5.00 | 0.08 | 80 | 0.00 |

### Tactical family, model and source coverage

| Family | Situations | Cases | Clear | Loss | Unfinished | Median clear s | Med contacts | Med kill s* | Med commits/s | Med peak bolts | Med occupancy s | Med shields | Pickups got/offered | Med secondary spent | Capsules |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| area_denial | 42 | 1008 | 1008/1008 | 0 | 0 | 6.05 | 0.00 | 0.48 | 0.35 | 2.00 | 3.00 | 0.00 | 63/170 | 1.00 | 0 |
| armor_window | 96 | 2304 | 2148/2304 | 12 | 144 | 8.23 | 0.00 | 0.27 | 0.35 | 2.00 | 3.86 | 0.00 | 231/391 | 1.00 | 12 |
| carrier_deploy | 18 | 432 | 432/432 | 0 | 0 | 8.27 | 0.00 | 0.27 | 0.64 | 4.00 | 8.90 | 0.00 | 18/50 | 1.00 | 0 |
| commander_escorts | 16 | 384 | 264/384 | 0 | 120 | 8.15 | 0.00 | 0.13 | 0.32 | 2.00 | 9.03 | 0.00 | 85/108 | 1.00 | 12 |
| demo:anchor_shot | 2 | 48 | 48/48 | 0 | 0 | 7.91 | 1.00 | 0.67 | 0.00 | 0.00 | 0.00 | 0.00 | 15/15 | 1.00 | 0 |
| demo:crossline_cannon | 2 | 48 | 48/48 | 0 | 0 | 10.48 | 0.00 | 0.77 | 0.20 | 1.00 | 3.00 | 0.00 | 12/12 | 2.00 | 0 |
| demo:flare_cannon | 2 | 48 | 48/48 | 0 | 0 | 9.55 | 0.00 | 0.05 | 0.73 | 4.00 | 8.48 | 0.00 | 0/0 | 1.00 | 0 |
| demo:interceptor_pod | 2 | 48 | 48/48 | 0 | 0 | 11.74 | 0.00 | 0.21 | 0.26 | 2.00 | 4.68 | 0.00 | 9/12 | 1.00 | 0 |
| demo:plasma_spreader | 2 | 48 | 44/48 | 4 | 0 | 6.17 | 0.00 | 1.21 | 0.58 | 3.00 | 7.45 | 0.00 | 0/5 | 2.00 | 0 |
| demo:rail_capacitor | 2 | 48 | 48/48 | 0 | 0 | 8.23 | 0.00 | 0.50 | 0.36 | 2.00 | 3.92 | 0.00 | 0/0 | 1.00 | 0 |
| demo:relay_pod | 2 | 48 | 48/48 | 0 | 0 | 9.08 | 0.00 | 0.22 | 0.64 | 3.00 | 5.67 | 0.00 | 3/4 | 1.00 | 0 |
| demo:signal_dart | 2 | 48 | 48/48 | 0 | 0 | 12.00 | 0.00 | 0.93 | 0.50 | 3.00 | 8.83 | 0.00 | 0/0 | 1.00 | 0 |
| demo:sweep_disc | 2 | 48 | 48/48 | 0 | 0 | 10.39 | 0.00 | 0.36 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 1.00 | 0 |
| demo:threadbeam | 2 | 48 | 48/48 | 0 | 0 | 10.80 | 0.00 | 0.00 | 0.37 | 2.00 | 7.17 | 0.00 | 0/0 | 1.00 | 0 |
| demo:warden_missile_rack | 2 | 48 | 44/48 | 4 | 0 | 9.15 | 0.00 | 0.45 | 0.12 | 1.00 | 0.98 | 0.00 | 0/0 | 2.00 | 0 |
| demo:warden_plasma_cannon | 2 | 48 | 48/48 | 0 | 0 | 8.23 | 0.00 | 1.17 | 0.36 | 2.00 | 4.30 | 0.00 | 0/0 | 2.00 | 0 |
| deploys:brood_carrier→rook | 8 | 192 | 192/192 | 0 | 0 | 9.19 | 0.00 | 0.41 | 0.77 | 4.00 | 12.40 | 0.00 | 18/50 | 1.00 | 0 |
| deploys:courier→rook | 10 | 240 | 240/240 | 0 | 0 | 7.94 | 0.00 | 0.20 | 0.64 | 4.00 | 8.47 | 0.00 | 0/0 | 1.00 | 0 |
| direct_fire | 198 | 4752 | 4592/4752 | 16 | 144 | 8.00 | 0.00 | 0.27 | 0.40 | 2.00 | 5.90 | 0.00 | 536/862 | 1.00 | 12 |
| escort_release | 8 | 192 | 192/192 | 0 | 0 | 8.98 | 0.00 | 0.38 | 0.55 | 3.00 | 5.17 | 0.00 | 48/72 | 1.00 | 0 |
| evasive_crossing | 26 | 624 | 620/624 | 4 | 0 | 8.27 | 0.00 | 0.40 | 0.46 | 2.00 | 5.93 | 0.00 | 34/65 | 1.00 | 0 |
| hazard:curve | 16 | 384 | 384/384 | 0 | 0 | 5.80 | 0.00 | 0.47 | 0.35 | 1.00 | 3.00 | 0.00 | 18/65 | 0.50 | 0 |
| hazard:rail | 10 | 240 | 240/240 | 0 | 0 | 8.23 | 0.00 | 0.47 | 0.35 | 2.00 | 3.92 | 0.00 | 0/0 | 1.00 | 0 |
| hazard:tether | 8 | 192 | 192/192 | 0 | 0 | 4.48 | 0.00 | 1.10 | 0.00 | 0.00 | 0.00 | 0.00 | 0/39 | 0.00 | 0 |
| heavy_artillery | 16 | 384 | 384/384 | 0 | 0 | 8.10 | 0.00 | 0.20 | 0.99 | 4.00 | 12.87 | 0.00 | 42/78 | 1.00 | 0 |
| interception | 62 | 1488 | 1448/1488 | 16 | 24 | 7.98 | 0.00 | 0.22 | 0.24 | 2.00 | 2.97 | 0.00 | 199/338 | 1.00 | 0 |
| linked_protection | 46 | 1104 | 956/1104 | 4 | 144 | 8.07 | 0.00 | 0.23 | 0.32 | 2.00 | 4.43 | 0.00 | 192/265 | 1.00 | 12 |
| mine_deployment | 8 | 192 | 192/192 | 0 | 0 | 8.33 | 0.00 | 0.37 | 0.00 | 0.00 | 0.00 | 0.00 | 0/0 | 1.00 | 0 |
| mixed_roles | 114 | 2736 | 2584/2736 | 8 | 144 | 7.98 | 0.00 | 0.22 | 0.36 | 2.00 | 5.03 | 0.00 | 308/503 | 1.00 | 12 |
| multi_gunner | 96 | 2304 | 2296/2304 | 8 | 0 | 8.23 | 0.00 | 0.27 | 0.67 | 4.00 | 8.10 | 0.00 | 242/366 | 1.00 | 0 |
| orders:coordinator→escort | 16 | 384 | 264/384 | 0 | 120 | 8.15 | 0.00 | 0.13 | 0.32 | 2.00 | 9.03 | 0.00 | 85/108 | 1.00 | 12 |
| protects:bulwark→rook | 8 | 192 | 192/192 | 0 | 0 | 10.90 | 0.00 | 0.27 | 0.73 | 4.00 | 12.87 | 0.00 | 21/23 | 1.00 | 0 |
| protects:relay→bastion | 8 | 192 | 164/192 | 4 | 24 | 6.50 | 0.00 | 0.23 | 0.15 | 1.00 | 1.23 | 0.00 | 59/105 | 2.00 | 0 |
| protects:relay→coordinator | 8 | 192 | 72/192 | 0 | 120 | 3.57 | 0.00 | 0.07 | 0.28 | 1.00 | 19.07 | 0.00 | 60/81 | 1.00 | 12 |
| protects:relay→rook | 22 | 528 | 528/528 | 0 | 0 | 9.55 | 0.00 | 0.60 | 0.50 | 3.00 | 6.43 | 0.00 | 52/56 | 1.00 | 0 |
| raised_cadence | 24 | 576 | 572/576 | 4 | 0 | 7.98 | 0.00 | 0.46 | 0.68 | 4.00 | 6.03 | 0.00 | 68/91 | 1.00 | 0 |
| recurring_defense | 8 | 192 | 192/192 | 0 | 0 | 10.67 | 0.00 | 0.41 | 0.36 | 2.00 | 4.43 | 0.00 | 8/9 | 1.00 | 0 |
| repair | 8 | 192 | 192/192 | 0 | 0 | 7.48 | 0.00 | 0.42 | 0.24 | 2.00 | 2.97 | 0.00 | 48/49 | 1.00 | 0 |
| rule:bullet_cadence3 | 4 | 96 | 92/96 | 4 | 0 | 8.23 | 0.00 | 0.90 | 0.67 | 3.00 | 7.90 | 0.00 | 0/0 | 2.00 | 0 |
| rule:bullet_volatile_late | 4 | 96 | 96/96 | 0 | 0 | 9.43 | 0.00 | 0.50 | 0.33 | 3.00 | 5.27 | 0.00 | 24/24 | 1.00 | 0 |
| rule:bullet_volatile_tail | 2 | 48 | 48/48 | 0 | 0 | 12.40 | 0.00 | 0.52 | 0.66 | 4.00 | 12.33 | 0.00 | 0/15 | 1.00 | 0 |
| rule:commander_alternate | 8 | 192 | 192/192 | 0 | 0 | 8.23 | 0.00 | 0.66 | 0.73 | 4.00 | 9.00 | 0.00 | 0/0 | 1.00 | 0 |
| rule:commander_sync | 8 | 192 | 192/192 | 0 | 0 | 8.00 | 0.00 | 0.30 | 0.75 | 4.00 | 8.90 | 0.00 | 24/27 | 1.00 | 0 |
| rule:evasive | 22 | 528 | 524/528 | 4 | 0 | 8.33 | 0.00 | 0.36 | 0.18 | 2.00 | 2.93 | 0.00 | 57/61 | 1.00 | 0 |
| rule:expert_defense | 4 | 96 | 96/96 | 0 | 0 | 10.67 | 1.00 | 0.37 | 0.26 | 1.50 | 3.68 | 0.00 | 0/0 | 1.00 | 0 |
| rule:expert_defense_tight | 4 | 96 | 96/96 | 0 | 0 | 11.15 | 0.00 | 0.48 | 0.54 | 3.00 | 8.87 | 0.00 | 8/9 | 1.00 | 0 |
| rule:expert_rook | 4 | 96 | 96/96 | 0 | 0 | 5.92 | 0.00 | 1.03 | 0.17 | 1.00 | 1.97 | 0.00 | 33/42 | 2.00 | 0 |
| rule:fleet_control | 8 | 192 | 192/192 | 0 | 0 | 7.94 | 0.00 | 0.20 | 0.54 | 2.00 | 6.47 | 0.00 | 0/0 | 1.00 | 0 |
| rule:hive_delivery | 6 | 144 | 144/144 | 0 | 0 | 8.53 | 0.00 | 0.22 | 0.36 | 2.00 | 5.72 | 0.00 | 8/10 | 1.00 | 0 |
| rule:hive_support | 2 | 48 | 48/48 | 0 | 0 | 8.70 | 0.00 | 0.34 | 0.71 | 4.00 | 11.01 | 0.00 | 17/17 | 1.00 | 0 |
| rule:lens_control | 8 | 192 | 192/192 | 0 | 0 | 6.13 | 0.00 | 0.47 | 0.35 | 1.00 | 3.00 | 0.00 | 18/65 | 1.00 | 0 |
| rule:support_control | 10 | 240 | 240/240 | 0 | 0 | 8.43 | 0.00 | 0.66 | 0.39 | 2.00 | 3.00 | 0.00 | 33/33 | 1.00 | 0 |
| rule:volatile_target | 8 | 192 | 192/192 | 0 | 0 | 5.60 | 0.00 | 0.25 | 0.66 | 3.00 | 5.26 | 0.00 | 32/58 | 1.00 | 0 |
| salvage_logistics | 8 | 192 | 192/192 | 0 | 0 | 8.98 | 0.00 | 0.38 | 0.55 | 3.00 | 5.17 | 0.00 | 48/72 | 1.00 | 0 |

- Expected models not planned: none declared/missing.
- Expected models not actually observed: none declared/missing.
- Expected tactical families not planned: none declared/missing.
- Expected tactical families not observed: none declared/missing.
- Source-identical situation groups: 42; packet-level signature used when provided, otherwise exact full-manifest signature + packet + variant + q only. Distinct seeds alone do not guarantee distinct scenarios.
- Identical A/B fitting situations: 0; not treated as distinct equipment comparisons.
- Actual model target gaps in 0 observed situations (details in machine JSON).
- Declared full-sector-only model IDs: none supplied. These require separate actual full-sector proof; they are not counted as isolated observations.
- Potential structural-duplicate clusters: 61; same family + authored model composition/presence does not imply equivalent geometry.
- Same route/packet/numeric seed with multiple mode sources: 0; this is mode variation disclosure, not an exact cross-mode match.

| Policy | Cases | Fallback cases | Fallback metadata provided | Effective policy counts |
| --- | --- | --- | --- | --- |
| center | 1188 | 0 | 1188 | {'center': 1188} |
| commander | 1188 | 996 | 1188 | {'threat': 996, 'commander': 192} |
| escort | 1188 | 588 | 1188 | {'escort': 600, 'threat': 588} |
| threat | 1188 | 0 | 1188 | {'threat': 1188} |

- Physical hostile bolt key namespace: model. Unknown or source IDs cannot prove model-level bolt absence.
- Declared projectile models: bastion, broadside, dreadnought, ghostwing, picket, rook. Visible declared projectile models with no attributable bolt commit: 0 (exposure gaps only; actual intentional observation opportunities needed for review). Shield, heal, deploy, tether, rail, demo and other nonprojectile behaviors are not penalized for lack of bolts.
- Separate actual source-action trace metadata: 0 case rows; counts not supplied. Pair with independent source audit.
- Physical source-kind trace metadata: 4752 case rows; counts {'0': 22388, '5': 732, '6': 96, '7': 144}. Source codes are retained as emitted, not renamed without a verified catalogue.

| Model | Visible instances | Seen runs | Physical bolts | Bolt runs | Seen runs with model attribution | Projectile role | Held opportunity situations | Planned target |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| barge | 192 | 192 | 0 | 0 | 192 | False | 0 | True |
| bastion | 624 | 624 | 2314 | 624 | 624 | True | 0 | True |
| broadside | 192 | 192 | 446 | 120 | 192 | True | 0 | True |
| brood_carrier | 192 | 192 | 0 | 0 | 192 | False | 0 | True |
| bulwark | 192 | 192 | 0 | 0 | 192 | False | 0 | True |
| coordinator | 768 | 768 | 0 | 0 | 768 | False | 0 | True |
| courier | 240 | 240 | 0 | 0 | 240 | False | 0 | True |
| dreadnought | 192 | 192 | 547 | 120 | 192 | True | 0 | True |
| escort | 1152 | 768 | 2636 | 408 | 768 | False | 0 | True |
| ghostwing | 192 | 192 | 249 | 83 | 192 | True | 0 | True |
| grappler | 192 | 192 | 0 | 0 | 192 | False | 0 | True |
| guard | 240 | 240 | 0 | 0 | 240 | False | 0 | True |
| lens | 576 | 384 | 412 | 220 | 384 | False | 0 | True |
| mender | 192 | 192 | 0 | 0 | 192 | False | 0 | True |
| mine | 192 | 192 | 0 | 0 | 192 | False | 0 | True |
| needle | 1242 | 1050 | 0 | 0 | 1050 | False | 0 | True |
| picket | 240 | 240 | 126 | 126 | 240 | True | 0 | True |
| pylon | 192 | 192 | 0 | 0 | 192 | False | 0 | True |
| rail | 192 | 192 | 0 | 0 | 192 | False | 0 | True |
| relay | 912 | 912 | 0 | 0 | 912 | False | 0 | True |
| rook | 9528 | 4212 | 16630 | 2942 | 4212 | True | 0 | True |
| scout | 192 | 192 | 0 | 0 | 192 | False | 0 | True |
| wellwright | 192 | 192 | 0 | 0 | 192 | False | 0 | True |
| wraith | 480 | 480 | 0 | 0 | 480 | False | 0 | True |

### Warnings and escape-route observations

- Warning events: 1540; observed safe rail ticks: 1404; rail-contact ticks: 1668. These are runtime observations, not proof of a reachable safe lane at every instant. A non-rail warning need not produce rail ticks; a contact can be chosen by the center policy. Pair with the independent source/geometry audit.

### Review candidates (not automatic balance verdicts)

Review flags by type: fitting_review=59, pressure_review=31, tier_review=160. Showing up to five per category (pressure: lowest clear rate; fitting: most discordant clear wins; tier: largest clear drop; demonstration: most seen runs). See the complete machine report for every flag.
- **Pressure review: the_hive/Expert/queens_corridor**: 6/12 clear, median clear 3.57s, median contacts 0.50, q median 65.00. expected-rank targeted clear rate below 80%; peer packet comparison is an outlier (different tactical source/cost; not a controlled comparison). Peers: r21_4_3 12/12 (q median 41.00, clear time 9.43s); r21_5_3 12/12 (q median 48.00, clear time 6.72s); r21_5_4 12/12 (q median 61.00, clear time 6.56s).
- **Pressure review: the_hive/Bullet Hell/queens_corridor**: 6/12 clear, median clear 3.57s, median contacts 0.00, q median 65.00. expected-rank targeted clear rate below 80%; peer packet comparison is an outlier (different tactical source/cost; not a controlled comparison). Peers: r21_2_2 12/12 (q median 53.00, clear time 7.43s); r21_4_3 12/12 (q median 88.00, clear time 8.12s); r21_5_3 12/12 (q median 68.00, clear time 6.72s); r21_5_4 12/12 (q median 84.00, clear time 6.86s).
- **Pressure review: the_hive/Expert Bullet Hell/queens_corridor**: 6/12 clear, median clear 3.57s, median contacts 0.00, q median 65.00. expected-rank targeted clear rate below 80%; peer packet comparison is an outlier (different tactical source/cost; not a controlled comparison). Peers: r21_1_1 12/12 (q median 84.00, clear time 8.62s); r21_2_2 12/12 (q median 72.00, clear time 7.73s); r21_3_3 12/12 (q median 86.00, clear time 11.48s); r21_4_3 12/12 (q median 80.00, clear time 9.43s); r21_5_3 12/12 (q median 93.00, clear time 6.81s); r21_5_4 12/12 (q median 107.00, clear time 7.86s).
- **Pressure review: the_hive/Normal/queens_corridor**: 6/12 clear, median clear 3.57s, median contacts 0.00, q median 65.00. expected-rank targeted clear rate below 80%; peer packet comparison is an outlier (different tactical source/cost; not a controlled comparison). Peers: r21_1_1 12/12 (q median 45.00, clear time 6.93s); r21_1_3 12/12 (q median 35.00, clear time 10.98s); r21_4_3 12/12 (q median 46.00, clear time 8.67s); r21_5_4 12/12 (q median 61.00, clear time 6.58s).
- **Pressure review: dead_colony/Normal/r19_salvage_link**: 12/12 clear, median clear 8.01s, median contacts 1.00, q median 47.00. peer packet comparison is an outlier (different tactical source/cost; not a controlled comparison). Peers: r19_furnace_flank 12/12 (q median 69.00, clear time 4.72s).
- **Fitting review: the_hive/Bullet Hell/queens_corridor**: A favored; A 18/18, B 0/18; common clears 0, measured wins A 0, B 0. A={'primary': 'threadbeam', 'secondary': 'anchor_shot', 'utility': 'engine_accelerator', 'secondary_path': 'A', 'utility_path': 'B'}, B={'primary': 'flare_cannon', 'secondary': 'sweep_disc', 'utility': 'reflection_lens', 'secondary_path': 'A', 'utility_path': 'B'}. Whole-fitting contrast only.
- **Fitting review: the_hive/Expert/queens_corridor**: A favored; A 18/18, B 0/18; common clears 0, measured wins A 0, B 0. A={'primary': 'threadbeam', 'secondary': 'anchor_shot', 'utility': 'engine_accelerator', 'secondary_path': 'A', 'utility_path': 'B'}, B={'primary': 'flare_cannon', 'secondary': 'sweep_disc', 'utility': 'reflection_lens', 'secondary_path': 'A', 'utility_path': 'B'}. Whole-fitting contrast only.
- **Fitting review: the_hive/Expert Bullet Hell/queens_corridor**: A favored; A 18/18, B 0/18; common clears 0, measured wins A 0, B 0. A={'primary': 'threadbeam', 'secondary': 'anchor_shot', 'utility': 'engine_accelerator', 'secondary_path': 'A', 'utility_path': 'B'}, B={'primary': 'flare_cannon', 'secondary': 'sweep_disc', 'utility': 'reflection_lens', 'secondary_path': 'A', 'utility_path': 'B'}. Whole-fitting contrast only.
- **Fitting review: the_hive/Normal/queens_corridor**: A favored; A 18/18, B 0/18; common clears 0, measured wins A 0, B 0. A={'primary': 'threadbeam', 'secondary': 'anchor_shot', 'utility': 'engine_accelerator', 'secondary_path': 'A', 'utility_path': 'B'}, B={'primary': 'flare_cannon', 'secondary': 'sweep_disc', 'utility': 'reflection_lens', 'secondary_path': 'A', 'utility_path': 'B'}. Whole-fitting contrast only.
- **Fitting review: crimson_nebula/Bullet Hell/r20_1_1**: B favored; A 18/18, B 18/18; common clears 18, measured wins A 0, B 18. A={'primary': 'crossline_cannon', 'secondary': 'sweep_disc', 'utility': 'reflection_lens', 'secondary_path': 'B', 'utility_path': 'B'}, B={'primary': 'warden_plasma_cannon', 'secondary': 'rail_capacitor', 'utility': 'induction_coil', 'secondary_path': 'Stock', 'utility_path': 'A'}. Whole-fitting contrast only.
- **Tier review: crimson_nebula/Normal/r20_1_4 T5→T8**: lower 12/12, higher 12/12; common clears 12, median higher/lower time change 17.60%, contact change 0.00. Higher starting band did not improve measured clear/time/contact endpoints; minimum clocks, roles, pickups and trade-offs may explain this. Not proof of a defective rung.
- **Tier review: dead_colony/Normal/r19_gantry_dive T4→T7**: lower 12/12, higher 12/12; common clears 12, median higher/lower time change 16.82%, contact change 0.00. Higher starting band did not improve measured clear/time/contact endpoints; minimum clocks, roles, pickups and trade-offs may explain this. Not proof of a defective rung.
- **Tier review: orbital_defense/Normal/guarded_dives T3→T6**: lower 12/12, higher 12/12; common clears 12, median higher/lower time change 13.86%, contact change 0.00. Higher starting band did not improve measured clear/time/contact endpoints; minimum clocks, roles, pickups and trade-offs may explain this. Not proof of a defective rung.
- **Tier review: orbital_defense/Bullet Hell/guarded_dives T4→T7**: lower 12/12, higher 12/12; common clears 12, median higher/lower time change 13.78%, contact change 0.00. Higher starting band did not improve measured clear/time/contact endpoints; minimum clocks, roles, pickups and trade-offs may explain this. Not proof of a defective rung.
- **Tier review: dead_colony/Bullet Hell/r19_salvage_dive T4→T7**: lower 12/12, higher 12/12; common clears 12, median higher/lower time change 13.15%, contact change 0.00. Higher starting band did not improve measured clear/time/contact endpoints; minimum clocks, roles, pickups and trade-offs may explain this. Not proof of a defective rung.

All paired fit/tier comparisons and source fingerprints are in the machine-readable report. Review candidates are deliberately not blanket HP/drop/cadence prescriptions.

## Matched before/after comparison

- Exact matched valid case keys: **4752**. Baseline-only: 0; post-only: 0.
- Changed source identity/variant/debit/packet-signature/target-model situations: **0**. These are source interventions, not identical geometry. Mode seed domains are distinct; matching numeric seeds across modes does not establish a matched situation.
- Matched valid cases whose effective-policy/fallback labels changed: 0. Same requested policy is not proof of identical tactical behavior when source roles change.

| Pair group | Matched | Before clear | After clear | Before-only clear | After-only clear | Both clear | Med clear Δs | Med clear Δ% | Med clear Δcontacts | Med all Δcommits/s | Med all Δend tier |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| overall | 4752 | 4592 | 4592 | 0 | 0 | 4592 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| targeted | 3564 | 3492 | 3492 | 0 | 0 | 3492 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| center | 1188 | 1100 | 1100 | 0 | 0 | 1100 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| unchanged_source_pairs | 4752 | 4592 | 4592 | 0 | 0 | 4592 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| changed_source_pairs | 0 | 0 | 0 | 0 | 0 | 0 | — | — | — | — | — |

| Pair group | Matched | Before clear | After clear | Before-only clear | After-only clear | Both clear | Med clear Δs | Med clear Δ% | Med clear Δcontacts | Med all Δcommits/s | Med all Δend tier |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| crimson_nebula / Bullet Hell | 96 | 96 | 96 | 0 | 0 | 96 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| crimson_nebula / Expert | 96 | 96 | 96 | 0 | 0 | 96 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| crimson_nebula / Expert Bullet Hell | 96 | 96 | 96 | 0 | 0 | 96 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| crimson_nebula / Normal | 192 | 192 | 192 | 0 | 0 | 192 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| dead_colony / Bullet Hell | 192 | 192 | 192 | 0 | 0 | 192 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| dead_colony / Expert | 240 | 240 | 240 | 0 | 0 | 240 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| dead_colony / Expert Bullet Hell | 192 | 192 | 192 | 0 | 0 | 192 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| dead_colony / Normal | 336 | 336 | 336 | 0 | 0 | 336 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| event_horizon / Bullet Hell | 192 | 192 | 192 | 0 | 0 | 192 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| event_horizon / Expert | 192 | 192 | 192 | 0 | 0 | 192 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| event_horizon / Expert Bullet Hell | 192 | 192 | 192 | 0 | 0 | 192 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| event_horizon / Normal | 192 | 192 | 192 | 0 | 0 | 192 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| final_armada / Bullet Hell | 240 | 240 | 240 | 0 | 0 | 240 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| final_armada / Expert | 240 | 240 | 240 | 0 | 0 | 240 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| final_armada / Expert Bullet Hell | 240 | 240 | 240 | 0 | 0 | 240 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| final_armada / Normal | 240 | 240 | 240 | 0 | 0 | 240 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| orbital_defense / Bullet Hell | 96 | 84 | 84 | 0 | 0 | 84 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| orbital_defense / Expert | 96 | 90 | 90 | 0 | 0 | 90 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| orbital_defense / Expert Bullet Hell | 144 | 138 | 138 | 0 | 0 | 138 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| orbital_defense / Normal | 240 | 224 | 224 | 0 | 0 | 224 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| the_hive / Bullet Hell | 240 | 210 | 210 | 0 | 0 | 210 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| the_hive / Expert | 192 | 162 | 162 | 0 | 0 | 162 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| the_hive / Expert Bullet Hell | 336 | 306 | 306 | 0 | 0 | 306 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| the_hive / Normal | 240 | 210 | 210 | 0 | 0 | 210 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |

### Source changes disclosed

No recorded source metadata changed in matched keys; this is not a guarantee of every runtime input being identical.

## Decision rules and limitations

Thresholds are prespecified descriptive triage; they are not hypothesis tests, dominance proofs, safety proofs or balance targets. No multiple-comparison significance or arbitrary multiplier is asserted. Review concrete replay evidence and preserve existing invariants before changing a source. Fixed weapon ladders are not pure percentage-damage ladders: inspect shot geometry, cadence, hit rate, commitment, pressure, contact, recovery and alternative counterplay together; do not optimize kill time alone. The independent physical source/escape audit, full sector CI and human readability/engagement tests remain separate.

```json
{
  "fit_contact_gain_max_time_cost": 0.1,
  "fit_faster_fraction": 0.15,
  "fit_min_clear_discordance_advantage": 3,
  "fit_min_common_clear_pairs": 8,
  "fit_min_directional_fraction": 0.75,
  "fit_min_targeted_pairs": 12,
  "no_attack_min_held_situations": 2,
  "spike_clear_rate_max": 0.8,
  "spike_contact_median_min": 2,
  "spike_min_expected_targeted_n": 12,
  "spike_peer_clear_gap": 0.2,
  "spike_peer_median_clear_time_ratio": 1.5,
  "tier_min_common_clear_pairs": 8,
  "tier_min_median_time_improvement": 0.05,
  "tier_min_targeted_pairs": 12
}
```
