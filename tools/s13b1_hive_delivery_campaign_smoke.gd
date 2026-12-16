extends "r32_integrated_candidate_smoke.gd"
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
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
	var delivery:Dictionary={}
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
		if count>2:
			var altered:CombatEncounter=source.encounter.duplicate(false)
			altered.waves=source.encounter.waves.duplicate()
			var original:WaveDefinition=altered.waves.filter(func(w):return w.id==&"r21_1_1")[0]
			var wave:WaveDefinition=original.duplicate(false);wave.spawns=original.spawns.duplicate()
			altered.waves[altered.waves.find(original)]=wave
			var stock:SpawnEvent=wave.spawns.filter(func(a):return a.id==&"r21_1_1_leader")[0]
			var malformed:SpawnEvent=stock.duplicate(false);malformed.field_shield_seconds=4.0
			wave.spawns[wave.spawns.find(stock)]=malformed
			check(not Catalog.new(altered).errors.is_empty(),"Overlong carrier shield rejected by source catalog")
		var seen:Dictionary={}
		if count>2:scene._waves.linked_fired.connect(func(id,_position,_time):group_sources[id]=true)
		var observe:=func(s:Sortie,_tick:int):
			for a in s._waves.live_enemies:
				if a.route.get("variant_id")!=null:seen[a.route.variant_id]=true
				if count>2 and a.withdrawing():group_sources[a.spawn.id]=true
				if count>2 and a.spawn.id==&"r21_1_1_leader" and s._waves._field.has_point(a.position):
					var pair:=s._waves.live_enemies.filter(func(e):return e.spawn.id in [&"r21_1_1_left",&"r21_1_1_right"])
					if pair.is_empty():delivery.arrived_first=true
					if s._waves.field_shield_active(a) and not s._waves.can_damage(a):delivery.shielded=true
					if a.field_shield_hit_at>-INF:delivery.hit=true
					if not s._waves.field_shield_active(a) and pair.size()==2:delivery.exposed=true
		protected_priority_focus=count>2
		var row:=play_row(scene,count==4,scene.run.primary_tier,"careful",30000,false,false,false,false,&"",observe,&"",&"r21_1_1" if count>2 else &"",&"r21_1_1_leader" if count>2 else &"")
		check(row.clear and row.seconds>=120 and scene._victory_saved and row.source_q==source.total_q and row.source_q==row.settled_q,"Actual banked strategic route")
		if not scene._victory_saved:quit(1);return
		if count>2:
			check(not scene._waves.support_plan_events().is_empty() and not seen.is_empty(),"Actual evasive and protection roles")
			check(not scene._waves.commander_events().is_empty(),"Actual visible commander events")
			var record:Dictionary=store.profile[Records.KEY].modes.normal["campaign" if count==3 else "standalone"][route]
			check(record.strategy_source.source==source.source_signature and record.strategy_source.total_q==source.total_q,"Exact Hive evidence")
		if count<3:
			check(session.continue_to(store,[Fit.COLONY,Fit.CRIMSON,Fit.HIVE][count]),"Authentic contiguous continuation")
			scene._normal_transition=true
		count+=1
		await close_scene(scene)
	check(delivery.get("arrived_first",false) and delivery.get("shielded",false) and delivery.get("hit",false) and delivery.get("exposed",false),"Actual carrier arrival, shield impact, and exposed assembled pair")
	check(group_sources.size()>0,"Actual director group firing/withdrawal observed")
	check(Session.unlocked(store,Fit.HORIZON) and not Session.unlocked(store,Fit.ARMADA),"Only contiguous campaign unlocks next")
	var saved:Dictionary=store.profile.duplicate(true)
	store.free();store=Store.new();store.save_path=Scope.campaign_path();set_current(store)
	check(store.load_profile()==OK and store.profile==saved and root.get_node("LocalProfile").profile==untouched,"Cold isolated actual campaign evidence")
	store.free()
	print("S13b1 actual Hive delivery clears=%d failures=%d"%[count-3,failures])
	quit(1 if failures>0 else 0)
