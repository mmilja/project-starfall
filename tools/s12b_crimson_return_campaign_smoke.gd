extends "r32_integrated_candidate_smoke.gd"
const Returns:=preload("res://combat/strategy/return_reserve.gd")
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
	var return_total:=-1
	for route in [Fit.ROUTE,Fit.COLONY,Fit.CRIMSON,Fit.CRIMSON]:
		if count==3:
			session=Session.from_title(store,Fit.CRIMSON,false,false,true,"",false,{},true) as Session
		var fit:=choose(store,route)
		var scene:=Fit.scene_for(fit).instantiate() as Sortie
		scene.sector_id=route;scene.encounter=store.catalog.sectors[route].encounter
		check(scene.configure_core_campaign_sortie(store,"",{},session,fit),"Actual admitted route")
		session._diagnostic_seed=Seed.derive("%032x"%(1539+count if count<2 else (1 if count==2 else 4)),Seed.NORMAL)
		root.add_child(scene);await quiet(scene)
		var source:Dictionary=scene.private_strategy_manifest()
		check(source.get("ok",false),"Actual strategy source "+scene._wave_label.text)
		if not source.get("ok",false):quit(1);return
		check(Grammar.verify(source) and session.authorizes_strategy(source,scene) and source.gates.keys()==source.base.gates.keys(),"Exact source and original gate identities")
		if count==2:
			var first:String=scene.qualification_attempt().receipt
			session._diagnostic_seed=Seed.derive("%032x"%2,Seed.NORMAL)
			scene.retry();await quiet(scene)
			source=scene.private_strategy_manifest()
			check(source.get("ok",false) and scene.qualification_attempt().receipt!=first,"Retry rerolls actual strategic source")
		var seen:Dictionary={}
		var observe:=func(s:Sortie,_tick:int):
			for a in s._waves.live_enemies:
				if a.route.get("variant_id")!=null:seen[a.route.variant_id]=true
		var cert:Dictionary=source.get("return_certificate",{})
		var rule:Dictionary=cert.get("rules",[{}])[0]
		if count>1:
			check(not cert.is_empty() and session.authorizes_return(cert,scene) and Returns.recovery_compatible(source.encounter,cert,scene._manifest_recovery._slots),"Actual disjoint paid return authority")
			if count==3:
				var partial:=play_row(scene,true,scene.run.primary_tier,"careful",30000,false,false,false,false,rule.from_wave,observe)
				check(partial.alive and scene.encounter.waves[scene._waves.wave_index].id==rule.from_wave,"Reach actual earlier source")
				Input.action_release(scene.control_action(&"primary_fire"))
				for tick in 1500:
					if scene.encounter.waves[scene._waves.wave_index].id!=rule.from_wave:break
					var target:=360.0
					for enemy in scene._waves.live_enemies:
						if enemy.definition.behavior==EnemyDefinition.Behavior.WRAITH:target=610.0 if enemy.route.points[0].x<360 else 110.0
					steer(scene,target,true)
					scene._physics_process(STEP)
				check(scene.run.is_alive() and scene.encounter.waves[scene._waves.wave_index].id!=rule.from_wave,"Actual retreat then later packet")
		var row:=play_row(scene,count==3,scene.run.primary_tier,"careful",30000,false,false,false,false,&"",observe,&"",rule.get("from_wave",&"") if count==2 else &"",rule.get("actor",&"") if count==2 else &"")
		check(row.clear and row.seconds>=120 and scene._victory_saved and row.source_q==source.total_q and row.source_q==row.settled_q,"Actual banked strategic route")
		if not scene._victory_saved:quit(1);return
		if count>1:
			check(not scene._waves.support_plan_events().is_empty() and not seen.is_empty(),"Actual evasive and protection roles")
			check(scene._waves.return_reserve_completed(cert),"Actual paid branch settled")
			var events:=scene._waves.return_events()
			var returned:=events.filter(func(e):return e.state==&"returned")
			if count==2:check(returned.is_empty() and events.any(func(e):return e.state==&"killed") and events.any(func(e):return e.state==&"unused"),"Kill removes later reinforcement")
			else:
				var escaped:=events.filter(func(e):return e.state==&"escaped")
				check(returned.size()==1 and escaped.size()==1 and escaped[0].source_serial==returned[0].source_serial and returned[0].return_serial!=returned[0].source_serial,"Physical return serial")
			if return_total<0:return_total=row.source_q
			var hull_delta:=0
			for receipt in source.normal_ramp.values():hull_delta+=int(receipt.new)-int(receipt.old)
			check(hull_delta==3 and row.source_q==831 and row.source_q==return_total,"Paired maximum debit invariant after paid S12c demonstrations")
			check(not scene._waves.commander_events().is_empty(),"Actual visible commander events")
			var record:Dictionary=store.profile[Records.KEY].modes.normal["campaign" if count==2 else "standalone"][route]
			check(record.strategy_source.source==source.source_signature and record.strategy_source.total_q==source.total_q,"Exact Crimson evidence")
		if count<2:
			check(session.continue_to(store,Fit.COLONY if count==0 else Fit.CRIMSON),"Authentic contiguous continuation")
			scene._normal_transition=true
		count+=1
		await close_scene(scene)
	check(Session.unlocked(store,Fit.HIVE) and not Session.unlocked(store,Fit.HORIZON),"Only contiguous campaign unlocks next")
	var saved:Dictionary=store.profile.duplicate(true)
	store.free();store=Store.new();store.save_path=Scope.campaign_path();set_current(store)
	check(store.load_profile()==OK and store.profile==saved and root.get_node("LocalProfile").profile==untouched,"Cold isolated actual campaign evidence")
	store.free()
	print("S12b actual Crimson return clears=%d failures=%d"%[count-2,failures])
	quit(1 if failures>0 else 0)
