extends "r32_integrated_candidate_smoke.gd"
const Grammar:=preload("res://combat/strategy/strategy_grammar.gd")
const Demo:=preload("res://combat/strategy/equipment_demo_patterns.gd")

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
	var count:=0;var collected:=0
	var wanted=[Demo.SPREADER,Demo.CROSSLINE]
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
		check(source.get("ok",false),"Actual paid demo strategy "+scene._wave_label.text)
		if not source.get("ok",false):quit(1);return
		check(Grammar.verify(source) and source.demo_specs.size()>=2 and session.authorizes_demo(source.demo_base,source.demo_specs,scene) and scene._waves._equipment_demo_gates.size()==source.demo_specs.size(),"Exact distinct actual demo gate composition")
		if scene._waves._equipment_demo_gates.size()!=source.demo_specs.size():printerr(scene._wave_label.text);quit(1);return
		if i==0:
			check(not scene._waves.equipment_demo_bank_valid(source.demo_specs,{Demo.SPREADER:"forged"},[]),"No unwitnessed recovery may bank")
			var first:String=scene.qualification_attempt().receipt
			session._diagnostic_seed=Seed.derive("00000000000000000000000000000603",Seed.NORMAL)
			scene.retry();await quiet(scene)
			source=scene.private_strategy_manifest()
			check(source.get("ok",false) and scene.qualification_attempt().receipt!=first and scene._waves._equipment_demo_gates.size()==source.demo_specs.size() and scene._waves.equipment_demo_events().is_empty(),"Actual Retry resets all demo bindings")
		prefer_moved_recovery=true
		var row:=await actual(scene,i==1)
		check(row.clear and row.seconds>=120 and scene._victory_saved and row.source_q==source.total_q,"Actual full strategic Orbital bank")
		if not scene._victory_saved:quit(1);return
		var events:=scene._waves.equipment_demo_events()
		var traces:Array=scene._range.capsule_trace
		for module in wanted:
			var commits:=events.filter(func(e):return e.module==module and e.kind==&"committed")
			check(commits.size()==Demo.count(module),"Actual complete earlier visible signature "+str(module))
			var picks:=traces.filter(func(e):return e.id==module and e.outcome=="collected")
			print("S10c1 module ",module," commits ",commits.size()," picks ",picks.size()," new ",i==0)
			check(picks.size()==(1 if i==0 else 0),"Physical recovered once, no owned replay duplicate "+str(module))
			check(module in store.profile.owned_modules,"Permanent module banked by actual collection")
			collected+=picks.size()
		count+=1
		await close_scene(scene)
	var saved:Dictionary=store.profile.duplicate(true)
	store.free();store=Store.new();store.save_path=Scope.campaign_path();set_current(store)
	check(store.load_profile()==OK and store.profile==saved and root.get_node("LocalProfile").profile==untouched,"Cold exact collected equipment and ordinary isolation")
	store.free()
	print("S10c1 actual Orbital demo clears=%d collected=%d failures=%d"%[count,collected,failures])
	quit(1 if failures>0 else 0)
