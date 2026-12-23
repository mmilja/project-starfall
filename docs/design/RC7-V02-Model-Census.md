# RC7 V02 — Actual enemy model coverage baseline

Measured on the RC6-qualified game tree at `1ce98cdb278816b0e6307e97b44774e2ad8bbc41` (V01 `ca32d159c4c3c339503d5addf158cc1a44de780b` adds documentation only; game diff verified empty). Godot 4.7.2 stable official ed1daf0bf; actual strategy scene in isolated Lab with admitted production-equivalent route manifest, one fixed root per mode/sector, intended entry rank, careful policy. All 24 runs cleared, 0 probe failures, 909 attributed ordinary bolts, clear durations 146.517–261.300s. No banking, no gameplay changes. This is scripted evidence, not proof of human difficulty.

## Key finding

18 role hull images exist, 15 low-level behavior enum values, but only **11 context-defined models** were present in this representative 24-route matrix. The context labels derive from actual authored group/physical curve membership or canonical role fallback, not a new identity system. There were 2,322 materialized possible actor slots and 2,128 visible observed actors (conditional reinforcements can remain absent). The Rook accounted for 987/2,128 (46.38%) visible actors. **380/2,128 (17.86%) visible actors had a different rendered role from their authored context:** 70 coordinators, 158 escorts and 152 Horizon lenses rendered as Scout. Only one true Scout was observed. This is a concrete identity/clarity bug, not simply insufficient art.

| Model context | Materialized slots | Visible actual actors | Actual rendered hull count (same key) |
|---|---:|---:|---:|
| bastion | 45 | 45 | 45 |
| coordinator | 126 | 111 | 41 |
| courier | 62 | 49 | 49 |
| escort | 248 | 244 | 86 |
| guard | 62 | 62 | 62 |
| lens | 168 | 166 | 14 |
| needle | 138 | 137 | 137 |
| relay | 74 | 72 | 72 |
| rook | 1144 | 987 | 987 |
| scout | 1 | 1 | 381 |
| wraith | 254 | 254 | 254 |

Existing hulls absent in this sampled production matrix: Mender, Mine Layer, Broadside, Rail Tender, Drift Pylon, Grappler and Salvage Barge. This is an absence in the actual sampled roots, not proof no possible seed can contain them; verify source admission independently. Some are historical/diagnostic actors. Each needs actual production role and proof before counting toward RC7's 24. Bosses excluded.

## Per-sector union across all four modes

| Sector | Materialized slots | Visible actors | Distinct context models | Context/render mismatch | Rook share | Successful duration range (s) |
|---|---:|---:|---:|---:|---:|---|
| orbital_defense | 268 | 263 | 7 | 0 | 51.3% | 146.517–165.650 |
| dead_colony | 268 | 259 | 8 | 0 | 64.9% | 173.517–192.150 |
| crimson_nebula | 366 | 351 | 7 | 0 | 65.8% | 164.400–198.050 |
| the_hive | 510 | 489 | 7 | 193 | 29.9% | 177.417–191.817 |
| event_horizon | 401 | 393 | 6 | 152 | 42.0% | 222.417–261.300 |
| final_armada | 509 | 373 | 9 | 35 | 38.1% | 156.083–176.267 |

## Actionable diagnosis and V03 direction

`rc2_dynamic_library.gd::_actor` copies a canonical EnemyDefinition and rewrites its resource ID to the packet-local prefix/role/variant. `enemy_presentation.gd::role_key` recognizes only exact TARGET definition IDs signal, escort, lens; generated IDs consequently render as Scout despite actual source group or curve behavior. The physical-gravity source conversion also creates a renamed copy. V03 should explicitly carry a validated canonical model ID from source construction through copies, admission, signatures and render selection, not parse generated string suffixes in production. Historical empty/unmodified model defaults must preserve meaning and signatures, and a forged model ID must not impersonate a behavior. Keep pressure, collider, source clocks, actual attack and reward unchanged. Then add meaningful seven existing underused hulls and six new actual models as specified by V04–V15. Prioritize visible mechanical distinctions over count inflation.

## Reproduction and limits

`tools/v02_model_census.gd` is a read-only extension of N04 actual telemetry, capturing each materialized actor ID, definition ID, low-level behavior, context-model candidate, current presentation hull and observed serial, physical bolt commits, action plan events, returns and paid/settled outcome. Run six isolated shards (0–5):

```sh
Godot --headless --path game --fixed-fps 60 --script "$(pwd)/tools/v02_model_census.gd" res://rc/private_core_entry.tscn -- --role-sector=0 > sector-0.log
python tools/v02_summarize.py LOG_DIR
```

Each shard must have its own disposable XDG_DATA_HOME/XDG_CONFIG_HOME/XDG_CACHE_HOME (or equivalent platform profile isolation). All 24 records and script completion markers are required; summarizer rejects script errors, mismatched source/model or missing rows. This representative model census is not a census of every seed, not all actions are bolt sources, and the renderer query is the actual selected role key (not a screenshot inspection). The existing N04 432 matched cases in [RC6 evidence](RC6-N04-Tactical-Evidence.md) are historical comparative evidence. An exact current-game 432-case fixed matrix is running separately with the same N04 contract; its results will be appended before final matched comparison, not reported as already complete. Short source-only audit PR does not change game code or CI scope.

### Raw receipt digests

- `sector-0.log`: `8e488091d58d4a677a010a4e46d667343e3ac523aa7f4b2428f698880e20d7e9`
- `sector-1.log`: `9621802ae838fa48042476e5e0913df614fda78ca0d8b93476268fc8d806d1f7`
- `sector-2.log`: `45e663f87a68f3cac475872f5f666462c61cf352903b2d238c45f08b37802505`
- `sector-3.log`: `8474063a58f85e99c6216b7907e31eb685a7f8e81030570e7d18644f182df53e`
- `sector-4.log`: `61eb6e5f2040b03528371dfd06f64b3ba79f67538fe044ee3f18134e15051dbd`
- `sector-5.log`: `4ae2727638c2be0628b86576496b6e1c8d9e30111fffb34a255d2e8abed52857`

### Route source signatures

| Mode/route | Exact manifest signature | Entry | Visible types | Clear seconds |
|---|---|---:|---:|---:|
| Normal/orbital_defense | `360dc829140f85574fb4e33c8277d46e307d004aa7e8073c3658de826c926671` | 3 | 7 | 152.283 |
| Normal/dead_colony | `95aee792db05a2542ee9405b90bc737cb1427162137fb6cbf4c536e61ebe6ca4` | 6 | 7 | 177.3 |
| Normal/crimson_nebula | `33e04769ab5ea134ad8a6c562347ee079b0ca64fbcf2f424ca0d13d783f64a7b` | 8 | 7 | 178.833 |
| Normal/the_hive | `cb5a55c5fc6a1221a5364accafdf9d83189ddc51ed5d7f771fcded177f86a2f5` | 8 | 7 | 189.617 |
| Normal/event_horizon | `31bd0bd1b6df4fab069e78e323cd43fdcd9b630e6ea6cc3c6f7f1ee3239e4bba` | 9 | 5 | 222.417 |
| Normal/final_armada | `0aca62a14ac1bc7e2001a48b3bdf0b4a93e4fb6e8316fb80d574a742a9abf007` | 9 | 9 | 156.083 |
| Expert/orbital_defense | `62675e98cee07d507d385bf4b7a2705438e20384729244d16d1fe7613a24b16e` | 8 | 7 | 158.65 |
| Expert/dead_colony | `039a89477a0cfa7bc20e68f750dd5b62c2824ceca09c0bbea395609ba888d9d8` | 11 | 7 | 183.45 |
| Expert/crimson_nebula | `c42a4877acf98677fb171bae8bb8d9234a3de99ac07ce5883011ed219cd52e07` | 13 | 7 | 195.95 |
| Expert/the_hive | `a1036e68a08e54290c35652cdfc7cbda641f0dbf8f27247fe4dc9e7219ee5e27` | 14 | 7 | 177.417 |
| Expert/event_horizon | `3065b5da79aaa98aad597727f423eeeddd7d34332a264f4464eea6c3ea50ab86` | 14 | 6 | 238.217 |
| Expert/final_armada | `ad1578e9a289dcaaad66f949fc64342651b377eeb5d648d87690ff992a200f14` | 14 | 9 | 168.833 |
| Bullet Hell/orbital_defense | `444ef95769e815737c106741813005bace7f54cb35d0faa81175009523c40134` | 3 | 7 | 146.517 |
| Bullet Hell/dead_colony | `3fcfb260e7de6ff58489484927999a69394ffdcd543ff53c2ef64bbcbf126056` | 6 | 7 | 173.517 |
| Bullet Hell/crimson_nebula | `9d4267c5abc5938a6acf0f2fe132b5164dd8f81e5743ac5cc946cefbd3771563` | 8 | 7 | 164.4 |
| Bullet Hell/the_hive | `c6ab36b75d406896adc4b6b2606d66f9d038823a4fbf4f75fd9617a0b959c4f4` | 8 | 7 | 182.65 |
| Bullet Hell/event_horizon | `ccde5f481414cab72dd0a6f23ded5e8404d053fa6b78c2be9fff7bd98532704a` | 9 | 5 | 237.867 |
| Bullet Hell/final_armada | `cd13e9a8b3d6df037b24a18160d031e3814c0aa03a1e22e0cc04c1755a86bf18` | 9 | 9 | 160.8 |
| Expert Bullet Hell/orbital_defense | `d84f2f3a733c76ed546dc4b28ca8b63be02d954db7481ac98a9687595cdba328` | 8 | 6 | 165.65 |
| Expert Bullet Hell/dead_colony | `65309d068732a7f3d8654905ab7ab89e273d079c6cfb261ec5249156fdc731c5` | 11 | 6 | 192.15 |
| Expert Bullet Hell/crimson_nebula | `5d1a22e4395736daa64b1ecc5d4a3d1c9fba8a121ffbd92fa7df2e51ba037164` | 13 | 7 | 198.05 |
| Expert Bullet Hell/the_hive | `37d24d32017d9217de2edee9391ea79a57a2395e6f370cfd873bbb24666d9bb9` | 14 | 7 | 191.817 |
| Expert Bullet Hell/event_horizon | `736c6a74df5b80b5fefb5cc7e1798f57a65712bddc68851bd3e4fec098e69f97` | 14 | 6 | 261.3 |
| Expert Bullet Hell/final_armada | `9c7069c92675a8b011de4935df4fa5f3d0965bf94a636416d27482daa4b956be` | 14 | 9 | 176.267 |

## V02 addendum: complete exact RC6 policy matrix

The independent current-game baseline completed after the source census. All 48 isolated N04 mode/sector/root shards (nine rank/policy cases each) verified via the existing evidence runner and combined against the complete Cartesian set of 432 IDs. Exact commit `ca32d159c4c3c339503d5addf158cc1a44de780b` (V01 documentation only; game source equal to qualified RC6), tree `7ac0bc44d7222e6fc720630a2bf5e077e9a49bb1`, engine `4.7.2.stable.official.ed1daf0bf`; combined receipt SHA-256 `07d03fe4a60b0583daf3777c9e24d2564d56223c899c5f4d04842672d18587ae`. Scripts report automated evidence, not human skill.

| Mode | Policy | Cases | Clears | Deaths | Timeouts | Contacts | Median clear s | Median boss s |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| Normal | careful | 36 | 36 | 0 | 0 | 6 | 177.10 | 14.37 |
| Normal | n04_center | 36 | 0 | 8 | 28 | 100 | — | — |
| Normal | n04_priority | 36 | 36 | 0 | 0 | 6 | 173.08 | 7.87 |
| Expert | careful | 36 | 36 | 0 | 0 | 0 | 179.61 | 14.88 |
| Expert | n04_center | 36 | 2 | 4 | 30 | 124 | 329.43 | 25.46 |
| Expert | n04_priority | 36 | 36 | 0 | 0 | 0 | 179.48 | 10.07 |
| Bullet Hell | careful | 36 | 36 | 0 | 0 | 1 | 169.53 | 14.36 |
| Bullet Hell | n04_center | 36 | 0 | 8 | 28 | 96 | — | — |
| Bullet Hell | n04_priority | 36 | 36 | 0 | 0 | 1 | 162.40 | 7.88 |
| Expert Bullet Hell | careful | 36 | 36 | 0 | 0 | 1 | 191.55 | 14.83 |
| Expert Bullet Hell | n04_center | 36 | 2 | 4 | 30 | 124 | 332.49 | 25.41 |
| Expert Bullet Hell | n04_priority | 36 | 36 | 0 | 0 | 1 | 190.65 | 10.10 |

All 288 targeted careful/priority cases cleared, including 96 low-entry cases; 4/144 center-only clears, 444 center contacts and 16 targeted contacts. All clears at least 135.733 seconds, maximum successful quiet 4.0 seconds. Results largely reproduce historical N04 (small clear/boss timing differences), confirming baseline viability and uneven challenge under scripted policies. In RC7 compare matched source root/entry/policy, not just aggregate wins. The target is stronger recognizable decisions, not making a success fixture fail through arbitrary HP. V24 must repeat the exact matrix after integration and report changes and limitations. Full combined receipt retained with source-matched logs; no giant generated diagnostic logs committed.
