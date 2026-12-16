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
	var group_sources:Dictionary={}
	for route in [Fit.ROUTE,Fit.COLONY,Fit.CRIMSON,Fit.HIVE,Fit.HIVE]:
		if count==4:
			session=Session.from_title(store,Fit.HIVE,false,false,true,"",false,{},true) as Session
		var fit:=choose(store,route)
		var scene:=Fit.scene_for(fit).instantiate() as Sortie
		scene.sector_id=route;scene.encounter=store.catalog.sectors[route].encounter
		check(scene.configure_core_campaign_sortie(store,"",{},session,fit),"Actual admitted route")
		session._diagnostic_seed=Seed.derive("%032x"%(1539+count),Seed.NORMAL)
		root.add_child(scene);await quiet(scene)
		var source:Dictionary=scene.private_strategy_manifest()
		check(source.get("ok",false),"Actual strategy source "+scene._wave_label.text)
		if not source.get("ok",false):quit(1);return
		check(Grammar.verify(source) and session.authorizes_strategy(source,scene) and source.gates.keys()==source.base.gates.keys(),"Exact source and original gate identities")
		if count==3:
			var first:String=scene.qualification_attempt().receipt
			session._diagnostic_seed=Seed.derive("%032x"%1544,Seed.NORMAL)
			scene.retry();await quiet(scene)
			source=scene.private_strategy_manifest()
			check(source.get("ok",false) and scene.qualification_attempt().receipt!=first,"Retry rerolls actual strategic source")
		var seen:Dictionary={}
		var discharges:Array=[]
		scene._waves.volatile_discharged.connect(func(record):discharges.append(record))
		if count>2:scene._waves.linked_fired.connect(func(id,_position,_time):group_sources[id]=true)
		var observe:=func(s:Sortie,_tick:int):
			for a in s._waves.live_enemies:
				if a.route.get("variant_id")!=null:seen[a.route.variant_id]=true
				if count>2 and a.withdrawing():group_sources[a.spawn.id]=true
		# Explicit physical aim at the volatile hull on the standalone
		# witness; earlier command/return opportunities alter normal timing.
		var row:=play_row(scene,count==4,scene.run.primary_tier,"careful",30000,false,false,false,false,&"",observe,&"",&"r21_3_3" if count==4 else &"",&"r21_3_3_cell" if count==4 else &"")
		check(row.clear and row.seconds>=120 and scene._victory_saved and row.source_q==source.total_q and row.source_q==row.settled_q,"Actual banked strategic route")
		if not scene._victory_saved:quit(1);return
		if count>2:
			check(not scene._waves.support_plan_events().is_empty() and not seen.is_empty(),"Actual evasive and protection roles")
			actual_discharges+=discharges.size()
			check(not scene._waves.commander_events().is_empty(),"Actual visible commander events")
			var record:Dictionary=store.profile[Records.KEY].modes.normal["campaign" if count==3 else "standalone"][route]
			check(record.strategy_source.source==source.source_signature and record.strategy_source.total_q==source.total_q,"Exact Hive evidence")
		if count<3:
			check(session.continue_to(store,[Fit.COLONY,Fit.CRIMSON,Fit.HIVE][count]),"Authentic contiguous continuation")
			scene._normal_transition=true
		count+=1
		await close_scene(scene)
	check(actual_discharges>0,"Actual volatile discharge observed")
	check(group_sources.size()>0,"Actual director group firing/withdrawal observed")
	check(Session.unlocked(store,Fit.HORIZON) and not Session.unlocked(store,Fit.ARMADA),"Only contiguous campaign unlocks next")
	var saved:Dictionary=store.profile.duplicate(true)
	store.free();store=Store.new();store.save_path=Scope.campaign_path();set_current(store)
	check(store.load_profile()==OK and store.profile==saved and root.get_node("LocalProfile").profile==untouched,"Cold isolated actual campaign evidence")
	store.free()
	print("S13a actual Hive strategic clears=%d failures=%d"%[count-3,failures])
	quit(1 if failures>0 else 0)
