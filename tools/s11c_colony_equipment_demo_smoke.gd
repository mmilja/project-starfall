extends "r32_integrated_candidate_smoke.gd"
const Demo:=preload("res://combat/strategy/equipment_demo_patterns.gd")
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
	var recovered:=0;var collected:=0
	for route in [Fit.ROUTE,Fit.COLONY,Fit.COLONY]:
		if count==2:
			session=Session.from_title(store,Fit.COLONY,false,false,true,"",false,{},true) as Session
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
		if count==1:
			var first:String=scene.qualification_attempt().receipt
			session._diagnostic_seed=Seed.derive("%032x"%1544,Seed.NORMAL)
			scene.retry();await quiet(scene)
			source=scene.private_strategy_manifest()
			check(source.get("ok",false) and scene.qualification_attempt().receipt!=first,"Retry rerolls actual strategic source")
		var seen:Dictionary={}
		var observe:=func(s:Sortie,_tick:int):
			for a in s._waves.live_enemies:
				if a.route.get("variant_id")!=null:seen[a.route.variant_id]=true
		if count>0:
			check(source.demo_specs.size()==3 and session.authorizes_demo(source.demo_base,source.demo_specs,scene) and scene._waves._equipment_demo_gates.size()==3,"Actual three distinct demo gates")
			check(not scene._waves.core_sector_rewards.has(&"p00_approach"),"Old Sweep entitlement removed")
			var sweep_rows:Array=scene._waves.core_sector_rewards.keys().filter(func(w):return String(w).begins_with("p04_relay_gantry") and scene._waves.core_sector_rewards[w].get(&"p04_gantry_right",{}).get("id",&"")==Demo.SWEEP)
			check(sweep_rows.size()==(1 if count==1 else 0),"Actual later Sweep source, absent after owned")
			check(Fit.Modules.ACQUISITION["sweep_disc"]=="After the Sweep Disc demonstration, collect the marked Relay Gantry right Rook recovery and win Dead Colony.","Sweep acquisition copy matches live source and demo gate")
			prefer_moved_recovery=true
			safe_rail_pickup_focus=true
		var row:=play_row(scene,count==2,scene.run.primary_tier,"careful",30000,false,false,false,false,&"",observe)
		check(row.clear and row.seconds>=120 and scene._victory_saved and row.source_q==source.total_q and row.source_q==row.settled_q,"Actual banked strategic route")
		if not scene._victory_saved:quit(1);return
		if count>0:
			check(not scene._waves.support_plan_events().is_empty() and not seen.is_empty(),"Actual evasive and protection roles")
			var events:=scene._waves.equipment_demo_events()
			for module in [Demo.RAIL,Demo.SWEEP,Demo.ANCHOR]:
				var commits:=events.filter(func(e):return e.module==module and e.kind==&"committed")
				var offers:=events.filter(func(e):return e.module==module and e.kind==&"recovered")
				var picks:=scene._range.capsule_trace.filter(func(e):return e.id==module and e.outcome=="collected")
				print("S11c module ",module," commits ",commits.size()," recovered ",offers.size()," collected ",picks.size()," owned ",module in store.profile.owned_modules," trace ",scene._range.capsule_trace.filter(func(e):return e.id==module))
				check(commits.size()==Demo.count(module),"Actual distinct signature "+str(module))
				check(picks.size()<=1,"No duplicate recovery")
				if count==1:
					check(offers.size()==1 and picks.size()==1 and module in store.profile.owned_modules,"Physical new module bank "+str(module))
				else:check(picks.is_empty(),"Owned replay has no duplicate "+str(module))
				recovered+=offers.size();collected+=picks.size()
			check(row.rail_witness.size()>=10 and row.rail_witness.values().all(func(w):return w.inside==0),"Actual rail-safe routes")
			var record:Dictionary=store.profile[Records.KEY].modes.normal["campaign" if count==1 else "standalone"][route]
			check(record.strategy_source.source==source.source_signature and record.strategy_source.total_q==source.total_q,"Exact Colony evidence")
		if count==0:
			check(session.continue_to(store,Fit.COLONY),"Authentic contiguous Colony continuation")
			scene._normal_transition=true
		count+=1
		await close_scene(scene)
	check(Session.unlocked(store,Fit.CRIMSON) and not Session.unlocked(store,Fit.HIVE),"Only contiguous campaign unlocks next")
	var saved:Dictionary=store.profile.duplicate(true)
	store.free();store=Store.new();store.save_path=Scope.campaign_path();set_current(store)
	check(store.load_profile()==OK and store.profile==saved and root.get_node("LocalProfile").profile==untouched,"Cold isolated actual campaign evidence")
	store.free()
	print("S11c actual Colony demo clears=%d collected=%d failures=%d"%[count-1,collected,failures])
	quit(1 if failures>0 else 0)
