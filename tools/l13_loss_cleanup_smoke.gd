extends "n04_pilot_comparison.gd"
## Real early loss reproducer from the roster calibration. No forced damage
## or actor edits. Verify every retained weak reference is released.
func active_witnesses(scene:Sortie)->Array[WeakRef]:
	var witnesses:Array[WeakRef]=[]
	for adapter in [scene._waves._existing_class_plans,scene._waves._support_role_plans]:
		if adapter==null or adapter._active==null:continue
		witnesses.append(weakref(adapter))
		witnesses.append(weakref(adapter._active))
		for plan in adapter._active._instances.values():witnesses.append(weakref(plan))
	for actor in scene._waves.live_enemies:
		for plan in [actor.class_plan,actor.support_plan]:
			if plan!=null and not plan.is_finished():
				witnesses.append(weakref(actor))
				witnesses.append(weakref(plan))
	return witnesses

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	check(Scope.editor_requested(),"Private source scope")
	var store:=CurrentLab.fresh();store.set_meta("starfall_rc3_lab_strategy",true)
	var draft:=Fit.current_draft(store);draft.gear.primary="crossline_cannon"
	var before:Dictionary=store.profile.duplicate(true);var live:=root.get_node("LocalProfile");var live_before:Dictionary=live.profile.duplicate(true)
	var scene:=CurrentLab.mount_current(store,CurrentLab.STRESS_MODE,Session.CHAIN[4],Carry.NORMAL_BASE[4],draft) as Sortie
	if scene==null:quit(1);return
	scene._normal_campaign._diagnostic_seed=Seed.derive("%032x"%29205,Seed.BULLET_CAMPAIGN)
	root.add_child(scene);await quiet(scene)
	var row:=play_row(scene,true,Carry.NORMAL_BASE[4],"careful",33000)
	check(not row.alive and not row.clear and row.hits>0 and row.end_tier==1 and scene._waves.budget.failed,"Actual stress loss")
	var witnesses:=active_witnesses(scene)
	check(not witnesses.is_empty(),"Actual defeat retains active registry/plan ownership")
	var scene_ref:WeakRef=weakref(scene)
	await close_scene(scene);await process_frame
	check(scene_ref.get_ref()==null,"Scene teardown")
	for witness in witnesses:check(witness.get_ref()==null,"Strategy registry or actor-plan ownership released")
	check(store.profile==before and live.profile==live_before and not FileAccess.file_exists(store.save_path),"No banking")
	store.free()
	print("L13 natural loss cleanup witnesses=%d failures=%d"%[witnesses.size(),failures]);quit(int(failures>0))
