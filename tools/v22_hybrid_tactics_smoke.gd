extends "s19_strategy_rank_matrix_smoke.gd"
const Evidence:=preload("res://profile/strategy_source_evidence.gd")
const Recipe:=preload("res://combat/strategy/campaign_strategy_recipe.gd")
const SLOTS:=[&"r18_patrol_relief",&"r19_gantry_rail",&"r20_3_1",&"r21_1_2",&"r22_1_4",&"r23_1_6"]
func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	var ordinary:=root.get_node("LocalProfile");var untouched:Dictionary=ordinary.profile.duplicate(true)
	var store:=CurrentLab.fresh();store.set_meta("starfall_rc3_lab_strategy",true);var before:Dictionary=store.profile.duplicate(true)
	var selected:=-1
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--v22-sector="):selected=int(arg.get_slice("=",1))
	var routes:=0;var defense:=0;var lateral:=0;var clears:=0
	for i in 6:
		if selected>=0 and selected!=i:continue
		var route:String=Session.CHAIN[i];var slot:StringName=SLOTS[i];var armor:=i not in [2,5]
		var new_rules:=Recipe.rules(route,Seed.EXPERT_BULLET_CAMPAIGN);var previous:=Recipe.rules(route,Seed.EXPERT_BULLET_CAMPAIGN,false)
		check(new_rules.size()==previous.size()+1 and not previous.has(slot) and new_rules[slot].kind==(&"expert_defense" if armor else &"expert_rook"),"Exactly one Expert-only tactical addition")
		for k in previous:check(previous[k]==new_rules[k],"Existing Expert rules preserved")
		for domain in [Seed.NORMAL,Seed.BULLET_CAMPAIGN]:
			check(Recipe.rules(route,domain)==Recipe.rules(route,domain,false),"Other mode source rules unchanged")
		var rank:int=Carry.EXPERT_BASE[i];var seed:=Seed.derive("%032x"%(19001+100+i),Seed.EXPERT_BULLET_CAMPAIGN)
		var scene:=CurrentLab.mount_current(store,"Expert Bullet Hell",route,rank,Fit.current_draft(store)) as Sortie
		check(scene!=null,"Authenticated Expert route")
		if scene==null:quit(1);return
		scene._expert_foundation._diagnostic_seed=seed;root.add_child(scene);await quiet(scene)
		var manifest:=scene.private_strategy_manifest()
		check(manifest.get("ok",false) and Grammar.verify(manifest) and manifest.seed==seed and manifest.total_q==Evidence.expected("expert_bullet",i,Evidence.current_version("expert_bullet",i)),"Exact revised Expert source debit")
		if not manifest.get("ok",false):quit(1);return
		var partial:=play_row(scene,i%2==1,rank,"careful",33000,false,false,false,true,slot)
		check(partial.alive and scene.encounter.waves[scene._waves.wave_index].id==slot,"Actual paid tactical packet reached")
		var actor_id:=StringName(String(slot)+("_relief" if armor else "_lead"));var seen:=false;var closed:=false;var opened:=false;var commits:=0
		Input.action_release(scene.control_action(&"primary_fire"))
		for tick in range(1100):
			if not scene.run.is_alive() or scene.encounter.waves[scene._waves.wave_index].id!=slot:break
			var actor=scene._waves.belt_member(actor_id)
			if actor!=null and actor.position.y>=0.0 and actor.visibility>=1.0:
				seen=true
				if armor:
					check(actor.spawn.expert_defense_cycles==2,"Actual named recurring shield actor")
					closed=closed or not scene._waves.core_is_open(actor);opened=opened or scene._waves.core_is_open(actor)
					commits=maxi(commits,actor.expert_defense_commits)
					if commits>=2 and closed and opened:break
				else:
					check(String(actor.route.variant_id).begins_with("rook_"),"Actual bounded Expert lateral Rook path")
					break
			var target:=360.0
			for a in scene._waves.live_enemies:
				if a.definition.behavior==EnemyDefinition.Behavior.WRAITH:target=610.0 if a.route.points[0].x<360 else 110.0
				if armor and a.spawn.id==actor_id and absf(target-a.position.x)<70:target=610.0 if a.position.x<360 else 110.0
			if scene._waves.current_rail()!=null:target=scene._waves.current_rail().escape_x
			steer(scene,curve_safe_target(scene,target),i%2==1);scene._physics_process(STEP)
		check(seen and (not armor or (closed and opened and commits>=2)),"Physical defensive cycle or lateral tell witnessed "+route+str([seen,closed,opened,commits]))
		defense+=int(armor and commits>=2 and closed and opened);lateral+=int(not armor and seen)
		var outcome:=play_row(scene,i%2==1,scene.run.primary_tier,"careful",33000,false,false,false,true)
		check(outcome.clear and outcome.source_q==outcome.settled_q and outcome.seconds>=120 and scene._waves.return_reserve_completed(manifest.return_certificate),"Full actual Expert sector with tactical witness and paid reserve")
		clears+=int(outcome.clear);routes+=1
		check(store.profile==before and ordinary.profile==untouched and not scene._victory_saved,"No test banking")
		print("V22 tactical live ",route," slot=",slot," defense_commits=",commits," clear=",outcome.clear," seconds=",outcome.seconds," q=",manifest.total_q)
		await close_scene(scene)
	print("V22 Hybrid routes=%d defense=%d lateral=%d clears=%d failures=%d"%[routes,defense,lateral,clears,failures]);store.free();quit(int(failures>0))
