extends RefCounted
## Version 1 shared source calibration, opt-in until qualified.
## Materialize before pool pricing or density construction, without live state.
const VERSION:=1
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Enemy:=preload("res://combat/encounters/enemy_definition.gd")
const HULLS:={"orbital_defense":{&"r18_entry_sweep":&"r18_entry_sweep_relief"},
	"dead_colony":{&"r19_salvage_rail":&"r19_salvage_rail_lead"},
	"crimson_nebula":{&"r20_2_4":&"r20_2_4_lead",&"r20_4_1":&"r20_4_1_lead"},
	"the_hive":{},"event_horizon":{},
	"final_armada":{&"r23_1_6":&"r23_1_6_lead",&"r23_2_5":&"r23_2_5_lead"}}
const HIVE_WAVE:=&"r21_2_1"
# Fixed HP bands, calibrated offline against the expected sector ranks.
# The production director never reads the player's actual rank. Sidegrade
# coverage, pierce and timing upgrades do not justify raw HP steps by default.
# Source evidence: ranks 3, 6, 8, 8, 9, 9; same-target damage nearly flat
# after rank 6. Keep a fixed later plateau instead of cancelling upgrades.
const ORBITAL_ROOK_HP:=8
const SECTOR_HULLS:={"orbital_defense":{},
	"dead_colony":{&"r19_loading_rail":[&"r19_loading_rail_relief",9]},
	"crimson_nebula":{&"r20_5_4":[&"r20_5_4_lead",9]},
	"the_hive":{&"r21_4_2":[&"r21_4_2_relief",9]},
	"event_horizon":{&"r22_5_4":[&"r22_5_4_relief",9]},
	"final_armada":{&"r23_3_7":[&"r23_3_7_relief",9]}}

static func _apply_existing(enc:CombatEncounter,w:WaveDefinition,route:String)->Dictionary:
	if not HULLS.has(route):return {"ok":false,"reason":"unknown shared route"}
	var hw:Dictionary=HULLS[route];var floor:Dictionary=SECTOR_HULLS[route]
	if route=="the_hive" and w.id==HIVE_WAVE:
		if w.groups.size()!=1 or w.groups[0].first_cue!=1.8 or w.groups[0].lead!=0.8:return {"ok":false,"reason":"group source mismatch"}
		w.groups=w.groups.duplicate();w.groups[0]=w.groups[0].duplicate(false);w.groups[0].first_cue=1.35
		return {"ok":true,"old_cue":1.8,"new_cue":1.35}
	if not floor.has(w.id) and not hw.has(w.id):return {"ok":true}
	var id:StringName=floor[w.id][0] if floor.has(w.id) else hw[w.id]
	var slots:=w.spawns.filter(func(a):return a.id==id)
	if slots.size()!=1:return {"ok":false,"reason":"missing selected actor"}
	var catalog:=Catalog.construction_indexes(enc)
	var a:SpawnEvent=slots[0];var e:EnemyDefinition=catalog.enemies[a.enemy_id]
	var clear:WaveClear=catalog.clears[w.clear_id]
	var uses:=0
	for member in enc.waves:
		for spawn in member.spawns:uses+=int(spawn.enemy_id==a.enemy_id)
	if uses!=1 or a.id in clear.required_carriers:return {"ok":false,"reason":"nonlocal actor or required carrier"}
	if e.behavior!=Enemy.Behavior.ROOK or a.starting_damage!=0 or not a.reward_id.is_empty() or not a.controlled_attack_id.is_empty() or not a.demonstration_module.is_empty():return {"ok":false,"reason":"actor role changed"}
	var new_health:int=int(floor[w.id][1]) if floor.has(w.id) else e.health+2
	if new_health<=e.health:return {"ok":false,"reason":"not a buff"}
	var replacement:=e.duplicate(false) as EnemyDefinition;replacement.health=new_health
	enc.enemies[enc.enemies.find(e)]=replacement
	return {"ok":true,"actor":id,"old_hp":e.health,"new_hp":new_health}

## Revision 2 is an experimental, role-specific exposure calibration.
## Short-lived direct fire actors rarely got a real attack opportunity in
## L20 (196/432 Normal flights emitted no bolts). Preserve fragile dive,
## support, protected cargo, controlled attacks and specialist windows.
## Additive even HP steps preserve stock shape/health variant price parity;
## actual packet proof and fixed route budgets still decide admission.
const EXPOSURE_HP:={&"rook":12,&"picket":8,&"ghostwing":12,&"broadside":10,&"dreadnought":18,&"wraith":6}
const LATER_EXPOSURE:={"orbital_defense":0,"dead_colony":2,"crimson_nebula":4,"the_hive":4,"event_horizon":6,"final_armada":6}

static func exposure_increment(model:StringName,route:String,revision:int)->int:
	return int(EXPOSURE_HP[model])+int(LATER_EXPOSURE[route]) if revision in [2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,19,20] and EXPOSURE_HP.has(model) and LATER_EXPOSURE.has(route) else 0

static func apply_packet(enc:CombatEncounter,w:WaveDefinition,route:String,revision:=VERSION)->Dictionary:
	if revision not in [VERSION,2]:return {"ok":false,"reason":"unknown source revision"}
	var baseline:=_apply_existing(enc,w,route)
	if not baseline.ok or revision==VERSION:return baseline
	var cat:=Catalog.construction_indexes(enc);var clear:WaveClear=cat.clears[w.clear_id]
	var changes:Array[Dictionary]=[]
	for a:SpawnEvent in w.spawns:
		var def:EnemyDefinition=cat.enemies[a.enemy_id]
		var model:=def.model_key()
		if not EXPOSURE_HP.has(model) or a.id in clear.required_carriers or not a.reward_id.is_empty() or not a.controlled_attack_id.is_empty() or not a.demonstration_module.is_empty() or a.starting_damage!=0 or not a.escort_id.is_empty():continue
		var uses:=0
		for member in enc.waves:
			for spawn in member.spawns:uses+=int(spawn.enemy_id==a.enemy_id)
		if w not in enc.waves:
			for spawn in w.spawns:uses+=int(spawn.enemy_id==a.enemy_id)
		if uses!=1:return {"ok":false,"reason":"Nonlocal exposure hull"}
		var replacement:=def.duplicate(false) as EnemyDefinition
		replacement.health+=exposure_increment(model,route,revision)
		enc.enemies[enc.enemies.find(def)]=replacement
		changes.append({"actor":a.id,"model":model,"from":def.health,"to":replacement.health})
	baseline.exposure=changes
	return baseline
