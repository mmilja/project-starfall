extends "r32_integrated_candidate_smoke.gd"
const Grammar:=preload("res://combat/strategy/strategy_grammar.gd")
const Demo:=preload("res://combat/strategy/equipment_demo_patterns.gd")
const OutcomeCapture:=preload("res://profile/core_outcome.gd")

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
	var count:=0;var banked:=0
	var wanted=[Demo.WARDEN,Demo.RACK]
	for i in 2:
		var session:=Session.from_title(store,Fit.ROUTE,i==0,false,true,"",false,{},true) as Session
		if session==null:quit(1);return
		var fit:=choose(store,Fit.ROUTE)
		var scene:=Fit.scene_for(fit).instantiate() as Sortie
		scene.sector_id=Fit.ROUTE;scene.encounter=store.catalog.sectors[Fit.ROUTE].encounter
		check(scene.configure_core_campaign_sortie(store,"",{},session,fit),"Real campaign/standalone admission")
		session._diagnostic_seed=Seed.derive("%032x"%(1537+i),Seed.NORMAL)
		root.add_child(scene);await quiet(scene)
		var source:Dictionary=scene.private_strategy_manifest()
		check(source.get("ok",false),"Actual paid four-demo source "+scene._wave_label.text)
		if not source.get("ok",false):quit(1);return
		check(Grammar.verify(source) and source.demo_specs.size()==4 and scene._waves._equipment_demo_gates.size()==4,"Four real independently paid demo bindings")
		if scene._waves._equipment_demo_gates.size()!=4:printerr(scene._wave_label.text);quit(1);return
		prefer_moved_recovery=true
		var target:StringName=wanted[i]
		var row:=play_row(scene,i==1,scene.run.primary_tier,"careful",26000,false,false,false,false,&"",Callable(),target)
		check(row.clear and row.seconds>=120 and scene._victory_saved and row.source_q==source.total_q,"Actual full strategic Orbital bank")
		if not scene._victory_saved:
			print("DEBUG terminal ",scene._terminal.outcome," confirmed ",scene._terminal.confirmed_id," offered ",scene._terminal._offered_salvage," survivors ",scene._terminal.survivors," pending ",scene.run.pending_unlocks," events ",scene._waves.equipment_demo_events())
			print("DEBUG auth ",session.authorizes_terminal_demo(scene,scene._terminal)," bank ",session.authorizes_terminal_demo_bank(scene._terminal,scene._core_record_probe_context)," gate ",scene._waves.equipment_demo_bank_valid(source.demo_specs,scene.run.pending_unlocks,scene._range.capsule_trace,scene._terminal)," context ",scene._core_record_probe_context," snap ",scene._core_record_probe_snapshot," budget ",scene._waves.budget.ended," active ",session.active_for(store,Fit.ROUTE)," ui ",scene._final_score.text)
			quit(1);return
		var terminal=scene._terminal
		var events:=scene._waves.equipment_demo_events()
		for module in wanted:
			var commits:=events.filter(func(e):return e.module==module and e.kind==&"committed")
			check(commits.size()==Demo.count(module),"Actual complete prior terminal weapon signature "+str(module))
		check(terminal.has_demo_salvage_gate() and terminal.confirmed_id==target and terminal.survivors.any(func(part):return terminal.salvage_ids().get(part)==target and terminal.final_hp[part]>0),"Exact intact offered terminal choice")
		check(events.any(func(e):return e.kind==&"terminal_recovered" and e.module==target) and target in store.profile.owned_modules,"Actual demonstrated intact terminal module banked")
		check(OutcomeCapture.capture(terminal,scene._core_record_probe_context,{}).is_empty(),"No bare terminal demo bank authority")
		if target in store.profile.owned_modules:banked+=1
		count+=1
		await close_scene(scene)
	var saved:Dictionary=store.profile.duplicate(true)
	store.free();store=Store.new();store.save_path=Scope.campaign_path();set_current(store)
	check(store.load_profile()==OK and store.profile==saved and root.get_node("LocalProfile").profile==untouched,"Cold exact four-demo recovery and ordinary isolation")
	store.free()
	print("S10c2 actual Orbital terminal demos=%d banked=%d failures=%d"%[count,banked,failures])
	quit(1 if failures>0 else 0)
