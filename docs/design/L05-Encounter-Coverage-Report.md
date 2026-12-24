# L05 — behavior-first encounter selection

Both exact source catalogs yield **539** common selectable packet pairs; select **99** pairs / **198** seeded situations / **4752** actual flights per cycle. Coverage: **24/24** model IDs, **54** defined mechanism/formation families, **255** available model/family × mode objectives. Selection is deterministic weighted set cover, not sector quota.

Excluded before selection: {'return_endpoint': 48, 'terminal_or_empty': 32, 'not_present_both_seeds': 10}. Return-dependent and terminal sources retain full-sector/dedicated evidence. **Selection is source census, not completed flight evidence.**

Expected rank is estimated from baseline fixed authored sector entry/finish ladder and mean receipt start fraction for the two seeds; ranks stay identical across the pair, low/high offset from this, never from achieved player rank. Two whole fitting choices are contextual candidates, Lab loans not invented career ownership. Cross-mode seeds/domains are distinct, compare exact same case keys before/after.

| Sector | Normal | Expert | Bullet Hell | Expert Bullet Hell |
|---|---:|---:|---:|---:|
| orbital_defense | 5 | 2 | 2 | 3 |
| dead_colony | 7 | 5 | 4 | 4 |
| crimson_nebula | 4 | 2 | 2 | 2 |
| the_hive | 5 | 4 | 5 | 7 |
| event_horizon | 4 | 4 | 4 | 4 |
| final_armada | 5 | 5 | 5 | 5 |

## Selected packet pairs

| Mode | Sector / packet | Models | Tactical coverage |
|---|---|---|---|
| Normal | `orbital_defense/guarded_dives` | bastion, needle, relay | armor_window, direct_fire, interception, linked_protection, mixed_roles, protects:relay→bastion |
| Normal | `orbital_defense/r18_dive_screen` | needle, rook | armor_window, demo:warden_missile_rack, direct_fire, interception, rule:evasive |
| Normal | `orbital_defense/r18_entry_patrol` | picket, rook | armor_window, demo:plasma_spreader, direct_fire, interception, multi_gunner |
| Normal | `orbital_defense/r18_last_sweep` | bastion, rook, wraith | armor_window, demo:warden_plasma_cannon, direct_fire, evasive_crossing, mixed_roles |
| Normal | `orbital_defense/r18_relay_patrol` | relay, rook | armor_window, demo:crossline_cannon, direct_fire, linked_protection, protects:relay→rook, rule:support_control |
| Normal | `dead_colony/r19_approach_patrol` | coordinator, rook | direct_fire, multi_gunner, rule:commander_sync |
| Normal | `dead_colony/r19_approach_rail` | escort, rook, wraith | area_denial, armor_window, demo:rail_capacitor, direct_fire, evasive_crossing, hazard:rail, mixed_roles |
| Normal | `dead_colony/r19_furnace_flank` | barge, escort, rook | direct_fire, escort_release, mixed_roles, rule:volatile_target, salvage_logistics |
| Normal | `dead_colony/r19_gantry_dive` | mender, needle, rook | direct_fire, interception, mixed_roles, repair, rule:evasive |
| Normal | `dead_colony/r19_gantry_rail` | rail, rook, wraith | area_denial, direct_fire, evasive_crossing, hazard:rail, mixed_roles |
| Normal | `dead_colony/r19_salvage_dive` | mine, needle, rook | armor_window, demo:sweep_disc, direct_fire, interception, mine_deployment, mixed_roles, rule:evasive |
| Normal | `dead_colony/r19_salvage_link` | relay, rook | armor_window, demo:anchor_shot, direct_fire, linked_protection, protects:relay→rook, rule:support_control |
| Normal | `crimson_nebula/r20_1_2` | needle, rook | armor_window, demo:threadbeam, direct_fire, interception, rule:evasive |
| Normal | `crimson_nebula/r20_1_4` | coordinator, rook | direct_fire, multi_gunner, rule:commander_alternate |
| Normal | `crimson_nebula/r20_4_2` | relay, rook | armor_window, demo:flare_cannon, direct_fire, linked_protection, protects:relay→rook |
| Normal | `crimson_nebula/r20_4_3` | ghostwing, needle, rook | direct_fire, evasive_crossing, interception, mixed_roles |
| Normal | `the_hive/queens_corridor` | bastion, coordinator, escort, relay | armor_window, commander_escorts, direct_fire, linked_protection, mixed_roles, orders:coordinator→escort, protects:relay→coordinator |
| Normal | `the_hive/r21_1_1` | coordinator, escort, rook | armor_window, commander_escorts, direct_fire, mixed_roles, orders:coordinator→escort, rule:hive_delivery |
| Normal | `the_hive/r21_1_3` | needle, rook | armor_window, demo:interceptor_pod, direct_fire, interception, rule:evasive |
| Normal | `the_hive/r21_4_3` | relay, rook | armor_window, demo:relay_pod, direct_fire, linked_protection, protects:relay→rook |
| Normal | `the_hive/r21_5_4` | brood_carrier, rook | armor_window, carrier_deploy, deploys:brood_carrier→rook, direct_fire, multi_gunner |
| Normal | `event_horizon/r22_3_1` | lens, rook | area_denial, armor_window, direct_fire, hazard:curve, rule:lens_control |
| Normal | `event_horizon/r22_4_2` | rook, wellwright | area_denial, direct_fire |
| Normal | `event_horizon/r22_4_4` | grappler, rook, scout | area_denial, direct_fire, hazard:tether, interception, mixed_roles |
| Normal | `event_horizon/r22_5_2` | lens, pylon, rook | area_denial, armor_window, direct_fire, hazard:curve, mixed_roles |
| Normal | `final_armada/r23_1_2` | relay, rook | armor_window, demo:signal_dart, direct_fire, linked_protection, protects:relay→rook |
| Normal | `final_armada/r23_1_7` | broadside, needle, rook | direct_fire, heavy_artillery, interception, mixed_roles |
| Normal | `final_armada/r23_2_4` | bulwark, rook | armor_window, direct_fire, linked_protection, protects:bulwark→rook |
| Normal | `final_armada/r23_3_1` | courier, guard, rook | armor_window, carrier_deploy, deploys:courier→rook, direct_fire, mixed_roles, multi_gunner, rule:fleet_control |
| Normal | `final_armada/r23_3_8` | dreadnought, rook | direct_fire, heavy_artillery, multi_gunner |
| Expert | `orbital_defense/guarded_dives` | bastion, needle, relay | armor_window, direct_fire, interception, linked_protection, mixed_roles, protects:relay→bastion |
| Expert | `orbital_defense/r18_entry_patrol` | picket, rook | direct_fire, interception, multi_gunner, rule:expert_rook |
| Expert | `dead_colony/r19_furnace_flank` | barge, escort, rook | direct_fire, escort_release, mixed_roles, rule:volatile_target, salvage_logistics |
| Expert | `dead_colony/r19_gantry_dive` | mender, needle, rook | direct_fire, interception, mixed_roles, repair, rule:evasive |
| Expert | `dead_colony/r19_gantry_rail` | bastion, rail, wraith | area_denial, armor_window, direct_fire, evasive_crossing, hazard:rail, mixed_roles, recurring_defense, rule:expert_defense |
| Expert | `dead_colony/r19_salvage_dive` | mine, needle, rook | direct_fire, interception, mine_deployment, mixed_roles, rule:evasive |
| Expert | `dead_colony/r19_salvage_link` | relay, rook | direct_fire, linked_protection, protects:relay→rook, rule:support_control |
| Expert | `crimson_nebula/r20_1_4` | coordinator, rook | direct_fire, multi_gunner, rule:commander_alternate |
| Expert | `crimson_nebula/r20_4_3` | ghostwing, needle, rook | direct_fire, evasive_crossing, interception, mixed_roles |
| Expert | `the_hive/queens_corridor` | bastion, coordinator, escort, relay | armor_window, commander_escorts, direct_fire, linked_protection, mixed_roles, orders:coordinator→escort, protects:relay→coordinator |
| Expert | `the_hive/r21_4_3` | bastion, relay, rook | armor_window, direct_fire, linked_protection, mixed_roles, protects:relay→rook, recurring_defense, rule:expert_defense_tight |
| Expert | `the_hive/r21_5_3` | coordinator, rook | direct_fire, multi_gunner, rule:commander_sync |
| Expert | `the_hive/r21_5_4` | brood_carrier, rook | armor_window, carrier_deploy, deploys:brood_carrier→rook, direct_fire, multi_gunner |
| Expert | `event_horizon/r22_3_1` | lens, rook | area_denial, armor_window, direct_fire, hazard:curve, rule:lens_control |
| Expert | `event_horizon/r22_4_2` | rook, wellwright | area_denial, direct_fire |
| Expert | `event_horizon/r22_4_4` | grappler, rook, scout | area_denial, direct_fire, hazard:tether, interception, mixed_roles |
| Expert | `event_horizon/r22_5_2` | lens, pylon, rook | area_denial, armor_window, direct_fire, hazard:curve, mixed_roles |
| Expert | `final_armada/r23_1_4` | coordinator, escort, rook | armor_window, commander_escorts, direct_fire, mixed_roles, orders:coordinator→escort, rule:hive_delivery |
| Expert | `final_armada/r23_1_7` | broadside, needle, rook | direct_fire, heavy_artillery, interception, mixed_roles |
| Expert | `final_armada/r23_2_4` | bulwark, rook | armor_window, direct_fire, linked_protection, protects:bulwark→rook |
| Expert | `final_armada/r23_3_1` | courier, guard, rook | armor_window, carrier_deploy, deploys:courier→rook, direct_fire, mixed_roles, multi_gunner, rule:fleet_control |
| Expert | `final_armada/r23_3_8` | dreadnought, rook | direct_fire, heavy_artillery, multi_gunner |
| Bullet Hell | `orbital_defense/guarded_dives` | bastion, needle, relay | armor_window, direct_fire, interception, linked_protection, mixed_roles, protects:relay→bastion |
| Bullet Hell | `orbital_defense/r18_entry_sweep` | picket, rook, wraith | direct_fire, evasive_crossing, interception, mixed_roles, multi_gunner, raised_cadence, rule:bullet_cadence3 |
| Bullet Hell | `dead_colony/r19_furnace_flank` | barge, escort, rook | direct_fire, escort_release, mixed_roles, multi_gunner, rule:bullet_volatile_late, salvage_logistics |
| Bullet Hell | `dead_colony/r19_gantry_dive` | mender, needle, rook | direct_fire, interception, mixed_roles, raised_cadence, repair, rule:evasive |
| Bullet Hell | `dead_colony/r19_gantry_rail` | rail, rook, wraith | area_denial, direct_fire, evasive_crossing, hazard:rail, mixed_roles, raised_cadence |
| Bullet Hell | `dead_colony/r19_salvage_dive` | mine, needle, rook | direct_fire, interception, mine_deployment, mixed_roles, raised_cadence, rule:evasive |
| Bullet Hell | `crimson_nebula/r20_1_1` | ghostwing, needle, rook | direct_fire, evasive_crossing, interception, mixed_roles, multi_gunner, raised_cadence |
| Bullet Hell | `crimson_nebula/r20_1_4` | coordinator, rook | direct_fire, multi_gunner, rule:commander_alternate |
| Bullet Hell | `the_hive/queens_corridor` | bastion, coordinator, escort, relay | armor_window, commander_escorts, direct_fire, linked_protection, mixed_roles, orders:coordinator→escort, protects:relay→coordinator |
| Bullet Hell | `the_hive/r21_2_2` | relay, rook | direct_fire, linked_protection, multi_gunner, protects:relay→rook, rule:support_control |
| Bullet Hell | `the_hive/r21_4_3` | escort, relay, rook | direct_fire, linked_protection, mixed_roles, multi_gunner, protects:relay→rook, rule:volatile_target |
| Bullet Hell | `the_hive/r21_5_3` | coordinator, rook | direct_fire, multi_gunner, rule:commander_sync |
| Bullet Hell | `the_hive/r21_5_4` | brood_carrier, rook | armor_window, carrier_deploy, deploys:brood_carrier→rook, direct_fire, multi_gunner |
| Bullet Hell | `event_horizon/r22_1_1` | lens, rook | area_denial, armor_window, direct_fire, hazard:curve, rule:lens_control |
| Bullet Hell | `event_horizon/r22_4_2` | rook, wellwright | area_denial, direct_fire, multi_gunner, raised_cadence |
| Bullet Hell | `event_horizon/r22_4_4` | grappler, rook, scout | area_denial, direct_fire, hazard:tether, interception, mixed_roles, raised_cadence |
| Bullet Hell | `event_horizon/r22_5_2` | lens, pylon, rook | area_denial, armor_window, direct_fire, hazard:curve, mixed_roles, raised_cadence |
| Bullet Hell | `final_armada/r23_1_4` | coordinator, escort, rook | armor_window, commander_escorts, direct_fire, mixed_roles, orders:coordinator→escort, rule:hive_delivery |
| Bullet Hell | `final_armada/r23_1_7` | broadside, needle, rook | direct_fire, heavy_artillery, interception, mixed_roles, multi_gunner, raised_cadence |
| Bullet Hell | `final_armada/r23_2_4` | bulwark, rook | armor_window, direct_fire, linked_protection, multi_gunner, protects:bulwark→rook, raised_cadence |
| Bullet Hell | `final_armada/r23_3_1` | courier, guard, rook | armor_window, carrier_deploy, deploys:courier→rook, direct_fire, mixed_roles, multi_gunner, rule:fleet_control |
| Bullet Hell | `final_armada/r23_3_8` | dreadnought, rook | direct_fire, heavy_artillery, multi_gunner |
| Expert Bullet Hell | `orbital_defense/guarded_dives` | bastion, needle, relay | armor_window, direct_fire, interception, linked_protection, mixed_roles, protects:relay→bastion |
| Expert Bullet Hell | `orbital_defense/r18_entry_patrol` | picket, rook | direct_fire, interception, multi_gunner, rule:expert_rook |
| Expert Bullet Hell | `orbital_defense/r18_entry_sweep` | picket, rook, wraith | direct_fire, evasive_crossing, interception, mixed_roles, multi_gunner, raised_cadence, rule:bullet_cadence3 |
| Expert Bullet Hell | `dead_colony/r19_furnace_flank` | barge, escort, rook | direct_fire, escort_release, mixed_roles, multi_gunner, rule:bullet_volatile_late, salvage_logistics |
| Expert Bullet Hell | `dead_colony/r19_gantry_dive` | mender, needle, rook | direct_fire, interception, mixed_roles, multi_gunner, repair, rule:evasive |
| Expert Bullet Hell | `dead_colony/r19_gantry_rail` | bastion, rail, rook, wraith | area_denial, armor_window, direct_fire, evasive_crossing, hazard:rail, mixed_roles, multi_gunner, recurring_defense, rule:expert_defense |
| Expert Bullet Hell | `dead_colony/r19_salvage_dive` | mine, needle, rook | direct_fire, interception, mine_deployment, mixed_roles, multi_gunner, rule:evasive |
| Expert Bullet Hell | `crimson_nebula/r20_1_4` | coordinator, rook | direct_fire, multi_gunner, rule:commander_alternate |
| Expert Bullet Hell | `crimson_nebula/r20_2_1` | ghostwing, rook, wraith | direct_fire, evasive_crossing, mixed_roles, multi_gunner |
| Expert Bullet Hell | `the_hive/queens_corridor` | bastion, coordinator, escort, relay | armor_window, commander_escorts, direct_fire, linked_protection, mixed_roles, orders:coordinator→escort, protects:relay→coordinator |
| Expert Bullet Hell | `the_hive/r21_1_1` | coordinator, escort, rook | commander_escorts, direct_fire, mixed_roles, multi_gunner, orders:coordinator→escort, rule:hive_support |
| Expert Bullet Hell | `the_hive/r21_2_2` | relay, rook | direct_fire, linked_protection, multi_gunner, protects:relay→rook, rule:support_control |
| Expert Bullet Hell | `the_hive/r21_3_3` | escort, rook, wraith | direct_fire, evasive_crossing, mixed_roles, multi_gunner, rule:bullet_volatile_tail |
| Expert Bullet Hell | `the_hive/r21_4_3` | bastion, relay, rook | armor_window, direct_fire, linked_protection, mixed_roles, multi_gunner, protects:relay→rook, recurring_defense, rule:expert_defense_tight |
| Expert Bullet Hell | `the_hive/r21_5_3` | coordinator, rook | direct_fire, multi_gunner, rule:commander_sync |
| Expert Bullet Hell | `the_hive/r21_5_4` | brood_carrier, rook | armor_window, carrier_deploy, deploys:brood_carrier→rook, direct_fire, multi_gunner |
| Expert Bullet Hell | `event_horizon/r22_3_1` | lens, rook | area_denial, armor_window, direct_fire, hazard:curve, multi_gunner, rule:lens_control |
| Expert Bullet Hell | `event_horizon/r22_4_2` | rook, wellwright | area_denial, direct_fire, multi_gunner, raised_cadence |
| Expert Bullet Hell | `event_horizon/r22_4_4` | grappler, rook, scout | area_denial, direct_fire, hazard:tether, interception, mixed_roles, multi_gunner |
| Expert Bullet Hell | `event_horizon/r22_5_2` | lens, pylon, rook | area_denial, armor_window, direct_fire, hazard:curve, mixed_roles, multi_gunner |
| Expert Bullet Hell | `final_armada/r23_1_7` | broadside, needle, rook | direct_fire, heavy_artillery, interception, mixed_roles, multi_gunner |
| Expert Bullet Hell | `final_armada/r23_2_4` | bulwark, rook | armor_window, direct_fire, linked_protection, multi_gunner, protects:bulwark→rook |
| Expert Bullet Hell | `final_armada/r23_3_1` | courier, guard, rook | armor_window, carrier_deploy, deploys:courier→rook, direct_fire, mixed_roles, multi_gunner, rule:fleet_control |
| Expert Bullet Hell | `final_armada/r23_3_7` | courier, escort, guard, rook | armor_window, carrier_deploy, deploys:courier→rook, direct_fire, mixed_roles, multi_gunner, rule:volatile_target |
| Expert Bullet Hell | `final_armada/r23_3_8` | dreadnought, rook | direct_fire, heavy_artillery, multi_gunner |

No claim that static packet coverage proves meaningful challenge, actual actor visibility, or human reaction. Actual flight telemetry and separate observation/return/boss witnesses are required.
