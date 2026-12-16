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
	for route in [Fit.ROUTE,Fit.COLONY,Fit.CRIMSON,Fit.CRIMSON]:
		if count==3:
			session=Session.from_title(store,Fit.CRIMSON,false,false,true,"",false,{},true) as Session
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
		if count==2:
			var first:String=scene.qualification_attempt().receipt
			session._diagnostic_seed=Seed.derive("%032x"%1544,Seed.NORMAL)
			scene.retry();await quiet(scene)
			source=scene.private_strategy_manifest()
			check(source.get("ok",false) and scene.qualification_attempt().receipt!=first,"Retry rerolls actual strategic source")
		var seen:Dictionary={}
		var observe:=func(s:Sortie,_tick:int):
			for a in s._waves.live_enemies:
				if a.route.get("variant_id")!=null:seen[a.route.variant_id]=true
		if count>1:
			check(source.demo_specs.size()==2 and session.authorizes_demo(source.demo_base,source.demo_specs,scene) and scene._waves._equipment_demo_gates.size()==2,"Actual two distinct demo gates")
			prefer_moved_recovery=true
		var row:=play_row(scene,count==3,scene.run.primary_tier,"careful",30000,false,false,false,false,&"",observe,Demo.FLARE if count>1 else &"")
		check(row.clear and row.seconds>=120 and scene._victory_saved and row.source_q==source.total_q and row.source_q==row.settled_q,"Actual banked strategic route")
		if not scene._victory_saved:quit(1);return
		if count>1:
			check(not scene._waves.support_plan_events().is_empty() and not seen.is_empty(),"Actual evasive and protection roles")
			var terminal=scene._terminal
			var events:=scene._waves.equipment_demo_events()
			for module in [Demo.THREADBEAM,Demo.FLARE]:
				var commits:=events.filter(func(e):return e.module==module and e.kind==&"committed")
				check(commits.size()==Demo.count(module),"Actual distinct signature "+str(module))
			var picks:=scene._range.capsule_trace.filter(func(e):return e.id==Demo.THREADBEAM and e.outcome=="collected")
			check(picks.size()==(1 if count==2 else 0) and Demo.THREADBEAM in store.profile.owned_modules,"Physical Threadbeam collected once")
			collected+=picks.size()
			check(terminal.has_demo_salvage_gate() and terminal.confirmed_id==Demo.FLARE and events.any(func(e):return e.kind==&"terminal_recovered" and e.module==Demo.FLARE) and terminal.survivors.any(func(part):return terminal.salvage_ids().get(part)==Demo.FLARE and terminal.final_hp[part]>0),"Actual demonstrated intact Flare selected")
			check(store.profile.owned_modules.count(Demo.FLARE)==1 and store.profile.owned_modules.count(Demo.THREADBEAM)==1,"No duplicate ownership")
			check(OutcomeCapture.capture(terminal,scene._core_record_probe_context,{}).is_empty(),"No bare terminal demo bank authority")
			if count==2 and Demo.FLARE in store.profile.owned_modules:banked+=1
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
	print("S12c actual Crimson demo clears=%d collected=%d banked=%d failures=%d"%[count-2,collected,banked,failures])
	quit(1 if failures>0 else 0)
