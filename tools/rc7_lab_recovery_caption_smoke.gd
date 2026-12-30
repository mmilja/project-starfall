extends "rc7_l42_four_modes_smoke.gd"
## Current full Lab and real current campaign carrier collection. No inventory
## is injected; the original carrier helper kills the authored ship and a
## falling capsule crosses the actual collision path. Never bank the fixture.
func first_current_reward(scene:Sortie)->Dictionary:
	# The current cyclic encounters are longer than the historical R14
	# diagnostic. Keep the same real steering/contact witness and allow it
	# to reach an actual carrier without changing weapon rank or rewards.
	var fire:=scene.control_action(&"primary_fire")
	var killed:={}
	var on_kill:=func(_wave:int,id:StringName,at:Vector2):killed[id]=at
	scene._waves.authored_enemy_defeated.connect(on_kill)
	for tick in 12000:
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
	check(killed.size()>0 and not scene._range.capsule_trace.is_empty(),"Actual current carrier lethal source")
	if scene._range.capsule_trace.is_empty():return {}
	var row:Dictionary=scene._range.capsule_trace[0]
	check(killed.values().has(row.position),"Capsule born at exact actual killed actor position")
	return row

func verify()->void:
	if not Scope.cyclic_active():printerr("Expected current RC7 export");quit(2);return
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	live.profile.settings["UI scale"]=175
	DirAccess.make_dir_recursive_absolute(Scope.campaign_path().get_base_dir())
	var lab:=Lab.fresh()
	lab.set_meta("starfall_rc3_lab_strategy",true)
	var store:=fresh(Scope.campaign_path())
	for tag in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(tag,true)
	var collected:=0
	var lab_snapshot:Dictionary=lab.profile.duplicate(true)
	var sortie:=Lab.mount_current(lab,"Normal",Fit.ROUTE,6,Fit.current_draft(lab)) as Sortie
	check(sortie!=null,"Actual current full-sector Lab source mounted")
	if sortie==null:quit(1);return
	root.add_child(sortie);await quiet(sortie)
	check(sortie.is_private_lab() and sortie._range.physical_drop_origins and not sortie.private_rc2_manifest().is_empty() and sortie._lab_packet_spec.is_empty(),"Actual physical current non-isolated Lab carrier route")
	var reward:=first_current_reward(sortie)
	check(reward.get("outcome")=="spawned" and sortie._range._capsules.size()==1,"Actual Lab carrier death emitted capsule")
	if sortie._range._capsules.is_empty():quit(1);return
	var lane:=clampf(sortie._range._capsules[0].position.x,72,648)
	for _i in 420:
		var ship_at:=Vector2(lane,864)
		sortie._range.advance_pickups(STEP,sortie.field_rect,ship_at,ship_at)
		if sortie._range._capsules.is_empty():break
	check(sortie.run.pending_unlocks.has(reward.id) and sortie._range._capsules.is_empty(),"Actual falling Lab capsule collected, not awarded directly")
	collected+=1
	sortie._show_loadout();await process_frame
	var pickup:String=sortie.get_node("%PickupFact").text
	var recovery:String=sortie.get_node("%Recovery").text
	print("RC7 LAB RECOVERY actual lab=true pickup=",pickup," recovery=",recovery)
	check(pickup.ends_with("· practice only") and recovery.begins_with("Practice recoveries:"),"Actual nonbanking full Lab captions")
	check(lab.profile==lab_snapshot and not FileAccess.file_exists(lab.save_path),"Lab pickup only state, no bank")
	sortie.queue_free();await process_frame
	var normal_before:Dictionary=store.profile.duplicate(true)
	var menu:=await title_for(store)
	menu.options.get_node("StartNormalRouteQualification").pressed.emit();await scene_changed
	var session:Session=current_scene._normal_campaign
	session._diagnostic_seed=Seed.derive("%032x"%1501,Seed.NORMAL)
	current_scene.options.get_node("LaunchLiveRoute").pressed.emit();await scene_changed
	sortie=current_scene as Sortie;await quiet(sortie)
	var actual_names:Array=[]
	var on_collect:=func(id:StringName,_label:String):
		actual_names.append(id)
		var fact:String=sortie.get_node("%PickupFact").text
		sortie._show_loadout()
		var pending:String=sortie.get_node("%Recovery").text
		print("RC7 LAB RECOVERY actual lab=false pickup=",fact," recovery=",pending)
		check(fact.ends_with("· bank on victory") and pending.begins_with("Recovery pending:"),"Genuine campaign pickup unchanged")
		check(store.profile==normal_before,"Normal pickup not banked before actual victory")
	sortie._range.equipment_collected.connect(on_collect)
	var row:=await actual(sortie,false)
	check(row.clear and sortie._victory_saved and actual_names.size()>0,"Actual Normal physical recovery and victory bank")
	for module in actual_names:check(module in store.profile.owned_modules,"Actual campaign recovery banked only on victory")
	collected+=actual_names.size()
	sortie._range.equipment_collected.disconnect(on_collect)
	await close_scene(current_scene)
	lab.free();store.free()
	live.profile.settings=untouched.settings
	check(live.profile==untouched,"No ordinary profile changes")
	print("RC7 LAB RECOVERY actual_collections=",collected," failures=",failures)
	quit(int(failures>0))
