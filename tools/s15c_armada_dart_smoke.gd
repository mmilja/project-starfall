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
	var collected:=0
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
		var lethal_positions:Array[Vector2]=[]
		var reward_rows:Dictionary=scene._waves.core_sector_rewards
		if count>4:
			check(reward_rows.get(&"r23_2_3",{}).has(&"r23_2_3_relief")== (count==5),"Actual later Dart source, absent after owned")
			check(not reward_rows.has(&"picket_line"),"Old Dart entitlement removed")
			check(Fit.Modules.ACQUISITION["signal_dart"]=="After the Signal Dart demonstration, collect the marked Rook recovery in a later Relay formation and win Final Armada.","Dart acquisition copy matches live source and demo gate")
			scene._waves.authored_enemy_defeated.connect(func(wave,id,pos):
				if scene.encounter.waves[wave].id==&"r23_2_3" and id==&"r23_2_3_relief":lethal_positions.append(pos))
			prefer_moved_recovery=true
			check(source.demo_specs.size()==1 and session.authorizes_demo(source.demo_base,source.demo_specs,scene) and scene._waves._equipment_demo_gates.size()==1,"Actual paid Dart source before carrier")
		var row:=play_row(scene,count==6,scene.run.primary_tier,"careful",30000,false,false,false,false,&"",Callable(),&"",&"r23_2_3" if count==5 else &"",&"r23_2_3_relief" if count==5 else &"")
		check(row.clear and row.seconds>=120 and scene._victory_saved and row.source_q==source.total_q and row.source_q==row.settled_q,"Actual banked strategic route")
		if not scene._victory_saved:quit(1);return
		if count>4:
			var commits:=scene._waves.equipment_demo_events().filter(func(e):return e.module==&"signal_dart" and e.kind==&"committed")
			check(commits.size()==2,"Two actual distinct earlier Dart signature commitments")
			print("Dart events ",scene._waves.equipment_demo_events())
			var trace:=scene._range.capsule_trace.filter(func(e):return e.id==&"signal_dart")
			var spawned:=trace.filter(func(e):return e.outcome=="spawned")
			var picks:=trace.filter(func(e):return e.outcome=="collected")
			print("Armada Dart trace ",trace," lethal ",lethal_positions)
			check(spawned.size()==(1 if count==5 else 0) and picks.size()==(1 if count==5 else 0),"Physical Dart acquired once, no owned replay duplicate")
			if count==5 and spawned.size()==1:check(spawned[0].proof==&"kill" and lethal_positions.has(spawned[0].position),"Capsule born at the actual named relief lethal position")
			collected+=picks.size()
			check(store.profile.owned_modules.count("signal_dart")==1,"Exact Dart bank")
			var record:Dictionary=store.profile[Records.KEY].modes.normal["campaign" if count==5 else "standalone"][route]
			check(record.strategy_source.source==source.source_signature and record.strategy_source.total_q==source.total_q,"Exact Armada evidence")
		if count<5:
			check(session.continue_to(store,[Fit.COLONY,Fit.CRIMSON,Fit.HIVE,Fit.HORIZON,Fit.ARMADA][count]),"Authentic contiguous continuation")
			scene._normal_transition=true
		count+=1
		await close_scene(scene)
	check(Records.private_live_candidate_completed(store),"Actual contiguous campaign through Final Armada")
	var saved:Dictionary=store.profile.duplicate(true)
	store.free();store=Store.new();store.save_path=Scope.campaign_path();set_current(store)
	check(store.load_profile()==OK and store.profile==saved and root.get_node("LocalProfile").profile==untouched,"Cold isolated actual campaign evidence")
	store.free()
	print("S15c actual Armada Dart clears=%d collected=%d failures=%d"%[count-5,collected,failures])
	quit(1 if failures>0 else 0)
