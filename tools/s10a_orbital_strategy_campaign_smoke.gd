extends "r32_integrated_candidate_smoke.gd"

const Recipe:=preload("res://combat/strategy/campaign_strategy_recipe.gd")
const Grammar:=preload("res://combat/strategy/strategy_grammar.gd")
const Pacing:=preload("res://combat/pressure/hardening_pacing.gd")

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
	var observed:Dictionary={}
	var clears:=0
	var actual_discharges:=0
	var orders:=0
	for i in 2:
		var session:=Session.from_title(store,Fit.ROUTE,i==0,false,true,"",false,{},true) as Session
		check(session!=null and session.strategy_rules().size()==4,"Actual route-specific campaign recipe")
		if session==null:quit(1);return
		var fit:=choose(store,Fit.ROUTE)
		var scene:=Fit.scene_for(fit).instantiate() as Sortie
		scene.sector_id=Fit.ROUTE;scene.encounter=store.catalog.sectors[Fit.ROUTE].encounter
		check(scene.configure_core_campaign_sortie(store,"",{},session,fit),"Real campaign/standalone admission")
		session._diagnostic_seed=Seed.derive("%032x"%(537+i),Seed.NORMAL)
		root.add_child(scene);await quiet(scene)
		var source:Dictionary=scene.private_strategy_manifest()
		check(source.get("ok",false),"Live strategic source available "+scene._wave_label.text)
		if not source.get("ok",false):quit(1);return
		check(not source.lab_seed and session.authorizes_strategy(source,scene) and Grammar.verify(source) and is_same(source,scene._waves._strategy_manifest),"Actual exact campaign manifest")
		check(scene._waves.budget._receipts==source.receipts and scene._waves.budget._total_q==source.total_q and source.gates.keys()==source.base.gates.keys(),"Exact paid source and original gate identities")
		var forged:Dictionary=source.duplicate();forged.total_q-=1;forged.make_read_only()
		check(not session.authorizes_strategy(forged,scene),"Forged source debit refused")
		var first:String=scene.qualification_attempt().receipt
		session._diagnostic_seed=Seed.derive("%032x"%(1537+i),Seed.NORMAL)
		scene.retry();await quiet(scene)
		source=scene.private_strategy_manifest()
		check(source.get("ok",false) and scene.qualification_attempt().receipt!=first and session.authorizes_strategy(source,scene),"Actual strategy Retry new seed")
		if not source.get("ok",false):quit(1);return
		var seen:Dictionary={}
		var discharges:Array=[]
		scene._waves.volatile_discharged.connect(func(record):discharges.append(record))
		var observe:=func(s:Sortie,_tick:int):
			for a in s._waves.live_enemies:
				if a.route.get("variant_id")!=null:seen[a.route.variant_id]=true
		var row:=play_row(scene,i==1,scene.run.primary_tier,"careful",26000,false,false,false,false,&"",observe)
		check(row.clear and row.seconds>=120 and scene._victory_saved and row.source_q==source.total_q and row.source_q==row.settled_q,"Actual live banked complete strategic Orbital")
		if not scene._victory_saved:quit(1);return
		var events:=scene._waves.commander_events()
		check(not events.is_empty() and events.any(func(e):return e.state in [&"committed",&"cancelled"]),"Actual commander choice observed")
		check(not scene._waves.support_plan_events().is_empty(),"Actual support plan observed")
		check(not seen.is_empty(),"Actual selected evasive hull")
		actual_discharges+=discharges.size();orders+=events.size()
		observed.merge(seen);clears+=1
		var record:Dictionary=store.profile[Records.KEY].modes.normal["campaign" if i==0 else "standalone"][Fit.ROUTE]
		check(record.strategy_source.source==source.source_signature and record.strategy_source.total_q==source.total_q,"Banked exact strategic receipt")
		check(Session.unlocked(store,Fit.COLONY) and not Session.unlocked(store,Fit.CRIMSON),"Only true campaign prefix granted")
		await close_scene(scene)
	check(actual_discharges>0 and orders>0 and observed.size()>0,"Live distinct actual strategy actions")
	var actual_profile:Dictionary=store.profile.duplicate(true)
	store.free();store=Store.new();store.save_path=Scope.campaign_path();set_current(store)
	check(store.load_profile()==OK and store.profile==actual_profile and root.get_node("LocalProfile").profile==untouched,"Cold exact receipt and ordinary data isolation")
	var broken:Dictionary=store.profile.duplicate(true)
	broken[Records.KEY].modes.normal.campaign[Fit.ROUTE].strategy_source.source="forged"
	check(not Records.valid(broken[Records.KEY],broken),"Malformed strategic receipt refused")
	store.free()
	print("S10a actual Orbital strategic clears=%d failures=%d"%[clears,failures])
	quit(1 if failures>0 else 0)
