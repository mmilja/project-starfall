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

static func apply_packet(enc:CombatEncounter,w:WaveDefinition,route:String)->Dictionary:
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
	var catalog:=Catalog.new(enc)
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
