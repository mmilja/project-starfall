extends RefCounted
## Q03 Normal-only authored pressure calibration. This never selects by fit,
## rank, player input, damage or score and never rewrites an active actor.
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Field:=preload("res://combat/combat_field.gd")
const Enemy:=preload("res://combat/encounters/enemy_definition.gd")
const Pacing:=preload("res://combat/pressure/hardening_pacing.gd")

# +2 HP prices as one individual quarter, with an additional premium
# wherever the authored simultaneous overlap requires it. This is roughly
# 1.5× for a 4 HP hull. Do not select protected or
# conditional actors, or touch a slot claimed by another source proof.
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


static func apply(encounter:CombatEncounter,route:String,forbidden:Dictionary)->Dictionary:
	if not HULLS.has(route):return {"ok":false,"reason":"Unknown pressure ramp route"}
	var hulls:Dictionary=HULLS[route]
	var floor_hulls:Dictionary=SECTOR_HULLS[route]
	var wanted:=hulls.size()+floor_hulls.size()+int(route=="the_hive")
	var changes:Dictionary={}
	for i in encounter.waves.size():
		var wave:WaveDefinition=encounter.waves[i]
		var hive:=route=="the_hive" and wave.id==HIVE_WAVE
		var raised:=floor_hulls.has(wave.id)
		if not hive and not raised and not hulls.has(wave.id):continue
		if wave.id in forbidden or wave.terminal_encounter!=null:return {"ok":false,"reason":"Pressure ramp overlaps a reserved wave"}
		var catalog:=Catalog.new(encounter,Field.CLASSIC)
		var before:=Dynamic.new_price(wave,catalog)
		if not before.ok:return {"ok":false,"reason":"Could not price exact pressure ramp baseline"}
		if hive:
			if wave.groups.size()!=1 or wave.groups[0].first_cue!=1.8 or wave.groups[0].lead!=0.8:
				return {"ok":false,"reason":"Hive group pressure baseline changed"}
			var replacement:=wave.duplicate(false) as WaveDefinition
			replacement.groups=wave.groups.duplicate()
			replacement.groups[0]=wave.groups[0].duplicate(false)
			replacement.groups[0].first_cue=1.35
			encounter.waves[i]=replacement
			wave=replacement
		else:
			var id:StringName=floor_hulls[wave.id][0] if raised else hulls[wave.id]
			var slots:=wave.spawns.filter(func(spawn):return spawn.id==id)
			if slots.size()!=1:return {"ok":false,"reason":"Missing selected pressure ramp actor"}
			var actor:SpawnEvent=slots[0]
			var stock:EnemyDefinition=catalog.enemies[actor.enemy_id]
			var clear:WaveClear=catalog.clears[wave.clear_id]
			if stock.behavior!=Enemy.Behavior.ROOK or actor.id in clear.required_carriers or not actor.reward_id.is_empty() or not actor.controlled_attack_id.is_empty() or actor.starting_damage!=0 or not actor.demonstration_module.is_empty():
				return {"ok":false,"reason":"Pressure ramp actor role changed"}
			var uses:=0
			for member in encounter.waves:
				for spawn in member.spawns:uses+=int(spawn.enemy_id==actor.enemy_id)
			if uses!=1:return {"ok":false,"reason":"Pressure ramp actor is not source-local"}
			var stronger:=stock.duplicate(false) as EnemyDefinition
			if raised:
				stronger.health=int(floor_hulls[wave.id][1])
				if stronger.health<=maxi(stock.health,ORBITAL_ROOK_HP) or stronger.health>2*ORBITAL_ROOK_HP:return {"ok":false,"reason":"Invalid orbital-anchored candidate hull"}
			else:
				stronger.health+=2
				if route=="orbital_defense" and stronger.health!=ORBITAL_ROOK_HP:return {"ok":false,"reason":"Orbital reference hull drifted"}
			encounter.enemies[encounter.enemies.find(stock)]=stronger
		catalog=Catalog.new(encounter,Field.CLASSIC)
		var after:=Dynamic.new_price(wave,catalog)
		var geometry:=Dynamic.legality(wave,catalog)
		if not catalog.errors.is_empty() or not after.ok or (not raised and after.total-before.total!=(0 if hive else (2 if route in ["dead_colony","final_armada"] else 1))) or (raised and (after.total<=before.total or after.total-before.total>8)) or not geometry.ok:
			return {"ok":false,"reason":"Repriced pressure ramp is not legal: %s (%s → %s; %s; %s)"%[wave.id,before.get("total"),after.get("total"),geometry.get("reason","legal"),catalog.errors]}
		changes[wave.id]={"old":before.total,"new":after.total,"source":Pacing.signature(wave)}
	return {"ok":true,"changes":changes} if changes.size()==wanted else {"ok":false,"reason":"Missing pressure ramp source"}
