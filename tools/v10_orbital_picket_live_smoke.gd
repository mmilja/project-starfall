extends "s19_strategy_rank_matrix_smoke.gd"
const Evidence:=preload("res://profile/strategy_source_evidence.gd")
const Present:=preload("res://combat/enemy_presentation.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile");var untouched:Dictionary=live.profile.duplicate(true)
	var store:=CurrentLab.fresh();store.set_meta("starfall_rc3_lab_strategy",true);var before:Dictionary=store.profile.duplicate(true)
	var clear_count:=0;var actual_models:=0;var commits:=0;var cases:=0
	var budgets:Array=[]
	for mode_name in Evidence.MODES:budgets.append(Evidence.expected(mode_name,0,Evidence.current_version(mode_name,0)))
	for mode in 4:
		var expert:=mode in [1,3]
		var rank:int=(Carry.EXPERT_BASE if expert else Carry.NORMAL_BASE)[0]
		var seed:=Seed.derive("%032x"%(19001+mode*100),Domains[mode])
		var signature:=""
		for policy in ["careful","n04_center"]:
			var scene:=CurrentLab.mount_current(store,ModeNames[mode],"orbital_defense",rank,Fit.current_draft(store)) as Sortie
			check(scene!=null,"Authentic current Orbital source");if scene==null:quit(1);return
			if scene._normal_campaign!=null:scene._normal_campaign._diagnostic_seed=seed
			else:scene._expert_foundation._diagnostic_seed=seed
			root.add_child(scene);await quiet(scene)
			var manifest:=scene.private_strategy_manifest()
			check(manifest.get("ok",false) and Grammar.verify(manifest) and manifest.seed==seed and manifest.total_q==budgets[mode],"Exact source budget and unchanged authority")
			if not manifest.get("ok",false):quit(1);return
			if signature.is_empty():signature=manifest.source_signature
			else:check(signature==manifest.source_signature,"Same authored source irrespective of player policy")
			var seen:Dictionary={};var shots:Array[Dictionary]=[]
			var cat:=Catalog.new(manifest.encounter)
			var ids:Array[StringName]=[]
			for w in manifest.encounter.waves:
				for spawn in w.spawns:
					if cat.enemies[spawn.enemy_id].model_key()==&"picket":ids.append(spawn.id)
			check(ids.size()==2 and &"r18_entry_patrol_flank" in ids and &"r18_entry_sweep_lead" in ids,"Two actual paid Picket source slots")
			var observe:=func(s:Sortie,_tick:int):
				for enemy in s._waves.live_enemies:
					if enemy.spawn.id in ids and enemy.visibility>=1.0 and enemy.position.y>=0.0:
						check(enemy.definition.behavior==EnemyDefinition.Behavior.PICKET and Present.role_key(enemy.definition)=="picket","Real live distinct Picket hull")
						seen[enemy.serial]=enemy.spawn.id
			var emitted:=func(b):
				if b.threat_source!=null and b.threat_source.authored_id in ids:shots.append({"serial":b.threat_source.instance_serial,"origin":b.threat_source.launch_anchor,"actual":b.position,"velocity":b.velocity})
			scene.hostile_bolt_committed.connect(emitted)
			var outcome:=play_row(scene,mode%2==1,rank,policy,33000 if policy=="careful" else 6000,false,false,false,true,&"",observe)
			scene.hostile_bolt_committed.disconnect(emitted)
			if policy=="careful":
				check(outcome.clear and outcome.seconds>=120 and outcome.quiet<=4.0 and outcome.source_q==outcome.settled_q and seen.size()==2,"Targeted actual full route and both live models")
				clear_count+=int(outcome.clear);actual_models+=seen.size()
			else:
				check(not shots.is_empty(),"Ignoring Picket produces an actual attack, not a reskin")
				for shot in shots:
					check(shot.origin.is_equal_approx(shot.actual) and absf(shot.velocity.length()-360.0)<.01,"Authentic single aimed bolt origin and speed")
			commits+=shots.size()
			check(store.profile==before and live.profile==untouched and not scene._victory_saved,"No career writes")
			print("V10 live ",ModeNames[mode]," ",policy," visible=",seen.size()," commits=",shots.size()," clear=",outcome.clear," seconds=",outcome.seconds," q=",manifest.total_q)
			await close_scene(scene);cases+=1
	print("V10 Orbital live cases=%d clears=%d visible=%d commits=%d failures=%d"%[cases,clear_count,actual_models,commits,failures]);store.free();quit(int(failures>0))
