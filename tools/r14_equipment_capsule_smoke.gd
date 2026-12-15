extends "c29r_horizon_qualification_smoke.gd"
const Scope := preload("res://rc/private_scope.gd")
const Lab := preload("res://rc/test_lab.gd")

func launch_private_route(store:Node,campaign:bool)->Sortie:
	var draft:=Fit.current_draft(store)
	var selected:=Fit.inspect(store,Fit.ROUTE,draft,true)
	var session:=Session.from_title(store,Fit.ROUTE,campaign,false,true,"",false,{},true)
	if session==null or not selected.ok:return null
	var scene:=Fit.scene_for(selected.fit).instantiate() as Sortie
	scene.sector_id=Fit.ROUTE
	scene.encounter=store.catalog.sectors[Fit.ROUTE].encounter
	if not scene.configure_core_campaign_sortie(store,"",{},session,selected.fit):
		scene.free();return null
	return scene

# Fly actual ordinary actors with real input and accepted ship hits until
# the first real carrier reward is emitted. Never seed the unlock.
func first_reward(scene:Sortie)->Dictionary:
	var fire:=scene.control_action(&"primary_fire")
	var killed:={}
	var on_kill:=func(_wave:int,id:StringName,at:Vector2):killed[id]=at
	scene._waves.authored_enemy_defeated.connect(on_kill)
	for tick in 2400:
		if not scene.run.is_alive() or not scene._range.capsule_trace.is_empty():break
		var target:=360.0
		for enemy in scene._waves.live_enemies:
			if scene._waves.can_damage(enemy) and enemy.visibility>=1.0:
				target=enemy.position.x
				if enemy.required:break
		steer(scene,safe_target(scene,target),false)
		Input.action_press(fire)
		scene._physics_process(STEP)
	for action in [fire,&"steer_left",&"steer_right"]:Input.action_release(action)
	scene._waves.authored_enemy_defeated.disconnect(on_kill)
	check(killed.size()>0 and not scene._range.capsule_trace.is_empty(),"Actual carrier lethal source")
	if scene._range.capsule_trace.is_empty():return {}
	var row:Dictionary=scene._range.capsule_trace[0]
	check(killed.values().has(row.position),"Capsule born at exact actual killed actor position")
	return row

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	check(Scope.editor_requested(),"Private source scope")
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	DirAccess.make_dir_recursive_absolute(Scope.campaign_path().get_base_dir())
	var store:=fresh(Scope.campaign_path())
	store.set_meta("starfall_private_rc",true);store.set_meta("starfall_hardened_pacing",true)
	var baseline:Dictionary=store.profile.duplicate(true)
	var scene:=launch_private_route(store,true)
	if scene==null:quit(1);return
	root.add_child(scene);await quiet(scene)
	check(scene._range.physical_drop_origins and scene._waves.physical_equipment_recovery,"Actual isolated campaign capsule policy")
	var born:={}
	var collected:={}
	var no_instant:=[true]
	var on_spawn:=func(id:StringName,_label:String,at:Vector2,proof:StringName):
		born[id]=at
		var real=scene._range._capsules.filter(func(c):return c.id==id)
		if scene.run.pending_unlocks.has(id) or proof!=&"kill" or real.size()!=1 or real[0].position!=at:no_instant[0]=false
	var on_collected:=func(id:StringName,_label:String):collected[id]=true
	scene._waves.recovery_capsule_spawned.connect(on_spawn)
	scene._range.equipment_collected.connect(on_collected)
	var row:=guide(scene,false,3,true,false)
	check(row.complete and row.banked and row.save_retry_exercised and no_instant[0] and born.size()==3 and collected.size()==3,"Real three carrier pickups before actual victory and frozen bank")
	for id in ["plasma_spreader","engine_accelerator","reflection_lens"]:
		check(collected.has(StringName(id)) and id in store.profile.owned_modules and id not in baseline.owned_modules,"Actually collected and banked "+id)
	check(row.salvage!="" and row.salvage in store.profile.owned_modules,"Boss salvage remains direct actual selection")
	var after:Dictionary=store.profile.duplicate(true)
	scene._waves.recovery_capsule_spawned.disconnect(on_spawn)
	scene._range.equipment_collected.disconnect(on_collected)
	scene.queue_free();await process_frame;store.free()
	store=Store.new();store.save_path=Scope.campaign_path();store.set_meta("starfall_private_rc",true);store.set_meta("starfall_hardened_pacing",true)
	check(store.load_profile()==OK and store.profile==after and Session.unlocked(store,Fit.COLONY),"Cold exact bank and next sector")
	# Actual replay of an already-owned carrier produces no duplicate item.
	scene=launch_private_route(store,false)
	if scene==null:quit(1);return
	root.add_child(scene);await quiet(scene)
	var replay:=first_reward(scene)
	check(replay.get("outcome")=="already_owned_or_pending" and scene._range._capsules.is_empty() and not scene.run.pending_unlocks.has(replay.get("id")),"Actual owned carrier cannot duplicate")
	scene.queue_free();await process_frame;store.free()
	# Real Lab actor reward, deliberately miss and then repeat to collect
	# before fatal. Lab is nonbanking even though all modules are loaners.
	var lab:=Lab.fresh()
	var orig:Dictionary=lab.profile.duplicate(true)
	for miss in [true,false]:
		scene=Lab.mount(lab,"Normal",Fit.ROUTE,6,Fit.current_draft(lab)) as Sortie
		if scene==null:quit(1);return
		root.add_child(scene);await quiet(scene)
		var event:=first_reward(scene)
		check(event.get("outcome")=="spawned" and scene._range._capsules.size()==1 and scene.run.pending_unlocks.is_empty(),"Actual carrier creates capsule, not inventory")
		if scene._range._capsules.is_empty():quit(1);return
		var capsule:=scene._range._capsules[0]
		var at:=capsule.birth_position
		check(at==event.position and capsule.id==event.id and capsule.position.distance_to(at)<=4.0,"Exact capsule birth, bounded first physics step")
		# Diagnostic isolated collection/miss along the real falling path.
		var lane:=648.0 if at.x<360 else 72.0
		if not miss:lane=clampf(at.x,72,648)
		for i in 420:
			var ship_at:=Vector2(lane,864.0)
			scene._range.advance_pickups(STEP,scene.field_rect,ship_at,ship_at)
			if scene._range._capsules.is_empty():break
		check(scene._range._capsules.is_empty() and scene.run.pending_unlocks.has(event.id)==(not miss),"Actual physical miss or swept collection")
		scene.run.primary_tier=1;scene.run.passive_shields=0;scene.run.invulnerability_remaining=0
		scene.run.advance(.1);scene.run.queue_core_contact(Run.ContactSource.BOLT,1,&"capsule-fatal",&"Diagnostic")
		scene.run.settle_core_contacts()
		check(not scene.run.is_alive() and scene.run.pending_unlocks.is_empty() and lab.profile==orig,"Fatal discards pending recovery without bank")
		scene.queue_free();await process_frame
	check(live.profile==untouched and not FileAccess.file_exists(lab.save_path),"Ordinary profile and Lab disk unchanged")
	print("R14 actual carrier capsules, miss/fatal, cold bank and retry-save failures=%d"%failures)
	lab.free();quit(int(failures>0))
