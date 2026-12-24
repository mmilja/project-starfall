extends "r16_core_balance_baseline.gd"
const ELab:=preload("res://rc/encounter_lab.gd")
const PACKETS:=[&"r18_entry_patrol",&"r19_approach_rail",&"r20_1_2",&"r21_1_1",&"r22_1_1",&"r23_1_1"]

func prep(scene:Sortie)->void:
	root.add_child(scene);scene.set_physics_process(false);scene._ship.set_physics_process(false)

func close_scene(scene:Sortie)->void:
	scene._core_sfx.reset()
	for audio in scene.find_children("*","AudioStreamPlayer",true,false):audio.stop();audio.stream=null
	scene.queue_free();await process_frame

func fly_packet(scene:Sortie,mouse:=true,hold_ticks:=0)->Dictionary:
	var waves:=scene._waves;var ship:=scene._ship;var action:=scene.control_action(&"primary_fire")
	var seen:={};var peak:=0;var kills:=[0];var exits:=[0]
	var kill:=func(_w:int,_id:StringName,_pos:Vector2):kills[0]+=1
	var leave:=func(_w:int,_id:StringName,_pos:Vector2):exits[0]+=1
	waves.authored_enemy_defeated.connect(kill);waves.authored_enemy_exited.connect(leave)
	for tick in 5400:
		if scene._trial_finished or not scene.run.is_alive():break
		var target:=360.0;var cost:=INF
		for enemy in waves.live_enemies:
			if enemy.position.y>=0 and enemy.visibility>=1.0:seen[enemy.serial]=true
			if not waves.can_damage(enemy):continue
			var travel:=maxf(0.0,ship.position.y-enemy.position.y)/800.0
			var age:=scene.run.elapsed_time-enemy.started_at+travel
			if enemy.ambush!=null:age-=enemy.ambush.reveal_start
			var future:Vector2=enemy.route.position_at(age)
			var distance:=absf(ship.position.x-future.x)-(720.0 if enemy.required else 0.0)
			if distance<cost:cost=distance;target=future.x
		for pickup in scene._range._pickups:
			if pickup.position.y>ship.position.y-200 and pickup.position.y<ship.position.y+26:target=pickup.position.x;break
		for enemy in waves.live_enemies:
			if enemy.definition.behavior==EnemyDefinition.Behavior.WRAITH and scene.run.elapsed_time-enemy.started_at<4.4 and enemy.position.y>690:
				target=610.0 if enemy.route.points[0].x<360 else 110.0;break
		var rail:=waves.current_rail()
		if rail!=null:target=rail.escape_x
		target=curve_safe_target(scene,target)
		if tick>=hold_ticks:Input.action_press(action)
		else:Input.action_release(action)
		steer(scene,target,mouse);scene._physics_process(STEP)
		peak=maxi(peak,scene._bolts.size())
	for key in [action,&"steer_left",&"steer_right"]:Input.action_release(key)
	waves.authored_enemy_defeated.disconnect(kill);waves.authored_enemy_exited.disconnect(leave)
	return {"clear":waves.lab_packet_finished,"seconds":snappedf(scene.run.elapsed_time,.001),"seen":seen.size(),"kills":kills[0],"exits":exits[0],"peak_bolts":peak,"contacts":scene.run.core_unshielded_contacts,"tier":scene.run.primary_tier}

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	check(Scope.editor_requested(),"Private source scope")
	var live:=root.get_node("LocalProfile");var untouched:Dictionary=live.profile.duplicate(true)
	var lab:=Lab.fresh();lab.set_meta("starfall_rc3_lab_strategy",true)
	var initial:Dictionary=lab.profile.duplicate(true)
	var count:=0;var seen_total:=0;var bolts:=0
	for mode in ELab.MODES:
		for i in Session.CHAIN.size():
			var route:String=Session.CHAIN[i];var wave:StringName=PACKETS[i];var seed_no:=1
			var offer:=ELab.preview(mode,route,seed_no)
			check(not offer.is_empty() and offer.rows.any(func(row):return row.wave==wave),"Real eligible packet "+mode+" "+route)
			if offer.is_empty():quit(1);return
			var picked:Dictionary=offer.rows.filter(func(row):return row.wave==wave)[0]
			var selected:={"mode":mode,"route":route,"number":seed_no,"seed":offer.seed,"signature":offer.signature,"row":picked}
			var scene:=Lab.mount_encounter_spec(lab,10,Fit.current_draft(lab),selected) as Sortie
			if scene==null:check(false,"Admitted encounter "+mode+" "+route);quit(1);return
			prep(scene)
			await process_frame
			if scene._waves.budget==null:
				check(false,"Missing real receipt: "+scene._wave_label.text);quit(1);return
			var spec:Dictionary=scene._lab_packet_spec;var row:Dictionary=spec.row
			check(row.index>0 and scene._waves.wave_index==row.index and scene.run.primary_tier==10 and scene.qualification_attempt().seed==spec.seed and ELab.matches(scene.private_strategy_manifest(),spec),"Actual exact packet and seed "+mode+" "+route)
			var events:=scene._waves.budget.events()
			check(events.size()==1 and events[0].event=="commit" and events[0].committed_q==row.end_q and events[0].resolved_q==row.start_q,"No fake skipped prefix settlement")
			var result:=fly_packet(scene,true,60)
			print("L02 route ", mode," ",route," ",row.wave," ",JSON.stringify(result))
			var settled:=scene._waves.budget.events()
			check(result.clear and result.seen>0 and scene._trial_finished and scene.run.is_alive() and scene._waves.wave_index==row.index and settled.size()==2 and settled[1].event=="settle" and settled[1].resolved_q==row.end_q and not scene._waves.budget.ended and scene._terminal==null and not scene._victory_saved and scene._waves.validation_errors.is_empty(),"Real isolated ordinary clear without campaign terminal "+mode+" "+route)
			check(not scene._waves.budget.commit(row.index+1,scene.encounter.waves[row.index+1].id),"Isolated budget cannot commit another packet")
			check("Repeat encounter"==scene._retry_button.text and not scene.get_node("%SaveRetry").visible and not scene.get_node("%NextSector").visible,"Nonbanking result actions")
			count+=1;seen_total+=result.seen;bolts+=result.peak_bolts
			await close_scene(scene)
	check(Lab.mount_encounter(lab,"Normal",Fit.ROUTE,10,Fit.current_draft(lab),0,PACKETS[0])==null,"Invalid seed rejected")
	check(Lab.mount_encounter(lab,"Normal",Fit.ROUTE,10,Fit.current_draft(lab),1,&"missing") == null,"Unknown packet rejected")
	check(Lab.mount_encounter(lab,"Normal",Fit.ROUTE,10,Fit.current_draft(lab),1,&"r18_crossfire") == null,"Return source endpoint excluded")
	# Ordinary Lab Retry remains fresh; no isolated boundary leaks.
	var ordinary:=Lab.mount_current(lab,"Normal",Fit.COLONY,6,Fit.current_draft(lab)) as Sortie
	prep(ordinary);var first:=ordinary.internal_attempt_seed();ordinary.retry()
	check(ordinary.internal_attempt_seed().root!=first.root and ordinary._waves.wave_index==0 and ordinary._lab_packet_spec.is_empty(),"Ordinary Lab starts full sector and rerolls")
	await close_scene(ordinary)
	check(lab.profile==initial and live.profile==untouched and not FileAccess.file_exists(lab.save_path),"Nonbanking profile isolation")
	check(count==24 and seen_total>0 and bolts>0,"Actual all six four modes and physical attacks")
	lab.free()
	print("L02 encounter actual clears=%d visible=%d bolt_peak_sum=%d failures=%d"%[count,seen_total,bolts,failures]);quit(int(failures>0))
