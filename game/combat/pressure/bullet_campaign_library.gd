extends RefCounted

## Candidate modes expand the already verified full R32 source, keeping
## all wave identities and temporal boundaries. The density profile is
## chosen by offline source calibration, not live player performance.
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Signature:=preload("res://combat/pressure/hardening_pacing.gd")
const CyclicParentLayouts:=preload("res://combat/pressure/rc7_parent_layout_data.gd")
const VERSION:=1
const ID:=&"rc2_full_bullet_campaign_v1"
# Offline verified against both mirrors and every allowed shape/path variant.
const NORMAL_PROFILES:={
	"armada_dreadnought:base,heavy_shape,light_shape":{"delta":88,"q":68,"wings":[[140.0,3.0,2.1,4.3]]},
	"armada_broadside:base,heavy_shape,light_shape":{"delta":88,"q":63,"wings":[[140.0,1.2,2.1,4.3]]},
	"armada_bulwark:base":{"delta":88,"q":63,"wings":[[140.0,3.6,2.1,4.3]]},
	"horizon_wellwright:base,heavy_shape,light_shape":{"delta":79,"q":90,"wings":[[140.0,1.8,2.1,4.3]]},
	"horizon_pylon:base,heavy_shape,light_shape":{"delta":79,"q":82,"wings":[[140.0,2.4,2.1,4.3]]},
	"horizon_grappler:base,heavy_shape,light_shape":{"delta":79,"q":79,"wings":[[140.0,1.8,2.1,4.3]]},
	"brood_convoy:base,heavy_shape,light_shape":{"delta":85,"q":84,"wings":[[140.0,1.8,2.1,4.3]]},
	"ghost_reentry:base,heavy_shape,light_health,light_shape":{"delta":88,"q":55,"wings":[[140.0,1.2,2.1,4.3]]},
	"ghost_cross:base,heavy_shape,light_health,light_shape":{"delta":70,"q":55,"wings":[[140.0,0.6,2.1,4.3]]},
	"colony_mine:base,heavy_shape,light_health,light_shape":{"delta":55,"q":47,"wings":[[140.0,4.2,2.1,4.3]]},
	"colony_mender:heavy":{"delta":55,"q":51,"wings":[[140.0,4.2,2.1,4.3]]},
	"colony_tender:base,heavy_shape,light_health,light_shape":{"delta":88,"q":72,"wings":[[140.0,1.2,2.1,4.3]]},
	"colony_barge:heavy":{"delta":79,"q":61,"wings":[[140.0,3.6,2.1,4.3]]},
	"picket_patrol:base,heavy_shape,light_health,light_shape":{"delta":88,"q":51,"wings":[[140.0,0.6,2.1,4.3]]},
	"picket_sweep:fast_path,light":{"delta":88,"q":44,"wings":[[140.0,0.6,2.1,4.3]]},
	"fleet_orders:base,heavy_shape,light_shape":{"delta":82,"q":96,"wings":[[140.0,1.2,2.1,4.3]]},
	"fleet_screen:base,heavy_shape,light_shape":{"delta":88,"q":91,"wings":[[580.0,1.2,2.1,4.3]]},
	"gantry_rail:base,heavy_shape,light_health,light_shape":{"delta":88,"q":63,"wings":[[140.0,0.6,2.1,4.3]]},
	"gantry_rail:base,heavy_shape,light_shape":{"delta":88,"q":63,"wings":[[140.0,0.6,2.1,4.3]]},
	"gantry_rail:fast_path,light":{"delta":88,"q":62,"wings":[[140.0,0.6,2.1,4.3]]},
	"gantry_rail:heavy":{"delta":88,"q":69,"wings":[[140.0,1.2,2.1,4.3]]},
	"hive_assembly:base,heavy_shape,light_shape":{"delta":88,"q":60,"wings":[[140.0,0.6,2.1,4.3]]},
	"hive_assembly:heavy":{"delta":88,"q":60,"wings":[[140.0,0.6,2.1,4.3]]},
	"hive_cross:base,heavy_shape,light_shape":{"delta":88,"q":57,"wings":[[140.0,0.6,2.1,4.3]]},
	"hive_cross:heavy":{"delta":88,"q":57,"wings":[[140.0,0.6,2.1,4.3]]},
	"lens_cross:base,heavy_shape,light_shape":{"delta":88,"q":72,"wings":[[140.0,3.6,2.55,4.0]]},
	"lens_cross:heavy":{"delta":88,"q":74,"wings":[[140.0,3.6,2.55,4.0]]},
	"lens_escort:base,heavy_shape,light_shape":{"delta":70,"q":77,"wings":[[140.0,3.6,2.55,4.0]]},
	"lens_escort:heavy":{"delta":38,"q":81,"wings":[[140.0,3.6,2.55,4.0]]},
	"nebula_cross:base,heavy_shape,light_health,light_shape":{"delta":84,"q":52,"wings":[[140.0,0.6,2.1,4.3]]},
	"nebula_cross:fast_path,light":{"delta":87,"q":49,"wings":[[140.0,0.0,2.1,4.3]]},
	"nebula_cross:heavy":{"delta":88,"q":56,"wings":[[140.0,1.2,2.1,4.3]]},
	"nebula_reentry:base,heavy_shape,light_health,light_shape":{"delta":84,"q":49,"wings":[[140.0,0.6,2.1,4.3]]},
	"nebula_reentry:fast_path,light":{"delta":87,"q":48,"wings":[[140.0,0.0,2.1,4.3]]},
	"patrol_pair:base,heavy_shape,light_health,light_shape":{"delta":88,"q":51,"wings":[[140.0,0.6,2.1,4.3]]},
	"patrol_pair:base,heavy_shape,light_shape":{"delta":88,"q":51,"wings":[[140.0,0.6,2.1,4.3]]},
	"patrol_pair:fast_path,light":{"delta":87,"q":48,"wings":[[140.0,0.0,2.1,4.3]]},
	"patrol_pair:heavy":{"delta":88,"q":56,"wings":[[140.0,1.2,2.1,4.3]]},
	"pincer_dive:base,heavy_shape,light_health,light_shape":{"delta":84,"q":46,"wings":[[140.0,0.6,2.1,4.3]]},
	"pincer_dive:base,heavy_shape,light_shape":{"delta":84,"q":46,"wings":[[140.0,0.6,2.1,4.3]]},
	"pincer_dive:fast_path,light":{"delta":87,"q":44,"wings":[[140.0,0.0,2.1,4.3]]},
	"pincer_dive:heavy":{"delta":80,"q":51,"wings":[[140.0,1.2,2.1,4.3]]},
	"relay_choice:base,heavy_shape,light_shape":{"delta":84,"q":52,"wings":[[140.0,0.6,2.1,4.3]]},
	"relay_tight:base,heavy_shape,light_health,light_shape":{"delta":84,"q":53,"wings":[[140.0,0.6,2.1,4.3]]},
	"relay_tight:base,heavy_shape,light_shape":{"delta":84,"q":53,"wings":[[140.0,0.6,2.1,4.3]]},
	"relay_tight:heavy":{"delta":80,"q":57,"wings":[[140.0,1.2,2.1,4.3]]},
	"side_pressure:base,heavy_shape,light_health,light_shape":{"delta":88,"q":45,"wings":[[140.0,0.6,2.1,4.3]]},
	"side_pressure:base,heavy_shape,light_shape":{"delta":88,"q":45,"wings":[[140.0,0.6,2.1,4.3]]},
	"side_pressure:fast_path,light":{"delta":88,"q":44,"wings":[[140.0,0.6,2.1,4.3]]},
	"side_pressure:heavy":{"delta":88,"q":51,"wings":[[140.0,1.2,2.1,4.3]]}
}

const EXPERT_PROFILES:={
	"armada_dreadnought:base,heavy_shape,light_shape":{"delta":174,"q":91,"wings":[[140.0,3.0,2.1,4.3],[220.0,1.2,2.1,4.0]]},
	"armada_broadside:base,heavy_shape,light_shape":{"delta":176,"q":87,"wings":[[140.0,3.0,2.1,4.3],[220.0,1.2,2.1,4.0]]},
	"armada_bulwark:base":{"delta":164,"q":85,"wings":[[140.0,1.2,2.1,4.3],[220.0,1.2,2.1,4.0]]},
	"horizon_wellwright:base,heavy_shape,light_shape":{"delta":158,"q":115,"wings":[[140.0,1.8,2.1,4.3],[220.0,4.2,2.1,4.0]]},
	"horizon_pylon:base,heavy_shape,light_shape":{"delta":140,"q":110,"wings":[[140.0,3.0,2.1,4.3],[220.0,2.4,2.1,4.0]]},
	"horizon_grappler:base,heavy_shape,light_shape":{"delta":167,"q":107,"wings":[[140.0,1.8,2.1,4.3],[220.0,2.4,2.1,4.0]]},
	"brood_convoy:base,heavy_shape,light_shape":{"delta":143,"q":107,"wings":[[140.0,1.2,2.1,4.3],[220.0,1.2,2.1,4.0]]},
	"ghost_reentry:base,heavy_shape,light_health,light_shape":{"delta":176,"q":78,"wings":[[140.0,1.2,2.1,4.3],[220.0,1.2,2.1,4.0]]},
	"ghost_cross:base,heavy_shape,light_health,light_shape":{"delta":128,"q":76,"wings":[[140.0,4.2,2.1,4.3],[220.0,4.2,2.1,4.0]]},
	"colony_mine:base,heavy_shape,light_health,light_shape":{"delta":143,"q":67,"wings":[[140.0,4.2,2.1,4.3],[220.0,4.2,2.1,4.0]]},
	"colony_mender:heavy":{"delta":143,"q":73,"wings":[[140.0,4.2,2.1,4.3],[220.0,4.2,2.1,4.0]]},
	"colony_tender:base,heavy_shape,light_health,light_shape":{"delta":174,"q":99,"wings":[[140.0,1.8,2.1,4.3],[220.0,1.2,2.1,4.0]]},
	"colony_barge:heavy":{"delta":167,"q":85,"wings":[[140.0,3.6,2.1,4.3],[220.0,3.6,2.1,4.0]]},
	"picket_patrol:base,heavy_shape,light_health,light_shape":{"delta":176,"q":73,"wings":[[140.0,0.6,2.1,4.3],[220.0,2.4,2.1,4.0]]},
	"picket_sweep:fast_path,light":{"delta":138,"q":65,"wings":[[140.0,0.6,2.1,4.3],[220.0,2.4,2.1,4.0]]},
	"fleet_orders:base,heavy_shape,light_shape":{"delta":170,"q":122,"wings":[[140.0,1.2,2.1,4.3],[220.0,1.2,2.1,4.0]]},
	"fleet_screen:base,heavy_shape,light_shape":{"delta":176,"q":117,"wings":[[580.0,1.2,2.1,4.3],[220.0,1.2,2.1,4.0]]},
	"gantry_rail:base,heavy_shape,light_health,light_shape":{"delta":176,"q":86,"wings":[[140.0,0.6,2.1,4.3],[220.0,2.4,2.1,4.0]]},
	"gantry_rail:base,heavy_shape,light_shape":{"delta":176,"q":86,"wings":[[140.0,0.6,2.1,4.3],[220.0,2.4,2.1,4.0]]},
	"gantry_rail:fast_path,light":{"delta":176,"q":84,"wings":[[140.0,0.6,2.1,4.3],[220.0,2.4,2.1,4.0]]},
	"gantry_rail:heavy":{"delta":176,"q":90,"wings":[[140.0,1.2,2.1,4.3],[220.0,3.6,2.1,4.0]]},
	"hive_assembly:base,heavy_shape,light_shape":{"delta":176,"q":84,"wings":[[140.0,0.6,2.1,4.3],[220.0,3.6,2.1,4.0]]},
	"hive_assembly:heavy":{"delta":176,"q":84,"wings":[[140.0,0.6,2.1,4.3],[220.0,3.6,2.1,4.0]]},
	"hive_cross:base,heavy_shape,light_shape":{"delta":176,"q":80,"wings":[[140.0,0.6,2.1,4.3],[220.0,3.6,2.1,4.0]]},
	"hive_cross:heavy":{"delta":176,"q":80,"wings":[[140.0,0.6,2.1,4.3],[220.0,3.6,2.1,4.0]]},
	"lens_cross:base,heavy_shape,light_shape":{"delta":170,"q":97,"wings":[[140.0,3.6,2.55,4.0],[220.0,3.6,2.1,4.0]]},
	"lens_cross:heavy":{"delta":170,"q":100,"wings":[[140.0,3.6,2.55,4.0],[220.0,3.6,2.1,4.0]]},
	"lens_escort:base,heavy_shape,light_shape":{"delta":132,"q":103,"wings":[[140.0,3.6,2.55,4.0],[220.0,3.6,2.1,4.0]]},
	"lens_escort:heavy":{"delta":100,"q":109,"wings":[[140.0,3.6,2.55,4.0],[220.0,3.6,2.1,4.0]]},
	"nebula_cross:base,heavy_shape,light_health,light_shape":{"delta":160,"q":75,"wings":[[140.0,0.6,2.1,4.3],[220.0,1.2,2.1,4.0]]},
	"nebula_cross:fast_path,light":{"delta":175,"q":69,"wings":[[140.0,0.0,2.1,4.3],[220.0,0.0,2.1,4.0]]},
	"nebula_cross:heavy":{"delta":111,"q":76,"wings":[[140.0,1.2,2.1,4.3],[220.0,0.0,2.1,4.0]]},
	"nebula_reentry:base,heavy_shape,light_health,light_shape":{"delta":139,"q":69,"wings":[[140.0,0.6,2.1,4.3],[220.0,0.0,2.1,4.0]]},
	"nebula_reentry:fast_path,light":{"delta":175,"q":68,"wings":[[140.0,0.0,2.1,4.3],[220.0,0.0,2.1,4.0]]},
	"patrol_pair:base,heavy_shape,light_health,light_shape":{"delta":176,"q":73,"wings":[[140.0,0.6,2.1,4.3],[220.0,2.4,2.1,4.0]]},
	"patrol_pair:base,heavy_shape,light_shape":{"delta":176,"q":73,"wings":[[140.0,0.6,2.1,4.3],[220.0,2.4,2.1,4.0]]},
	"patrol_pair:fast_path,light":{"delta":175,"q":67,"wings":[[140.0,0.0,2.1,4.3],[220.0,0.0,2.1,4.0]]},
	"patrol_pair:heavy":{"delta":111,"q":75,"wings":[[140.0,1.2,2.1,4.3],[220.0,0.0,2.1,4.0]]},
	"pincer_dive:base,heavy_shape,light_health,light_shape":{"delta":167,"q":65,"wings":[[140.0,0.6,2.1,4.3],[220.0,3.6,2.1,4.0]]},
	"pincer_dive:base,heavy_shape,light_shape":{"delta":167,"q":65,"wings":[[140.0,0.6,2.1,4.3],[220.0,3.6,2.1,4.0]]},
	"pincer_dive:fast_path,light":{"delta":175,"q":63,"wings":[[140.0,0.0,2.1,4.3],[220.0,0.0,2.1,4.0]]},
	"pincer_dive:heavy":{"delta":168,"q":71,"wings":[[140.0,1.2,2.1,4.3],[220.0,3.6,2.1,4.0]]},
	"relay_choice:base,heavy_shape,light_shape":{"delta":172,"q":71,"wings":[[140.0,0.6,2.1,4.3],[220.0,3.6,2.1,4.0]]},
	"relay_tight:base,heavy_shape,light_health,light_shape":{"delta":172,"q":72,"wings":[[140.0,0.6,2.1,4.3],[220.0,3.6,2.1,4.0]]},
	"relay_tight:base,heavy_shape,light_shape":{"delta":172,"q":72,"wings":[[140.0,0.6,2.1,4.3],[220.0,3.6,2.1,4.0]]},
	"relay_tight:heavy":{"delta":168,"q":80,"wings":[[140.0,1.2,2.1,4.3],[220.0,1.2,2.1,4.0]]},
	"side_pressure:base,heavy_shape,light_health,light_shape":{"delta":176,"q":67,"wings":[[140.0,0.6,2.1,4.3],[220.0,2.4,2.1,4.0]]},
	"side_pressure:base,heavy_shape,light_shape":{"delta":176,"q":67,"wings":[[140.0,0.6,2.1,4.3],[220.0,2.4,2.1,4.0]]},
	"side_pressure:fast_path,light":{"delta":176,"q":65,"wings":[[140.0,0.6,2.1,4.3],[220.0,2.4,2.1,4.0]]},
	"side_pressure:heavy":{"delta":176,"q":72,"wings":[[140.0,1.2,2.1,4.3],[220.0,3.6,2.1,4.0]]}
}
const NORMAL_CADENCE_PROFILES:={
	"armada_broadside:base,heavy_shape,light_shape":{"delta":239,"q":67,"wings":[[140.0,1.2,1.15,4.3,2]]},
	"armada_bulwark:base":{"delta":276,"q":65,"wings":[[140.0,3.6,1.5,4.3,2]]},
	"colony_mender:heavy":{"delta":257,"q":56,"wings":[[140.0,4.2,1.5,4.3,3]]},
	"colony_mine:base,heavy_shape,light_health,light_shape":{"delta":257,"q":52,"wings":[[140.0,4.2,1.5,4.3,3]]},
	"colony_tender:base,heavy_shape,light_health,light_shape":{"delta":190,"q":75,"wings":[[140.0,1.2,1.5,4.3,2]]},
	"fleet_screen:base,heavy_shape,light_shape":{"delta":267,"q":95,"wings":[[580.0,1.2,0.9,4.3,3]]},
	"ghost_reentry:base,heavy_shape,light_health,light_shape":{"delta":322,"q":60,"wings":[[140.0,1.2,1.5,4.3,3]]},
	"hive_assembly:base,heavy_shape,light_shape":{"delta":195,"q":62,"wings":[[140.0,0.6,1.3,4.3,2]]},
	"hive_assembly:heavy":{"delta":195,"q":62,"wings":[[140.0,0.6,1.3,4.3,2]]},
	"hive_cross:base,heavy_shape,light_shape":{"delta":194,"q":59,"wings":[[140.0,0.6,1.3,4.3,2]]},
	"hive_cross:heavy":{"delta":194,"q":59,"wings":[[140.0,0.6,1.3,4.3,2]]},
	"horizon_grappler:base,heavy_shape,light_shape":{"delta":293,"q":85,"wings":[[140.0,1.8,1.5,4.3,3]]},
	"horizon_pylon:base,heavy_shape,light_shape":{"delta":232,"q":89,"wings":[[140.0,2.4,1.0,4.3,3]]},
	"horizon_wellwright:base,heavy_shape,light_shape":{"delta":186,"q":94,"wings":[[140.0,1.8,1.15,4.3,2]]},
	"lens_cross:base,heavy_shape,light_shape":{"delta":181,"q":76,"wings":[[140.0,3.6,0.8,4.0,2]]},
	"lens_escort:base,heavy_shape,light_shape":{"delta":148,"q":81,"wings":[[140.0,3.6,1.3,4.0,2]]},
	"lens_escort:heavy":{"delta":128,"q":84,"wings":[[140.0,3.6,0.8,4.0,2]]},
	"nebula_cross:fast_path,light":{"delta":150,"q":54,"wings":[[140.0,0.0,0.8,4.3,2]]},
	"nebula_reentry:base,heavy_shape,light_health,light_shape":{"delta":204,"q":53,"wings":[[140.0,0.6,1.5,4.3,2]]},
	"nebula_reentry:fast_path,light":{"delta":201,"q":51,"wings":[[140.0,0.0,1.5,4.3,2]]},
	"relay_choice:base,heavy_shape,light_shape":{"delta":204,"q":56,"wings":[[140.0,0.6,1.5,4.3,2]]},
	"relay_tight:base,heavy_shape,light_health,light_shape":{"delta":204,"q":57,"wings":[[140.0,0.6,1.5,4.3,2]]}
}

const CADENCE_WAVES:=[&"r18_relay_patrol",&"r19_gantry_dive",&"r19_gantry_rail",&"r19_salvage_dive",&"r20_1_1",&"r20_2_2",&"r20_3_1",&"r20_4_3",&"r20_5_1",&"r20_5_2",&"r21_2_1",&"r21_2_3",&"r21_2_4",&"r21_3_2",&"r21_4_1",&"r21_4_4",&"r21_4_5",&"r21_5_2",&"r21_5_5",&"r22_1_2",&"r22_1_4",&"r22_2_1",&"r22_2_4",&"r22_3_2",&"r22_3_5",&"r22_4_1",&"r22_4_2",&"r22_4_4",&"r22_4_5",&"r22_5_1",&"r22_5_2",&"r23_1_2",&"r23_1_3",&"r23_1_7",&"r23_2_4",&"r23_2_7",&"r23_3_2",&"r23_3_5",&"r23_3_6"]

const EXPERT_CADENCE_PROFILES:={
	"hive_assembly:base,heavy_shape,light_shape":{"delta":283,"q":86,"wings":[[140.0,0.6,1.3,4.3,2],[220.0,3.6,2.1,4.0]]},
	"hive_assembly:heavy":{"delta":283,"q":86,"wings":[[140.0,0.6,1.3,4.3,2],[220.0,3.6,2.1,4.0]]},
	"hive_cross:base,heavy_shape,light_shape":{"delta":370,"q":86,"wings":[[140.0,0.6,2.1,4.3],[220.0,3.6,0.9,4.0,3]]},
	"hive_cross:heavy":{"delta":370,"q":86,"wings":[[140.0,0.6,2.1,4.3],[220.0,3.6,0.9,4.0,3]]},
	"horizon_wellwright:base,heavy_shape,light_shape":{"delta":256,"q":120,"wings":[[140.0,1.8,0.9,4.3,2],[220.0,4.2,2.1,4.0]]},
	"lens_escort:base,heavy_shape,light_shape":{"delta":236,"q":108,"wings":[[140.0,3.6,1.3,4.0,2],[220.0,3.6,2.1,4.0]]},
	"lens_escort:heavy":{"delta":208,"q":113,"wings":[[140.0,3.6,1.3,4.0,2],[220.0,3.6,2.1,4.0]]},
	"relay_choice:base,heavy_shape,light_shape":{"delta":380,"q":76,"wings":[[140.0,0.6,1.5,4.3,3],[220.0,3.6,2.1,4.0]]},
	"relay_tight:base,heavy_shape,light_health,light_shape":{"delta":359,"q":77,"wings":[[140.0,0.6,1.3,4.3,3],[220.0,3.6,2.1,4.0]]},
	"side_pressure:heavy":{"delta":314,"q":76,"wings":[[140.0,1.2,2.1,4.3],[220.0,3.6,1.3,4.0,2]]}
}
const EXPERT_CADENCE_WAVES:=[&"r18_relay_patrol",&"r19_salvage_link",&"r20_4_4",&"r21_2_4",&"r21_2_3",&"r21_2_1",&"r21_3_2",&"r21_4_1",&"r21_4_5",&"r21_4_4",&"r21_5_2",&"r21_5_5",&"r22_4_2",&"r22_4_5",&"r22_5_1",&"r23_1_2",&"r23_2_7",&"r23_3_5"]

static func profile_for(key:String,expert:bool,wave_id:StringName,paced_expert:=false,historical_normal:=false)->Dictionary:
	if expert:
		if paced_expert and wave_id in EXPERT_CADENCE_WAVES and EXPERT_CADENCE_PROFILES.has(key):return EXPERT_CADENCE_PROFILES[key]
		return EXPERT_PROFILES.get(key,{})
	if not historical_normal and wave_id in CADENCE_WAVES and NORMAL_CADENCE_PROFILES.has(key):return NORMAL_CADENCE_PROFILES[key]
	return NORMAL_PROFILES.get(key,{})

const EXPERT_ID:=&"rc2_full_expert_bullet_campaign_v1"

static func _bad(reason:String)->Dictionary:return {"ok":false,"reason":reason}

# A short finite wing with a physical visible entrance and one real firing
# beat. All parameters are independently tested against actual packet source.
static func add_wing(enc:CombatEncounter,wave:WaveDefinition,prefix:String,right:bool,layout:Array,route:="",pressure_revision:=0)->void:
	var x:float=layout[0]
	var points:=PackedVector2Array([Vector2(x,-45),Vector2(x,300),Vector2(x,300),Vector2(x,300),Vector2(x,-45)])
	var actor:=Dynamic._actor(enc,wave,prefix,&"rook","base",points,float(layout[3]),float(layout[1]),float(layout[2]),right)
	if actor!=null:
		var hull:EnemyDefinition=enc.enemies.back()
		if hull.id==actor.enemy_id:hull.health+=Dynamic.Shared.exposure_increment(&"rook",route,pressure_revision)
		if layout.size()==5:actor.rook_cadence_multiplier=int(layout[4])
		if pressure_revision>=9:
			hull.health=Dynamic.Calibration.hp(hull.health,actor.id,pressure_revision)
			if layout.size()!=5 and wave.id not in Dynamic.Calibration.FULL_CLOCK_EXCEPTIONS and wave.id not in Dynamic.Calibration.WING_CLOCK_EXCEPTIONS:Dynamic.Calibration.apply_actor(actor,hull.behavior,pressure_revision,wave.id)

static func overlap_ticks(proof:Dictionary)->int:
	var count:={}
	for h in proof.geometry.hazards:
		for t in range(h.span.x,h.span.y):
			count[t]=int(count.get(t,0))+1
	var total:=0
	for tick in count:
		total+=maxi(0,count[tick]-1)
	return total

## Mark real finite direct firing sources; marked special contracts retain
## their authored source proof until their own cadence is implemented.
static func apply_double_rate(enc:CombatEncounter,wave:WaveDefinition)->void:
	var cat:=Catalog.new(enc)
	for i in wave.spawns.size():
		var actor:SpawnEvent=wave.spawns[i];var def:EnemyDefinition=cat.enemies[actor.enemy_id]
		if (def.behavior not in preload("res://combat/strategy/direct_cadence.gd").TYPES and def.behavior not in [EnemyDefinition.Behavior.WELLWRIGHT,EnemyDefinition.Behavior.MINE_LAYER]) or actor.id in cat.clears[wave.clear_id].required_carriers or not actor.reward_id.is_empty() or not actor.demonstration_module.is_empty() or actor.jammed_intent or (def.behavior!=EnemyDefinition.Behavior.ROOK and wave.ambushes.any(func(a):return a.spawn_id==actor.id)):continue
		var copy:=actor.duplicate(false) as SpawnEvent;copy.firing_rate_multiplier=2;wave.spawns[i]=copy
	for i in wave.groups.size():
		var group:ConductorGroup=wave.groups[i]
		if not group.finite_exit_withdrawal:continue
		var copy:=group.duplicate(false) as ConductorGroup
		copy.firing_rate_multiplier=2
		wave.groups[i]=copy
	# One additional actual autonomous Lens shot. The common base has
	# already admitted a visible hold for its complete second warning.
	var extra:Array[WaveDefinition.CurveEvent]=[]
	for event in wave.curves:
		if not event.physical_origin or event.cadence_repeat:continue
		var copy:=event.duplicate(false) as WaveDefinition.CurveEvent
		copy.warning_at=event.warning_at+event.lead;copy.cadence_repeat=true
		if not event.attack_id.is_empty():
			copy.cadence_parent_id=event.attack_id;copy.attack_id=StringName(String(event.attack_id)+"__rate2")
		extra.append(copy)
	wave.curves.append_array(extra)
	if not extra.is_empty():wave.curves.sort_custom(func(a,b):return a.warning_at<b.warning_at)
	var extra_rails:Array[WaveDefinition.Rail]=[]
	for rail in wave.rails:
		if rail.attack_id.is_empty() or not rail.cadence_parent_id.is_empty():continue
		var owner:SpawnEvent
		for actor in wave.spawns:
			if actor.controlled_attack_id==rail.attack_id:owner=actor;break
		if owner==null:continue
		var repeat:=rail.duplicate(false) as WaveDefinition.Rail
		repeat.cadence_parent_id=rail.attack_id
		repeat.attack_id=StringName(String(rail.attack_id)+"__rate2")
		repeat.cadence_charge_seconds=rail.warning_at-owner.at_seconds-owner.attack_at_seconds
		repeat.warning_at=rail.ends_at()+repeat.cadence_charge_seconds
		extra_rails.append(repeat)
	wave.rails.append_array(extra_rails)
	if not extra_rails.is_empty():wave.rails.sort_custom(func(a,b):return a.warning_at<b.warning_at)
	var extra_tethers:Array[TetherSweep]=[]
	for tether in wave.tethers:
		if not tether.cadence_parent_id.is_empty():continue
		var repeat:=tether.duplicate(false) as TetherSweep
		repeat.cadence_parent_id=tether.id;repeat.id=StringName(String(tether.id)+"__rate2")
		repeat.warning_at=tether.ends_at()
		extra_tethers.append(repeat)
	wave.tethers.append_array(extra_tethers)

static func compare_packet(template:String,variant:String,right:bool,wings:Array,route:="",wave_id:="density_probe",pressure_revision:=0,double_rate:=false)->Dictionary:
	var enc:=CombatEncounter.new();enc.id=&"rc2_bullet_density_probe"
	var wave:=Dynamic.add_packet(enc,wave_id,template,variant,right)
	if wave==null:return _bad("Unknown packet")
	enc.waves.append(wave)
	if pressure_revision!=0:
		var applied:=Dynamic.apply_pressure_revision(enc,wave,route,pressure_revision,right)
		if not applied.ok:return _bad(applied.reason)
	var cat:=Catalog.new(enc,Dynamic.Field.CLASSIC)
	if not cat.errors.is_empty():return _bad(str(cat.errors))
	var old:=Dynamic.legality(wave,cat);var old_price:=Dynamic.new_price(wave,cat)
	if not old.ok or not old_price.ok:return _bad("Baseline not admissible")
	for i in wings.size():add_wing(enc,wave,wave_id+"_bullet_"+str(i),right,wings[i],route,pressure_revision)
	if double_rate:apply_double_rate(enc,wave)
	cat=Catalog.new(enc,Dynamic.Field.CLASSIC)
	if not cat.errors.is_empty():return _bad(str(cat.errors))
	var new:=Dynamic.legality(wave,cat);var price:=Dynamic.new_price(wave,cat)
	if not new.ok or not price.ok:return _bad(new.get("reason",price.get("reason","density rejected")))
	var delta:=overlap_ticks(new)-overlap_ticks(old)
	if new.geometry.duration>old.geometry.duration or price.total<=old_price.total or delta<=0:return _bad("No same-time concurrent pressure gain")
	return {"ok":true,"price":price.total,"base_price":old_price.total,"overlap_delta":delta,"duration":new.geometry.duration}

static func group_key(template:String,variants:Array)->String:
	var names:=variants.duplicate();names.sort()
	return template+":"+",".join(names)

static func verify_profile(template:String,variants:Array,wings:Array,route:="",wave_id:="density_probe",pressure_revision:=0,double_rate:=false)->Dictionary:
	if wings.is_empty() and not double_rate:return _bad("No density wings")
	# Runtime Rooks only emit while their actual hull center is on-screen.
	# A muzzle on-screen during withdrawal is insufficient for a real volley.
	for wing in wings:
		if wing.size()!=5:continue
		var cadence:=preload("res://combat/strategy/rook_cadence.gd")
		var path:=FlightRoute.new()
		path.points=PackedVector2Array([Vector2(wing[0],-45),Vector2(wing[0],300),Vector2(wing[0],300),Vector2(wing[0],300),Vector2(wing[0],-45)])
		path.travel_seconds=wing[3]
		var clocks:=cadence.clocks(wing[2],wing[3],wing[4])
		for fire in clocks:
			if path.position_at(fire+1.0/60.0).y<0.0:return _bad("Finite wing hull exits before physical volley")
	var total:=-1;var delta:=999999
	for variant in variants:
		for right in [false,true]:
			var result:=compare_packet(template,variant,right,wings,route,wave_id,pressure_revision,double_rate)
			if not result.ok:return result
			if total<0:total=result.price
			if total!=result.price:return _bad("Different reserve cost inside pool")
			delta=mini(delta,result.overlap_delta)
	return {"ok":true,"total":total,"overlap_delta":delta}

## Reprice each admitted wing layout against the tuning revision. An unsafe
## original layout may be replaced only by a deterministic finite layout
## that proves the same duration, overlap gain, and equal pool debit.
static func derive_profile(base:Dictionary,meta:Dictionary,variants:Array,wave_id:StringName,stock:Dictionary,require_double:=false,allow_parent_layout:=true)->Dictionary:
	var candidates:Array=[stock.wings]
	if base.pressure_revision>=9:
		var parent:=base.duplicate(false);parent.pressure_revision=base.pressure_revision-1
		var previous:Dictionary={}
		# The recorded predecessor is only the starting layout, not a legality
		# result. Keep the entire revision-20 search and independent proof.
		# Unknown inputs, other revisions and ordinary historical profiles
		# retain the original exhaustive recursion.
		if allow_parent_layout and base.pressure_revision==20 and load("res://rc/private_scope.gd").cyclic_active():
			var hint:=CyclicParentLayouts.lookup(base.route,String(meta.template),variants,wave_id,stock.wings,require_double)
			if not hint.is_empty():previous={"wings":hint}
		if previous.is_empty():previous=derive_profile(parent,meta,variants,wave_id,stock,require_double,allow_parent_layout)
		if previous.is_empty():return {}
		stock={"wings":previous.wings};candidates=[previous.wings]
	# These two actual route slots also have directed branch hazards. Choose
	# their regular and double-rate common layout using the all-variant
	# directed proof (early evasion and every volatile death window).
	if require_double and wave_id==&"r18_dive_screen":
		candidates.push_front([[140.0,2.4,2.4,4.3]])
	if require_double and wave_id==&"r19_furnace_flank":
		candidates.push_front([[140.0,0.0,1.8,4.3]])
	# Change arrival offset, not warning/escape mechanics, when the shared
	# base made a formerly legal combination overlap illegally.
	if stock.wings.size()==1:
		for offset in [0.0,0.6,1.2,1.8,2.4,3.0,3.6,4.2]:
			var wing:Array=stock.wings[0].duplicate();wing[1]=offset
			if [wing] not in candidates:candidates.append([wing])
	if base.pressure_revision>=4:
		# The same wider aiming group may need a different physical flank
		# and arrival configuration. Reprove every candidate and all mirrors.
		for i in stock.wings.size():
			for x:float in [140.0,220.0,500.0,580.0]:
				for offset:float in [0.0,.6,1.2,1.8,2.4,3.0,3.6,4.2]:
					var wing:Array=stock.wings[i].duplicate();wing[0]=x;wing[1]=offset
					var layout:Array=stock.wings.duplicate(true);layout[i]=wing
					if layout not in candidates:candidates.append(layout)
	# Expert's existing pairs can need a simultaneous arrival phase after
	# a shared base timing update, without removing either physical wing.
	if base.pressure_revision>=5 and not require_double and stock.wings.size()==2:
		for phase in [2.4,0.0,.6,1.2,1.8,3.0,3.6,4.2]:
			var layout:Array=stock.wings.duplicate(true)
			for wing in layout:wing[1]=phase
			if layout not in candidates:candidates.append(layout)
	# A regular profile must also admit its same-hull double-rate descendant.
	# Choose the common regular layout once; never remove a wing only in ×2.
	if require_double:
		for i in stock.wings.size():
			for offset:float in [0.0,.6,1.2,1.8,2.4,3.0,3.6,4.2]:
				for fire:float in [1.8,2.1,2.4,2.7]:
					var wing:Array=stock.wings[i].duplicate();wing[1]=offset;wing[2]=fire
					var layout:Array=stock.wings.duplicate(true);layout[i]=wing
					if layout not in candidates:candidates.append(layout)
	for wings in candidates:
		var proof:=verify_profile(meta.template,variants,wings,base.route,String(wave_id),base.pressure_revision)
		if not proof.ok:continue
		if require_double:
			var faster:=verify_profile(meta.template,variants,wings,base.route,String(wave_id),base.pressure_revision,true)
			if not faster.ok or faster.total<=proof.total:continue
		return {"q":proof.total,"delta":proof.overlap_delta,"wings":wings}
	return {}

## Stronger density is generated from the already admitted first level.
## Additional physical wing occupies a distinct lane, and its own finite
## route and volleys are priced by the same source proof. The first-level
## layout is never removed or weakened. Some packets have no safe extra
## layout; their existing receipt stays intact and the aggregate reports it.
static func derive_second_level(base:Dictionary,meta:Dictionary,variants:Array,wave_id:StringName,first:Dictionary)->Dictionary:
	var stock:Array=first.wings
	# If simultaneous hull slots are already saturated, extend the visible
	# firing station within the existing packet envelope. Retain the first
	# firing clock, and prove finite extra volleys with the paid cadence.
	for i in stock.size():
		var original:Array=stock[i]
		for travel:float in [5.0,5.4,5.8,6.2]:
			if travel<=float(original[3]):continue
			for cadence:int in [2,3]:
				var wing:Array=original.slice(0,4);wing[3]=travel;wing.append(cadence)
				var wings:Array=stock.duplicate(true);wings[i]=wing
				var proof:=verify_profile(meta.template,variants,wings,base.route,String(wave_id),base.pressure_revision)
				if proof.ok and proof.total>first.q and proof.overlap_delta>=first.delta:
					return {"q":proof.total,"delta":proof.overlap_delta,"wings":wings,"first_q":first.q,"first_delta":first.delta,"first_wings":stock}
	for x:float in [220.0,500.0,580.0,140.0]:
		if stock.any(func(wing):return is_equal_approx(float(wing[0]),x)):continue
		for offset:float in [1.2,0.0,2.4,3.6,.6,1.8,3.0,4.2]:
			var wings:Array=stock.duplicate(true);wings.append([x,offset,2.1,4.3])
			var proof:=verify_profile(meta.template,variants,wings,base.route,String(wave_id),base.pressure_revision)
			if proof.ok and proof.total>first.q and proof.overlap_delta>=first.delta:
				return {"q":proof.total,"delta":proof.overlap_delta,"wings":wings,"first_q":first.q,"first_delta":first.delta,"first_wings":stock}
	return {"q":first.q,"delta":first.delta,"wings":stock,"first_q":first.q,"first_delta":first.delta,"first_wings":stock}

const AuthoredRate:=preload("res://combat/pressure/authored_direct_rate.gd")

static func compile(route:String,seed:String,expert:=false,paced_expert:=false,historical_normal:=false,historical_paced:=false,pressure_revision:=0,density_level:=1)->Dictionary:
	if density_level not in [1,2] or (density_level==2 and (pressure_revision==0 or expert)):return _bad("Unadmitted derived density setting")
	if not Dynamic.NormalRecipes.has(route):return _bad("Unknown full Bullet route")
	if paced_expert and not expert:return _bad("Expert pacing requires Expert mode")
	if historical_normal and expert:return _bad("Historical Normal density cannot be Expert")
	if historical_paced and (not expert or not paced_expert or historical_normal):return _bad("Historical paced density requires released Expert Bullet mode")
	var base:=Dynamic.compile(route,seed,("r38_expert" if paced_expert else "r30_expert") if expert else Dynamic.NormalRecipes[route],historical_normal,historical_paced,pressure_revision)
	if not Dynamic.verify(base):return _bad("Exact matched Normal source missing")
	var encounter:=base.encounter.duplicate(false) as CombatEncounter
	encounter.id=EXPERT_ID if expert else ID
	encounter.enemies=base.encounter.enemies.duplicate()
	encounter.routes=base.encounter.routes.duplicate()
	encounter.clear_conditions=base.encounter.clear_conditions.duplicate()
	encounter.waves=base.encounter.waves.duplicate()
	var profiles:={}
	var reserved:Dictionary={}
	if density_level==2:
		var recipe:=load("res://combat/strategy/campaign_strategy_recipe.gd")
		var domain:=preload("res://combat/core_attempt_seed.gd").BULLET_CAMPAIGN
		reserved=recipe.rules(route,domain)
	var base_catalog:=Catalog.new(base.encounter,Dynamic.Field.CLASSIC)
	for index in encounter.waves.size():
		var original:WaveDefinition=base.encounter.waves[index]
		if not base.added.has(original.id):continue
		var metadata:Dictionary=base.added[original.id]
		# Matched actual Armada runs exposed the time cost of always
		# distracting from the Courier. Preserve alternate original
		# orders packets, while densifying the other 19 of 23.
		var variants:Array=base.pools[original.id].prices.keys() if base.pools.has(original.id) else [metadata.variant]
		if route=="final_armada" and metadata.template=="fleet_orders" and String(original.id).get_slice("_",2).to_int()%2==1:
			# Regular intentionally has no added wings here. ×2 still doubles
			# the real base firing actors, preserving exactly zero added wings.
			if density_level==2 and pressure_revision>=5:
				var faster:=verify_profile(metadata.template,variants,[],route,String(original.id),pressure_revision,true)
				if not faster.ok:return _bad("Rate-only profile rejected "+String(original.id)+": "+faster.reason)
				var first_q:int=base.pools[original.id].prices.values()[0] if base.pools.has(original.id) else 0
				if first_q==0:
					for row in base.receipts:
						if row.wave==original.id:first_q=row.debit_q;break
				profiles[original.id]={"q":faster.total,"delta":faster.overlap_delta,"wings":[],"first_q":first_q,"first_delta":0,"first_wings":[]}
			continue
		var key:=group_key(metadata.template,variants)
		var density:=profile_for(key,expert,original.id,paced_expert and not historical_paced,historical_normal)
		if density.is_empty():return _bad("Uncalibrated actual packet pool "+key)
		if pressure_revision!=0:
			density=derive_profile(base,metadata,variants,original.id,density,pressure_revision>=5 and not expert)
			if density.is_empty():return _bad("No legal derived layout "+String(original.id))
			if density_level==2 and pressure_revision>=5:
				var rate:=verify_profile(metadata.template,variants,density.wings,route,String(original.id),pressure_revision,true)
				if not rate.ok:return _bad("Double rate profile rejected "+String(original.id)+": "+rate.reason)
				density={"q":rate.total,"delta":rate.overlap_delta,"wings":density.wings,"first_q":density.q,"first_delta":density.delta,"first_wings":density.wings}
			elif density_level==2:
				if reserved.has(original.id):
					density={"q":density.q,"delta":density.delta,"wings":density.wings,"first_q":density.q,"first_delta":density.delta,"first_wings":density.wings}
				else:density=derive_second_level(base,metadata,variants,original.id,density)
		profiles[original.id]=density
	# The revision-2 Expert hybrid may exhaust the finite 4096-quarter
	# ledger after adding extra wing durability. Keep the shared base
	# unchanged; reserve room for the existing directed grammar. Reduce
	# optional second wings only, never a protected/strategy packet or
	# the first density wing. Every alternate layout is independently priced.
	# 128q is a conservative technical reserve over the measured Expert
	# grammar premiums in the initial source census (35-67q); the exact
	# final grammar still must verify the entire route under 4096.
	var reductions:Array=[]
	if pressure_revision in [2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17] and expert:
		var reserve_limit:=Dynamic.sector_q_limit(pressure_revision)-128
		var estimated:int=base.total_q
		for row in base.receipts:
			if profiles.has(row.wave):estimated+=profiles[row.wave].q-row.debit_q
		if estimated>reserve_limit:
			var recipe:=load("res://combat/strategy/campaign_strategy_recipe.gd")
			var domain:=preload("res://combat/core_attempt_seed.gd").EXPERT_BULLET_CAMPAIGN
			var protected:Dictionary=recipe.rules(route,domain)
			for pair in recipe.return_rules(base,domain):protected[pair.from_wave]=true;protected[pair.to_wave]=true
			var ids:Array=profiles.keys();ids.sort()
			for id in ids:
				if estimated<=reserve_limit:break
				var current:Dictionary=profiles[id]
				if protected.has(id) or current.wings.size()<2:continue
				var meta:Dictionary=base.added[id]
				var variants:Array=base.pools[id].prices.keys() if base.pools.has(id) else [meta.variant]
				var wings:Array=[current.wings[0]]
				var proof:=verify_profile(meta.template,variants,wings,route,String(id),pressure_revision)
				if not proof.ok or proof.total>=current.q:continue
				reductions.append({"wave":id,"from_q":current.q,"to_q":proof.total})
				estimated-=current.q-proof.total
				profiles[id]={"q":proof.total,"delta":proof.overlap_delta,"wings":wings}
			if estimated>reserve_limit:return _bad("Insufficient optional Expert density budget %d after %d reductions"%[estimated,reductions.size()])
	for index in encounter.waves.size():
		var original:WaveDefinition=base.encounter.waves[index]
		if not profiles.has(original.id):
			if density_level==2 and pressure_revision>=5 and not base.added.has(original.id) and original.terminal_encounter==null:
				var changed:=original.duplicate(false) as WaveDefinition
				changed.spawns=original.spawns.duplicate()
				changed.groups=original.groups.duplicate()
				changed.curves=original.curves.duplicate()
				encounter.waves[index]=changed
				AuthoredRate.apply(encounter,changed)
			continue
		var density:Dictionary=profiles[original.id]
		var metadata:Dictionary=base.added[original.id]
		var wave:=original.duplicate(false) as WaveDefinition
		wave.spawns=original.spawns.duplicate()
		wave.groups=original.groups.duplicate()
		wave.curves=original.curves.duplicate()
		wave.rails=original.rails.duplicate()
		wave.tethers=original.tethers.duplicate()
		encounter.waves[index]=wave
		for i in density.wings.size():
			add_wing(encounter,wave,String(wave.id)+"_bh_"+str(i),metadata.right,density.wings[i],route,pressure_revision)
		if density_level==2 and pressure_revision>=5:apply_double_rate(encounter,wave)
	var catalog:=Catalog.new(encounter,Dynamic.Field.CLASSIC)
	if not catalog.errors.is_empty():return _bad(str(catalog.errors))
	var total:=0;var overlap:=0;var gates:={};var receipts:Array[Dictionary]=[]
	var evidence:={}
	var authored_rate:={}
	for index in encounter.waves.size():
		var wave:=encounter.waves[index]
		var row:Dictionary=base.receipts[index].duplicate()
		var cost:int=row.debit_q
		if profiles.has(wave.id):
			var old:=Dynamic.legality(base.encounter.waves[index],base_catalog)
			var new:=Dynamic.legality(wave,catalog)
			var price:=Dynamic.new_price(wave,catalog)
			if not old.ok or not new.ok or not price.ok:return _bad("Actual invalid matched density "+String(wave.id))
			var delta:=overlap_ticks(new)-overlap_ticks(old)
			if price.total!=profiles[wave.id].q or price.total<=cost or delta<profiles[wave.id].delta or new.geometry.duration>old.geometry.duration:return _bad("Actual same-time density mismatch "+String(wave.id))
			evidence[wave.id]={"base_q":cost,"density_q":price.total,"overlap_delta":delta,"base_ticks":old.geometry.duration,"density_ticks":new.geometry.duration,"proof":new}
			if pressure_revision!=0:evidence[wave.id].wings=profiles[wave.id].wings
			if density_level==2:
				evidence[wave.id].first_q=profiles[wave.id].first_q
				evidence[wave.id].first_delta=profiles[wave.id].first_delta
				evidence[wave.id].first_wings=profiles[wave.id].first_wings
			cost=price.total;overlap+=delta
		elif density_level==2 and pressure_revision>=5 and not base.added.has(wave.id) and wave.terminal_encounter==null:
			var direct:=AuthoredRate.prove(wave,catalog)
			if not direct.ok:return _bad("Original direct subcertificate rejected "+String(wave.id)+": "+direct.reason)
			if not direct.rows.is_empty() or not direct.get("projection_rows",[]).is_empty():
				authored_rate[wave.id]=direct
				cost+=direct.premium_q
		row.start_q=total;total+=cost;row.end_q=total;row.debit_q=cost
		if row.kind=="gate":gates[wave.id]=row.start_q
		row.make_read_only();receipts.append(row)
	if gates.size()!=2 or receipts.back().kind!="terminal" or total<=base.total_q or not Dynamic.sector_q_fits(pressure_revision,total) or overlap<=0 or evidence.size()!=profiles.size() or evidence.size()<ceili(float(base.added.size())*.65):return _bad("Incomplete actual density ledger q=%d cap=%d base=%d overlap=%d evidence=%d profiles=%d added=%d"%[total,Dynamic.sector_q_limit(pressure_revision),base.total_q,overlap,evidence.size(),profiles.size(),base.added.size()]) if pressure_revision>=16 else _bad("Incomplete actual density ledger")
	receipts.make_read_only()
	var manifest:={"ok":true,"version":2 if paced_expert else VERSION,"mode":"expert_bullet_campaign" if expert else "bullet_campaign","route":route,"seed":seed,"base":base,"encounter":encounter,"base_signature":base.source_signature,"source_signature":Signature.signature(encounter),"receipts":receipts,"total_q":total,"gates":gates,"overlap_ticks":overlap,"evidence":evidence}
	if pressure_revision!=0:manifest.pressure_revision=pressure_revision
	if not reductions.is_empty():manifest.expert_density_reductions=reductions
	if density_level==2:
		var increased:=0
		for proof in evidence.values():increased+=int(proof.density_q>proof.first_q)
		if increased==0:return _bad("No stronger certified density in route")
		manifest.density_level=2
		manifest.increased_packets=increased
		if pressure_revision>=5:
			manifest.rate_profile=2
			manifest.authored_rate=authored_rate
	if historical_normal:manifest.historical_normal=true
	if historical_paced:manifest.historical_paced=true
	manifest.make_read_only()
	return manifest

# Independently reconstructed reference, restricted to the fixed RC7 bank.
static var _reference_cache := preload("res://shared/verification_reference_cache.gd").new()

static func verify(candidate:Dictionary)->bool:
	if not candidate.is_read_only() or not candidate.get("ok",false) or candidate.get("version") not in [VERSION,2] or candidate.get("mode") not in ["bullet_campaign","expert_bullet_campaign"] or candidate.get("route") is not String or candidate.get("seed") is not String or candidate.get("base") is not Dictionary or candidate.get("encounter") is not CombatEncounter or candidate.get("receipts") is not Array or not candidate.receipts.is_read_only():return false
	for row in candidate.receipts:
		if row is not Dictionary or not row.is_read_only():return false
	if candidate.has("historical_normal") and candidate.historical_normal!=true:return false
	if candidate.has("historical_paced") and candidate.historical_paced!=true:return false
	var eligible:bool=load("res://rc/private_scope.gd").cyclic_active() and candidate.get("pressure_revision",0)==20
	var expected:Dictionary={}
	# Approved fixed-bank build certification supplies detached expectations
	# only for the exact active scene/attempt and candidate object. Existing
	# source signatures, receipts, base checks and fallback all remain.
	if eligible and OS.has_feature("starfall_rc7_certified_sources"):
		expected=load("res://rc/certified_source_registry.gd").certified_reference(candidate,"density")
	if expected.is_empty() and eligible:expected=_reference_cache.get_reference(candidate)
	if expected.is_empty():
		expected=compile(candidate.route,candidate.seed,candidate.mode=="expert_bullet_campaign",candidate.version==2,candidate.get("historical_normal",false),candidate.get("historical_paced",false),candidate.get("pressure_revision",0),candidate.get("density_level",1))
		if eligible:_reference_cache.remember(candidate,expected,["base","encounter"])
	if not expected.ok or expected.size()!=candidate.size():return false
	for key in expected:
		if key not in ["base","encounter"] and expected[key]!=candidate.get(key):return false
	return Dynamic.verify(candidate.base) and candidate.base.source_signature==expected.base_signature and Signature.signature(candidate.encounter)==expected.source_signature
