extends "r14_equipment_capsule_smoke.gd"
const Audio:=preload("res://rc/core_sfx.gd")

func fitted_secondary_voices(lab:Node)->void:
	var voices:Dictionary={}
	for id in Fit.Modules.SLOT_MODULES["secondary"]:
		for path in ["Stock","A","B"]:
			var draft:=Fit.current_draft(lab);draft.gear.secondary=id;draft.secondary_path=path
			var scene:=Lab.mount(lab,"Normal",Fit.ROUTE,6,draft) as Sortie
			check(scene!=null,"Mount actual secondary "+id+" "+path)
			if scene==null:continue
			root.add_child(scene);scene.set_physics_process(false);scene._ship.set_physics_process(false)
			var sfx:=scene._core_sfx
			check(scene._secondary==id,"Authoritative equipped secondary "+id)
			scene.run.missile_charges=1;scene._secondary_held=false
			var event:=InputEventAction.new();event.action=scene.control_action(&"secondary_fire");event.pressed=true
			scene._unhandled_input(event)
			if id=="interceptor_pod":scene._physics_process(STEP)
			elif id=="rail_capacitor":
				for i in 60:
					if sfx.counts.get(&"secondary",0)>0:break
					scene._physics_process(STEP)
			var played:AudioStreamWAV=sfx.feedback.stream as AudioStreamWAV
			check(scene.run.missile_charges==0 and sfx.counts.get(&"secondary",0)==1 and played==sfx.secondary_streams[StringName(id)],"Accepted actual paid activation chooses fitted voice "+id+" "+path)
			if played!=null:voices[played.data.hex_encode().sha256_text()]=true
			scene.run.advance(.3);scene._secondary_held=false
			scene._unhandled_input(event)
			if id=="interceptor_pod":scene._physics_process(STEP)
			check(sfx.counts.get(&"secondary",0)==1,"Unpaid fitted activation remains silent "+id+" "+path)
			played=null;sfx.reset()
			# Rapid fixed-fps fixture destruction is not normal play. Let the
			# real audio mixer acknowledge the stopped historical slot before
			# teardown; this does not change the production score path.
			var historical:=scene.get_node("Music") as AudioStreamPlayer
			historical.stop();OS.delay_msec(75);await process_frame
			historical.stream=null
			scene.queue_free();await process_frame
	check(voices.size()==8,"All actual accepted secondary paths select eight fitted waveforms")
	print("RC7 AUDIO C01 actual secondary voices=",voices.size())

func verify()->void:
	root.size=Vector2i(720,960)
	check(Scope.editor_requested(),"Private source scope")
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	var lab:=Lab.fresh()
	if lab==null:quit(1);return
	var orig:Dictionary=lab.profile.duplicate(true)
	var effects:=AudioServer.get_bus_index(&"Effects")
	var warnings:=AudioServer.get_bus_index(&"Warning Signals")
	var music:=AudioServer.get_bus_index(&"Music")
	var original_mute:=AudioServer.is_bus_mute(effects)
	var warning_before:=[AudioServer.is_bus_mute(warnings),AudioServer.get_bus_volume_db(warnings)]
	var music_before:=[AudioServer.is_bus_mute(music),AudioServer.get_bus_volume_db(music)]
	var pair: Array[Dictionary]=[]
	var primary_count:=0
	for mute in [false,true]:
		AudioServer.set_bus_mute(effects,mute)
		var scene:=Lab.mount(lab,"Normal",Fit.ROUTE,10,Fit.current_draft(lab)) as Sortie
		scene._normal_campaign._diagnostic_seed=Seed.derive("0000000000000000000000000000000a",Seed.NORMAL)
		root.add_child(scene);scene.set_physics_process(false);scene._ship.set_physics_process(false)
		var sfx:=scene._core_sfx
		check(sfx!=null and sfx.shot.bus==&"Effects" and sfx.feedback.bus==&"Effects","Actual effects bus cue players")
		check(sfx.warning_audio!=null and sfx.warning_audio._waves==scene._waves and sfx.warning_audio._run==scene.run and sfx.warning_audio.player.bus==&"Warning Signals","Actual mounted sortie binds existing warning facts to independent audio")
		for key in Audio.SPECS:
			var stream:AudioStreamWAV=sfx.streams[key]
			check(stream.mix_rate==Audio.RATE and stream.format==AudioStreamWAV.FORMAT_16_BITS and not stream.stereo and stream.get_length()<.16,"Short original bounded cue")
			var peak:=0
			for i in range(0,stream.data.size(),2):peak=maxi(peak,absi(stream.data.decode_s16(i)))
			check(peak>1000 and peak<16384 and absi(stream.data.decode_s16(0))<10,"No clipped waveform")
		var fire:=scene.control_action(&"primary_fire")
		Input.action_press(fire)
		for i in 60:scene._physics_process(STEP)
		Input.action_release(fire)
		var played:int=sfx.counts.get(&"primary",0)
		if mute:check(sfx.counts.is_empty(),"Mute suppresses all cosmetic cue dispatch")
		else:
			primary_count=played
			check(played>0 and played<=7,"Actual rapid high-tier volley rate limit")
		var bullets:=[]
		for shot in scene._cannon.pulses:bullets.append([shot.position,shot.launch_tier,shot.profile_range])
		pair.append({"tier":scene.run.primary_tier,"time":scene.run.elapsed_time,"ledger":scene._waves.budget.events(),"rounds":bullets})
		if not mute:
			var before_count:int=sfx.counts.get(&"pickup",0)
			scene.run.collect_pickup(Run.Pickup.WEAPON)
			check(sfx.counts.get(&"pickup",0)==before_count,"Capped non-upgrade has no false upgrade sound")
		sfx.reset()
		scene.queue_free();await process_frame
	check(pair[0]==pair[1],"Audio mute has no actual gameplay delta")
	AudioServer.set_bus_mute(effects,false)
	await fitted_secondary_voices(lab)
	var scene:=Lab.mount(lab,"Normal",Fit.ROUTE,6,Fit.current_draft(lab)) as Sortie
	root.add_child(scene);scene.set_physics_process(false);scene._ship.set_physics_process(false)
	var sfx:=scene._core_sfx
	var at:=scene._ship.position
	check(at!=Vector2.ZERO,"Shield impact fixture is away from the screen origin")
	scene._range._pickups.append(scene._range._pickup_at(Run.Pickup.SHIELD,at))
	scene._range.advance_pickups(STEP,scene.field_rect,at,at)
	check(scene.run.passive_shields==1 and sfx.counts.get(&"pickup",0)==1,"Actual shield pickup subtle cue")
	check(sfx.feedback.stream==sfx.variant_streams[&"shield"] and sfx._pickup_variant.is_empty(),"Accepted physical shield receipt selects shield pickup without retaining stale cue identity")
	scene.run.advance(.3)
	scene.run.queue_core_contact(Run.ContactSource.BOLT,1,&"r15-first",&"Diagnostic")
	scene.run.settle_core_contacts()
	check(scene.run.passive_shields==0 and sfx.counts.get(&"shield",0)==1,"Accepted shield absorption cue")
	check(scene._contact_position==at,"Accepted shield impact is drawn at the actual ship")
	scene.run.advance(.01)
	scene.run.queue_core_contact(Run.ContactSource.BOLT,2,&"r15-rejected",&"Diagnostic")
	scene.run.settle_core_contacts()
	check(sfx.counts.get(&"rank_loss",0)==0 and scene.run.primary_tier==6,"Rejected invulnerable contact silent")
	scene.run.advance(2.0)
	scene.run.queue_core_contact(Run.ContactSource.BOLT,3,&"r15-loss",&"Diagnostic")
	scene.run.settle_core_contacts()
	check(sfx.counts.get(&"rank_loss",0)==1 and scene.run.primary_tier==5,"Actual accepted tier loss cue")
	scene.run.advance(.3)
	# Exercise real accepted enemy hits through actual authored body geometry.
	scene._waves.advance(scene.run.elapsed_time)
	var enemy:Sortie.WaveDirector.LiveEnemy
	for candidate in scene._waves.live_enemies:
		if scene._waves.can_damage(candidate) and candidate.position.y>=0:enemy=candidate;break
	if enemy!=null:
		var pos:=enemy.position
		scene._range.hit_target(pos,pos+Vector2.UP*1,1,null,true)
		check(sfx.counts.get(&"enemy_hit",0)==1,"Accepted actual enemy contact cue")
	else:check(false,"Expected real visible enemy")
	scene.run.advance(.3)
	scene.run.missile_charges=1
	scene._secondary_held=false
	var secondary_action := InputEventAction.new()
	secondary_action.action=scene.control_action(&"secondary_fire")
	secondary_action.pressed=true
	scene._unhandled_input(secondary_action)
	check(scene.run.missile_charges==0 and sfx.counts.get(&"secondary",0)==1,"Accepted secondary activation spends one charge and plays one cue")
	check(sfx.feedback.stream==sfx.secondary_streams[&"missile_burst"],"Actual paid Stock Burst selects authoritative secondary voice")
	scene._secondary_held=false
	scene.run.advance(.3)
	scene._unhandled_input(secondary_action)
	check(sfx.counts.get(&"secondary",0)==1,"Empty secondary activation remains silent")
	scene.run.primary_tier=1;scene.run.advance(2.0)
	scene.run.queue_core_contact(Run.ContactSource.BOLT,4,&"r15-fatal",&"Diagnostic")
	scene.run.settle_core_contacts()
	check(sfx.counts.get(&"fatal",0)==1 and not scene.run.is_alive(),"Fatal cue accepted once")
	sfx.reset();scene.queue_free();await process_frame
	# Actual beam release and real physical capsule collection use their
	# own subtle cue, not the primary pulse or manual award.
	var draft:=Fit.current_draft(lab);draft.gear.primary="threadbeam"
	var beam:=Lab.mount(lab,"Normal",Fit.ROUTE,6,draft) as Sortie
	root.add_child(beam);beam.set_physics_process(false);beam._ship.set_physics_process(false)
	var beam_fire:=beam.control_action(&"primary_fire")
	Input.action_press(beam_fire)
	for i in 45:beam._physics_process(STEP)
	Input.action_release(beam_fire)
	check(beam._core_sfx.counts.get(&"beam",0)==1,"Sustained real beam has one start cue")
	beam._core_sfx.reset();beam.queue_free();await process_frame
	var carrier:=Lab.mount(lab,"Normal",Fit.ROUTE,6,Fit.current_draft(lab)) as Sortie
	root.add_child(carrier);carrier.set_physics_process(false);carrier._ship.set_physics_process(false)
	var reward:=first_reward(carrier)
	check(reward.get("outcome")=="spawned" and carrier._range._capsules.size()==1,"Actual carrier audio source")
	if not carrier._range._capsules.is_empty():
		var lane:=clampf(carrier._range._capsules[0].position.x,72,648)
		carrier.run.advance(.3)
		for i in 420:
			var ship_at:=Vector2(lane,864)
			carrier._range.advance_pickups(STEP,carrier.field_rect,ship_at,ship_at)
			if carrier._range._capsules.is_empty():break
		check(carrier._core_sfx.counts.get(&"capsule",0)==1 and carrier.run.pending_unlocks.has(reward.id),"Actual collected capsule distinctive cue")
	carrier._core_sfx.reset();carrier.queue_free();await process_frame
	check([AudioServer.is_bus_mute(warnings),AudioServer.get_bus_volume_db(warnings)]==warning_before and [AudioServer.is_bus_mute(music),AudioServer.get_bus_volume_db(music)]==music_before,"Independent music and warning mix unchanged")
	AudioServer.set_bus_mute(effects,original_mute)
	check(lab.profile==orig and live.profile==untouched,"Audio diagnostics never change profile")
	print("R15 actual accepted audio cues, mute parity and rate limit primary=%d failures=%d"%[primary_count,failures])
	lab.free()
	await process_frame
	await process_frame
	OS.delay_msec(350);await process_frame
	quit(int(failures>0))
