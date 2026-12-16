extends "r32_integrated_candidate_smoke.gd"
const Grammar:=preload("res://combat/strategy/strategy_grammar.gd")

func set_current(store:Node)->void:
	set_integrated(store)
	store.set_meta("starfall_rc2_paced_expert",true)
	store.set_meta("starfall_rc3_rank_carry",true)
	store.set_meta("starfall_rc3_strategy",true)

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	check(Scope.editor_requested(),"Private editor scope")
	var untouched:Dictionary=root.get_node("LocalProfile").profile.duplicate(true)
	DirAccess.make_dir_recursive_absolute(Scope.campaign_path().get_base_dir())
	var store:=fresh(Scope.campaign_path());set_current(store)
	var session:=Session.from_title(store,Fit.ROUTE,true,false,true,"",false,{},true) as Session
	var count:=0
	var actual_discharges:=0
	var fleet_commits:Dictionary={}
	var guard_states:Dictionary={}
	var arrivals:Dictionary={}
	for route in [Fit.ROUTE,Fit.COLONY,Fit.CRIMSON,Fit.HIVE,Fit.HORIZON,Fit.ARMADA,Fit.ARMADA]:
		if count==6:
			session=Session.from_title(store,Fit.ARMADA,false,false,true,"",false,{},true) as Session
		var fit:=choose(store,route)
		var scene:=Fit.scene_for(fit).instantiate() as Sortie
		scene.sector_id=route;scene.encounter=store.catalog.sectors[route].encounter
		check(scene.configure_core_campaign_sortie(store,"",{},session,fit),"Actual admitted route")
		session._diagnostic_seed=Seed.derive("%032x"%(1547 if count==6 else 1539+count),Seed.NORMAL)
		root.add_child(scene);await quiet(scene)
		var source:Dictionary=scene.private_strategy_manifest()
		check(source.get("ok",false),"Actual strategy source "+scene._wave_label.text)
		if not source.get("ok",false):quit(1);return
		check(Grammar.verify(source) and session.authorizes_strategy(source,scene) and source.gates.keys()==source.base.gates.keys(),"Exact source and original gate identities")
		if count==5:
			var first:String=scene.qualification_attempt().receipt
			session._diagnostic_seed=Seed.derive("%032x"%1546,Seed.NORMAL)
			scene.retry();await quiet(scene)
			source=scene.private_strategy_manifest()
			check(source.get("ok",false) and scene.qualification_attempt().receipt!=first,"Retry rerolls actual strategic source")
		var discharges:Array=[]
		scene._waves.volatile_discharged.connect(func(record):discharges.append(record))
		var observe:=func(s:Sortie,_tick:int):
			if count>4:
				for a in s._waves.live_enemies:
					if String(a.spawn.id).begins_with("r23_"):
						if String(a.spawn.id).ends_with("_guard") and a.position.y>=0:
							guard_states["open" if a.plate_normal.is_zero_approx() else "protected"]=true
						if String(a.spawn.id).ends_with("_port") or String(a.spawn.id).ends_with("_starboard"):arrivals[a.spawn.id]=true
		if count==6:
			var partial:=play_row(scene,true,scene.run.primary_tier,"careful",30000,false,false,false,false,&"r23_1_6",observe)
			check(partial.alive and scene.encounter.waves[scene._waves.wave_index].id==&"r23_1_6","Reach actual preceding packet")
			Input.action_release(scene.control_action(&"primary_fire"))
			for tick in 1200:
				if scene.encounter.waves[scene._waves.wave_index].id not in [&"r23_1_6",&"r23_1_1"]:break
				observe.call(scene,tick)
				var target:=360.0
				for a in scene._waves.live_enemies:
					if a.definition.behavior==EnemyDefinition.Behavior.WRAITH:target=610.0 if a.route.points[0].x<360 else 110.0
				steer(scene,target,true)
				scene._physics_process(STEP)
		var row:=play_row(scene,count==6,scene.run.primary_tier,"careful",30000,false,false,false,false,&"",observe,&"",&"r23_3_5" if count==6 else &"",&"r23_3_5_cell" if count==6 else &"")
		check(row.clear and row.seconds>=120 and scene._victory_saved and row.source_q==source.total_q and row.source_q==row.settled_q,"Actual banked strategic route")
		if not scene._victory_saved:quit(1);return
		if count>4:
			for event in scene._waves.support_plan_events():
				if event.effect==&"call" and (event.phase==&"commit" or not event.reason.is_empty()):print("CALL ",event)
				if event.has("source_kind"):
					fleet_commits[event.effect]=true
			actual_discharges+=discharges.size()
			var record:Dictionary=store.profile[Records.KEY].modes.normal["campaign" if count==5 else "standalone"][route]
			check(record.strategy_source.source==source.source_signature and record.strategy_source.total_q==source.total_q,"Exact Armada evidence")
		if count<5:
			check(session.continue_to(store,[Fit.COLONY,Fit.CRIMSON,Fit.HIVE,Fit.HORIZON,Fit.ARMADA][count]),"Authentic contiguous continuation")
			scene._normal_transition=true
		count+=1
		await close_scene(scene)
	check(actual_discharges>0,"Actual volatile discharge observed")
	print("Armada support commits ",fleet_commits," guard ",guard_states," arrivals ",arrivals)
	check(fleet_commits.has(&"guard") and fleet_commits.has(&"call") and guard_states.get("protected",false) and guard_states.get("open",false) and arrivals.size()>0,"Actual guard opening and committed Courier call/owned arrivals")
	check(Records.private_live_candidate_completed(store),"Actual contiguous campaign through Final Armada")
	var saved:Dictionary=store.profile.duplicate(true)
	store.free();store=Store.new();store.save_path=Scope.campaign_path();set_current(store)
	check(store.load_profile()==OK and store.profile==saved and root.get_node("LocalProfile").profile==untouched,"Cold isolated actual campaign evidence")
	store.free()
	print("S15a actual Armada strategic clears=%d failures=%d"%[count-5,failures])
	quit(1 if failures>0 else 0)
