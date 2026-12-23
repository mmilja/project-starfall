extends SceneTree

const Enemy:=preload("res://combat/encounters/enemy_definition.gd")
const Presentation:=preload("res://combat/enemy_presentation.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Recipe:=preload("res://combat/strategy/campaign_strategy_recipe.gd")
const Seed:=preload("res://combat/core_attempt_seed.gd")
const Pacing:=preload("res://combat/pressure/hardening_pacing.gd")
const HISTORICAL:={"opening_waves":"363ddac80a4cf9cf1a20c4d3f9ab73691806ea67d836316ea850d4169d09700b","dead_colony":"9f7135521ce4bc02e5b15d14acb5d5e74f2a76554d5e57addc1737bb32ab1375","crimson_nebula":"aef92d0807e4e5a108d7a7d9a499e6d426700559f5482fbcdb9d1971e65be1fc","hive":"59e6447f27af9c17e406ff72b60441457328a77fbe36da022098c2fd61fdde99","event_horizon":"e72dc6bef4c035aaccc3cfe3c699e1845b25cd9dc5f0629ce682fe2f2930da19","final_armada":"029c035e90841168d7e154d2a4bdd936954961f418f541ffe42d91ec98e41f05"}
var failures:=0
func check(ok:bool,label:String)->void:
	if not ok:failures+=1;printerr(label)

func _initialize()->void:
	call_deferred("verify")

func verify()->void:
	for name in HISTORICAL:
		var enc:=load("res://combat/encounters/"+name+".tres") as CombatEncounter
		check(Pacing.signature(enc)==HISTORICAL[name],"Exact historical empty-model signature "+name)
		check(Catalog.new(enc).errors.is_empty(),"Historical source valid "+name)
	var def:=Enemy.new();def.id=&"packet_original_renamed";def.behavior=Enemy.Behavior.TARGET
	var before:=Pacing.signature(def)
	def.model_id=&"coordinator"
	check(before!=Pacing.signature(def),"Explicit model authenticated by source signature")
	var copy:=def.duplicate(false) as EnemyDefinition;copy.id=&"another_materialized_name"
	check(copy.model_key()==&"coordinator" and Presentation.role_key(copy)=="coordinator","Copy preserves model independently of ID")
	check(Presentation.role_hull(copy)==Presentation.role_hull_by_key("coordinator") and Presentation.role_hull(copy)!=Presentation.role_hull_by_key("scout"),"Correct actual hull resolved")
	copy.model_id=&"rook";check(not copy.model_compatible(),"Cross-behavior spoof rejected")
	copy.model_id=&"invented_unregistered_model";check(not copy.model_compatible(),"Unknown model rejected")
	var witnesses:={}
	for route in ["the_hive","event_horizon","final_armada"]:
		var dynamic:=Dynamic.compile(route,"0000000000001234",Dynamic.NormalRecipes[route])
		check(dynamic.get("ok",false) and Dynamic.verify(dynamic),"Actual verified generated route "+route+": "+str(dynamic.get("reason","")))
		if not dynamic.get("ok",false):continue
		var enc:CombatEncounter=dynamic.encounter
		check(Catalog.new(enc).errors.is_empty(),"Materialized catalog valid")
		for enemy in enc.enemies:
			if enemy.model_id not in [&"coordinator",&"escort",&"lens"]:continue
			var model:StringName=enemy.model_id
			witnesses[model]=int(witnesses.get(model,0))+1
			check(Presentation.role_key(enemy)==String(model) and Presentation.role_hull(enemy)!=Presentation.role_hull_by_key("scout"),"Materialized target hull not Scout")
		# Forge same-behavior identity (not only a cross-enum value):
		# a valid art key must still match the exact authored group/curve.
		var forged:=enc.duplicate(true) as CombatEncounter
		var targets:=forged.enemies.filter(func(e):return e.model_id in [&"coordinator",&"escort",&"lens"])
		check(not targets.is_empty(),"Generated TARGET source fixture")
		if not targets.is_empty():
			targets[0].model_id=&"scout"
			check(not Catalog.new(forged).errors.is_empty(),"Forged same-behavior context rejected")
			check(Pacing.signature(forged)!=Pacing.signature(enc),"Forged identity changes authenticated source")
	check(witnesses.size()==3,"All three generated TARGET identities exercised")
	var seed:=Seed.derive("%032x"%19002,Seed.NORMAL)
	var base:=Dynamic.compile("dead_colony","%016x"%seed.enemy,Dynamic.NormalRecipes.dead_colony)
	var colony:=Recipe.compile(base,seed) if base.get("ok",false) else {}
	check(colony.get("ok",false) and Recipe.verify(colony,base,seed),"Actual paid Colony rail demo: "+str(colony.get("reason","")))
	var panels:=0
	if colony.get("ok",false):
		var catalog:=Catalog.new(colony.encounter)
		for wave in colony.encounter.waves:
			for spawn in wave.spawns:
				if spawn.demo_rail_panel_for.is_empty():continue
				var panel:EnemyDefinition=catalog.enemies[spawn.enemy_id]
				check(panel.model_id==&"escort" and Presentation.role_key(panel)=="escort","Physical rail witness uses its actual Escort body")
				panels+=1
	check(panels==1,"Exactly one actual finite rail witness")
	print("V03 model identity historical=",HISTORICAL.size()," witnesses=",witnesses," rail_panels=",panels," failures=",failures)
	quit(int(failures>0))
