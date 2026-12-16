extends "r32_integrated_candidate_smoke.gd"
const Demo:=preload("res://combat/strategy/equipment_demo_patterns.gd")
const OutcomeCapture:=preload("res://profile/core_outcome.gd")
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
	var collected:=0;var banked:=0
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
		var observe:=func(s:Sortie,_tick:int):
			for a in s._waves.live_enemies:
				if a.route.get("variant_id")!=null:seen[a.route.variant_id]=true
		if count>2:
			check(source.demo_specs.size()==2 and session.authorizes_demo(source.demo_base,source.demo_specs,scene) and scene._waves._equipment_demo_gates.size()==2,"Actual two distinct demo gates")
			prefer_moved_recovery=true
		protected_priority_focus=count>2
		exclusive_priority_focus=count>2
		var row:=play_row(scene,count==4,scene.run.primary_tier,"careful",30000,false,false,false,false,&"",observe,Demo.RELAY if count>2 else &"",&"r21_1_3" if count>2 else &"",&"r21_1_3_relief" if count>2 else &"")
		check(row.clear and row.seconds>=120 and scene._victory_saved and row.source_q==source.total_q and row.source_q==row.settled_q,"Actual banked strategic route")
		if not scene._victory_saved:quit(1);return
		if count>2:
			check(not scene._waves.support_plan_events().is_empty() and not seen.is_empty(),"Actual evasive and protection roles")
			var terminal=scene._terminal
			var events:=scene._waves.equipment_demo_events()
			for module in [Demo.INTERCEPT,Demo.RELAY]:
				var commits:=events.filter(func(e):return e.module==module and e.kind==&"committed")
				check(commits.size()==1 and (module!=Demo.INTERCEPT or commits[0].removed>0),"Actual distinct signature "+str(module))
			var picks:=scene._range.capsule_trace.filter(func(e):return e.id==Demo.INTERCEPT and e.outcome=="collected")
			print("S13c events ",events," trace ",scene._range.capsule_trace.filter(func(e):return e.id==Demo.INTERCEPT))
			check(picks.size()==(1 if count==3 else 0) and Demo.INTERCEPT in store.profile.owned_modules,"Physical Interceptor collected once")
			collected+=picks.size()
			check(terminal.has_demo_salvage_gate() and terminal.confirmed_id==Demo.RELAY and events.any(func(e):return e.kind==&"terminal_recovered" and e.module==Demo.RELAY) and terminal.survivors.any(func(part):return terminal.salvage_ids().get(part)==Demo.RELAY and terminal.final_hp[part]>0),"Actual demonstrated intact Relay Pod selected")
			check(store.profile.owned_modules.count(Demo.RELAY)==1 and store.profile.owned_modules.count(Demo.INTERCEPT)==1,"No duplicate ownership")
			check(OutcomeCapture.capture(terminal,scene._core_record_probe_context,{}).is_empty(),"No bare terminal demo bank authority")
			if count==3 and Demo.RELAY in store.profile.owned_modules:banked+=1
			check(not scene._waves.commander_events().is_empty(),"Actual visible commander events")
			var record:Dictionary=store.profile[Records.KEY].modes.normal["campaign" if count==3 else "standalone"][route]
			check(record.strategy_source.source==source.source_signature and record.strategy_source.total_q==source.total_q,"Exact Hive evidence")
		if count<3:
			check(session.continue_to(store,[Fit.COLONY,Fit.CRIMSON,Fit.HIVE][count]),"Authentic contiguous continuation")
			scene._normal_transition=true
		count+=1
		await close_scene(scene)
	check(Session.unlocked(store,Fit.HORIZON) and not Session.unlocked(store,Fit.ARMADA),"Only contiguous campaign unlocks next")
	var saved:Dictionary=store.profile.duplicate(true)
	store.free();store=Store.new();store.save_path=Scope.campaign_path();set_current(store)
	check(store.load_profile()==OK and store.profile==saved and root.get_node("LocalProfile").profile==untouched,"Cold isolated actual campaign evidence")
	store.free()
	print("S13c actual Hive demo clears=%d collected=%d banked=%d failures=%d"%[count-3,collected,banked,failures])
	quit(1 if failures>0 else 0)
