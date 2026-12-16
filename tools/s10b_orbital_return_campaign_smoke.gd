extends "r32_integrated_candidate_smoke.gd"
const Returns:=preload("res://combat/strategy/return_reserve.gd")
const Grammar:=preload("res://combat/strategy/strategy_grammar.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")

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
	var count:=0;var exact_q:=-1
	for escape in [false,true]:
		var session:=Session.from_title(store,Fit.ROUTE,not escape,false,true,"",false,{},true) as Session
		if session==null:quit(1);return
		var fit:=choose(store,Fit.ROUTE)
		var scene:=Fit.scene_for(fit).instantiate() as Sortie
		scene.sector_id=Fit.ROUTE;scene.encounter=store.catalog.sectors[Fit.ROUTE].encounter
		check(scene.configure_core_campaign_sortie(store,"",{},session,fit),"Real campaign/standalone admission")
		session._diagnostic_seed=Seed.derive("00000000000000000000000000000602" if escape else "00000000000000000000000000000601",Seed.NORMAL)
		root.add_child(scene);await quiet(scene)
		var source:Dictionary=scene.private_strategy_manifest()
		check(source.get("ok",false),"Live strategic reserve "+scene._wave_label.text)
		if not source.get("ok",false):quit(1);return
		var cert:Dictionary=source.get("return_certificate",{})
		check(Grammar.verify(source) and not cert.is_empty() and session.authorizes_return(cert,scene) and scene._waves._return_reserve!=null,"Exact live return authority")
		check(Returns.recovery_compatible(source.encounter,cert,scene._manifest_recovery._slots),"No adaptive loot identity disappears into a branch")
		var rule:Dictionary=cert.rules[0]
		var base_catalog:=Catalog.new(source.base.encounter)
		var revised:=Catalog.new(source.encounter)
		var target_wave:WaveDefinition=source.encounter.waves.filter(func(w):return w.id==rule.to_wave)[0]
		var target:SpawnEvent=target_wave.spawns.filter(func(a):return a.id==rule.return_ids[0])[0]
		check(revised.enemies[target.enemy_id].health==base_catalog.enemies[target.enemy_id].health+2,"Actual prepriced reinforced hull")
		var bad:Dictionary=cert.duplicate();bad.receipt_signature="forged"
		check(not session.authorizes_return(bad,scene),"Forged reserve refused")
		if escape:
			var first:=play_row(scene,true,scene.run.primary_tier,"careful",26000,false,false,false,false,rule.from_wave)
			check(scene.encounter.waves[scene._waves.wave_index].id==rule.from_wave and first.alive,"Reach actual earlier source")
			var action:=scene.control_action(&"primary_fire")
			Input.action_release(action)
			for tick in 1500:
				if scene.encounter.waves[scene._waves.wave_index].id!=rule.from_wave:break
				steer(scene,360.0,true)
				scene._physics_process(STEP)
			check(scene.run.is_alive() and scene.encounter.waves[scene._waves.wave_index].id==rule.to_wave,"Real earlier wave resolved through physical exits, not injected return")
		var row:=await actual(scene,escape) if escape else play_row(scene,false,scene.run.primary_tier,"careful",26000,false,false,false,false,&"",Callable(),&"",rule.from_wave,rule.actor)
		check(row.clear and row.seconds>=120 and scene._victory_saved and row.source_q==source.total_q and row.source_q==row.settled_q and scene._waves.return_reserve_completed(cert),"Actual full banked Orbital with settled paid reserve")
		if not scene._victory_saved:quit(1);return
		var events:=scene._waves.return_events()
		var returned:=events.filter(func(e):return e.state==&"returned")
		check(returned.size()==(1 if escape else 0),"Distinct actual returned branch")
		if escape and returned.size()==1:
			var exited:=events.filter(func(e):return e.state==&"escaped")
			check(exited.size()==1 and exited[0].source_serial==returned[0].source_serial and returned[0].return_serial!=returned[0].source_serial,"Real new serial linked to actual visible exited source")
		elif not escape:check(events.any(func(e):return e.state==&"killed") and events.any(func(e):return e.state==&"unused"),"Actual early kill removes later return")
		if exact_q==-1:exact_q=row.source_q
		check(exact_q==row.source_q,"Both branches debit same pre-paid budget")
		check(not Session.unlocked(store,Fit.CRIMSON),"Standalone return cannot grant next prefix")
		count+=1
		await close_scene(scene)
	var saved:Dictionary=store.profile.duplicate(true)
	store.free();store=Store.new();store.save_path=Scope.campaign_path();set_current(store)
	check(store.load_profile()==OK and store.profile==saved and root.get_node("LocalProfile").profile==untouched,"Cold exact profile and ordinary isolation")
	store.free()
	print("S10b actual Orbital return branches=%d failures=%d"%[count,failures])
	quit(1 if failures>0 else 0)
