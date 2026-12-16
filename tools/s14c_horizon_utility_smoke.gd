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
	for route in [Fit.ROUTE,Fit.COLONY,Fit.CRIMSON,Fit.HIVE,Fit.HORIZON,Fit.HORIZON]:
		if count==5:
			session=Session.from_title(store,Fit.HORIZON,false,false,true,"",false,{},true) as Session
		var fit:=choose(store,route)
		var scene:=Fit.scene_for(fit).instantiate() as Sortie
		scene.sector_id=route;scene.encounter=store.catalog.sectors[route].encounter
		check(scene.configure_core_campaign_sortie(store,"",{},session,fit),"Actual admitted route")
		session._diagnostic_seed=Seed.derive("%032x"%(1545 if count==5 else 1539+count),Seed.NORMAL)
		root.add_child(scene);await quiet(scene)
		var source:Dictionary=scene.private_strategy_manifest()
		check(source.get("ok",false),"Actual strategy source "+scene._wave_label.text)
		if not source.get("ok",false):quit(1);return
		check(Grammar.verify(source) and session.authorizes_strategy(source,scene) and source.gates.keys()==source.base.gates.keys(),"Exact source and original gate identities")
		if count==4:
			var first:String=scene.qualification_attempt().receipt
			session._diagnostic_seed=Seed.derive("%032x"%1544,Seed.NORMAL)
			scene.retry();await quiet(scene)
			source=scene.private_strategy_manifest()
			check(source.get("ok",false) and scene.qualification_attempt().receipt!=first,"Retry rerolls actual strategic source")
		var lethal_positions:Array[Vector2]=[]
		var reward_rows:Dictionary=scene._waves.core_sector_rewards
		if count>3:
			check(reward_rows.get(&"lens_array",{}).has(&"west_lens")== (count==4),"Actual utility source, absent after owned")
			scene._waves.authored_enemy_defeated.connect(func(wave,id,pos):
				if scene.encounter.waves[wave].id==&"lens_array" and id==&"west_lens":lethal_positions.append(pos))
			prefer_moved_recovery=true
		var row:=play_row(scene,count==5,scene.run.primary_tier,"careful",30000,false,false,false,false,&"",Callable(),&"",&"lens_array" if count==4 else &"",&"west_lens" if count==4 else &"")
		check(row.clear and row.seconds>=120 and scene._victory_saved and row.source_q==source.total_q and row.source_q==row.settled_q,"Actual banked strategic route")
		if not scene._victory_saved:quit(1);return
		if count>3:
			var trace:=scene._range.capsule_trace.filter(func(e):return e.id==&"vector_lens")
			var spawned:=trace.filter(func(e):return e.outcome=="spawned")
			var picks:=trace.filter(func(e):return e.outcome=="collected")
			print("Horizon utility trace ",trace," lethal ",lethal_positions)
			check(spawned.size()==(1 if count==4 else 0) and picks.size()==(1 if count==4 else 0),"Physical utility acquired once, no owned replay duplicate")
			if count==4 and spawned.size()==1:check(spawned[0].proof==&"kill" and lethal_positions.has(spawned[0].position),"Capsule born at the actual named Lens lethal position")
			collected+=picks.size()
			check(store.profile.owned_modules.count("vector_lens")==1,"Exact utility bank")
			var record:Dictionary=store.profile[Records.KEY].modes.normal["campaign" if count==4 else "standalone"][route]
			check(record.strategy_source.source==source.source_signature and record.strategy_source.total_q==source.total_q,"Exact Horizon evidence")
		if count<4:
			check(session.continue_to(store,[Fit.COLONY,Fit.CRIMSON,Fit.HIVE,Fit.HORIZON][count]),"Authentic contiguous continuation")
			scene._normal_transition=true
		count+=1
		await close_scene(scene)
	var draft:=Fit.current_draft(store)
	draft.gear.utility="vector_lens";draft.utility_path="A"
	check(Fit.inspect(store,Fit.HORIZON,draft,true).ok,"Recovered utility admitted through explicit compatible A fit")
	draft.utility_path="B"
	check(Fit.inspect(store,Fit.HORIZON,draft,true).ok,"Recovered utility admitted through explicit compatible B fit")
	draft.utility_path="Stock"
	check(not Fit.inspect(store,Fit.HORIZON,draft,true).ok,"No fictitious Stock utility behavior")
	check(Session.unlocked(store,Fit.ARMADA),"Only contiguous campaign unlocks next")
	var saved:Dictionary=store.profile.duplicate(true)
	store.free();store=Store.new();store.save_path=Scope.campaign_path();set_current(store)
	check(store.load_profile()==OK and store.profile==saved and root.get_node("LocalProfile").profile==untouched,"Cold isolated actual campaign evidence")
	store.free()
	print("S14c actual Horizon utility clears=%d collected=%d failures=%d"%[count-4,collected,failures])
	quit(1 if failures>0 else 0)
