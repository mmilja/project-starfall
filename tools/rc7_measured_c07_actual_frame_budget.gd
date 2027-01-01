extends "rc7_combat_feedback_capture.gd"
## Optional headless fixed-step CPU timing of actual admitted route instances.
## No render/GPU or native latency claim; no artificial spawned workload.
func timed_pilot(scene:Sortie,shield_focus:bool)->Array:
	var ship:=scene._ship
	var waves:=scene._waves
	var target:=360.0
	var cost:=INF
	for actor in waves.live_enemies:
		if actor.visibility<1.0 or actor.position.y<0.0 or actor.position.y>=ship.position.y:continue
		var shielded:=shield_focus and waves.field_shield_active(actor)
		if not shielded and not waves.can_damage(actor):continue
		var travel:=maxf(0.0,ship.position.y-actor.position.y)/800.0
		var age:=scene.run.elapsed_time-actor.started_at+travel
		if actor.ambush!=null:age-=actor.ambush.reveal_start
		var future:Vector2=waves.cyclic_position_at(actor,scene.run.elapsed_time+travel) if actor.cyclic else actor.route.position_at(age)
		var score:=absf(ship.position.x-future.x)-(1000.0 if shielded else (500.0 if actor.required else 0.0))
		if score<cost:cost=score;target=future.x
	for item in scene._range._pickups:
		if not shield_focus and item.position.y>ship.position.y-180.0 and item.position.y<ship.position.y+26.0:
			target=item.position.x;break
	var rail:=waves.current_rail()
	if rail!=null:target=rail.escape_x
	# Avoid near-future hostile bolts without teleporting the actual ship.
	var threats:Array=[]
	for bolt in scene._bolts:
		if bolt.velocity.y<=1.0:continue
		var eta:float=(ship.position.y-bolt.position.y)/bolt.velocity.y
		if eta>=-.07 and eta<=.65:threats.append([bolt.position.x+bolt.velocity.x*maxf(eta,0.0),maxf(eta,0.0),bolt.radius+26.0])
	if not threats.is_empty():
		var best:=INF
		var choices:Array=[clampf(target,72.0,648.0),ship.position.x]
		for i in 13:choices.append(72.0+48.0*i)
		var selected:=target
		for x:float in choices:
			var score:=absf(x-target)
			for threat in threats:
				if absf(move_toward(ship.position.x,x,ship._speed*float(threat[1]))-float(threat[0]))<float(threat[2]):score+=1000.0
			if score<best:best=score;selected=x
		target=selected
	Input.action_release(&"steer_left");Input.action_release(&"steer_right")
	if absf(target-ship.position.x)>4.6:Input.action_press(&"steer_right" if target>ship.position.x else &"steer_left")
	Input.action_press(scene.control_action(&"primary_fire"))
	var t:=Time.get_ticks_usec()
	ship._physics_process(STEP)
	var a:=Time.get_ticks_usec()
	scene._physics_process(STEP)
	var b:=Time.get_ticks_usec()
	scene._fittings._process(STEP)
	var c:=Time.get_ticks_usec()
	return [a-t,b-a,c-b]

class RangeDrawProbe extends Node2D:
	var active_range
	var visual:Dictionary
	var recorded:Array=[]
	func _draw()->void:
		if active_range==null:return
		var t:=Time.get_ticks_usec()
		active_range.draw(self,visual)
		recorded.append(Time.get_ticks_usec()-t)

func stats(samples:Array)->Dictionary:
	samples.sort()
	var total:int=0
	for sample:int in samples:total+=sample
	return {"total_us":total,"mean_us":float(total)/samples.size(),"p50_us":samples[(samples.size()-1)/2],"p95_us":samples[floori((samples.size()-1)*.95)],"p99_us":samples[floori((samples.size()-1)*.99)],"max_us":samples.back()}
func verify()->void:
	var fixture:=OS.get_environment("PERF_FIXTURE")
	if not check(Scope.cyclic_active() and FileAccess.get_sha256(fixture)==FIXTURE_SHA,"Exact export and fixture"):quit(2);return
	root.size=Vector2i(720,960)
	live=root.get_node("LocalProfile");live_before=live.profile.duplicate(true)
	store=Store.new();store.save_path=Scope.campaign_path()
	for key in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(key,true)
	store.profile=store._read_valid(fixture);profile_before=store.profile.duplicate(true)
	if not check(not profile_before.is_empty(),"Actual generated profile"):await finish();quit(2);return
	save_existed=FileAccess.file_exists(store.save_path);save_sha=FileAccess.get_sha256(store.save_path) if save_existed else ""
	var rows:Array=[]
	var draw_samples:= "--draw-samples" in OS.get_cmdline_user_args()
	for route:String in ["orbital_defense","dead_colony","crimson_nebula","the_hive","event_horizon","final_armada"]:
		var scene:Sortie=await open_route(route)
		if scene==null:break
		var ship_times:Array=[];var sortie_times:Array=[];var fittings_times:Array=[];var combined:Array=[]
		var enemy_max:=0;var hostile_max:=0;var samples:Array=[];var wave_max:=0;var boss_frames:=0
		var slow:Array=[];var draw_standard:Array=[];var draw_contrast:Array=[]
		var probe:=RangeDrawProbe.new()
		if draw_samples:
			root.add_child(probe);await process_frame
			scene._fittings.set_process(false)
			probe.active_range=scene._range
			probe.visual=live.profile.settings.duplicate()
			probe.visual["Core threat sources"]=true
			probe.visual["High contrast"]=false
		for i in 7200:
			if not scene.run.is_alive() or (scene._terminal!=null and scene._terminal.outcome!=0):break
			var result:=timed_pilot(scene,false)
			ship_times.append(result[0]);sortie_times.append(result[1]);fittings_times.append(result[2]);combined.append(result[0]+result[1]+result[2])
			enemy_max=maxi(enemy_max,scene._waves.live_enemies.size());hostile_max=maxi(hostile_max,scene._bolts.size());wave_max=maxi(wave_max,scene._waves.wave_index)
			boss_frames+=int(scene._terminal!=null)
			if combined.back()>=4000:
				slow.append([i,combined.back(),result,scene._waves.wave_index])
			if i%60==59:
				samples.append(snapshot(scene))
			if draw_samples and i%120==119:
				var prior:=snapshot(scene)
				# Same admitted state, alternate draw order to reduce ordering bias.
				for high:bool in ([false,true] if i%240==119 else [true,false]):
					probe.visual["High contrast"]=high
					probe.recorded.clear()
					probe.queue_redraw();await process_frame
					check(probe.recorded.size()==1,"Exact actual range draw callback")
					if probe.recorded.size()==1:
						if high:draw_contrast.append(probe.recorded[0])
						else:draw_standard.append(probe.recorded[0])
				check(snapshot(scene)==prior,"Both actual range draw arms leave authoritative state intact")
		if draw_samples:
			probe.active_range=null;probe.queue_free();await process_frame
		else:probe.free()
		release_controls(scene)
		if not check(not combined.is_empty(),"Actual nonempty trajectory"):break
		var row:Dictionary={"route":route,"ticks":combined.size(),"seconds":scene.run.elapsed_time,"enemies_peak":enemy_max,"hostile_peak":hostile_max,"wave_max":wave_max,"boss_frames":boss_frames,"alive":scene.run.is_alive(),"ship":stats(ship_times),"sortie":stats(sortie_times),"fittings":stats(fittings_times),"combined":stats(combined),"state_sha":JSON.stringify(samples).sha256_text()}
		row["slow_over_4ms"]=slow
		if draw_samples:
			row["range_draw_standard"]=stats(draw_standard)
			row["range_draw_contrast"]=stats(draw_contrast)
			row["range_draw_count"]=draw_standard.size()
		rows.append(row);print("FRAME BUDGET "+JSON.stringify(row));await leave(scene)
	var unchanged:bool=store.profile==profile_before and live.profile==live_before and FileAccess.file_exists(store.save_path)==save_existed and (not save_existed or FileAccess.get_sha256(store.save_path)==save_sha) and FileAccess.get_sha256(fixture)==FIXTURE_SHA
	check(unchanged and sources.size()==6 and rows.size()==6,"Six admitted routes; unchanged generated and user profiles")
	print("FRAME RESULT "+JSON.stringify({"sources":sources,"rows":rows.size(),"profile_unchanged":unchanged,"failures":failures}));await finish();quit(int(not failures.is_empty()))
