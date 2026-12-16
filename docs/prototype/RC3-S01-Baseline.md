# S01: frozen RC2 strategy baseline

Gameplay source: `1924ac30c25d4e27b737a50be1029f05cb8d437a`. No production behavior was changed by S01.
192 actual nonbanking Test Lab runs, 24 source scenes × 4 rank classes × keyboard/mouse. The same deterministic source/loot root is used within each scene; modes derive distinct roots, and entry tier is explicit. Current full campaign authority/24 genuine clears remain independently tested by R38.

Run: import Godot 4.7.2, then run `tools/s01_rc2_strategy_baseline.gd` headlessly with `--fixed-fps 60 --path game` and the private entry scene. Set S01_MODE separately to each of the four mode labels; use fresh isolated data directories. Pass four resulting logs to `python tools/s01_summarize_strategy_baseline.py --output <path> <logs...>`. `S01_QUICK=1` is a focused smoke, not the full matrix.

Low = configured entry minus two, bounded at 1; expected = configured entry (finish target reported separately); high = 10/15; rare = 20/30. The pilot uses existing careful target selection, actual mouse/keyboard steering and fire, no hit/loot/clear injection. Low/rare deaths or timeouts are measured, not suppressed.

## Actual route matrix

|Mode / sector|Entry → target|q / fixed gates|Clear count (L/E/H/R, 2 each)|Clear seconds|Hits|Collected upgrades|Worst quiet (s)|
|---|---:|---|---|---:|---:|---:|---:|
|Normal / orbital_defense|3 → 8|656 / 201/361|2/2/2/2|132.48–139.33|0|0–6|3.30|
|Normal / dead_colony|6 → 8|755 / 301/483|2/2/2/2|153.30–164.75|0|0–2|2.97|
|Normal / crimson_nebula|8 → 9|766 / 310/611|2/2/2/2|162.28–167.93|0|0–2|3.80|
|Normal / the_hive|8 → 9|1054 / 385/801|2/2/2/2|164.30–168.57|0|0–4|2.80|
|Normal / event_horizon|9 → 10|1324 / 515/1065|2/2/2/2|209.32–215.10|0|0–2|3.13|
|Normal / final_armada|9 → 10|1430 / 401/910|2/2/2/2|136.30–144.52|0|0–3|2.97|
|Expert / orbital_defense|8 → 11|717 / 201/361|2/2/2/2|144.68–159.82|0|0–5|3.28|
|Expert / dead_colony|11 → 12|813 / 301/483|2/2/2/2|166.22–181.42|0|0–2|2.97|
|Expert / crimson_nebula|13 → 14|820 / 310/611|2/2/2/2|179.95–190.82|0|0–4|3.80|
|Expert / the_hive|14 → 15|1134 / 385/801|2/2/2/2|166.92–173.35|0|0–4|2.62|
|Expert / event_horizon|14 → 15|1392 / 515/1065|2/2/2/2|217.83–232.17|0|0–3|3.38|
|Expert / final_armada|14 → 15|1517 / 401/910|2/2/2/2|146.73–162.73|0|0–4|3.17|
|Bullet Hell / orbital_defense|3 → 8|812 / 250/460|2/2/2/2|134.97–139.83|0|0–7|3.30|
|Bullet Hell / dead_colony|6 → 8|979 / 389/628|2/2/2/2|159.55–164.82|0|0–3|2.97|
|Bullet Hell / crimson_nebula|8 → 9|1114 / 446/887|2/2/2/2|161.87–166.88|0|0–4|3.82|
|Bullet Hell / the_hive|8 → 9|1479 / 539/1129|2/2/2/2|162.53–166.95|0|0–2|2.63|
|Bullet Hell / event_horizon|9 → 10|1838 / 717/1476|2/2/2/2|225.02–232.12|0–2|0–3|3.35|
|Bullet Hell / final_armada|9 → 10|1841 / 502/1188|2/2/2/2|146.60–154.15|0|0–4|2.98|
|Expert Bullet Hell / orbital_defense|8 → 11|1058 / 312/582|2/2/2/2|145.35–164.17|0|0–6|3.28|
|Expert Bullet Hell / dead_colony|11 → 12|1290 / 492/796|2/2/2/2|173.57–183.22|0|0–2|2.97|
|Expert Bullet Hell / crimson_nebula|13 → 14|1586 / 611/1222|2/2/2/2|176.05–192.65|0|0–4|3.82|
|Expert Bullet Hell / the_hive|14 → 15|2060 / 718/1514|2/2/2/2|175.23–182.40|0|0–3|2.05|
|Expert Bullet Hell / event_horizon|14 → 15|2522 / 960/1967|2/2/2/2|237.88–256.08|0|0–2|3.53|
|Expert Bullet Hell / final_armada|14 → 15|2386 / 619/1500|2/2/2/2|156.67–173.10|0|0–2|3.05|

## Matched rank and input observations

Each cell is clear/death/timeout, seconds, accepted hits, collected upgrades, final rank. This records the actual pilot results without presenting them as human reaction/skill evidence.

|Mode / sector|Rank class / start|Keyboard|Mouse|
|---|---|---|---|
|Normal / orbital_defense|low / 1|C; 139.33s; 0; 6; 7|C; 139.33s; 0; 6; 7|
|Normal / orbital_defense|expected / 3|C; 138.58s; 0; 4; 7|C; 138.58s; 0; 4; 7|
|Normal / orbital_defense|high / 10|C; 137.88s; 0; 2; 12|C; 137.87s; 0; 2; 12|
|Normal / orbital_defense|rare / 20|C; 134.05s; 0; 0; 20|C; 132.48s; 0; 0; 20|
|Normal / dead_colony|low / 4|C; 164.70s; 0; 2; 6|C; 164.75s; 0; 2; 6|
|Normal / dead_colony|expected / 6|C; 164.48s; 0; 2; 8|C; 163.03s; 0; 2; 8|
|Normal / dead_colony|high / 10|C; 164.35s; 0; 1; 11|C; 164.38s; 0; 1; 11|
|Normal / dead_colony|rare / 20|C; 153.30s; 0; 0; 20|C; 153.42s; 0; 0; 20|
|Normal / crimson_nebula|low / 6|C; 167.93s; 0; 2; 8|C; 167.85s; 0; 2; 8|
|Normal / crimson_nebula|expected / 8|C; 166.58s; 0; 1; 9|C; 166.45s; 0; 1; 9|
|Normal / crimson_nebula|high / 10|C; 165.88s; 0; 0; 10|C; 165.92s; 0; 0; 10|
|Normal / crimson_nebula|rare / 20|C; 162.28s; 0; 0; 20|C; 163.65s; 0; 0; 20|
|Normal / the_hive|low / 6|C; 168.57s; 0; 4; 10|C; 168.43s; 0; 4; 10|
|Normal / the_hive|expected / 8|C; 166.33s; 0; 2; 10|C; 166.62s; 0; 2; 10|
|Normal / the_hive|high / 10|C; 166.20s; 0; 1; 11|C; 165.92s; 0; 2; 12|
|Normal / the_hive|rare / 20|C; 164.30s; 0; 0; 20|C; 164.30s; 0; 0; 20|
|Normal / event_horizon|low / 7|C; 213.75s; 0; 2; 9|C; 212.63s; 0; 2; 9|
|Normal / event_horizon|expected / 9|C; 215.10s; 0; 2; 11|C; 212.50s; 0; 2; 11|
|Normal / event_horizon|high / 10|C; 215.10s; 0; 1; 11|C; 212.50s; 0; 1; 11|
|Normal / event_horizon|rare / 20|C; 209.32s; 0; 0; 20|C; 209.38s; 0; 0; 20|
|Normal / final_armada|low / 7|C; 144.52s; 0; 3; 10|C; 142.53s; 0; 2; 9|
|Normal / final_armada|expected / 9|C; 143.53s; 0; 1; 10|C; 142.53s; 0; 1; 10|
|Normal / final_armada|high / 10|C; 142.02s; 0; 0; 10|C; 137.45s; 0; 0; 10|
|Normal / final_armada|rare / 20|C; 136.30s; 0; 0; 20|C; 137.85s; 0; 0; 20|
|Expert / orbital_defense|low / 6|C; 159.40s; 0; 5; 11|C; 159.40s; 0; 5; 11|
|Expert / orbital_defense|expected / 8|C; 159.82s; 0; 3; 11|C; 159.82s; 0; 3; 11|
|Expert / orbital_defense|high / 15|C; 158.32s; 0; 0; 15|C; 158.30s; 0; 0; 15|
|Expert / orbital_defense|rare / 30|C; 144.68s; 0; 0; 30|C; 144.68s; 0; 0; 30|
|Expert / dead_colony|low / 9|C; 180.80s; 0; 2; 11|C; 177.88s; 0; 2; 11|
|Expert / dead_colony|expected / 11|C; 179.97s; 0; 0; 11|C; 179.87s; 0; 0; 11|
|Expert / dead_colony|high / 15|C; 181.42s; 0; 0; 15|C; 179.80s; 0; 0; 15|
|Expert / dead_colony|rare / 30|C; 166.23s; 0; 0; 30|C; 166.22s; 0; 0; 30|
|Expert / crimson_nebula|low / 11|C; 190.82s; 0; 4; 15|C; 189.38s; 0; 4; 15|
|Expert / crimson_nebula|expected / 13|C; 188.18s; 0; 1; 14|C; 188.28s; 0; 1; 14|
|Expert / crimson_nebula|high / 15|C; 188.28s; 0; 1; 16|C; 188.12s; 0; 1; 16|
|Expert / crimson_nebula|rare / 30|C; 180.10s; 0; 0; 30|C; 179.95s; 0; 0; 30|
|Expert / the_hive|low / 12|C; 173.12s; 0; 4; 16|C; 173.35s; 0; 4; 16|
|Expert / the_hive|expected / 14|C; 172.00s; 0; 3; 17|C; 172.25s; 0; 3; 17|
|Expert / the_hive|high / 15|C; 172.08s; 0; 2; 17|C; 170.42s; 0; 2; 17|
|Expert / the_hive|rare / 30|C; 167.33s; 0; 0; 30|C; 166.92s; 0; 0; 30|
|Expert / event_horizon|low / 12|C; 232.17s; 0; 3; 15|C; 229.77s; 0; 3; 15|
|Expert / event_horizon|expected / 14|C; 229.90s; 0; 2; 16|C; 229.73s; 0; 2; 16|
|Expert / event_horizon|high / 15|C; 229.90s; 0; 1; 16|C; 229.75s; 0; 1; 16|
|Expert / event_horizon|rare / 30|C; 220.98s; 0; 0; 30|C; 217.83s; 0; 0; 30|
|Expert / final_armada|low / 12|C; 161.75s; 0; 4; 16|C; 162.32s; 0; 4; 16|
|Expert / final_armada|expected / 14|C; 157.58s; 0; 2; 16|C; 162.73s; 0; 2; 16|
|Expert / final_armada|high / 15|C; 157.72s; 0; 1; 16|C; 161.07s; 0; 1; 16|
|Expert / final_armada|rare / 30|C; 148.42s; 0; 0; 30|C; 146.73s; 0; 0; 30|
|Bullet Hell / orbital_defense|low / 1|C; 139.75s; 0; 7; 8|C; 139.83s; 0; 7; 8|
|Bullet Hell / orbital_defense|expected / 3|C; 139.35s; 0; 6; 9|C; 139.07s; 0; 6; 9|
|Bullet Hell / orbital_defense|high / 10|C; 137.17s; 0; 1; 11|C; 136.92s; 0; 1; 11|
|Bullet Hell / orbital_defense|rare / 20|C; 134.97s; 0; 0; 20|C; 135.00s; 0; 0; 20|
|Bullet Hell / dead_colony|low / 4|C; 164.10s; 0; 3; 7|C; 162.63s; 0; 3; 7|
|Bullet Hell / dead_colony|expected / 6|C; 164.77s; 0; 1; 7|C; 164.82s; 0; 1; 7|
|Bullet Hell / dead_colony|high / 10|C; 164.35s; 0; 0; 10|C; 164.40s; 0; 0; 10|
|Bullet Hell / dead_colony|rare / 20|C; 159.55s; 0; 0; 20|C; 160.77s; 0; 0; 20|
|Bullet Hell / crimson_nebula|low / 6|C; 166.88s; 0; 4; 10|C; 166.88s; 0; 4; 10|
|Bullet Hell / crimson_nebula|expected / 8|C; 165.57s; 0; 2; 10|C; 165.50s; 0; 2; 10|
|Bullet Hell / crimson_nebula|high / 10|C; 164.92s; 0; 1; 11|C; 164.93s; 0; 1; 11|
|Bullet Hell / crimson_nebula|rare / 20|C; 161.87s; 0; 0; 20|C; 163.57s; 0; 0; 20|
|Bullet Hell / the_hive|low / 6|C; 166.95s; 0; 2; 8|C; 166.67s; 0; 2; 8|
|Bullet Hell / the_hive|expected / 8|C; 165.42s; 0; 0; 8|C; 165.42s; 0; 0; 8|
|Bullet Hell / the_hive|high / 10|C; 165.23s; 0; 0; 10|C; 165.40s; 0; 0; 10|
|Bullet Hell / the_hive|rare / 20|C; 163.93s; 0; 0; 20|C; 162.53s; 0; 0; 20|
|Bullet Hell / event_horizon|low / 7|C; 232.12s; 0; 3; 10|C; 231.98s; 0; 3; 10|
|Bullet Hell / event_horizon|expected / 9|C; 231.57s; 0; 1; 10|C; 231.43s; 0; 1; 10|
|Bullet Hell / event_horizon|high / 10|C; 231.57s; 1; 1; 11|C; 231.43s; 0; 1; 11|
|Bullet Hell / event_horizon|rare / 20|C; 229.70s; 2; 0; 19|C; 225.02s; 0; 0; 20|
|Bullet Hell / final_armada|low / 7|C; 149.80s; 0; 4; 11|C; 151.35s; 0; 4; 11|
|Bullet Hell / final_armada|expected / 9|C; 149.07s; 0; 3; 12|C; 152.20s; 0; 3; 12|
|Bullet Hell / final_armada|high / 10|C; 151.47s; 0; 3; 13|C; 154.15s; 0; 3; 13|
|Bullet Hell / final_armada|rare / 20|C; 146.60s; 0; 0; 20|C; 148.97s; 0; 0; 20|
|Expert Bullet Hell / orbital_defense|low / 6|C; 162.32s; 0; 6; 12|C; 162.45s; 0; 6; 12|
|Expert Bullet Hell / orbital_defense|expected / 8|C; 159.55s; 0; 4; 12|C; 162.58s; 0; 4; 12|
|Expert Bullet Hell / orbital_defense|high / 15|C; 164.17s; 0; 1; 16|C; 164.17s; 0; 1; 16|
|Expert Bullet Hell / orbital_defense|rare / 30|C; 149.60s; 0; 0; 30|C; 145.35s; 0; 0; 30|
|Expert Bullet Hell / dead_colony|low / 9|C; 181.95s; 0; 2; 11|C; 182.10s; 0; 2; 11|
|Expert Bullet Hell / dead_colony|expected / 11|C; 183.22s; 0; 1; 12|C; 182.52s; 0; 1; 12|
|Expert Bullet Hell / dead_colony|high / 15|C; 183.13s; 0; 0; 15|C; 181.65s; 0; 0; 15|
|Expert Bullet Hell / dead_colony|rare / 30|C; 174.58s; 0; 0; 30|C; 173.57s; 0; 0; 30|
|Expert Bullet Hell / crimson_nebula|low / 11|C; 192.65s; 0; 4; 15|C; 189.12s; 0; 4; 15|
|Expert Bullet Hell / crimson_nebula|expected / 13|C; 187.37s; 0; 2; 15|C; 184.82s; 0; 2; 15|
|Expert Bullet Hell / crimson_nebula|high / 15|C; 187.88s; 0; 1; 16|C; 185.92s; 0; 1; 16|
|Expert Bullet Hell / crimson_nebula|rare / 30|C; 176.05s; 0; 0; 30|C; 176.57s; 0; 0; 30|
|Expert Bullet Hell / the_hive|low / 12|C; 181.03s; 0; 3; 15|C; 182.40s; 0; 3; 15|
|Expert Bullet Hell / the_hive|expected / 14|C; 178.53s; 0; 1; 15|C; 180.88s; 0; 1; 15|
|Expert Bullet Hell / the_hive|high / 15|C; 179.78s; 0; 1; 16|C; 180.73s; 0; 1; 16|
|Expert Bullet Hell / the_hive|rare / 30|C; 175.23s; 0; 0; 30|C; 176.67s; 0; 0; 30|
|Expert Bullet Hell / event_horizon|low / 12|C; 256.08s; 0; 2; 14|C; 248.50s; 0; 2; 14|
|Expert Bullet Hell / event_horizon|expected / 14|C; 250.25s; 0; 0; 14|C; 248.73s; 0; 0; 14|
|Expert Bullet Hell / event_horizon|high / 15|C; 253.17s; 0; 0; 15|C; 248.72s; 0; 0; 15|
|Expert Bullet Hell / event_horizon|rare / 30|C; 238.00s; 0; 0; 30|C; 237.88s; 0; 0; 30|
|Expert Bullet Hell / final_armada|low / 12|C; 170.23s; 0; 2; 14|C; 170.58s; 0; 2; 14|
|Expert Bullet Hell / final_armada|expected / 14|C; 173.10s; 0; 0; 14|C; 172.03s; 0; 0; 14|
|Expert Bullet Hell / final_armada|high / 15|C; 170.65s; 0; 0; 15|C; 172.00s; 0; 0; 15|
|Expert Bullet Hell / final_armada|rare / 30|C; 156.67s; 0; 0; 30|C; 158.22s; 0; 0; 30|

## Physical wave source and actual occupancy

Quarters q are the actual source receipt. Pair/triple/synergy columns report the compiler overlap premium, not measured player danger. Occupancy counts visible actors and live hazard categories per actual physics tick; it includes harmless actors and the terminal body, and is a directional proxy, **not** a legal independent-channel count or a claim that the wave is fun. Percentages below use observed ticks when the wave was reached; absent waves are not zeroes. Counts aggregate all eight rows per scene. Detailed ordered kill/first-bolt/linked/control and recovery facts remain in reproducible JSONL logs, not committed as large raw traces.

### Normal / orbital_defense
Seed `00000000000000000000000000004a39`; source signature `3f00d15b04471eb04b01e5a3425427f40037b0f751e83cf50c7bb293e47b7458`; dense overlap increment 0 ticks.

|Wave|q (pair/triple/link)|Roles (actor count)|Existing ordered group|Observed occupancy %|Peak proxy / bolts|Kill / priority-before / linked|Physical offers / collected|
|---|---:|---|---|---:|---:|---:|---:|
|scout_entries|43 (18/1/0)|NEEDLE:4|—|43.2–53.7|2 / 0|32/32/0|0/0|
|r18_entry_patrol|34 (9/1/0)|ROOK:3|—|50.6–80.2|2 / 0|24/24/0|2/2|
|r18_entry_sweep|28 (6/1/0)|ROOK:2, WRAITH:1|—|81.9–88.5|2 / 2|24/10/0|4/0|
|rook_lanes|38 (12/1/0)|NEEDLE:1, ROOK:2|—|24.2–30.4|1 / 0|24/24/0|2/0|
|staggered_dives|28 (8/1/0)|NEEDLE:3|—|19.7–24.4|1 / 0|24/24/0|0/0|
|r18_dive_screen|30 (8/1/0)|NEEDLE:1, ROOK:2|—|59.3–70.9|2 / 0|24/24/0|2/2|
|relay_formation|47 (15/1/4)|RELAY:1, ROOK:2|—|82.4–84.9|2 / 0|24/16/0|4/4|
|r18_relay_patrol|35 (8/1/2)|RELAY:1, ROOK:2|—|48.1–63.5|2 / 0|24/16/0|0/0|
|bastion_lane|11 (0/0/0)|BASTION:1|—|87.6|2 / 1|8/0/0|6/6|
|r18_crossfire|28 (6/1/0)|NEEDLE:1, ROOK:2|—|54.5–80.7|3 / 2|24/16/0|0/0|
|r18_escort_sweep|29 (7/1/0)|ROOK:2, WRAITH:1|—|96.3–97.0|2 / 2|24/10/0|0/0|
|wraith_sweeps|10 (0/0/0)|WRAITH:2|—|64.6–64.9|1 / 0|16/0/0|0/0|
|center_flanks|51 (21/2/0)|ROOK:2, WRAITH:2|—|89.4–89.6|3 / 2|28/8/0|4/4|
|r18_protected_flank|38 (10/1/2)|RELAY:1, ROOK:2|—|55.5–58.2|2 / 0|24/16/0|0/0|
|guarded_dives|56 (21/1/2)|BASTION:1, NEEDLE:2, RELAY:1|—|83.9–84.1|2 / 1|32/16/0|0/0|
|r18_patrol_relief|37 (11/1/0)|ROOK:3|—|55.7–63.2|1 / 0|24/24/0|0/0|
|offset_passes|81 (40/1/0)|BASTION:1, ROOK:2, WRAITH:2|—|89.2–91.0|4 / 1|33/16/0|6/6|
|r18_last_sweep|32 (9/1/0)|ROOK:2, WRAITH:1|—|95.5–96.4|4 / 4|18/3/0|0/0|
|iron_warden|0 (0/0/0)|terminal|—|81.5–81.8|1 / 0|0/0/0|0/0|

### Normal / dead_colony
Seed `00000000000000000000000000004a3a`; source signature `d9d486414c2bf644ced8252cfaa2c20cd3aabaa9e9a9752409d206c541dc939f`; dense overlap increment 0 ticks.

|Wave|q (pair/triple/link)|Roles (actor count)|Existing ordered group|Observed occupancy %|Peak proxy / bolts|Kill / priority-before / linked|Physical offers / collected|
|---|---:|---|---|---:|---:|---:|---:|
|p00_approach|52 (15/2/0)|ROOK:3|—|46.3–48.2|1 / 0|24/24/0|6/0|
|r19_approach_rail|44 (14/2/0)|ROOK:2, WRAITH:1|—|96.3–97.0|3 / 2|24/8/0|0/0|
|r19_approach_patrol|32 (7/1/0)|ROOK:3|—|54.9–59.8|1 / 0|24/24/0|0/0|
|p01_salvage_line_mirror_c26_tail|64 (24/1/2)|RELAY:1, ROOK:3|—|41.2–47.8|1 / 0|32/24/0|6/6|
|r19_salvage_rail|44 (14/2/0)|ROOK:2, WRAITH:1|—|96.3–97.0|3 / 2|24/10/0|0/0|
|r19_salvage_dive|30 (8/1/0)|NEEDLE:1, ROOK:2|—|55.8–59.6|1 / 0|24/24/0|0/0|
|r19_salvage_link|35 (8/1/2)|RELAY:1, ROOK:2|—|34.2–39.4|1 / 0|24/16/0|0/0|
|p02_broken_conveyor|47 (14/1/0)|NEEDLE:3|—|48.1–49.8|1 / 0|24/24/0|4/0|
|r19_conveyor_rail|43 (13/2/0)|ROOK:2, WRAITH:1|—|97.0–97.6|3 / 2|24/10/0|0/0|
|r19_conveyor_flank|29 (7/1/0)|ROOK:2, WRAITH:1|—|95.7–96.2|2 / 2|24/8/0|0/0|
|p03_loading_bay_eastbound_pass|16 (0/0/0)|BASTION:1, WRAITH:1|—|67.7–68.5|2 / 1|16/0/0|0/0|
|r19_loading_rail|47 (16/2/0)|ROOK:2, WRAITH:1|—|95.5–96.4|2 / 2|24/10/0|0/0|
|p04_relay_gantry|83 (34/1/4)|RELAY:1, ROOK:3|—|66.7–69.0|2 / 0|32/24/0|6/4|
|r19_gantry_dive|32 (9/1/0)|NEEDLE:1, ROOK:2|—|52.6–55.9|1 / 0|24/24/0|0/0|
|r19_gantry_rail|44 (14/2/0)|ROOK:2, WRAITH:1|—|90.3–91.5|2 / 2|24/8/0|2/0|
|p05_furnace_approach_mirror_n02_early|34 (11/1/0)|ROOK:1, WRAITH:1|—|68.0–69.2|2 / 0|16/8/0|4/0|
|r19_furnace_rail|47 (16/2/0)|ROOK:2, WRAITH:1|—|95.5–96.4|2 / 2|24/11/0|0/0|
|r19_furnace_flank|32 (9/1/0)|ROOK:2, WRAITH:1|—|95.5–96.4|2 / 2|24/9/0|2/0|
|p06_foundry_sentinel|0 (0/0/0)|terminal|—|68.1–69.1|2 / 2|0/0/0|0/0|

### Normal / crimson_nebula
Seed `00000000000000000000000000004a3b`; source signature `b98588a32463671ec5b3141a93b747cc58375ab7f07e9c61813fdd4c66b2dbdb`; dense overlap increment 0 ticks.

|Wave|q (pair/triple/link)|Roles (actor count)|Existing ordered group|Observed occupancy %|Peak proxy / bolts|Kill / priority-before / linked|Physical offers / collected|
|---|---:|---|---|---:|---:|---:|---:|
|red_inlet|16 (3/0/0)|NEEDLE:2|—|51.6–53.6|2 / 0|16/16/0|2/2|
|r20_1_4|34 (9/1/0)|ROOK:3|—|63.6–70.1|2 / 0|24/24/0|0/0|
|r20_1_3|34 (11/1/0)|ROOK:2, WRAITH:1|—|83.1–84.3|3 / 2|16/8/0|0/0|
|r20_1_1|32 (9/1/0)|NEEDLE:1, ROOK:2|—|45.1–51.0|2 / 0|24/24/0|0/0|
|r20_1_2|28 (6/1/0)|NEEDLE:1, ROOK:2|—|32.5–32.8|1 / 0|24/24/0|0/0|
|split_signal|35 (7/0/0)|NEEDLE:2, ROOK:2|—|38.2–40.0|2 / 0|32/24/0|0/0|
|r20_2_3|35 (8/1/2)|RELAY:1, ROOK:2|—|62.8–65.4|2 / 0|24/16/0|0/0|
|r20_2_4|30 (8/1/0)|NEEDLE:1, ROOK:2|—|34.2–36.7|1 / 0|24/24/0|0/0|
|r20_2_1|34 (11/1/0)|ROOK:2, WRAITH:1|—|70.7–71.5|3 / 2|13/8/0|0/0|
|r20_2_2|32 (9/1/0)|NEEDLE:1, ROOK:2|—|56.6–57.9|2 / 0|24/24/0|0/0|
|escort_blind|23 (4/0/2)|RELAY:1, ROOK:1|—|62.6–64.3|2 / 0|16/8/0|0/0|
|r20_3_1|32 (9/1/0)|NEEDLE:1, ROOK:2|—|53.0–55.0|2 / 0|24/24/0|0/0|
|r20_3_2|28 (6/1/0)|ROOK:2, WRAITH:1|—|80.7–84.2|2 / 2|24/10/0|4/0|
|r20_3_4|34 (11/1/0)|ROOK:2, WRAITH:1|—|81.0–82.6|3 / 2|16/8/0|0/0|
|r20_3_3|30 (8/1/0)|NEEDLE:1, ROOK:2|—|58.6–64.9|1 / 0|24/24/0|2/2|
|crosswind|18 (2/0/0)|ROOK:1, WRAITH:1|—|53.0–53.8|1 / 0|16/0/0|0/0|
|r20_4_4|32 (9/1/0)|ROOK:2, WRAITH:1|—|94.6–96.4|2 / 2|24/8/0|4/0|
|r20_4_3|32 (9/1/0)|NEEDLE:1, ROOK:2|—|53.0–66.7|3 / 2|24/20/0|2/2|
|r20_4_1|34 (11/1/0)|ROOK:2, WRAITH:1|—|81.2–83.9|3 / 2|16/8/0|0/0|
|r20_4_2|38 (10/1/2)|RELAY:1, ROOK:2|—|60.0–64.2|2 / 0|24/16/0|0/0|
|beacon_approach|16 (0/0/0)|BASTION:1, NEEDLE:1|—|51.7–52.4|2 / 1|16/8/0|0/0|
|r20_5_2|33 (10/1/0)|ROOK:2, WRAITH:1|—|80.6–81.4|3 / 2|16/8/0|2/0|
|r20_final_cross|36 (12/1/0)|ROOK:2, WRAITH:1|—|82.6–83.7|3 / 2|15/8/0|0/0|
|r20_5_4|38 (10/1/2)|RELAY:1, ROOK:2|—|43.6–56.0|1 / 0|24/16/0|0/0|
|r20_5_1|32 (9/1/0)|NEEDLE:1, ROOK:2|—|58.2–60.2|2 / 0|24/24/0|0/0|
|veil_frigate|0 (0/0/0)|terminal|—|64.6–66.6|1 / 0|0/0/0|0/0|

### Normal / the_hive
Seed `00000000000000000000000000004a3c`; source signature `9607fae1cfaaa947aa60be7bcaf819ada3e12939179473b79968e52f5300299f`; dense overlap increment 0 ticks.

|Wave|q (pair/triple/link)|Roles (actor count)|Existing ordered group|Observed occupancy %|Peak proxy / bolts|Kill / priority-before / linked|Physical offers / collected|
|---|---:|---|---|---:|---:|---:|---:|
|outer_comb|24 (8/1/2)|TARGET:3|outer_signal → outer_first, outer_second|98.9–99.0|3 / 0|24/0/0|0/0|
|r21_1_4|40 (15/1/2)|ROOK:1, TARGET:3|r21_1_4_leader → r21_1_4_left, r21_1_4_right|71.0–73.5|2 / 0|24/8/0|0/0|
|r21_1_2|37 (15/1/2)|TARGET:3, WRAITH:1|r21_1_2_leader → r21_1_2_left, r21_1_2_right|78.6–93.9|3 / 0|23/0/0|0/0|
|r21_1_3|30 (8/1/0)|NEEDLE:1, ROOK:2|—|48.4–61.6|1 / 0|24/24/0|2/2|
|r21_1_1|40 (15/1/2)|ROOK:1, TARGET:3|r21_1_1_leader → r21_1_1_left, r21_1_1_right|54.5–77.0|3 / 0|21/8/0|0/0|
|split_brood|65 (34/1/4)|TARGET:6|left_signal → left_first, left_second; right_signal → right_first, right_second|46.8–47.5|3 / 0|32/0/0|0/0|
|r21_2_4|37 (15/1/2)|TARGET:3, WRAITH:1|r21_2_4_leader → r21_2_4_left, r21_2_4_right|78.6–92.6|3 / 0|18/0/0|0/0|
|r21_2_1|37 (15/1/2)|TARGET:3, WRAITH:1|r21_2_1_leader → r21_2_1_left, r21_2_1_right|92.5–93.6|3 / 0|24/0/0|2/0|
|r21_2_3|40 (15/1/2)|ROOK:1, TARGET:3|r21_2_3_leader → r21_2_3_left, r21_2_3_right|68.3–74.6|2 / 0|24/8/0|2/2|
|r21_2_2|35 (8/1/2)|RELAY:1, ROOK:2|—|32.6–59.6|2 / 0|24/16/0|0/0|
|feeding_lane|42 (18/1/2)|ROOK:1, TARGET:3|feeding_signal → feeding_first, feeding_second|99.1–99.4|4 / 2|32/0/0|6/4|
|r21_3_1|40 (15/1/2)|ROOK:1, TARGET:3|r21_3_1_leader → r21_3_1_left, r21_3_1_right|49.2–59.8|2 / 0|16/8/0|4/4|
|r21_3_2|37 (15/1/2)|TARGET:3, WRAITH:1|r21_3_2_leader → r21_3_2_left, r21_3_2_right|78.8–93.3|3 / 0|20/0/0|0/0|
|r21_3_3|29 (7/1/0)|ROOK:2, WRAITH:1|—|92.9–94.5|2 / 2|24/8/0|2/0|
|r21_3_4|40 (15/1/2)|ROOK:1, TARGET:3|r21_3_4_leader → r21_3_4_left, r21_3_4_right|50.0–51.8|2 / 0|16/8/0|0/0|
|shedding_chamber|39 (17/1/2)|NEEDLE:1, TARGET:3|shedding_signal → shedding_first, shedding_second|99.0–99.1|4 / 0|32/8/0|0/0|
|r21_4_5|40 (15/1/2)|ROOK:1, TARGET:3|r21_4_5_leader → r21_4_5_left, r21_4_5_right|51.2–80.7|3 / 0|21/8/0|2/2|
|r21_4_4|37 (15/1/2)|TARGET:3, WRAITH:1|r21_4_4_leader → r21_4_4_left, r21_4_4_right|76.2–93.7|3 / 0|20/0/0|0/0|
|r21_4_3|35 (8/1/2)|RELAY:1, ROOK:2|—|58.0–59.9|2 / 0|24/16/0|0/0|
|r21_4_2|40 (15/1/2)|ROOK:1, TARGET:3|r21_4_2_leader → r21_4_2_left, r21_4_2_right|54.1–56.3|3 / 0|16/8/0|0/0|
|r21_4_1|37 (15/1/2)|TARGET:3, WRAITH:1|r21_4_1_leader → r21_4_1_left, r21_4_1_right|78.9–80.2|3 / 0|16/0/0|0/0|
|queens_corridor|65 (31/1/4)|BASTION:1, RELAY:1, TARGET:3|corridor_signal → corridor_first, corridor_second|99.5–99.6|5 / 1|40/0/0|1/1|
|r21_5_2|37 (15/1/2)|TARGET:3, WRAITH:1|r21_5_2_leader → r21_5_2_left, r21_5_2_right|76.1–77.3|2 / 0|16/0/0|0/0|
|r21_5_1|40 (15/1/2)|ROOK:1, TARGET:3|r21_5_1_leader → r21_5_1_left, r21_5_1_right|76.0–77.4|3 / 0|24/8/0|0/0|
|r21_5_5|37 (15/1/2)|TARGET:3, WRAITH:1|r21_5_5_leader → r21_5_5_left, r21_5_5_right|89.3–91.4|2 / 0|24/0/0|0/0|
|r21_5_3|34 (9/1/0)|ROOK:3|—|65.5–70.5|2 / 0|24/24/0|0/0|
|r21_5_4|40 (15/1/2)|ROOK:1, TARGET:3|r21_5_4_leader → r21_5_4_left, r21_5_4_right|55.9–75.6|3 / 0|18/8/0|0/0|
|brood_regent|0 (0/0/0)|terminal|—|67.1–67.7|2 / 2|0/0/0|0/0|

### Normal / event_horizon
Seed `00000000000000000000000000004a3d`; source signature `576491aba64c7e8c28a0f93af8f3822c8045062e769f24187b7f41de9d401a5f`; dense overlap increment 0 ticks.

|Wave|q (pair/triple/link)|Roles (actor count)|Existing ordered group|Observed occupancy %|Peak proxy / bolts|Kill / priority-before / linked|Physical offers / collected|
|---|---:|---|---|---:|---:|---:|---:|
|gate_rim|12 (0/0/0)|terminal|—|94.8|1 / 1|0/0/0|0/0|
|r22_1_1|55 (22/1/2)|ROOK:1, TARGET:2|—|99.7|3 / 1|24/8/0|0/0|
|r22_1_5|29 (7/1/0)|ROOK:2, WRAITH:1|—|81.4–95.1|2 / 2|24/10/0|2/0|
|r22_1_4|55 (22/1/2)|ROOK:1, TARGET:2|—|99.7|3 / 1|24/8/0|0/0|
|r22_1_3|30 (8/1/0)|NEEDLE:1, ROOK:2|—|32.6–53.6|1 / 0|24/24/0|0/0|
|r22_1_2|51 (21/1/2)|TARGET:2, WRAITH:1|—|99.8–99.8|3 / 1|24/0/0|6/0|
|flyby|27 (8/0/0)|ROOK:1|—|94.8|2 / 1|8/8/0|0/0|
|r22_2_5|55 (22/1/2)|ROOK:1, TARGET:2|—|99.7|3 / 1|24/8/0|0/0|
|r22_2_4|51 (21/1/2)|TARGET:2, WRAITH:1|—|99.8–99.8|3 / 1|24/0/0|0/0|
|r22_2_3|44 (14/2/0)|ROOK:2, WRAITH:1|—|97.0|2 / 2|24/8/0|2/0|
|r22_2_1|51 (21/1/2)|TARGET:2, WRAITH:1|—|99.8–99.8|3 / 1|24/0/0|2/0|
|r22_2_2|55 (22/1/2)|ROOK:1, TARGET:2|—|99.7|3 / 1|24/8/0|0/0|
|lagrange_pocket|17 (4/0/0)|ROOK:1|—|91.6–92.4|1 / 1|8/8/0|4/4|
|r22_3_1|55 (22/1/2)|ROOK:1, TARGET:2|—|99.7|3 / 1|24/8/0|4/0|
|r22_3_3|30 (8/1/0)|NEEDLE:1, ROOK:2|—|50.9–56.1|1 / 0|24/24/0|0/0|
|r22_3_5|51 (21/1/2)|TARGET:2, WRAITH:1|—|99.8–99.8|3 / 1|24/0/0|2/0|
|r22_3_4|55 (22/1/2)|ROOK:1, TARGET:2|—|99.7|3 / 1|24/8/0|2/0|
|r22_3_2|51 (21/1/2)|TARGET:2, WRAITH:1|—|99.8–99.8|3 / 1|24/0/0|0/0|
|lens_array|33 (10/1/2)|TARGET:2|—|23.4–24.7|2 / 0|16/16/0|6/6|
|r22_4_1|51 (21/1/2)|TARGET:2, WRAITH:1|—|99.8–99.8|3 / 1|24/0/0|0/0|
|r22_4_2|55 (22/1/2)|ROOK:1, TARGET:2|—|99.7|3 / 1|24/8/0|0/0|
|r22_4_4|51 (21/1/2)|TARGET:2, WRAITH:1|—|99.8–99.8|3 / 1|24/0/0|4/0|
|r22_4_3|44 (14/2/0)|ROOK:2, WRAITH:1|—|97.0|2 / 2|24/8/0|0/0|
|r22_4_5|57 (23/1/2)|ROOK:1, TARGET:2|—|99.7|3 / 1|24/8/0|0/0|
|anchor_bridge|17 (4/0/0)|terminal|—|100.0|2 / 1|0/0/0|0/0|
|r22_5_2|51 (21/1/2)|TARGET:2, WRAITH:1|—|99.8–99.8|3 / 1|24/0/0|0/0|
|r22_5_5|52 (22/1/2)|TARGET:2, WRAITH:1|—|99.8–99.8|3 / 1|24/0/0|0/0|
|r22_5_1|55 (22/1/2)|ROOK:1, TARGET:2|—|99.7|3 / 1|24/8/0|0/0|
|r22_5_4|55 (22/1/2)|ROOK:1, TARGET:2|—|99.7–99.8|3 / 2|24/5/0|6/0|
|r22_5_3|29 (7/1/0)|ROOK:2, WRAITH:1|—|80.5–97.0|2 / 2|24/10/0|0/0|
|gravity_custodian|0 (0/0/0)|terminal|—|68.7–69.2|2 / 1|0/0/0|0/0|

### Normal / final_armada
Seed `00000000000000000000000000004a3e`; source signature `d7513cc830f90cd10c3070b45de55e0b8af982bfda6578778bb5cdd81441e56c`; dense overlap increment 0 ticks.

|Wave|q (pair/triple/link)|Roles (actor count)|Existing ordered group|Observed occupancy %|Peak proxy / bolts|Kill / priority-before / linked|Physical offers / collected|
|---|---:|---|---|---:|---:|---:|---:|
|picket_line|19 (4/0/0)|ROOK:2|—|55.2–56.5|2 / 0|16/8/0|6/0|
|r23_1_7|67 (27/1/2)|REINFORCEMENT_COURIER:1, ROOK:2, SCREEN_GUARD:1, WRAITH:1|—|96.8–97.2|3 / 0|24/8/0|2/2|
|r23_1_5|72 (29/1/2)|REINFORCEMENT_COURIER:1, ROOK:3, SCREEN_GUARD:1|—|93.7–96.1|3 / 2|24/14/0|0/0|
|r23_1_2|35 (8/1/2)|RELAY:1, ROOK:2|—|54.4–60.5|2 / 0|24/16/0|3/3|
|r23_1_4|40 (15/1/2)|ROOK:1, TARGET:3|r23_1_4_leader → r23_1_4_left, r23_1_4_right|70.1–74.9|2 / 0|24/8/0|0/0|
|r23_1_1|72 (29/1/2)|REINFORCEMENT_COURIER:1, ROOK:3, SCREEN_GUARD:1|—|85.5–88.2|2 / 0|24/16/0|0/0|
|r23_1_3|67 (27/1/2)|REINFORCEMENT_COURIER:1, ROOK:2, SCREEN_GUARD:1, WRAITH:1|—|94.6–96.8|2 / 0|24/8/0|0/0|
|r23_1_6|29 (7/1/0)|ROOK:2, WRAITH:1|—|97.0|2 / 2|24/8/0|0/0|
|relay_wall|43 (18/1/2)|BASTION:1, TARGET:3|outer_signal → outer_first, outer_second|99.6|4 / 1|32/0/0|0/0|
|r23_2_4|67 (27/1/2)|REINFORCEMENT_COURIER:1, ROOK:2, SCREEN_GUARD:1, WRAITH:1|—|92.0–94.9|2 / 0|24/8/0|4/0|
|r23_2_1|67 (27/1/2)|REINFORCEMENT_COURIER:1, ROOK:2, SCREEN_GUARD:1, WRAITH:1|—|96.8–97.3|3 / 0|24/8/0|0/0|
|r23_2_7|37 (15/1/2)|TARGET:3, WRAITH:1|r23_2_7_leader → r23_2_7_left, r23_2_7_right|92.9–94.1|3 / 0|24/0/0|4/0|
|r23_2_8|72 (29/1/2)|REINFORCEMENT_COURIER:1, ROOK:3, SCREEN_GUARD:1|—|90.6–94.0|3 / 0|24/16/0|0/0|
|r23_2_2|72 (29/1/2)|REINFORCEMENT_COURIER:1, ROOK:3, SCREEN_GUARD:1|—|91.9–94.0|3 / 0|24/16/0|0/0|
|r23_2_5|44 (14/2/0)|ROOK:2, WRAITH:1|—|90.4–97.0|2 / 2|24/9/0|4/0|
|r23_2_6|72 (29/1/2)|REINFORCEMENT_COURIER:1, ROOK:3, SCREEN_GUARD:1|—|91.9–93.2|3 / 0|24/16/0|0/0|
|r23_2_3|35 (8/1/2)|RELAY:1, ROOK:2|—|42.3–62.9|2 / 0|24/16/0|0/0|
|fleet_gate|31 (7/0/1)|TARGET:1|—|72.2–73.2|2 / 1|8/0/0|0/0|
|r23_3_1|72 (29/1/2)|REINFORCEMENT_COURIER:1, ROOK:3, SCREEN_GUARD:1|—|91.7–92.2|2 / 0|24/16/0|2/2|
|r23_3_3|35 (8/1/2)|RELAY:1, ROOK:2|—|48.1–59.4|2 / 0|24/16/0|0/0|
|r23_3_7|72 (29/1/2)|REINFORCEMENT_COURIER:1, ROOK:3, SCREEN_GUARD:1|—|85.7–88.3|2 / 0|24/16/0|0/0|
|r23_3_4|72 (29/1/2)|REINFORCEMENT_COURIER:1, ROOK:3, SCREEN_GUARD:1|—|91.9–92.4|3 / 0|24/16/0|0/0|
|r23_3_2|67 (27/1/2)|REINFORCEMENT_COURIER:1, ROOK:2, SCREEN_GUARD:1, WRAITH:1|—|96.5–96.8|2 / 0|24/8/0|0/0|
|r23_3_6|67 (27/1/2)|REINFORCEMENT_COURIER:1, ROOK:2, SCREEN_GUARD:1, WRAITH:1|—|97.6–98.0|4 / 2|32/11/0|4/0|
|r23_3_8|67 (27/1/2)|REINFORCEMENT_COURIER:1, ROOK:2, SCREEN_GUARD:1, WRAITH:1|—|94.3–96.6|2 / 0|24/8/0|0/0|
|r23_3_5|37 (15/1/2)|TARGET:3, WRAITH:1|r23_3_5_leader → r23_3_5_left, r23_3_5_right|87.4–89.2|2 / 0|24/0/0|2/0|
|command_bastion|0 (0/0/0)|terminal|—|67.6–68.3|2 / 1|0/0/0|0/0|

### Expert / orbital_defense
Seed `00000000000000000000000000004a9d`; source signature `b844ab673bb70cd55fe6000a5615d6c4989178a378bcebb25f5038131981bc44`; dense overlap increment 0 ticks.

|Wave|q (pair/triple/link)|Roles (actor count)|Existing ordered group|Observed occupancy %|Peak proxy / bolts|Kill / priority-before / linked|Physical offers / collected|
|---|---:|---|---|---:|---:|---:|---:|
|scout_entries|43 (18/1/0)|NEEDLE:4|—|42.9–50.1|2 / 0|32/32/0|2/2|
|r18_entry_patrol|34 (9/1/0)|ROOK:3|—|52.4–59.5|1 / 0|24/24/0|0/0|
|r18_entry_sweep|28 (6/1/0)|ROOK:2, WRAITH:1|—|81.8–86.0|2 / 2|24/10/0|0/0|
|rook_lanes|38 (12/1/0)|NEEDLE:1, ROOK:2|—|21.3–25.3|1 / 0|24/24/0|4/0|
|staggered_dives|28 (8/1/0)|NEEDLE:3|—|18.8–23.0|1 / 0|24/24/0|4/4|
|r18_dive_screen|30 (8/1/0)|NEEDLE:1, ROOK:2|—|56.4–63.7|2 / 0|24/24/0|0/0|
|relay_formation|47 (15/1/4)|RELAY:1, ROOK:2|—|81.6–83.3|2 / 0|24/16/0|0/0|
|r18_relay_patrol|35 (8/1/2)|RELAY:1, ROOK:2|—|38.6–63.3|2 / 0|24/16/0|0/0|
|bastion_lane|11 (0/0/0)|BASTION:1|—|87.6|2 / 1|8/0/0|0/0|
|r18_crossfire|28 (6/1/0)|NEEDLE:1, ROOK:2|—|50.0–72.0|2 / 0|24/24/0|0/0|
|r18_escort_sweep|29 (7/1/0)|ROOK:2, WRAITH:1|—|80.9–86.6|2 / 2|24/10/0|4/0|
|wraith_sweeps|10 (0/0/0)|WRAITH:2|—|64.7–65.3|1 / 0|16/0/0|4/4|
|center_flanks|51 (21/2/0)|ROOK:2, WRAITH:2|—|73.2–88.6|3 / 2|32/10/0|0/0|
|r18_protected_flank|38 (10/1/2)|RELAY:1, ROOK:2|—|47.5–58.7|2 / 0|24/16/0|0/0|
|guarded_dives|56 (21/1/2)|BASTION:1, NEEDLE:2, RELAY:1|—|83.8–84.2|2 / 1|32/16/0|2/2|
|r18_patrol_relief|37 (11/1/0)|ROOK:3|—|55.1–64.6|1 / 0|24/24/0|4/4|
|offset_passes|81 (40/1/0)|BASTION:1, ROOK:2, WRAITH:2|—|84.4–94.6|4 / 2|36/12/0|0/0|
|r18_last_sweep|32 (9/1/0)|ROOK:2, WRAITH:1|—|84.6–96.4|2 / 2|24/10/0|0/0|
|expert_flank_support|36 (12/1/2)|RELAY:1, ROOK:1, WRAITH:1|—|92.8–92.9|2 / 0|24/8/0|0/0|
|expert_commit_escape|25 (4/0/0)|ROOK:1, WRAITH:1|—|94.3|3 / 2|10/0/0|0/0|
|dual_flank_command|0 (0/0/0)|terminal|—|79.2–88.3|2 / 3|0/0/0|0/0|

### Expert / dead_colony
Seed `00000000000000000000000000004a9e`; source signature `b9f56c43c8c97fd0a1b42323ede321ad3d63e7fe3aabf312557e37aa4aadf58c`; dense overlap increment 0 ticks.

|Wave|q (pair/triple/link)|Roles (actor count)|Existing ordered group|Observed occupancy %|Peak proxy / bolts|Kill / priority-before / linked|Physical offers / collected|
|---|---:|---|---|---:|---:|---:|---:|
|p00_approach|52 (15/2/0)|ROOK:3|—|45.5–46.9|1 / 0|24/24/0|0/0|
|r19_approach_patrol|32 (7/1/0)|ROOK:3|—|53.7–61.3|1 / 0|24/24/0|2/2|
|r19_approach_rail|44 (14/2/0)|ROOK:2, WRAITH:1|—|97.0|3 / 2|24/8/0|0/0|
|p01_salvage_line_mirror_c26_tail|64 (24/1/2)|RELAY:1, ROOK:3|—|34.6–42.5|1 / 0|32/24/0|2/2|
|r19_salvage_link|35 (8/1/2)|RELAY:1, ROOK:2|—|33.1–37.5|2 / 0|24/16/0|0/0|
|r19_salvage_rail|44 (14/2/0)|ROOK:2, WRAITH:1|—|88.9–92.1|2 / 2|24/10/0|2/0|
|r19_salvage_dive|30 (8/1/0)|NEEDLE:1, ROOK:2|—|56.7–57.4|1 / 0|24/24/0|0/0|
|p02_broken_conveyor|47 (14/1/0)|NEEDLE:3|—|49.4–50.9|1 / 0|24/24/0|0/0|
|r19_conveyor_rail|43 (13/2/0)|ROOK:2, WRAITH:1|—|97.0–97.6|3 / 2|24/11/0|0/0|
|r19_conveyor_flank|29 (7/1/0)|ROOK:2, WRAITH:1|—|94.8–97.0|2 / 2|24/10/0|0/0|
|p03_loading_bay_eastbound_pass|16 (0/0/0)|BASTION:1, WRAITH:1|—|67.5–68.6|2 / 1|16/0/0|4/0|
|r19_loading_rail|47 (16/2/0)|ROOK:2, WRAITH:1|—|95.5–96.4|3 / 2|24/11/0|0/0|
|p04_relay_gantry|83 (34/1/4)|RELAY:1, ROOK:3|—|53.2–67.9|2 / 0|32/24/0|0/0|
|r19_gantry_rail|44 (14/2/0)|ROOK:2, WRAITH:1|—|96.3–97.0|3 / 2|24/10/0|0/0|
|r19_gantry_dive|32 (9/1/0)|NEEDLE:1, ROOK:2|—|44.1–60.6|1 / 0|24/24/0|0/0|
|p05_furnace_approach_n02_early|34 (11/1/0)|ROOK:1, WRAITH:1|—|69.8–71.0|2 / 0|16/8/0|4/0|
|r19_furnace_flank|32 (9/1/0)|ROOK:2, WRAITH:1|—|95.5–96.4|2 / 2|24/10/0|4/0|
|r19_furnace_rail|47 (16/2/0)|ROOK:2, WRAITH:1|—|96.4|3 / 2|24/8/0|4/0|
|expert_conveyor_priority|40 (13/1/2)|RELAY:1, ROOK:1|—|88.5–93.4|3 / 2|16/2/0|0/0|
|expert_forge_crossing|18 (1/0/0)|WRAITH:2|—|93.5–93.9|2 / 0|16/0/0|0/0|
|foundry_overseer|0 (0/0/0)|terminal|—|64.9–76.1|1 / 0|0/0/0|0/0|

### Expert / crimson_nebula
Seed `00000000000000000000000000004a9f`; source signature `96f67bc4e774072102461b0665440d20a2ca8677f05e99b3c9976a7b0614fa32`; dense overlap increment 0 ticks.

|Wave|q (pair/triple/link)|Roles (actor count)|Existing ordered group|Observed occupancy %|Peak proxy / bolts|Kill / priority-before / linked|Physical offers / collected|
|---|---:|---|---|---:|---:|---:|---:|
|red_inlet|16 (3/0/0)|NEEDLE:2|—|51.1–52.6|2 / 0|16/16/0|0/0|
|r20_1_2|28 (6/1/0)|NEEDLE:1, ROOK:2|—|30.3–38.8|1 / 0|24/24/0|2/2|
|r20_1_3|34 (11/1/0)|ROOK:2, WRAITH:1|—|70.3–73.6|3 / 2|16/8/0|0/0|
|r20_1_1|32 (9/1/0)|NEEDLE:1, ROOK:2|—|44.6–49.8|2 / 0|24/24/0|0/0|
|r20_1_4|34 (9/1/0)|ROOK:3|—|55.9–63.5|1 / 0|24/24/0|2/2|
|split_signal|35 (7/0/0)|NEEDLE:2, ROOK:2|—|38.1–39.7|2 / 0|32/24/0|0/0|
|r20_2_4|30 (8/1/0)|NEEDLE:1, ROOK:2|—|62.3–65.6|2 / 0|24/24/0|0/0|
|r20_2_3|35 (8/1/2)|RELAY:1, ROOK:2|—|41.2–63.9|2 / 0|24/16/0|0/0|
|r20_2_1|34 (11/1/0)|ROOK:2, WRAITH:1|—|82.8–83.9|3 / 2|15/8/0|0/0|
|r20_2_2|32 (9/1/0)|NEEDLE:1, ROOK:2|—|54.9–69.1|3 / 2|24/20/0|2/2|
|escort_blind|23 (4/0/2)|RELAY:1, ROOK:1|—|51.6–63.3|2 / 0|16/8/0|6/0|
|r20_3_2|28 (6/1/0)|ROOK:2, WRAITH:1|—|81.1–95.7|2 / 2|24/11/0|0/0|
|r20_3_4|34 (11/1/0)|ROOK:2, WRAITH:1|—|80.8–82.8|3 / 2|16/8/0|0/0|
|r20_3_3|30 (8/1/0)|NEEDLE:1, ROOK:2|—|40.3–53.4|1 / 0|24/24/0|4/4|
|r20_3_1|32 (9/1/0)|NEEDLE:1, ROOK:2|—|56.2–58.0|2 / 0|24/24/0|0/0|
|crosswind|18 (2/0/0)|ROOK:1, WRAITH:1|—|52.4–54.2|1 / 0|16/0/0|0/0|
|r20_4_1|34 (11/1/0)|ROOK:2, WRAITH:1|—|80.8–81.8|3 / 2|16/8/0|6/0|
|r20_4_2|38 (10/1/2)|RELAY:1, ROOK:2|—|41.8–57.5|2 / 0|24/16/0|0/0|
|r20_4_4|32 (9/1/0)|ROOK:2, WRAITH:1|—|96.4|2 / 2|24/8/0|0/0|
|r20_4_3|32 (9/1/0)|NEEDLE:1, ROOK:2|—|51.2–55.2|2 / 0|24/24/0|0/0|
|beacon_approach|16 (0/0/0)|BASTION:1, NEEDLE:1|—|51.2–52.0|2 / 1|16/8/0|0/0|
|r20_5_4|38 (10/1/2)|RELAY:1, ROOK:2|—|35.9–75.2|2 / 0|24/16/0|0/0|
|r20_5_1|32 (9/1/0)|NEEDLE:1, ROOK:2|—|36.2–54.6|3 / 2|24/20/0|2/2|
|r20_5_2|33 (10/1/0)|ROOK:2, WRAITH:1|—|70.3–80.4|3 / 2|15/8/0|4/0|
|r20_final_cross|36 (12/1/0)|ROOK:2, WRAITH:1|—|82.0–83.7|3 / 2|16/8/0|0/0|
|expert_jammed_reveal|23 (4/0/3)|RELAY:1, ROOK:1|—|54.1–56.1|2 / 0|16/8/0|0/0|
|expert_split_approach|31 (7/1/0)|ROOK:2, WRAITH:1|—|54.5–55.8|1 / 0|16/16/0|0/0|
|veil_marshal|0 (0/0/0)|terminal|—|79.2–85.7|2 / 2|0/0/0|0/0|

### Expert / the_hive
Seed `00000000000000000000000000004aa0`; source signature `ba1c95558e37fc88d892d05020b6cee4b208c8e620e2322fd5fffe5e0da5e0f4`; dense overlap increment 0 ticks.

|Wave|q (pair/triple/link)|Roles (actor count)|Existing ordered group|Observed occupancy %|Peak proxy / bolts|Kill / priority-before / linked|Physical offers / collected|
|---|---:|---|---|---:|---:|---:|---:|
|outer_comb|24 (8/1/2)|TARGET:3|outer_signal → outer_first, outer_second|98.9–99.0|3 / 0|24/0/0|0/0|
|r21_1_3|30 (8/1/0)|NEEDLE:1, ROOK:2|—|57.4–60.7|1 / 0|24/24/0|0/0|
|r21_1_4|40 (15/1/2)|ROOK:1, TARGET:3|r21_1_4_leader → r21_1_4_left, r21_1_4_right|69.6–76.6|2 / 0|24/8/0|6/6|
|r21_1_1|40 (15/1/2)|ROOK:1, TARGET:3|r21_1_1_leader → r21_1_1_left, r21_1_1_right|52.6–74.5|3 / 0|19/8/0|0/0|
|r21_1_2|37 (15/1/2)|TARGET:3, WRAITH:1|r21_1_2_leader → r21_1_2_left, r21_1_2_right|77.7–80.0|3 / 0|16/0/0|0/0|
|split_brood|65 (34/1/4)|TARGET:6|left_signal → left_first, left_second; right_signal → right_first, right_second|79.3–86.5|3 / 0|32/0/0|0/0|
|r21_2_3|40 (15/1/2)|ROOK:1, TARGET:3|r21_2_3_leader → r21_2_3_left, r21_2_3_right|52.1–79.5|3 / 0|17/8/0|2/2|
|r21_2_4|37 (15/1/2)|TARGET:3, WRAITH:1|r21_2_4_leader → r21_2_4_left, r21_2_4_right|89.1–91.0|2 / 0|24/0/0|0/0|
|r21_2_2|35 (8/1/2)|RELAY:1, ROOK:2|—|52.1–58.6|2 / 0|24/16/0|0/0|
|r21_2_1|37 (15/1/2)|TARGET:3, WRAITH:1|r21_2_1_leader → r21_2_1_left, r21_2_1_right|88.3–90.8|2 / 0|24/0/0|0/0|
|feeding_lane|42 (18/1/2)|ROOK:1, TARGET:3|feeding_signal → feeding_first, feeding_second|99.2–99.3|4 / 0|32/8/0|0/0|
|r21_3_1|40 (15/1/2)|ROOK:1, TARGET:3|r21_3_1_leader → r21_3_1_left, r21_3_1_right|52.9–78.0|3 / 0|22/8/0|0/0|
|r21_3_3|29 (7/1/0)|ROOK:2, WRAITH:1|—|96.2–97.0|2 / 2|24/11/0|0/0|
|r21_3_2|37 (15/1/2)|TARGET:3, WRAITH:1|r21_3_2_leader → r21_3_2_left, r21_3_2_right|75.4–78.6|3 / 0|16/0/0|0/0|
|r21_3_4|40 (15/1/2)|ROOK:1, TARGET:3|r21_3_4_leader → r21_3_4_left, r21_3_4_right|74.2–77.3|3 / 0|24/8/0|0/0|
|shedding_chamber|39 (17/1/2)|NEEDLE:1, TARGET:3|shedding_signal → shedding_first, shedding_second|98.9–99.1|4 / 0|32/8/0|4/4|
|r21_4_3|35 (8/1/2)|RELAY:1, ROOK:2|—|47.9–68.2|2 / 0|24/16/0|0/0|
|r21_4_5|40 (15/1/2)|ROOK:1, TARGET:3|r21_4_5_leader → r21_4_5_left, r21_4_5_right|70.1–74.0|2 / 0|24/8/0|0/0|
|r21_4_4|37 (15/1/2)|TARGET:3, WRAITH:1|r21_4_4_leader → r21_4_4_left, r21_4_4_right|78.5–94.0|3 / 0|20/0/0|0/0|
|r21_4_1|37 (15/1/2)|TARGET:3, WRAITH:1|r21_4_1_leader → r21_4_1_left, r21_4_1_right|92.2–93.7|3 / 0|24/0/0|0/0|
|r21_4_2|40 (15/1/2)|ROOK:1, TARGET:3|r21_4_2_leader → r21_4_2_left, r21_4_2_right|73.9–76.3|3 / 0|24/8/0|0/0|
|queens_corridor|65 (31/1/4)|BASTION:1, RELAY:1, TARGET:3|corridor_signal → corridor_first, corridor_second|99.5|5 / 1|40/0/0|6/6|
|r21_5_3|34 (9/1/0)|ROOK:3|—|36.1–50.6|1 / 0|24/24/0|0/0|
|r21_5_5|37 (15/1/2)|TARGET:3, WRAITH:1|r21_5_5_leader → r21_5_5_left, r21_5_5_right|78.4–94.6|3 / 0|22/0/0|0/0|
|r21_5_1|40 (15/1/2)|ROOK:1, TARGET:3|r21_5_1_leader → r21_5_1_left, r21_5_1_right|73.6–76.0|3 / 0|24/8/0|0/0|
|r21_5_2|37 (15/1/2)|TARGET:3, WRAITH:1|r21_5_2_leader → r21_5_2_left, r21_5_2_right|78.5–92.7|3 / 0|20/0/0|2/0|
|r21_5_4|40 (15/1/2)|ROOK:1, TARGET:3|r21_5_4_leader → r21_5_4_left, r21_5_4_right|67.3–69.5|2 / 0|24/8/0|0/0|
|expert_coordinator_withdrawal|42 (18/1/2)|ROOK:1, TARGET:3|x11_withdraw_signal → x11_withdraw_left, x11_withdraw_right|99.2–99.3|2 / 0|24/8/0|0/0|
|expert_staggered_brood|38 (17/1/2)|NEEDLE:1, TARGET:3|x11_stagger_signal → x11_stagger_first, x11_stagger_second|94.0–96.4|3 / 0|16/8/0|0/0|
|hive_sovereign|0 (0/0/0)|terminal|—|67.9–69.6|2 / 4|0/0/0|0/0|

### Expert / event_horizon
Seed `00000000000000000000000000004aa1`; source signature `5f8a1ab7e0d25f52c2a3ffd685bc30b3518af2ca220768e461d78b549ba471b0`; dense overlap increment 0 ticks.

|Wave|q (pair/triple/link)|Roles (actor count)|Existing ordered group|Observed occupancy %|Peak proxy / bolts|Kill / priority-before / linked|Physical offers / collected|
|---|---:|---|---|---:|---:|---:|---:|
|gate_rim|12 (0/0/0)|terminal|—|94.8|1 / 1|0/0/0|0/0|
|r22_1_1|55 (22/1/2)|ROOK:1, TARGET:2|—|99.7|3 / 1|24/8/0|0/0|
|r22_1_4|55 (22/1/2)|ROOK:1, TARGET:2|—|99.7|3 / 1|24/8/0|2/0|
|r22_1_5|29 (7/1/0)|ROOK:2, WRAITH:1|—|93.8–96.2|2 / 2|24/9/0|2/0|
|r22_1_2|51 (21/1/2)|TARGET:2, WRAITH:1|—|99.8–99.8|3 / 1|24/0/0|4/0|
|r22_1_3|30 (8/1/0)|NEEDLE:1, ROOK:2|—|47.8–50.5|1 / 0|24/24/0|0/0|
|flyby|27 (8/0/0)|ROOK:1|—|94.8|2 / 1|8/8/0|0/0|
|r22_2_3|44 (14/2/0)|ROOK:2, WRAITH:1|—|96.2–97.0|2 / 2|24/10/0|0/0|
|r22_2_5|55 (22/1/2)|ROOK:1, TARGET:2|—|99.7–99.8|3 / 2|24/7/0|2/0|
|r22_2_4|51 (21/1/2)|TARGET:2, WRAITH:1|—|99.8–99.8|3 / 1|24/0/0|0/0|
|r22_2_1|51 (21/1/2)|TARGET:2, WRAITH:1|—|99.8–99.8|3 / 1|24/0/0|0/0|
|r22_2_2|55 (22/1/2)|ROOK:1, TARGET:2|—|99.7|3 / 1|24/8/0|2/0|
|lagrange_pocket|17 (4/0/0)|ROOK:1|—|73.3–99.1|2 / 1|8/8/0|2/2|
|r22_3_2|51 (21/1/2)|TARGET:2, WRAITH:1|—|99.8–99.8|3 / 1|24/0/0|0/0|
|r22_3_3|30 (8/1/0)|NEEDLE:1, ROOK:2|—|46.7–54.8|1 / 0|24/24/0|0/0|
|r22_3_1|55 (22/1/2)|ROOK:1, TARGET:2|—|99.7|3 / 1|24/8/0|0/0|
|r22_3_5|51 (21/1/2)|TARGET:2, WRAITH:1|—|99.8–99.8|3 / 1|24/0/0|0/0|
|r22_3_4|55 (22/1/2)|ROOK:1, TARGET:2|—|99.7|3 / 1|24/8/0|0/0|
|lens_array|33 (10/1/2)|TARGET:2|—|15.5–16.6|1 / 0|16/16/0|4/4|
|r22_4_5|57 (23/1/2)|ROOK:1, TARGET:2|—|99.7|3 / 1|24/8/0|0/0|
|r22_4_2|55 (22/1/2)|ROOK:1, TARGET:2|—|99.7|3 / 1|24/8/0|0/0|
|r22_4_3|44 (14/2/0)|ROOK:2, WRAITH:1|—|96.2–97.0|2 / 2|24/9/0|0/0|
|r22_4_1|51 (21/1/2)|TARGET:2, WRAITH:1|—|99.8–99.8|3 / 1|24/0/0|4/0|
|r22_4_4|51 (21/1/2)|TARGET:2, WRAITH:1|—|99.8|3 / 1|24/0/0|0/0|
|anchor_bridge|17 (4/0/0)|terminal|—|100.0|2 / 1|0/0/0|0/0|
|r22_5_3|29 (7/1/0)|ROOK:2, WRAITH:1|—|93.2–95.3|2 / 2|24/10/0|0/0|
|r22_5_2|51 (21/1/2)|TARGET:2, WRAITH:1|—|99.8–99.8|3 / 1|24/0/0|2/0|
|r22_5_1|55 (22/1/2)|ROOK:1, TARGET:2|—|99.7|3 / 1|24/8/0|0/0|
|r22_5_4|55 (22/1/2)|ROOK:1, TARGET:2|—|99.7|3 / 1|24/8/0|0/0|
|r22_5_5|52 (22/1/2)|TARGET:2, WRAITH:1|—|99.8–99.8|3 / 1|24/0/0|0/0|
|expert_flank_curve_support|43 (18/1/1)|ROOK:1, TARGET:1|—|81.0–85.2|2 / 1|16/8/0|0/0|
|expert_announced_band_shift|25 (7/1/0)|TARGET:1|—|94.6|2 / 1|8/0/0|6/6|
|horizon_warden|0 (0/0/0)|terminal|—|73.0–84.3|2 / 2|0/0/0|0/0|

### Expert / final_armada
Seed `00000000000000000000000000004aa2`; source signature `54343b8a8e007dac41eb3c80bf1fffa5c4845f36d2b954da6628df4a62932718`; dense overlap increment 0 ticks.

|Wave|q (pair/triple/link)|Roles (actor count)|Existing ordered group|Observed occupancy %|Peak proxy / bolts|Kill / priority-before / linked|Physical offers / collected|
|---|---:|---|---|---:|---:|---:|---:|
|picket_line|19 (4/0/0)|ROOK:2|—|54.2–55.9|2 / 0|16/8/0|4/0|
|r23_1_3|67 (27/1/2)|REINFORCEMENT_COURIER:1, ROOK:2, SCREEN_GUARD:1, WRAITH:1|—|96.8–97.3|3 / 0|24/8/0|0/0|
|r23_1_4|40 (15/1/2)|ROOK:1, TARGET:3|r23_1_4_leader → r23_1_4_left, r23_1_4_right|67.1–75.4|2 / 0|24/8/0|2/2|
|r23_1_5|72 (29/1/2)|REINFORCEMENT_COURIER:1, ROOK:3, SCREEN_GUARD:1|—|85.5–94.0|3 / 0|24/16/0|0/0|
|r23_1_6|29 (7/1/0)|ROOK:2, WRAITH:1|—|92.3–97.0|2 / 2|24/9/0|4/0|
|r23_1_2|35 (8/1/2)|RELAY:1, ROOK:2|—|33.0–53.9|2 / 0|24/16/0|0/0|
|r23_1_1|72 (29/1/2)|REINFORCEMENT_COURIER:1, ROOK:3, SCREEN_GUARD:1|—|93.3–94.0|3 / 0|24/16/0|4/4|
|r23_1_7|67 (27/1/2)|REINFORCEMENT_COURIER:1, ROOK:2, SCREEN_GUARD:1, WRAITH:1|—|96.8–97.2|3 / 0|24/8/0|0/0|
|relay_wall|43 (18/1/2)|BASTION:1, TARGET:3|outer_signal → outer_first, outer_second|99.6|4 / 1|32/0/0|0/0|
|r23_2_4|67 (27/1/2)|REINFORCEMENT_COURIER:1, ROOK:2, SCREEN_GUARD:1, WRAITH:1|—|93.4–96.9|2 / 0|24/8/0|0/0|
|r23_2_2|72 (29/1/2)|REINFORCEMENT_COURIER:1, ROOK:3, SCREEN_GUARD:1|—|93.3–94.1|3 / 0|24/16/0|0/0|
|r23_2_5|44 (14/2/0)|ROOK:2, WRAITH:1|—|96.2–97.0|3 / 2|24/9/0|0/0|
|r23_2_3|35 (8/1/2)|RELAY:1, ROOK:2|—|39.7–59.9|2 / 0|24/16/0|0/0|
|r23_2_8|72 (29/1/2)|REINFORCEMENT_COURIER:1, ROOK:3, SCREEN_GUARD:1|—|84.1–86.7|2 / 0|24/16/0|0/0|
|r23_2_7|37 (15/1/2)|TARGET:3, WRAITH:1|r23_2_7_leader → r23_2_7_left, r23_2_7_right|76.6–92.5|3 / 0|20/0/0|0/0|
|r23_2_1|67 (27/1/2)|REINFORCEMENT_COURIER:1, ROOK:2, SCREEN_GUARD:1, WRAITH:1|—|97.6–98.0|4 / 2|32/12/0|0/0|
|r23_2_6|72 (29/1/2)|REINFORCEMENT_COURIER:1, ROOK:3, SCREEN_GUARD:1|—|91.9–94.0|3 / 0|24/16/0|4/0|
|fleet_gate|31 (7/0/1)|TARGET:1|—|72.1–73.2|2 / 1|8/0/0|0/0|
|r23_3_4|72 (29/1/2)|REINFORCEMENT_COURIER:1, ROOK:3, SCREEN_GUARD:1|—|91.7–93.0|2 / 0|24/16/0|0/0|
|r23_3_8|67 (27/1/2)|REINFORCEMENT_COURIER:1, ROOK:2, SCREEN_GUARD:1, WRAITH:1|—|95.4–98.0|4 / 2|26/8/0|0/0|
|r23_3_3|35 (8/1/2)|RELAY:1, ROOK:2|—|36.7–53.5|2 / 0|24/16/0|0/0|
|r23_3_5|37 (15/1/2)|TARGET:3, WRAITH:1|r23_3_5_leader → r23_3_5_left, r23_3_5_right|78.5–93.8|3 / 0|21/0/0|0/0|
|r23_3_2|67 (27/1/2)|REINFORCEMENT_COURIER:1, ROOK:2, SCREEN_GUARD:1, WRAITH:1|—|97.6–98.0|4 / 2|32/11/0|0/0|
|r23_3_7|72 (29/1/2)|REINFORCEMENT_COURIER:1, ROOK:3, SCREEN_GUARD:1|—|91.9–93.5|3 / 0|24/16/0|4/0|
|r23_3_6|67 (27/1/2)|REINFORCEMENT_COURIER:1, ROOK:2, SCREEN_GUARD:1, WRAITH:1|—|96.8–98.0|4 / 2|26/9/0|0/0|
|r23_3_1|72 (29/1/2)|REINFORCEMENT_COURIER:1, ROOK:3, SCREEN_GUARD:1|—|91.9–94.0|3 / 0|24/16/0|2/2|
|expert_priority_escort|52 (18/1/0)|REINFORCEMENT_COURIER:1, ROOK:2, SCREEN_GUARD:1|—|98.8–99.2|2 / 0|16/8/0|6/6|
|expert_alternating_pivot|35 (11/1/0)|BASTION:2|—|99.7|4 / 1|16/0/0|0/0|
|armada_admiral|0 (0/0/0)|terminal|—|69.7–82.4|2 / 4|0/0/0|0/0|

### Bullet Hell / orbital_defense
Seed `00000000000000000000000000004b01`; source signature `3e08080a18589b9d577e5405461de306a680c9bab5b95bcd7630b9e580c2cc74`; dense overlap increment 777 ticks.

|Wave|q (pair/triple/link)|Roles (actor count)|Existing ordered group|Observed occupancy %|Peak proxy / bolts|Kill / priority-before / linked|Physical offers / collected|
|---|---:|---|---|---:|---:|---:|---:|
|scout_entries|43 (18/1/0)|NEEDLE:4|—|43.2–50.5|2 / 0|32/32/0|8/4|
|r18_entry_sweep|44 (14/1/0)|ROOK:3, WRAITH:1|—|97.0–97.6|3 / 2|24/9/0|0/0|
|r18_entry_patrol|51 (18/1/0)|ROOK:4|—|62.8–95.5|2 / 2|32/30/0|0/0|
|rook_lanes|38 (12/1/0)|NEEDLE:1, ROOK:2|—|23.7–31.2|1 / 0|24/24/0|6/6|
|staggered_dives|28 (8/1/0)|NEEDLE:3|—|20.4–23.9|1 / 0|24/24/0|0/0|
|r18_dive_screen|46 (16/1/0)|NEEDLE:1, ROOK:3|—|72.0–95.8|2 / 0|28/28/0|4/4|
|relay_formation|47 (15/1/4)|RELAY:1, ROOK:2|—|60.6–83.7|2 / 0|24/16/0|0/0|
|r18_relay_patrol|53 (18/1/2)|RELAY:1, ROOK:3|—|66.8–95.1|3 / 2|32/18/0|0/0|
|bastion_lane|11 (0/0/0)|BASTION:1|—|87.6|2 / 1|8/0/0|0/0|
|r18_crossfire|44 (14/1/0)|NEEDLE:1, ROOK:3|—|92.3–92.6|3 / 2|25/23/0|0/0|
|r18_escort_sweep|45 (15/1/0)|ROOK:3, WRAITH:1|—|96.3–97.0|3 / 2|24/10/0|2/0|
|wraith_sweeps|10 (0/0/0)|WRAITH:2|—|64.5–66.1|1 / 0|16/0/0|6/6|
|center_flanks|51 (21/2/0)|ROOK:2, WRAITH:2|—|89.5–89.7|3 / 2|29/8/0|4/4|
|r18_protected_flank|57 (21/1/2)|RELAY:1, ROOK:3|—|86.0–94.1|3 / 2|32/17/0|0/0|
|guarded_dives|56 (21/1/2)|BASTION:1, NEEDLE:2, RELAY:1|—|83.7–84.1|2 / 1|32/16/0|0/0|
|r18_patrol_relief|56 (22/1/0)|ROOK:4|—|78.0–82.5|2 / 0|32/32/0|0/0|
|offset_passes|81 (40/1/0)|BASTION:1, ROOK:2, WRAITH:2|—|86.8–91.2|4 / 1|33/16/0|4/4|
|r18_last_sweep|51 (20/1/0)|ROOK:3, WRAITH:1|—|95.5–96.4|5 / 4|20/5/0|0/0|
|iron_warden|0 (0/0/0)|terminal|—|81.5–81.8|1 / 0|0/0/0|0/0|

### Bullet Hell / dead_colony
Seed `00000000000000000000000000004b02`; source signature `2b8dfbaeb4f7340ce4a4529a1d8c2173f2535fb73546d7b1330dbe53a4006044`; dense overlap increment 1041 ticks.

|Wave|q (pair/triple/link)|Roles (actor count)|Existing ordered group|Observed occupancy %|Peak proxy / bolts|Kill / priority-before / linked|Physical offers / collected|
|---|---:|---|---|---:|---:|---:|---:|
|p00_approach|52 (15/2/0)|ROOK:3|—|46.3–48.2|1 / 0|24/24/0|4/2|
|r19_approach_patrol|48 (15/1/0)|ROOK:4|—|76.0–83.3|2 / 0|32/32/0|0/0|
|r19_approach_rail|63 (26/1/0)|ROOK:3, WRAITH:1|—|91.9–92.3|4 / 2|24/8/0|2/0|
|p01_salvage_line_mirror_c26_tail|64 (24/1/2)|RELAY:1, ROOK:3|—|36.0–43.9|1 / 0|32/24/0|4/4|
|r19_salvage_link|53 (18/1/2)|RELAY:1, ROOK:3|—|60.4–85.6|3 / 0|32/24/0|0/0|
|r19_salvage_dive|46 (16/1/0)|NEEDLE:1, ROOK:3|—|76.9–81.8|3 / 0|32/24/0|0/0|
|r19_salvage_rail|63 (26/1/0)|ROOK:3, WRAITH:1|—|97.0|5 / 4|23/7/0|0/0|
|p02_broken_conveyor|47 (14/1/0)|NEEDLE:3|—|48.0–49.8|1 / 0|24/24/0|6/0|
|r19_conveyor_flank|45 (15/1/0)|ROOK:3, WRAITH:1|—|96.3–97.0|3 / 2|26/11/0|0/0|
|r19_conveyor_rail|62 (25/1/0)|ROOK:3, WRAITH:1|—|97.0–97.6|4 / 2|24/10/0|2/0|
|p03_loading_bay|16 (0/0/0)|BASTION:1, WRAITH:1|—|67.7–68.6|2 / 1|16/0/0|0/0|
|r19_loading_rail|69 (31/1/0)|ROOK:3, WRAITH:1|—|95.5–96.4|4 / 2|24/9/0|2/0|
|p04_relay_gantry|83 (34/1/4)|RELAY:1, ROOK:3|—|55.4–70.0|2 / 0|32/24/0|2/2|
|r19_gantry_dive|51 (20/1/0)|NEEDLE:1, ROOK:3|—|72.7–74.8|2 / 0|32/24/0|0/0|
|r19_gantry_rail|63 (26/1/0)|ROOK:3, WRAITH:1|—|91.5–92.9|4 / 2|24/8/0|0/0|
|p05_furnace_approach_rook_east_n02_early|34 (11/1/0)|ROOK:1, WRAITH:1|—|67.9–69.0|2 / 0|16/8/0|0/0|
|r19_furnace_rail|69 (31/1/0)|ROOK:3, WRAITH:1|—|94.4–96.4|5 / 4|16/1/0|0/0|
|r19_furnace_flank|51 (20/1/0)|ROOK:3, WRAITH:1|—|89.4–96.2|4 / 2|24/9/0|0/0|
|p06_foundry_sentinel|0 (0/0/0)|terminal|—|68.1–69.1|2 / 2|0/0/0|0/0|

### Bullet Hell / crimson_nebula
Seed `00000000000000000000000000004b03`; source signature `176c8accb0f92a0ae733e0efe5b08fb3268f1714efd551530fead04429012f0f`; dense overlap increment 1705 ticks.

|Wave|q (pair/triple/link)|Roles (actor count)|Existing ordered group|Observed occupancy %|Peak proxy / bolts|Kill / priority-before / linked|Physical offers / collected|
|---|---:|---|---|---:|---:|---:|---:|
|red_inlet|16 (3/0/0)|NEEDLE:2|—|51.6–53.6|2 / 0|16/16/0|2/2|
|r20_1_4|51 (18/1/0)|ROOK:4|—|82.2–92.9|3 / 2|30/30/0|0/0|
|r20_1_1|49 (18/1/0)|NEEDLE:1, ROOK:3|—|50.5–56.6|2 / 0|32/32/0|0/0|
|r20_1_3|52 (21/1/0)|ROOK:3, WRAITH:1|—|80.8–82.2|3 / 2|24/16/0|0/0|
|r20_1_2|44 (14/1/0)|NEEDLE:1, ROOK:3|—|70.1–74.4|2 / 0|32/32/0|0/0|
|split_signal|35 (7/0/0)|NEEDLE:2, ROOK:2|—|37.3–40.0|2 / 0|32/24/0|0/0|
|r20_2_3|53 (18/1/2)|RELAY:1, ROOK:3|—|28.0–34.3|1 / 0|32/24/0|0/0|
|r20_2_2|48 (17/1/0)|NEEDLE:1, ROOK:3|—|97.0–97.1|3 / 2|32/24/0|0/0|
|r20_2_4|46 (16/1/0)|NEEDLE:1, ROOK:3|—|77.2–81.1|3 / 0|32/24/0|0/0|
|r20_2_1|52 (21/1/0)|ROOK:3, WRAITH:1|—|81.2–82.0|3 / 2|24/16/0|0/0|
|escort_blind|23 (4/0/2)|RELAY:1, ROOK:1|—|51.2–63.2|2 / 0|16/8/0|0/0|
|r20_3_3|46 (16/1/0)|NEEDLE:1, ROOK:3|—|75.8–79.1|3 / 0|32/24/0|4/4|
|r20_3_1|49 (18/1/0)|NEEDLE:1, ROOK:3|—|53.8–69.5|3 / 2|32/29/0|2/2|
|r20_3_2|44 (14/1/0)|ROOK:3, WRAITH:1|—|97.0–97.6|3 / 2|24/9/0|0/0|
|r20_3_4|52 (21/1/0)|ROOK:3, WRAITH:1|—|86.4–90.9|3 / 2|24/16/0|0/0|
|crosswind|18 (2/0/0)|ROOK:1, WRAITH:1|—|52.6–53.6|1 / 0|16/0/0|0/0|
|r20_4_1|52 (21/1/0)|ROOK:3, WRAITH:1|—|90.3–92.6|3 / 2|23/16/0|0/0|
|r20_4_4|51 (20/1/0)|ROOK:3, WRAITH:1|—|88.9–93.3|4 / 2|24/9/0|0/0|
|r20_4_3|49 (18/1/0)|NEEDLE:1, ROOK:3|—|63.1–72.3|2 / 0|32/32/0|0/0|
|r20_4_2|57 (21/1/2)|RELAY:1, ROOK:3|—|59.4–84.8|3 / 0|32/24/0|0/0|
|beacon_approach|16 (0/0/0)|BASTION:1, NEEDLE:1|—|51.5–52.2|2 / 1|16/8/0|6/6|
|r20_final_cross|56 (24/1/0)|ROOK:3, WRAITH:1|—|94.6–96.5|3 / 2|24/16/0|0/0|
|r20_5_2|49 (18/1/0)|ROOK:3, WRAITH:1|—|98.3|3 / 2|24/8/0|0/0|
|r20_5_4|57 (21/1/2)|RELAY:1, ROOK:3|—|71.3–76.2|2 / 0|32/24/0|0/0|
|r20_5_1|49 (18/1/0)|NEEDLE:1, ROOK:3|—|54.1–56.2|2 / 0|32/32/0|0/0|
|veil_frigate|0 (0/0/0)|terminal|—|64.9–65.9|1 / 0|0/0/0|0/0|

### Bullet Hell / the_hive
Seed `00000000000000000000000000004b04`; source signature `43a3bab872eafc6b5e62ade7b856d36b99b2d413d2b97bfca12cf689af7ad930`; dense overlap increment 1927 ticks.

|Wave|q (pair/triple/link)|Roles (actor count)|Existing ordered group|Observed occupancy %|Peak proxy / bolts|Kill / priority-before / linked|Physical offers / collected|
|---|---:|---|---|---:|---:|---:|---:|
|outer_comb|24 (8/1/2)|TARGET:3|outer_signal → outer_first, outer_second|98.9–99.0|3 / 0|24/0/0|0/0|
|r21_1_4|60 (27/1/2)|ROOK:2, TARGET:3|r21_1_4_leader → r21_1_4_left, r21_1_4_right|75.4–78.0|3 / 0|32/16/0|0/0|
|r21_1_1|60 (27/1/2)|ROOK:2, TARGET:3|r21_1_1_leader → r21_1_1_left, r21_1_1_right|53.6–81.2|4 / 0|30/16/0|2/2|
|r21_1_2|57 (27/1/2)|ROOK:1, TARGET:3, WRAITH:1|r21_1_2_leader → r21_1_2_left, r21_1_2_right|75.5–93.5|3 / 0|30/8/0|0/0|
|r21_1_3|46 (16/1/0)|NEEDLE:1, ROOK:3|—|59.8–83.1|3 / 0|32/26/0|0/0|
|split_brood|65 (34/1/4)|TARGET:6|left_signal → left_first, left_second; right_signal → right_first, right_second|47.3–52.1|3 / 0|32/0/0|0/0|
|r21_2_4|57 (27/1/2)|ROOK:1, TARGET:3, WRAITH:1|r21_2_4_leader → r21_2_4_left, r21_2_4_right|76.8–95.8|4 / 0|26/8/0|0/0|
|r21_2_3|60 (27/1/2)|ROOK:2, TARGET:3|r21_2_3_leader → r21_2_3_left, r21_2_3_right|76.0–81.7|3 / 0|32/16/0|2/2|
|r21_2_1|57 (27/1/2)|ROOK:1, TARGET:3, WRAITH:1|r21_2_1_leader → r21_2_1_left, r21_2_1_right|93.1–94.5|3 / 0|32/8/0|0/0|
|r21_2_2|53 (18/1/2)|RELAY:1, ROOK:3|—|55.5–74.6|3 / 0|32/24/0|0/0|
|feeding_lane|42 (18/1/2)|ROOK:1, TARGET:3|feeding_signal → feeding_first, feeding_second|99.1–99.2|4 / 0|32/8/0|0/0|
|r21_3_4|60 (27/1/2)|ROOK:2, TARGET:3|r21_3_4_leader → r21_3_4_left, r21_3_4_right|54.9–80.4|4 / 0|30/16/0|0/0|
|r21_3_2|57 (27/1/2)|ROOK:1, TARGET:3, WRAITH:1|r21_3_2_leader → r21_3_2_left, r21_3_2_right|78.9–95.3|4 / 0|27/8/0|2/0|
|r21_3_1|60 (27/1/2)|ROOK:2, TARGET:3|r21_3_1_leader → r21_3_1_left, r21_3_1_right|74.6–78.8|3 / 0|32/16/0|0/0|
|r21_3_3|45 (15/1/0)|ROOK:3, WRAITH:1|—|96.3–97.0|3 / 2|24/8/0|0/0|
|shedding_chamber|39 (17/1/2)|NEEDLE:1, TARGET:3|shedding_signal → shedding_first, shedding_second|98.6–98.7|4 / 0|32/8/0|0/0|
|r21_4_3|53 (18/1/2)|RELAY:1, ROOK:3|—|94.7–94.7|3 / 2|32/16/0|0/0|
|r21_4_1|57 (27/1/2)|ROOK:1, TARGET:3, WRAITH:1|r21_4_1_leader → r21_4_1_left, r21_4_1_right|92.2–93.5|3 / 0|32/8/0|0/0|
|r21_4_4|57 (27/1/2)|ROOK:1, TARGET:3, WRAITH:1|r21_4_4_leader → r21_4_4_left, r21_4_4_right|99.8–99.8|4 / 2|24/0/0|0/0|
|r21_4_2|60 (27/1/2)|ROOK:2, TARGET:3|r21_4_2_leader → r21_4_2_left, r21_4_2_right|99.7–99.7|4 / 2|24/8/0|0/0|
|r21_4_5|60 (27/1/2)|ROOK:2, TARGET:3|r21_4_5_leader → r21_4_5_left, r21_4_5_right|74.1–79.6|3 / 0|32/16/0|0/0|
|queens_corridor|65 (31/1/4)|BASTION:1, RELAY:1, TARGET:3|corridor_signal → corridor_first, corridor_second|99.5|5 / 1|40/0/0|0/0|
|r21_5_4|60 (27/1/2)|ROOK:2, TARGET:3|r21_5_4_leader → r21_5_4_left, r21_5_4_right|52.7–77.6|4 / 0|28/16/0|0/0|
|r21_5_2|57 (27/1/2)|ROOK:1, TARGET:3, WRAITH:1|r21_5_2_leader → r21_5_2_left, r21_5_2_right|90.7–95.1|3 / 0|32/8/0|0/0|
|r21_5_1|60 (27/1/2)|ROOK:2, TARGET:3|r21_5_1_leader → r21_5_1_left, r21_5_1_right|75.2–79.4|3 / 0|32/16/0|0/0|
|r21_5_5|57 (27/1/2)|ROOK:1, TARGET:3, WRAITH:1|r21_5_5_leader → r21_5_5_left, r21_5_5_right|91.3–94.1|3 / 0|32/8/0|0/0|
|r21_5_3|51 (18/1/0)|ROOK:4|—|84.1–95.4|3 / 2|32/27/0|0/0|
|brood_regent|0 (0/0/0)|terminal|—|67.1–67.8|2 / 2|0/0/0|0/0|

### Bullet Hell / event_horizon
Seed `00000000000000000000000000004b05`; source signature `d3d2e7a4d00d6ede0244356e3cdfe95b79d5e5e18b70ce624c4d0370e23a4d61`; dense overlap increment 1981 ticks.

|Wave|q (pair/triple/link)|Roles (actor count)|Existing ordered group|Observed occupancy %|Peak proxy / bolts|Kill / priority-before / linked|Physical offers / collected|
|---|---:|---|---|---:|---:|---:|---:|
|gate_rim|12 (0/0/0)|terminal|—|94.8|1 / 1|0/0/0|0/0|
|r22_1_1|77 (36/1/2)|ROOK:2, TARGET:2|—|99.8|4 / 2|32/8/0|4/0|
|r22_1_3|46 (16/1/0)|NEEDLE:1, ROOK:3|—|75.9–78.3|2 / 0|32/24/0|0/0|
|r22_1_2|72 (34/1/2)|ROOK:1, TARGET:2, WRAITH:1|—|99.8–99.8|4 / 2|24/0/0|4/0|
|r22_1_4|77 (36/1/2)|ROOK:2, TARGET:2|—|99.8|4 / 2|32/8/0|0/0|
|r22_1_5|45 (15/1/0)|ROOK:3, WRAITH:1|—|96.3–97.0|3 / 2|26/11/0|4/0|
|flyby|27 (8/0/0)|ROOK:1|—|94.8|2 / 1|8/8/0|2/2|
|r22_2_5|77 (36/1/2)|ROOK:2, TARGET:2|—|99.8|4 / 2|32/8/0|2/0|
|r22_2_1|72 (34/1/2)|ROOK:1, TARGET:2, WRAITH:1|—|99.8–99.8|4 / 2|24/0/0|0/0|
|r22_2_4|72 (34/1/2)|ROOK:1, TARGET:2, WRAITH:1|—|99.8–99.8|4 / 2|24/0/0|0/0|
|r22_2_3|63 (26/1/0)|ROOK:3, WRAITH:1|—|96.3–97.0|5 / 4|16/0/0|0/0|
|r22_2_2|77 (36/1/2)|ROOK:2, TARGET:2|—|99.8|4 / 2|32/8/0|0/0|
|lagrange_pocket|17 (4/0/0)|ROOK:1|—|91.6–93.3|1 / 1|8/8/0|0/0|
|r22_3_4|77 (36/1/2)|ROOK:2, TARGET:2|—|99.8|4 / 2|32/8/0|0/0|
|r22_3_3|46 (16/1/0)|NEEDLE:1, ROOK:3|—|73.2–80.4|2 / 0|32/26/0|2/2|
|r22_3_5|72 (34/1/2)|ROOK:1, TARGET:2, WRAITH:1|—|99.8–99.8|4 / 2|24/0/0|0/0|
|r22_3_1|77 (36/1/2)|ROOK:2, TARGET:2|—|99.8|4 / 2|32/8/0|0/0|
|r22_3_2|72 (34/1/2)|ROOK:1, TARGET:2, WRAITH:1|—|99.8–99.8|4 / 2|24/0/0|4/0|
|lens_array|33 (10/1/2)|TARGET:2|—|23.9–25.2|2 / 0|16/16/0|6/6|
|r22_4_3|63 (26/1/0)|ROOK:3, WRAITH:1|—|96.3–97.0|4 / 2|24/10/0|2/0|
|r22_4_4|72 (34/1/2)|ROOK:1, TARGET:2, WRAITH:1|—|99.8–99.8|4 / 2|24/0/0|0/0|
|r22_4_1|72 (34/1/2)|ROOK:1, TARGET:2, WRAITH:1|—|99.8–99.8|4 / 2|24/0/0|0/0|
|r22_4_2|77 (36/1/2)|ROOK:2, TARGET:2|—|99.8|4 / 2|32/8/0|0/0|
|r22_4_5|81 (39/1/2)|ROOK:2, TARGET:2|—|99.8|4 / 2|32/8/0|2/0|
|anchor_bridge|17 (4/0/0)|terminal|—|100.0|2 / 1|0/0/0|0/0|
|r22_5_5|74 (36/1/2)|ROOK:1, TARGET:2, WRAITH:1|—|99.8–99.8|4 / 2|24/0/0|0/0|
|r22_5_4|77 (36/1/2)|ROOK:2, TARGET:2|—|99.8|4 / 2|32/8/0|2/0|
|r22_5_2|72 (34/1/2)|ROOK:1, TARGET:2, WRAITH:1|—|99.8–99.8|4 / 2|24/0/0|0/0|
|r22_5_3|45 (15/1/0)|ROOK:3, WRAITH:1|—|92.6–97.0|2 / 2|32/16/0|0/0|
|r22_5_1|77 (36/1/2)|ROOK:2, TARGET:2|—|99.8|4 / 2|32/8/0|0/0|
|gravity_custodian|0 (0/0/0)|terminal|—|68.7–69.2|2 / 1|0/0/0|0/0|

### Bullet Hell / final_armada
Seed `00000000000000000000000000004b06`; source signature `e44a31cfab8bff8bed2c0198ae207818cfd94aa6de3aaa97b3929e9684d7e422`; dense overlap increment 1638 ticks.

|Wave|q (pair/triple/link)|Roles (actor count)|Existing ordered group|Observed occupancy %|Peak proxy / bolts|Kill / priority-before / linked|Physical offers / collected|
|---|---:|---|---|---:|---:|---:|---:|
|picket_line|19 (4/0/0)|ROOK:2|—|54.5–55.2|2 / 0|16/8/0|6/6|
|r23_1_5|72 (29/1/2)|REINFORCEMENT_COURIER:1, ROOK:3, SCREEN_GUARD:1|—|93.6–96.1|3 / 2|24/9/0|0/0|
|r23_1_6|45 (15/1/0)|ROOK:3, WRAITH:1|—|96.3–97.0|3 / 2|26/14/0|0/0|
|r23_1_3|91 (43/1/2)|REINFORCEMENT_COURIER:1, ROOK:3, SCREEN_GUARD:1, WRAITH:1|—|94.8–97.7|5 / 2|27/11/0|0/0|
|r23_1_1|72 (29/1/2)|REINFORCEMENT_COURIER:1, ROOK:3, SCREEN_GUARD:1|—|92.3–94.0|3 / 0|24/16/0|0/0|
|r23_1_7|91 (43/1/2)|REINFORCEMENT_COURIER:1, ROOK:3, SCREEN_GUARD:1, WRAITH:1|—|96.8–96.9|3 / 2|24/8/0|2/0|
|r23_1_4|60 (27/1/2)|ROOK:2, TARGET:3|r23_1_4_leader → r23_1_4_left, r23_1_4_right|75.1–78.4|3 / 0|32/16/0|0/0|
|r23_1_2|52 (17/1/2)|RELAY:1, ROOK:3|—|49.7–86.1|2 / 2|32/23/0|0/0|
|relay_wall|43 (18/1/2)|BASTION:1, TARGET:3|outer_signal → outer_first, outer_second|99.6–99.7|4 / 1|32/0/0|2/2|
|r23_2_7|57 (27/1/2)|ROOK:1, TARGET:3, WRAITH:1|r23_2_7_leader → r23_2_7_left, r23_2_7_right|75.9–76.3|3 / 0|24/8/0|4/0|
|r23_2_3|53 (18/1/2)|RELAY:1, ROOK:3|—|94.8–95.1|3 / 2|32/16/0|0/0|
|r23_2_4|91 (43/1/2)|REINFORCEMENT_COURIER:1, ROOK:3, SCREEN_GUARD:1, WRAITH:1|—|96.8–97.7|5 / 2|25/9/0|2/0|
|r23_2_2|96 (45/1/2)|REINFORCEMENT_COURIER:1, ROOK:4, SCREEN_GUARD:1|—|96.1–96.2|3 / 2|32/16/0|0/0|
|r23_2_5|63 (26/1/0)|ROOK:3, WRAITH:1|—|96.2–97.0|4 / 2|25/13/0|0/0|
|r23_2_1|91 (43/1/2)|REINFORCEMENT_COURIER:1, ROOK:3, SCREEN_GUARD:1, WRAITH:1|—|93.7–96.8|3 / 2|24/8/0|0/0|
|r23_2_8|96 (45/1/2)|REINFORCEMENT_COURIER:1, ROOK:4, SCREEN_GUARD:1|—|94.2–96.2|4 / 4|29/13/0|0/0|
|r23_2_6|96 (45/1/2)|REINFORCEMENT_COURIER:1, ROOK:4, SCREEN_GUARD:1|—|94.2–96.2|4 / 4|27/13/0|4/4|
|fleet_gate|31 (7/0/1)|TARGET:1|—|72.1–73.0|2 / 1|8/0/0|2/2|
|r23_3_2|91 (43/1/2)|REINFORCEMENT_COURIER:1, ROOK:3, SCREEN_GUARD:1, WRAITH:1|—|93.7–96.8|3 / 2|24/8/0|0/0|
|r23_3_1|72 (29/1/2)|REINFORCEMENT_COURIER:1, ROOK:3, SCREEN_GUARD:1|—|90.8–94.0|3 / 0|24/16/0|0/0|
|r23_3_5|57 (27/1/2)|ROOK:1, TARGET:3, WRAITH:1|r23_3_5_leader → r23_3_5_left, r23_3_5_right|77.9–94.9|4 / 0|30/8/0|6/0|
|r23_3_6|91 (43/1/2)|REINFORCEMENT_COURIER:1, ROOK:3, SCREEN_GUARD:1, WRAITH:1|—|97.6–98.0|5 / 2|32/11/0|0/0|
|r23_3_8|91 (43/1/2)|REINFORCEMENT_COURIER:1, ROOK:3, SCREEN_GUARD:1, WRAITH:1|—|94.3–96.6|3 / 2|24/8/0|0/0|
|r23_3_7|72 (29/1/2)|REINFORCEMENT_COURIER:1, ROOK:3, SCREEN_GUARD:1|—|90.7–94.0|3 / 0|24/16/0|6/6|
|r23_3_3|52 (17/1/2)|RELAY:1, ROOK:3|—|57.9–93.9|3 / 2|32/22/0|0/0|
|r23_3_4|96 (45/1/2)|REINFORCEMENT_COURIER:1, ROOK:4, SCREEN_GUARD:1|—|88.8–92.9|2 / 0|32/24/0|0/0|
|command_bastion|0 (0/0/0)|terminal|—|67.6–68.3|2 / 1|0/0/0|0/0|

### Expert Bullet Hell / orbital_defense
Seed `00000000000000000000000000004b65`; source signature `c8f53f8e7d32f04772ebf27b95a34ebb616be8933087ee46fba175a821acbbe4`; dense overlap increment 1500 ticks.

|Wave|q (pair/triple/link)|Roles (actor count)|Existing ordered group|Observed occupancy %|Peak proxy / bolts|Kill / priority-before / linked|Physical offers / collected|
|---|---:|---|---|---:|---:|---:|---:|
|scout_entries|43 (18/1/0)|NEEDLE:4|—|42.9–50.1|2 / 0|32/32/0|4/4|
|r18_entry_patrol|73 (32/1/0)|ROOK:5|—|94.1–95.7|3 / 2|40/34/0|0/0|
|r18_entry_sweep|65 (27/1/0)|ROOK:4, WRAITH:1|—|97.0–97.6|5 / 2|24/9/0|2/0|
|rook_lanes|38 (12/1/0)|NEEDLE:1, ROOK:2|—|20.6–26.0|1 / 0|24/24/0|2/0|
|staggered_dives|28 (8/1/0)|NEEDLE:3|—|18.6–23.3|1 / 0|24/24/0|2/2|
|r18_dive_screen|65 (27/1/0)|NEEDLE:1, ROOK:4|—|90.1–96.5|3 / 2|40/27/0|0/0|
|relay_formation|47 (15/1/4)|RELAY:1, ROOK:2|—|76.9–83.4|2 / 0|24/16/0|0/0|
|r18_relay_patrol|72 (29/1/2)|RELAY:1, ROOK:4|—|69.2–96.5|3 / 2|40/21/0|0/0|
|bastion_lane|11 (0/0/0)|BASTION:1|—|87.6|2 / 1|8/0/0|0/0|
|r18_escort_sweep|67 (29/1/0)|ROOK:4, WRAITH:1|—|97.0|5 / 2|24/8/0|0/0|
|r18_crossfire|63 (25/1/0)|NEEDLE:1, ROOK:4|—|78.9–84.2|3 / 2|40/24/0|0/0|
|wraith_sweeps|10 (0/0/0)|WRAITH:2|—|64.7–65.4|1 / 0|16/0/0|8/8|
|center_flanks|51 (21/2/0)|ROOK:2, WRAITH:2|—|74.4–88.7|3 / 2|32/9/0|0/0|
|r18_protected_flank|80 (36/1/2)|RELAY:1, ROOK:4|—|69.7–94.3|3 / 2|40/31/0|0/0|
|guarded_dives|56 (21/1/2)|BASTION:1, NEEDLE:2, RELAY:1|—|83.7–84.1|2 / 1|32/16/0|0/0|
|r18_patrol_relief|75 (33/1/0)|ROOK:5|—|76.6–83.0|2 / 0|40/40/0|6/6|
|offset_passes|81 (40/1/0)|BASTION:1, ROOK:2, WRAITH:2|—|84.4–94.6|4 / 2|38/13/0|2/2|
|r18_last_sweep|72 (33/1/0)|ROOK:4, WRAITH:1|—|84.2–96.4|5 / 4|24/10/0|0/0|
|expert_flank_support|36 (12/1/2)|RELAY:1, ROOK:1, WRAITH:1|—|76.3–92.9|2 / 0|24/8/0|0/0|
|expert_commit_escape|25 (4/0/0)|ROOK:1, WRAITH:1|—|91.3–94.3|3 / 2|10/1/0|0/0|
|dual_flank_command|0 (0/0/0)|terminal|—|79.3–88.3|2 / 3|0/0/0|0/0|

### Expert Bullet Hell / dead_colony
Seed `00000000000000000000000000004b66`; source signature `b414c00b6f77352998c27374e9e53a03efc8370ff5ebe4e15c117fbc6c0165cc`; dense overlap increment 2093 ticks.

|Wave|q (pair/triple/link)|Roles (actor count)|Existing ordered group|Observed occupancy %|Peak proxy / bolts|Kill / priority-before / linked|Physical offers / collected|
|---|---:|---|---|---:|---:|---:|---:|
|p00_approach|52 (15/2/0)|ROOK:3|—|45.5–46.9|1 / 0|24/24/0|4/2|
|r19_approach_patrol|67 (26/1/0)|ROOK:5|—|82.6–97.6|3 / 2|40/30/0|0/0|
|r19_approach_rail|86 (41/1/0)|ROOK:4, WRAITH:1|—|91.5–92.7|5 / 2|24/8/0|0/0|
|p01_salvage_line_mirror_c26_tail|64 (24/1/2)|RELAY:1, ROOK:3|—|34.6–42.5|1 / 0|32/24/0|4/4|
|r19_salvage_link|72 (29/1/2)|RELAY:1, ROOK:4|—|74.7–87.7|3 / 2|40/24/0|0/0|
|r19_salvage_dive|65 (27/1/0)|NEEDLE:1, ROOK:4|—|87.5–93.7|2 / 0|40/34/0|0/0|
|r19_salvage_rail|86 (41/1/0)|ROOK:4, WRAITH:1|—|91.2–97.0|5 / 2|24/11/0|0/0|
|p02_broken_conveyor|47 (14/1/0)|NEEDLE:3|—|48.7–50.0|1 / 0|24/24/0|4/0|
|r19_conveyor_flank|67 (29/1/0)|ROOK:4, WRAITH:1|—|97.0|5 / 2|31/15/0|0/0|
|r19_conveyor_rail|84 (39/1/0)|ROOK:4, WRAITH:1|—|97.0–97.6|5 / 2|24/9/0|0/0|
|p03_loading_bay|16 (0/0/0)|BASTION:1, WRAITH:1|—|67.5–68.6|2 / 1|16/0/0|0/0|
|r19_loading_rail|90 (44/1/0)|ROOK:4, WRAITH:1|—|94.5–96.4|5 / 4|24/11/0|0/0|
|p04_relay_gantry|83 (34/1/4)|RELAY:1, ROOK:3|—|48.3–66.3|2 / 0|32/24/0|0/0|
|r19_gantry_rail|86 (41/1/0)|ROOK:4, WRAITH:1|—|96.2–97.0|5 / 2|24/10/0|0/0|
|r19_gantry_dive|71 (32/1/0)|NEEDLE:1, ROOK:4|—|85.9–93.1|2 / 2|40/32/0|0/0|
|p05_furnace_approach_rook_east_n02_early|34 (11/1/0)|ROOK:1, WRAITH:1|—|66.0–66.5|2 / 0|16/8/0|0/0|
|r19_furnace_flank|72 (33/1/0)|ROOK:4, WRAITH:1|—|89.9–93.7|5 / 4|24/10/0|4/0|
|r19_furnace_rail|90 (44/1/0)|ROOK:4, WRAITH:1|—|94.5–96.4|5 / 4|24/10/0|0/0|
|expert_conveyor_priority|40 (13/1/2)|RELAY:1, ROOK:1|—|88.5–91.8|2 / 0|16/8/0|4/0|
|expert_forge_crossing|18 (1/0/0)|WRAITH:2|—|93.2–93.7|1 / 0|16/0/0|0/0|
|foundry_overseer|0 (0/0/0)|terminal|—|64.9–76.1|1 / 0|0/0/0|0/0|

### Expert Bullet Hell / crimson_nebula
Seed `00000000000000000000000000004b67`; source signature `d2738fb6671780714943b21face69a727f0bfe596dae035b46570de4e231b84b`; dense overlap increment 3213 ticks.

|Wave|q (pair/triple/link)|Roles (actor count)|Existing ordered group|Observed occupancy %|Peak proxy / bolts|Kill / priority-before / linked|Physical offers / collected|
|---|---:|---|---|---:|---:|---:|---:|
|red_inlet|16 (3/0/0)|NEEDLE:2|—|51.1–52.6|2 / 0|16/16/0|0/0|
|r20_1_4|73 (32/1/0)|ROOK:5|—|84.3–95.4|3 / 2|40/38/0|2/2|
|r20_1_1|69 (30/1/0)|NEEDLE:1, ROOK:4|—|53.7–70.4|3 / 2|40/36/0|2/2|
|r20_1_3|75 (36/1/0)|ROOK:4, WRAITH:1|—|81.0–90.5|3 / 2|31/24/0|0/0|
|r20_1_2|63 (25/1/0)|NEEDLE:1, ROOK:4|—|63.6–83.4|3 / 2|40/31/0|2/2|
|split_signal|35 (7/0/0)|NEEDLE:2, ROOK:2|—|37.0–40.0|2 / 0|32/24/0|0/0|
|r20_2_2|68 (29/1/0)|NEEDLE:1, ROOK:4|—|97.3–97.4|3 / 2|40/32/0|0/0|
|r20_2_4|65 (27/1/0)|NEEDLE:1, ROOK:4|—|75.0–79.1|2 / 0|40/40/0|0/0|
|r20_2_3|72 (29/1/2)|RELAY:1, ROOK:4|—|73.8–80.3|2 / 2|40/24/0|0/0|
|r20_2_1|75 (36/1/0)|ROOK:4, WRAITH:1|—|88.6–96.2|3 / 2|34/29/0|0/0|
|escort_blind|23 (4/0/2)|RELAY:1, ROOK:1|—|50.0–64.3|2 / 0|16/8/0|0/0|
|r20_3_3|65 (27/1/0)|NEEDLE:1, ROOK:4|—|90.0–94.4|2 / 0|40/32/0|0/0|
|r20_3_4|75 (36/1/0)|ROOK:4, WRAITH:1|—|81.2–96.0|3 / 2|33/26/0|0/0|
|r20_3_2|65 (27/1/0)|ROOK:4, WRAITH:1|—|91.0–97.6|5 / 2|26/13/0|0/0|
|r20_3_1|69 (30/1/0)|NEEDLE:1, ROOK:4|—|80.6–88.0|3 / 2|40/38/0|2/2|
|crosswind|18 (2/0/0)|ROOK:1, WRAITH:1|—|52.4–53.6|1 / 0|16/0/0|0/0|
|r20_4_3|69 (30/1/0)|NEEDLE:1, ROOK:4|—|76.7–88.0|3 / 2|40/34/0|6/6|
|r20_4_2|80 (36/1/2)|RELAY:1, ROOK:4|—|62.0–94.3|3 / 2|40/26/0|0/0|
|r20_4_1|75 (36/1/0)|ROOK:4, WRAITH:1|—|93.8–96.2|3 / 2|39/31/0|2/0|
|r20_4_4|72 (33/1/0)|ROOK:4, WRAITH:1|—|92.1–96.4|5 / 4|24/9/0|0/0|
|beacon_approach|16 (0/0/0)|BASTION:1, NEEDLE:1|—|51.2–52.0|2 / 1|16/8/0|0/0|
|r20_5_4|80 (36/1/2)|RELAY:1, ROOK:4|—|75.0–94.4|3 / 2|40/28/0|0/0|
|r20_final_cross|76 (36/1/0)|ROOK:4, WRAITH:1|—|97.2–98.4|3 / 2|38/31/0|6/0|
|r20_5_2|69 (30/1/0)|ROOK:4, WRAITH:1|—|92.2–98.0|3 / 2|39/24/0|0/0|
|r20_5_1|69 (30/1/0)|NEEDLE:1, ROOK:4|—|58.4–86.6|3 / 0|40/39/0|0/0|
|expert_jammed_reveal|23 (4/0/3)|RELAY:1, ROOK:1|—|53.1–56.1|2 / 0|16/8/0|0/0|
|expert_split_approach|31 (7/1/0)|ROOK:2, WRAITH:1|—|54.9–55.8|1 / 0|16/16/0|0/0|
|veil_marshal|0 (0/0/0)|terminal|—|79.3–85.7|2 / 2|0/0/0|0/0|

### Expert Bullet Hell / the_hive
Seed `00000000000000000000000000004b68`; source signature `a33f6fcd1a3b3146eda0bce8ac12dc2944756e7a05ac1acfb9334ec75008729e`; dense overlap increment 3860 ticks.

|Wave|q (pair/triple/link)|Roles (actor count)|Existing ordered group|Observed occupancy %|Peak proxy / bolts|Kill / priority-before / linked|Physical offers / collected|
|---|---:|---|---|---:|---:|---:|---:|
|outer_comb|24 (8/1/2)|TARGET:3|outer_signal → outer_first, outer_second|98.9–99.0|3 / 0|24/0/0|0/0|
|r21_1_2|80 (42/1/2)|ROOK:2, TARGET:3, WRAITH:1|r21_1_2_leader → r21_1_2_left, r21_1_2_right|79.3–97.6|4 / 2|32/10/0|2/0|
|r21_1_3|65 (27/1/0)|NEEDLE:1, ROOK:4|—|74.6–91.8|3 / 0|40/38/0|0/0|
|r21_1_4|84 (43/1/2)|ROOK:3, TARGET:3|r21_1_4_leader → r21_1_4_left, r21_1_4_right|71.5–86.9|4 / 0|34/24/0|0/0|
|r21_1_1|84 (43/1/2)|ROOK:3, TARGET:3|r21_1_1_leader → r21_1_1_left, r21_1_1_right|69.6–74.5|4 / 0|32/24/0|2/2|
|split_brood|65 (34/1/4)|TARGET:6|left_signal → left_first, left_second; right_signal → right_first, right_second|46.8–52.5|3 / 0|32/0/0|0/0|
|r21_2_3|84 (43/1/2)|ROOK:3, TARGET:3|r21_2_3_leader → r21_2_3_left, r21_2_3_right|66.3–95.7|4 / 0|33/24/0|2/2|
|r21_2_2|72 (29/1/2)|RELAY:1, ROOK:4|—|72.9–95.6|3 / 2|40/24/0|0/0|
|r21_2_4|80 (42/1/2)|ROOK:2, TARGET:3, WRAITH:1|r21_2_4_leader → r21_2_4_left, r21_2_4_right|77.7–96.5|4 / 2|29/10/0|0/0|
|r21_2_1|80 (42/1/2)|ROOK:2, TARGET:3, WRAITH:1|r21_2_1_leader → r21_2_1_left, r21_2_1_right|99.8–99.8|4 / 2|32/8/0|0/0|
|feeding_lane|42 (18/1/2)|ROOK:1, TARGET:3|feeding_signal → feeding_first, feeding_second|99.2–99.3|4 / 0|32/8/0|0/0|
|r21_3_3|67 (29/1/0)|ROOK:4, WRAITH:1|—|95.0–97.0|4 / 2|32/18/0|0/0|
|r21_3_4|84 (43/1/2)|ROOK:3, TARGET:3|r21_3_4_leader → r21_3_4_left, r21_3_4_right|69.2–95.9|3 / 0|37/24/0|0/0|
|r21_3_1|84 (43/1/2)|ROOK:3, TARGET:3|r21_3_1_leader → r21_3_1_left, r21_3_1_right|85.6–97.0|3 / 0|40/24/0|0/0|
|r21_3_2|80 (42/1/2)|ROOK:2, TARGET:3, WRAITH:1|r21_3_2_leader → r21_3_2_left, r21_3_2_right|80.0–97.4|4 / 2|28/11/0|0/0|
|shedding_chamber|39 (17/1/2)|NEEDLE:1, TARGET:3|shedding_signal → shedding_first, shedding_second|99.1–99.2|4 / 0|32/8/0|0/0|
|r21_4_3|72 (29/1/2)|RELAY:1, ROOK:4|—|95.3–96.5|3 / 4|40/19/0|0/0|
|r21_4_1|80 (42/1/2)|ROOK:2, TARGET:3, WRAITH:1|r21_4_1_leader → r21_4_1_left, r21_4_1_right|78.5–96.9|3 / 2|33/10/0|0/0|
|r21_4_2|84 (43/1/2)|ROOK:3, TARGET:3|r21_4_2_leader → r21_4_2_left, r21_4_2_right|99.7–99.7|4 / 2|32/16/0|0/0|
|r21_4_5|84 (43/1/2)|ROOK:3, TARGET:3|r21_4_5_leader → r21_4_5_left, r21_4_5_right|68.3–97.6|4 / 0|37/24/0|0/0|
|r21_4_4|80 (42/1/2)|ROOK:2, TARGET:3, WRAITH:1|r21_4_4_leader → r21_4_4_left, r21_4_4_right|91.7–96.5|3 / 2|36/12/0|2/0|
|queens_corridor|65 (31/1/4)|BASTION:1, RELAY:1, TARGET:3|corridor_signal → corridor_first, corridor_second|99.5–99.6|5 / 1|40/0/0|6/6|
|r21_5_3|73 (32/1/0)|ROOK:5|—|72.5–95.6|3 / 2|40/34/0|0/0|
|r21_5_2|80 (42/1/2)|ROOK:2, TARGET:3, WRAITH:1|r21_5_2_leader → r21_5_2_left, r21_5_2_right|80.8–97.0|4 / 2|29/12/0|0/0|
|r21_5_1|84 (43/1/2)|ROOK:3, TARGET:3|r21_5_1_leader → r21_5_1_left, r21_5_1_right|89.1–95.4|3 / 0|40/24/0|0/0|
|r21_5_5|80 (42/1/2)|ROOK:2, TARGET:3, WRAITH:1|r21_5_5_leader → r21_5_5_left, r21_5_5_right|80.3–98.4|4 / 2|30/10/0|2/0|
|r21_5_4|84 (43/1/2)|ROOK:3, TARGET:3|r21_5_4_leader → r21_5_4_left, r21_5_4_right|99.7–99.7|4 / 2|32/16/0|0/0|
|expert_coordinator_withdrawal|42 (18/1/2)|ROOK:1, TARGET:3|x11_withdraw_signal → x11_withdraw_left, x11_withdraw_right|99.4–99.5|3 / 0|24/8/0|0/0|
|expert_staggered_brood|38 (17/1/2)|NEEDLE:1, TARGET:3|x11_stagger_signal → x11_stagger_first, x11_stagger_second|94.0–96.4|3 / 0|16/8/0|0/0|
|hive_sovereign|0 (0/0/0)|terminal|—|67.9–69.6|2 / 4|0/0/0|0/0|

### Expert Bullet Hell / event_horizon
Seed `00000000000000000000000000004b69`; source signature `6a0c6ae0b76f0f2f7af0be157f5e9fe9936c4dae57c2829e8476ebfb27cddb1d`; dense overlap increment 3861 ticks.

|Wave|q (pair/triple/link)|Roles (actor count)|Existing ordered group|Observed occupancy %|Peak proxy / bolts|Kill / priority-before / linked|Physical offers / collected|
|---|---:|---|---|---:|---:|---:|---:|
|gate_rim|12 (0/0/0)|terminal|—|94.8|1 / 1|0/0/0|0/0|
|r22_1_3|65 (27/1/0)|NEEDLE:1, ROOK:4|—|87.7–92.8|2 / 0|40/34/0|0/0|
|r22_1_2|97 (51/1/2)|ROOK:2, TARGET:2, WRAITH:1|—|99.8–99.8|5 / 4|24/0/0|0/0|
|r22_1_5|67 (29/1/0)|ROOK:4, WRAITH:1|—|96.2–97.0|5 / 2|24/10/0|2/0|
|r22_1_4|103 (54/1/2)|ROOK:3, TARGET:2|—|99.8|5 / 4|32/8/0|0/0|
|r22_1_1|103 (54/1/2)|ROOK:3, TARGET:2|—|99.8|5 / 4|32/8/0|2/0|
|flyby|27 (8/0/0)|ROOK:1|—|94.8|2 / 1|8/8/0|2/2|
|r22_2_5|103 (54/1/2)|ROOK:3, TARGET:2|—|99.8|5 / 4|32/8/0|0/0|
|r22_2_4|97 (51/1/2)|ROOK:2, TARGET:2, WRAITH:1|—|99.8–99.8|5 / 4|24/0/0|0/0|
|r22_2_1|97 (51/1/2)|ROOK:2, TARGET:2, WRAITH:1|—|99.8–99.8|5 / 4|24/0/0|2/0|
|r22_2_3|86 (41/1/0)|ROOK:4, WRAITH:1|—|96.2–97.0|5 / 2|29/15/0|4/0|
|r22_2_2|103 (54/1/2)|ROOK:3, TARGET:2|—|99.8|5 / 4|32/8/0|2/0|
|lagrange_pocket|17 (4/0/0)|ROOK:1|—|99.1|2 / 1|8/8/0|0/0|
|r22_3_2|97 (51/1/2)|ROOK:2, TARGET:2, WRAITH:1|—|99.8–99.8|5 / 4|24/0/0|0/0|
|r22_3_1|103 (54/1/2)|ROOK:3, TARGET:2|—|99.8|5 / 4|32/8/0|0/0|
|r22_3_3|65 (27/1/0)|NEEDLE:1, ROOK:4|—|60.6–63.1|2 / 0|40/40/0|0/0|
|r22_3_5|97 (51/1/2)|ROOK:2, TARGET:2, WRAITH:1|—|99.8–99.8|5 / 4|24/0/0|2/0|
|r22_3_4|103 (54/1/2)|ROOK:3, TARGET:2|—|99.8–99.8|5 / 6|32/7/0|2/0|
|lens_array|33 (10/1/2)|TARGET:2|—|13.3–17.6|1 / 0|16/16/0|2/2|
|r22_4_2|103 (54/1/2)|ROOK:3, TARGET:2|—|99.8|5 / 4|32/8/0|0/0|
|r22_4_3|86 (41/1/0)|ROOK:4, WRAITH:1|—|96.2–97.0|6 / 4|19/7/0|1/0|
|r22_4_4|97 (51/1/2)|ROOK:2, TARGET:2, WRAITH:1|—|99.8–99.8|5 / 4|24/0/0|0/0|
|r22_4_5|109 (59/1/2)|ROOK:3, TARGET:2|—|99.8|5 / 4|32/8/0|0/0|
|r22_4_1|97 (51/1/2)|ROOK:2, TARGET:2, WRAITH:1|—|99.8–99.8|5 / 4|24/0/0|6/0|
|anchor_bridge|17 (4/0/0)|terminal|—|100.0|2 / 1|0/0/0|0/0|
|r22_5_1|103 (54/1/2)|ROOK:3, TARGET:2|—|99.8–99.8|5 / 6|32/6/0|4/0|
|r22_5_5|100 (54/1/2)|ROOK:2, TARGET:2, WRAITH:1|—|99.8–99.8|5 / 4|24/0/0|0/0|
|r22_5_4|103 (54/1/2)|ROOK:3, TARGET:2|—|99.8|5 / 4|32/8/0|6/0|
|r22_5_2|97 (51/1/2)|ROOK:2, TARGET:2, WRAITH:1|—|99.8–99.8|5 / 4|24/0/0|0/0|
|r22_5_3|67 (29/1/0)|ROOK:4, WRAITH:1|—|96.3–97.0|5 / 2|24/10/0|2/0|
|expert_flank_curve_support|43 (18/1/1)|ROOK:1, TARGET:1|—|84.0–85.7|2 / 1|16/8/0|0/0|
|expert_announced_band_shift|25 (7/1/0)|TARGET:1|—|94.6|2 / 1|8/0/0|0/0|
|horizon_warden|0 (0/0/0)|terminal|—|73.2–84.5|2 / 2|0/0/0|0/0|

### Expert Bullet Hell / final_armada
Seed `00000000000000000000000000004b6a`; source signature `a03894b200d1bfef6c61484141bffac349ec30c243af2be712bbc62c7d48885f`; dense overlap increment 3311 ticks.

|Wave|q (pair/triple/link)|Roles (actor count)|Existing ordered group|Observed occupancy %|Peak proxy / bolts|Kill / priority-before / linked|Physical offers / collected|
|---|---:|---|---|---:|---:|---:|---:|
|picket_line|19 (4/0/0)|ROOK:2|—|54.2–55.9|2 / 0|16/8/0|0/0|
|r23_1_3|117 (61/1/2)|REINFORCEMENT_COURIER:1, ROOK:4, SCREEN_GUARD:1, WRAITH:1|—|97.6–98.0|6 / 4|39/17/0|0/0|
|r23_1_7|117 (61/1/2)|REINFORCEMENT_COURIER:1, ROOK:4, SCREEN_GUARD:1, WRAITH:1|—|94.3–96.8|4 / 4|25/9/0|2/0|
|r23_1_6|67 (29/1/0)|ROOK:4, WRAITH:1|—|96.3–97.0|5 / 2|24/10/0|0/0|
|r23_1_1|72 (29/1/2)|REINFORCEMENT_COURIER:1, ROOK:3, SCREEN_GUARD:1|—|92.1–92.2|3 / 0|24/16/0|0/0|
|r23_1_4|84 (43/1/2)|ROOK:3, TARGET:3|r23_1_4_leader → r23_1_4_left, r23_1_4_right|87.4–95.6|3 / 0|40/24/0|0/0|
|r23_1_2|71 (28/1/2)|RELAY:1, ROOK:4|—|66.6–81.8|3 / 0|40/32/0|2/2|
|r23_1_5|72 (29/1/2)|REINFORCEMENT_COURIER:1, ROOK:3, SCREEN_GUARD:1|—|91.7–93.0|3 / 0|24/16/0|0/0|
|relay_wall|43 (18/1/2)|BASTION:1, TARGET:3|outer_signal → outer_first, outer_second|99.6|3 / 1|32/0/0|0/0|
|r23_2_8|122 (63/1/2)|REINFORCEMENT_COURIER:1, ROOK:5, SCREEN_GUARD:1|—|96.1–96.5|4 / 2|40/24/0|0/0|
|r23_2_2|122 (63/1/2)|REINFORCEMENT_COURIER:1, ROOK:5, SCREEN_GUARD:1|—|96.1–96.2|4 / 2|40/24/0|0/0|
|r23_2_5|86 (41/1/0)|ROOK:4, WRAITH:1|—|96.2–97.0|5 / 2|24/10/0|0/0|
|r23_2_1|117 (61/1/2)|REINFORCEMENT_COURIER:1, ROOK:4, SCREEN_GUARD:1, WRAITH:1|—|94.6–96.2|4 / 4|26/10/0|4/0|
|r23_2_3|72 (29/1/2)|RELAY:1, ROOK:4|—|71.2–84.0|3 / 2|40/24/0|0/0|
|r23_2_4|117 (61/1/2)|REINFORCEMENT_COURIER:1, ROOK:4, SCREEN_GUARD:1, WRAITH:1|—|93.4–96.8|4 / 4|24/8/0|0/0|
|r23_2_7|80 (42/1/2)|ROOK:2, TARGET:3, WRAITH:1|r23_2_7_leader → r23_2_7_left, r23_2_7_right|94.1–96.9|3 / 2|34/10/0|2/0|
|r23_2_6|122 (63/1/2)|REINFORCEMENT_COURIER:1, ROOK:5, SCREEN_GUARD:1|—|96.3–96.7|5 / 4|40/16/0|0/0|
|fleet_gate|31 (7/0/1)|TARGET:1|—|71.5–73.3|2 / 1|8/0/0|0/0|
|r23_3_4|122 (63/1/2)|REINFORCEMENT_COURIER:1, ROOK:5, SCREEN_GUARD:1|—|96.1–96.2|3 / 2|40/24/0|0/0|
|r23_3_6|117 (61/1/2)|REINFORCEMENT_COURIER:1, ROOK:4, SCREEN_GUARD:1, WRAITH:1|—|92.2–95.1|4 / 4|25/9/0|0/0|
|r23_3_3|71 (28/1/2)|RELAY:1, ROOK:4|—|70.3–95.7|3 / 2|40/26/0|0/0|
|r23_3_1|72 (29/1/2)|REINFORCEMENT_COURIER:1, ROOK:3, SCREEN_GUARD:1|—|84.7–92.7|3 / 0|24/16/0|2/2|
|r23_3_7|72 (29/1/2)|REINFORCEMENT_COURIER:1, ROOK:3, SCREEN_GUARD:1|—|91.7–93.9|3 / 0|24/16/0|0/0|
|r23_3_2|117 (61/1/2)|REINFORCEMENT_COURIER:1, ROOK:4, SCREEN_GUARD:1, WRAITH:1|—|96.8–98.0|6 / 4|27/10/0|2/0|
|r23_3_8|117 (61/1/2)|REINFORCEMENT_COURIER:1, ROOK:4, SCREEN_GUARD:1, WRAITH:1|—|94.9–97.3|5 / 4|26/10/0|0/0|
|r23_3_5|80 (42/1/2)|ROOK:2, TARGET:3, WRAITH:1|r23_3_5_leader → r23_3_5_left, r23_3_5_right|89.9–96.7|3 / 2|35/11/0|0/0|
|expert_priority_escort|52 (18/1/0)|REINFORCEMENT_COURIER:1, ROOK:2, SCREEN_GUARD:1|—|98.5–99.1|2 / 0|16/8/0|0/0|
|expert_alternating_pivot|35 (11/1/0)|BASTION:2|—|99.7–99.8|4 / 1|10/0/0|6/0|
|armada_admiral|0 (0/0/0)|terminal|—|69.7–82.5|2 / 4|0/0/0|0/0|

## Acceptance and interpretation

Across the 192 diagnostic rows: 3 accepted contacts, 190 zero-contact rows, 48/48 low-entry clears. These measure this careful scripted policy only; a low-contact result is a reason to compare meaningful strategy and pressure, not evidence that real players find the campaign easy.

Actual outcomes: 192 clears, 0 deaths, 0 timeouts. Fatal and timeout rows are retained. The final RC2 native R38 gate separately observed 24 actual campaign clears, 937 attributed projectiles, max matched duration delta 12.2%, worst quiet 4.0 s, and zero failures.

For later cards retain real ownership, immutable committed tails, fixed gates and accurate source pricing, min 120 seconds on successful integrated campaign sectors, matched mode delta ≤15%, no-bank Lab and genuine campaign authority. The diagnostic proxy and outcomes are a before-value, not an automatic buff target. No player-perceived fun, difficulty, accessibility or reference-PC performance claim follows from these scripted observations.

## Repeated actual measurement

An independent earlier 192-row measurement used the same fixed roots and pilot. Source q, settled q and clear outcomes matched all 192 rows. Runtime seconds differed in 56 rows (largest observed absolute delta 7.517s), accepted contacts differed in 0, collected upgrade counts in 27, and final rank in 27. Source replay is fixed; this is not bit-exact replay of engine timing or pickup trajectories. Retain the observed range/conditions when comparing subsequent cards, not an exact-physics timing promise.
