extends SceneTree
## Static source proof for current architecture. Compare the exact same
## enemy seed at the compiler boundary, independently of live mode seed
## namespaces. Report the Normal-only calibrated receipts that are
## absent when Bullet's parent is built. No source mutation.
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Density:=preload("res://combat/pressure/bullet_campaign_library.gd")
const Grammar:=preload("res://combat/strategy/strategy_grammar.gd")
const Recipe:=preload("res://combat/strategy/campaign_strategy_recipe.gd")
const Seed:=preload("res://combat/core_attempt_seed.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")

func _initialize()->void:
	var routes:=Dynamic.NormalRecipes.keys()
	var checks:=0;var failures:=0
	for route:String in routes:
		for root in [240001,250001]:
			var attempt:=Seed.derive("%032x"%root,Seed.NORMAL)
			var enemy:="%016x"%attempt.enemy
			var raw:=Dynamic.compile(route,enemy,Dynamic.NormalRecipes[route])
			var normal:=Grammar.compile(raw,attempt,Recipe.rules(route,Seed.NORMAL),true,Recipe.return_rules(raw,Seed.NORMAL),Recipe.demo_rules(route,Seed.NORMAL),true) if raw.get("ok",false) else {}
			var bullet:=Density.compile(route,enemy)
			if not Dynamic.verify(raw) or not normal.get("ok",false) or not Grammar.verify(normal) or not Density.verify(bullet) or bullet.base.source_signature!=raw.source_signature:
				printerr("L20 lineage invalid "+route+" "+str(root));failures+=1;continue
			var ramp:Dictionary=normal.get("normal_ramp",{})
			if ramp.is_empty():printerr("L20 missing current calibration "+route);failures+=1;continue
			var changes:Array=[]
			var raw_catalog:=Catalog.new(raw.encounter)
			var normal_catalog:=Catalog.new(normal.encounter)
			for id in ramp:
				var old_wave:WaveDefinition=raw.encounter.waves.filter(func(w):return w.id==id)[0]
				var new_wave:WaveDefinition=normal.encounter.waves.filter(func(w):return w.id==id)[0]
				var hulls:Array=[]
				for old_actor in old_wave.spawns:
					var actors:Array=new_wave.spawns.filter(func(a):return a.id==old_actor.id)
					if actors.size()!=1:continue
					var new_actor:SpawnEvent=actors[0]
					var old_health:int=raw_catalog.enemies[old_actor.enemy_id].health
					var new_health:int=normal_catalog.enemies[new_actor.enemy_id].health
					if old_health!=new_health:hulls.append({"actor":old_actor.id,"old_hp":old_health,"new_hp":new_health})
				var cue=[]
				if old_wave.groups.size()==new_wave.groups.size():
					for i in old_wave.groups.size():
						if old_wave.groups[i].first_cue!=new_wave.groups[i].first_cue:cue.append({"old":old_wave.groups[i].first_cue,"new":new_wave.groups[i].first_cue})
				changes.append({"wave":id,"old_q":ramp[id].old,"new_q":ramp[id].new,"hulls":hulls,"group_cue":cue})
			print("L20 lineage "+JSON.stringify({"route":route,"root":root,"base_signature":raw.source_signature,"bullet_parent_signature":bullet.base.source_signature,"normal_grammar_signature":normal.source_signature,"normal_directed_q":normal.total_q,"raw_q":raw.total_q,"bullet_pre_grammar_q":bullet.total_q,"normal_only_changes":changes}))
			checks+=1
	print("L20 lineage checks=%d failures=%d"%[checks,failures]);quit(int(failures>0))
