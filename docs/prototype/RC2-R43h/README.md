# R43h: Remove retired test and fixture code

Remove 47 historical test scripts and the old unreferenced Dead Colony comparison fixture. These tests cover obsolete lives, active shield, Wide, legacy launch, Remix/Belt, or ended Trial workflows, or depend on those already removed APIs. The actual surviving C11 Bastion and C17 Core Thread tests now own the exact steering/check setup they used from the old helpers; no assertions or gameplay behavior change. The current workflow retains its actual Core coverage, including C01–C30, X/B/R/T and current migration/physical pickup/native package tests. Historical sources can be recovered from Git; no unique concept artwork or player data is removed.

## Removed historical sources
- `tools/campaign_smoke.gd`
- `tools/combat_loadout_smoke.gd`
- `tools/combat_opening_waves_smoke.gd`
- `tools/combat_run_smoke.gd`
- `tools/combat_warden_smoke.gd`
- `tools/command_bastion_smoke.gd`
- `tools/crimson_nebula_smoke.gd`
- `tools/dead_colony_smoke.gd`
- `tools/final_armada_smoke.gd`
- `tools/fittings_smoke.gd`
- `tools/flux_regulator_smoke.gd`
- `tools/gf01_furnace_smoke.gd`
- `tools/gf03_split_brood_smoke.gd`
- `tools/gf05_profiles_smoke.gd`
- `tools/hangar_smoke.gd`
- `tools/hive_smoke.gd`
- `tools/i03_equipment_smoke.gd`
- `tools/i04_appearance_smoke.gd`
- `tools/installed_profile_smoke.gd`
- `tools/j02_remix_smoke.gd`
- `tools/j03_equipment_smoke.gd`
- `tools/j04_appearance_smoke.gd`
- `tools/k02_remix_smoke.gd`
- `tools/k03_equipment_smoke.gd`
- `tools/k04_styles_smoke.gd`
- `tools/k05_original_smoke.gd`
- `tools/l01_objective_smoke.gd`
- `tools/l02_handoff_smoke.gd`
- `tools/l03_hangar_smoke.gd`
- `tools/m05a_accessibility_smoke.gd`
- `tools/m05a_salvage_smoke.gd`
- `tools/m05b_fire_smoke.gd`
- `tools/m06_branch_smoke.gd`
- `tools/m06_original_smoke.gd`
- `tools/m06_rail_probe.gd`
- `tools/m06_remix_smoke.gd`
- `tools/n01a_belt_smoke.gd`
- `tools/n01b_jammer_smoke.gd`
- `tools/n02_belt_route_smoke.gd`
- `tools/n03_breaker_rig_smoke.gd`
- `tools/n04_anchor_shot_smoke.gd`
- `tools/n05_public_belt_smoke.gd`
- `tools/o01_trial_snapshot_smoke.gd`
- `tools/orbital_presentation_smoke.gd`
- `tools/relay_pod_smoke.gd`
- `tools/remix_smoke.gd`
- `tools/special_encounters_smoke.gd`

- `game/combat/dead_colony_fixture.tscn`
