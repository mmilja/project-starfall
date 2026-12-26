extends RefCounted

## Current source qualification, not an ordinary save capability. Route
## additions are deliberate; an unimplemented sector keeps its exact base.
const Grammar:=preload("res://combat/strategy/strategy_grammar.gd")
const Seed:=preload("res://combat/core_attempt_seed.gd")
const VERSION:=1

static func rules(route:String,mode:StringName,expert_extension:=true)->Dictionary:
	if mode==Seed.BULLET_CAMPAIGN:
		var chosen:=rules(route,Seed.NORMAL)
		# Dense mode cannot stack an uncertified death fan onto already full lanes.
		for id in chosen.keys():
			if chosen[id].kind==&"volatile_target" and route!="orbital_defense":chosen.erase(id)
		var cadence:={"orbital_defense":[&"r18_entry_sweep",&"r18_entry_patrol",&"r18_last_sweep"],"dead_colony":[&"r19_approach_rail",&"r19_loading_rail",&"r19_furnace_rail"],"crimson_nebula":[&"r20_2_4",&"r20_4_2",&"r20_5_4"],"the_hive":[&"r21_1_4",&"r21_4_3",&"r21_5_1"],"event_horizon":[&"r22_1_5",&"r22_3_4",&"r22_5_4"],"final_armada":[&"r23_1_5",&"r23_2_3",&"r23_3_7"]}
		for id in cadence.get(route,[]):chosen[id]={"kind":&"bullet_cadence3","early":false}
		var volatile:={"dead_colony":&"r19_furnace_flank","crimson_nebula":&"r20_5_4","the_hive":&"r21_4_3","event_horizon":&"r22_5_5","final_armada":&"r23_3_3"}
		if volatile.has(route):chosen[volatile[route]]={"kind":&"bullet_volatile_late" if route=="dead_colony" else &"volatile_target","early":false}
		return chosen
	if mode==Seed.EXPERT_BULLET_CAMPAIGN:
		var chosen:=rules(route,Seed.BULLET_CAMPAIGN)
		var expert:=rules(route,Seed.EXPERT,false)
		for id in expert:
			if expert[id].kind in [&"expert_defense",&"expert_rook"]:chosen[id]=expert[id]
			elif expert[id].kind==&"expert_defense_tight":chosen[id]=expert[id]
		# Independent dense mode: preserve visible original groups when the
		# later protected arrival would overlap an already paid projectile.
		for id in chosen.keys():
			if chosen[id].kind==&"hive_delivery":chosen[id]={"kind":&"hive_support","early":false}
			elif chosen[id].kind==&"volatile_target":chosen[id]={"kind":&"bullet_volatile_tail","early":false}
		if route=="orbital_defense":chosen.erase(&"r18_patrol_relief")
		if route=="dead_colony":chosen.erase(&"r19_approach_patrol")
		if route=="the_hive":chosen[&"r21_3_3"]={"kind":&"bullet_volatile_tail","early":false}
		if route=="final_armada":chosen[&"r23_3_7"]={"kind":&"volatile_target","early":false}
		if expert_extension:
			var extra:={"orbital_defense":[&"r18_patrol_relief",&"expert_defense"],"dead_colony":[&"r19_gantry_rail",&"expert_defense"],"crimson_nebula":[&"r20_3_1",&"expert_rook"],"the_hive":[&"r21_1_2",&"expert_defense"],"event_horizon":[&"r22_1_4",&"expert_defense"],"final_armada":[&"r23_1_6",&"expert_rook"]}
			if extra.has(route):chosen[extra[route][0]]={"kind":extra[route][1],"early":false}
		return chosen
	if mode==Seed.EXPERT:
		var chosen:=rules(route,Seed.NORMAL)
		var defense:={"orbital_defense":&"r18_last_sweep","dead_colony":&"r19_loading_rail","crimson_nebula":&"r20_2_4","the_hive":&"r21_4_3","event_horizon":&"r22_2_3","final_armada":&"r23_2_3"}
		var lateral:={"orbital_defense":&"r18_entry_patrol","dead_colony":&"r19_salvage_rail","crimson_nebula":&"r20_2_2","the_hive":&"r21_4_3","event_horizon":&"r22_1_5","final_armada":&"r23_3_3"}
		if defense.has(route):
			chosen[defense[route]]={"kind":&"expert_defense_tight" if route in ["the_hive","event_horizon"] else &"expert_defense","early":false}
		if lateral.has(route) and not chosen.has(lateral[route]):chosen[lateral[route]]={"kind":&"expert_rook","early":false}
		# RC7 Expert tactics are deliberately independent of the dense
		# hybrid until its combined safety/pacing pass. Preserve all prior
		# regular and dense source signatures and their cadence witnesses.
		if expert_extension:
			var extra:={
				"orbital_defense":[&"r18_entry_sweep",&"expert_defense"],
				"dead_colony":[&"r19_gantry_rail",&"expert_defense"],
				"crimson_nebula":[&"r20_3_1",&"expert_rook"],
				"the_hive":[&"r21_1_2",&"expert_defense"],
				"event_horizon":[&"r22_1_4",&"expert_defense"],
				"final_armada":[&"r23_1_6",&"expert_rook"],
			}
			if extra.has(route):chosen[extra[route][0]]={"kind":extra[route][1],"early":false}
		return chosen
	if mode!=Seed.NORMAL:return {}
	if route=="dead_colony":return {
		&"r19_approach_patrol":{"kind":&"commander_sync","early":false},
		&"r19_salvage_dive":{"kind":&"evasive","early":false},
		&"r19_salvage_link":{"kind":&"support_control","early":false},
		&"r19_gantry_dive":{"kind":&"evasive","early":false},
		&"r19_furnace_flank":{"kind":&"volatile_target","early":false},
	}
	if route=="crimson_nebula":return {
		&"r20_1_2":{"kind":&"evasive","early":false},
		&"r20_1_4":{"kind":&"commander_alternate","early":false},
		&"r20_2_3":{"kind":&"support_control","early":false},
		&"r20_4_4":{"kind":&"volatile_target","early":false},
	}
	if route=="the_hive":return {
		&"r21_1_1":{"kind":&"hive_delivery","early":false},
		&"r21_1_3":{"kind":&"evasive","early":false},
		&"r21_2_2":{"kind":&"support_control","early":false},
		&"r21_3_3":{"kind":&"volatile_target","early":false},
		&"r21_5_3":{"kind":&"commander_sync","early":false},
	}
	if route=="event_horizon":return {
		&"r22_1_1":{"kind":&"lens_control","early":false},
		&"r22_1_3":{"kind":&"evasive","early":false},
		&"r22_3_1":{"kind":&"lens_control","early":false},
		&"r22_3_3":{"kind":&"evasive","early":false},
		&"r22_5_3":{"kind":&"volatile_target","early":false},
	}
	if route=="final_armada":return {
		&"r23_1_1":{"kind":&"fleet_control","early":false},
		&"r23_1_4":{"kind":&"hive_delivery","early":false},
		&"r23_2_2":{"kind":&"fleet_control","early":false},
		&"r23_3_1":{"kind":&"fleet_control","early":false},
		&"r23_3_5":{"kind":&"volatile_target","early":false},
	}
	if route!="orbital_defense":return {}
	return {
		&"r18_dive_screen":{"kind":&"evasive","early":true},
		&"r18_relay_patrol":{"kind":&"support_control","early":false},
		&"r18_protected_flank":{"kind":&"volatile_target","early":false},
		&"r18_patrol_relief":{"kind":&"commander_sync","early":false},
	}

static func return_rules(base:Dictionary,mode:StringName)->Array:
	if mode not in [Seed.NORMAL,Seed.EXPERT,Seed.BULLET_CAMPAIGN,Seed.EXPERT_BULLET_CAMPAIGN]:return []
	var pair:Array=[]
	match base.get("route",""):
		"orbital_defense":pair=[&"r18_crossfire",&"r18_escort_sweep"]
		"dead_colony":pair=[&"r19_conveyor_rail",&"r19_conveyor_flank"]
		"crimson_nebula":pair=[&"r20_3_2",&"r20_3_3"]
		"the_hive":pair=[&"r21_3_1",&"r21_3_4"]
		"event_horizon":pair=[&"r22_2_2",&"r22_2_5"]
		"final_armada":pair=[&"r23_2_6",&"r23_2_8"]
		_:return []
	# Both actual finite packets share the authored boundary, but their
	# seeded order can reverse. Always reserve the later actual slot.
	var before:StringName=&""
	var after:StringName=&""
	for row in base.get("receipts",[]):
		if row.wave not in pair:continue
		if before.is_empty():before=row.wave
		else:after=row.wave
	if before.is_empty() or after.is_empty():return []
	if base.get("route")=="the_hive" and mode in [Seed.NORMAL,Seed.EXPERT]:return [{"from_wave":before,"actor":StringName(String(before)+"_left"),"to_wave":after,"return_ids":[StringName(String(after)+"_leader"),StringName(String(after)+"_left"),StringName(String(after)+"_right")]}]
	if base.get("route") in ["event_horizon","final_armada","the_hive"]:return [{"from_wave":before,"actor":StringName(String(before)+"_relief"),"to_wave":after,"return_ids":[StringName(String(after)+"_relief")]}]
	return [{"from_wave":before,"actor":StringName(String(before)+"_lead"),"to_wave":after,"return_ids":[StringName(String(after)+"_relief")]}]

static func demo_rules(route:String,mode:StringName)->Array:
	if mode!=Seed.NORMAL:return []
	if route=="dead_colony":return [
		{"wave":&"r19_approach_rail","owner":&"r19_approach_rail_lead","module":&"rail_capacitor","early":false},
		{"wave":&"r19_salvage_dive","owner":&"r19_salvage_dive_relief","module":&"sweep_disc","early":false},
		{"wave":&"r19_salvage_link","owner":&"r19_salvage_link_relief","module":&"anchor_shot","early":false},
	]
	if route=="crimson_nebula":return [
		{"wave":&"r20_1_2","owner":&"r20_1_2_relief","module":&"threadbeam","early":false},
		{"wave":&"r20_4_2","owner":&"r20_4_2_relief","module":&"flare_cannon","early":false},
	]
	if route=="the_hive":return [
		{"wave":&"r21_1_3","owner":&"r21_1_3_relief","module":&"interceptor_pod","early":false},
		{"wave":&"r21_4_3","owner":&"r21_4_3_relief","module":&"relay_pod","early":false},
	]
	if route=="final_armada":return [
		{"wave":&"r23_1_2","owner":&"r23_1_2_relief","module":&"signal_dart","early":false},
	]
	if route!="orbital_defense":return []
	return [
		{"wave":&"r18_entry_patrol","owner":&"r18_entry_patrol_lead","module":&"plasma_spreader","early":true},
		{"wave":&"r18_relay_patrol","owner":&"r18_relay_patrol_relief","module":&"crossline_cannon","early":true},
		{"wave":&"r18_dive_screen","owner":&"r18_dive_screen_relief","module":&"warden_missile_rack","early":true},
		{"wave":&"r18_last_sweep","owner":&"r18_last_sweep_lead","module":&"warden_plasma_cannon","early":false},
	]

static func compile(base:Dictionary,seed:Dictionary)->Dictionary:
	var selected:=rules(base.get("route",""),seed.get("director",&""))
	if selected.is_empty():return {}
	return Grammar.compile(base,seed,selected,false,return_rules(base,seed.get("director",&"")),demo_rules(base.get("route",""),seed.get("director",&"")),(seed.get("director",&"")==Seed.NORMAL and base.get("pressure_revision",0)==0))

static func verify(candidate:Dictionary,base:Dictionary,seed:Dictionary)->bool:
	return not candidate.is_empty() and not candidate.get("lab_seed",true) and is_same(candidate.get("base"),base) and candidate.get("seed")==seed and candidate.get("rules")==rules(base.get("route",""),seed.get("director",&"")) and candidate.get("return_rules",[])==return_rules(base,seed.get("director",&"")) and candidate.get("demo_rules",[])==demo_rules(base.get("route",""),seed.get("director",&"")) and candidate.has("normal_ramp")== ((seed.get("director",&"")==Seed.NORMAL and base.get("pressure_revision",0)==0)) and Grammar.verify(candidate)
