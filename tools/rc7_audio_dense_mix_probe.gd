extends SceneTree
## Opt-in native audio diagnostic. Attach read-only capture effects to the
## existing buses; never synthesize an event, change a volume or intercept input.
## Uses real nonbanking authored encounter and flagship practice routes.
const Scope:=preload("res://rc/private_scope.gd")
const Lab:=preload("res://rc/test_lab.gd")
const Encounter:=preload("res://rc/encounter_lab.gd")
const Fit:=preload("res://profile/core_fit_contract.gd")
const Sortie:=preload("res://combat/sortie.gd")
const NAMES:=["Master","Music","Effects","Warning Signals"]
const TEST_CASES:=[["Bullet Hell","dead_colony",6,false],["Expert Bullet Hell","final_armada",14,false],["Bullet Hell ×2","final_armada",9,false],["Normal","dead_colony",8,true]]
const REVISION:=20
const SEED:=7
const MAX_WALL_SECONDS:=38.0
const FLOOR:=0.0001
var failures:=0
var taps:Dictionary={}
var slots:Dictionary={}
var bus_state:Dictionary={}
var results:Array[Dictionary]=[]
var live:Node
var untouched:Dictionary
var profile_disk:Dictionary

func _initialize()->void:
	call_deferred("verify")

func check(value:bool,label:String)->bool:
	if not value:
		failures+=1
		printerr("AUDIO CAPTURE FAIL ",label)
	return value

func disk_state(path:String)->Dictionary:
	return {"exists":FileAccess.file_exists(path),"sha":FileAccess.get_sha256(path) if FileAccess.file_exists(path) else ""}

func install_taps()->bool:
	bus_state={}
	for name in NAMES:
		var b:=AudioServer.get_bus_index(name)
		if not check(b>=0,"Existing bus "+name):return false
		bus_state[name]={"db":AudioServer.get_bus_volume_db(b),"mute":AudioServer.is_bus_mute(b),"send":AudioServer.get_bus_send(b),"effects":AudioServer.get_bus_effect_count(b)}
		if not check(not AudioServer.is_bus_mute(b) and is_zero_approx(AudioServer.get_bus_volume_db(b)),"Isolated default-unity bus "+name):return false
		var tap:=AudioEffectCapture.new()
		tap.buffer_length=2.0
		var slot:=AudioServer.get_bus_effect_count(b)
		AudioServer.add_bus_effect(b,tap)
		taps[name]=tap;slots[name]=slot
	return true

func remove_taps()->void:
	for name in taps:
		var b:=AudioServer.get_bus_index(name)
		check(AudioServer.get_bus_effect(b,slots[name])==taps[name],"Original capture slot "+name)
		AudioServer.remove_bus_effect(b,slots[name])
		var now:Dictionary={"db":AudioServer.get_bus_volume_db(b),"mute":AudioServer.is_bus_mute(b),"send":AudioServer.get_bus_send(b),"effects":AudioServer.get_bus_effect_count(b)}
		check(now==bus_state[name],"Original settings and bus chain restored "+name)
	taps.clear();slots.clear()

func metric()->Dictionary:
	return {"frames":0,"energy":0.0,"peak":0.0,"over_full_scale_samples":0,"nonzero_frames":0,"discarded_frames":0}

func drain(name:String,row:Dictionary)->Dictionary:
	var tap:AudioEffectCapture=taps[name]
	var n:=tap.get_frames_available()
	if n<=0:return {"peak":0.0,"energy":0.0,"frames":0}
	var frames:=tap.get_buffer(n)
	var peak:=0.0
	var energy:=0.0
	var active:=0
	var clipped:=0
	for frame:Vector2 in frames:
		var a:=absf(frame.x)
		var b:=absf(frame.y)
		peak=maxf(peak,maxf(a,b))
		energy+=frame.x*frame.x+frame.y*frame.y
		active+=int(maxf(a,b)>FLOOR)
		clipped+=int(a>=1.0)+int(b>=1.0)
	row.frames+=frames.size()
	row.energy+=energy
	row.peak=maxf(row.peak,peak)
	row.over_full_scale_samples+=clipped
	row.nonzero_frames+=active
	return {"peak":peak,"energy":energy,"frames":frames.size()}

func db(value:float)->float:
	return linear_to_db(maxf(value,0.000000001))

func close_metric(row:Dictionary)->Dictionary:
	row.rms_dbfs=db(sqrt(row.energy/maxf(1,2.0*row.frames)))
	row.peak_dbfs=db(row.peak)
	row.erase("energy")
	return row

func drive(scene:Sortie)->void:
	var ship:=scene._ship
	var target:=360.0
	var priority:=INF
	for actor in scene._waves.live_enemies:
		if actor.visibility<1.0 or actor.position.y<0.0 or actor.position.y>=ship.position.y:continue
		if not scene._waves.can_damage(actor):continue
		var score:=absf(ship.position.x-actor.position.x)-(200.0 if actor.required else 0.0)
		if score<priority:priority=score;target=actor.position.x
	var rail:=scene._waves.current_rail()
	if rail!=null:target=rail.escape_x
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

func secondary_input(scene:Sortie,pressed:bool)->void:
	# Secondary is handled by the real input event route rather than polling.
	var event:=InputEventAction.new()
	event.action=scene.control_action(&"secondary_fire")
	event.pressed=pressed
	Input.parse_input_event(event)

func release_inputs(scene:Sortie)->void:
	for action in [scene.control_action(&"primary_fire"),&"steer_left",&"steer_right"]:
		Input.action_release(action)
	secondary_input(scene,false)

func mount_case(lab:Node,item:Array)->Dictionary:
	var mode:String=item[0]
	var route:String=item[1]
	var rank:int=item[2]
	var boss:bool=item[3]
	var fitting:=Fit.current_draft(lab)
	if boss:
		var scene:=Lab.mount_current(lab,mode,route,rank,fitting,true) as Sortie
		return {"scene":scene,"kind":"authored flagship practice"}
	var offer:=Encounter.preview(mode,route,SEED,REVISION)
	if not check(not offer.is_empty(),"Existing authored packet preview "+mode+"/"+route):return {}
	# Pick a dense admissible packet by its actual source debit. The actual
	# simultaneous actor/hostile count is measured instead of assumed.
	var selected:Dictionary={}
	for row:Dictionary in offer.rows:
		if selected.is_empty() or row.debit_q>selected.debit_q:selected=row
	# Colony's authored salvage dive selects the actual mine layer packet
	# when legal for this seed; return-rule packets remain excluded.
	if route=="dead_colony":
		for row:Dictionary in offer.rows:
			if "salvage_dive" in String(row.wave):selected=row;break
	if not check(not selected.is_empty(),"Admissible authored packet "+mode+"/"+route):return {}
	var spec:=Encounter.choose_preview(offer,mode,route,SEED,selected.wave,REVISION)
	var scene:=Lab.mount_encounter_spec(lab,rank,fitting,spec) as Sortie
	return {"scene":scene,"kind":"authored calibrated packet","source_signature":offer.signature,"packet":selected.wave,"debit_q":selected.debit_q,"seed":spec.seed}

func witness_case(lab:Node,item:Array)->void:
	var mounted:=mount_case(lab,item)
	if not check(not mounted.is_empty() and mounted.get("scene")!=null,"Actual admitted Lab route "+str(item)):return
	var scene:Sortie=mounted.scene
	root.add_child(scene)
	await process_frame
	if not check(scene._core_sfx!=null and scene.private_core_ui(),"Actual Core audio route"):scene.queue_free();await process_frame;return
	var music:Node=scene.get_node("Music")
	if not check(music.director!=null,"Actual score director mounted"):scene.queue_free();await process_frame;return
	if mounted.has("source_signature"):
		check(scene.private_strategy_manifest().get("source_signature","")==mounted.source_signature,"Mounted packet exact independently compiled source signature")
	var profile:Dictionary=lab.profile.duplicate(true)
	var counts:Dictionary={}
	for name in NAMES:
		counts[name]=metric()
		var tap:AudioEffectCapture=taps[name]
		tap.clear_buffer()
	var discarded_start:Dictionary={}
	for name in NAMES:
		discarded_start[name]=taps[name].get_discarded_frames()
	var peak_actors:=0
	var peak_bolts:=0
	var peak_players:Dictionary={}
	var playing_by_name:Dictionary={}
	var overlap_frames:=0
	var warning_mix_frames:=0
	var warning_music_energy:=0.0
	var warning_signal_energy:=0.0
	var effect_mix_frames:=0
	var effect_music_energy:=0.0
	var effect_signal_energy:=0.0
	var secondary_at:=-1.0
	var secondary_down:=false
	var observed_boss:=false
	var last_key:=""
	var start:=Time.get_ticks_msec()
	var start_elapsed:float=scene.run.elapsed_time
	var terminal_seen:=false
	while (Time.get_ticks_msec()-start)<MAX_WALL_SECONDS*1000.0:
		await process_frame
		# Never manually advance simulation. Use only established action input
		# on the native scene's real processing clock.
		if scene.run.is_alive():
			drive(scene)
			if secondary_down:
				secondary_input(scene,false)
				secondary_down=false
			elif secondary_at<0.0 or scene.run.elapsed_time-secondary_at>=6.0:
				if scene.run.missile_charges>0:
					secondary_input(scene,true)
					secondary_down=true
					secondary_at=scene.run.elapsed_time
		else:
			release_inputs(scene)
		peak_actors=maxi(peak_actors,scene._waves.live_enemies.size())
		peak_bolts=maxi(peak_bolts,scene._bolts.size())
		last_key=music.director.current_key
		observed_boss=observed_boss or last_key.ends_with("_boss")
		var active:Dictionary={}
		for p in scene.find_children("*","AudioStreamPlayer",true,false):
			if p.playing and p.volume_db>-79.0:
				active[String(p.bus)]=int(active.get(String(p.bus),0))+1
				playing_by_name[String(p.name)]=int(playing_by_name.get(String(p.name),0))+1
		for name in active:
			peak_players[name]=maxi(int(peak_players.get(name,0)),active[name])
		var blocks:Dictionary={}
		for name in NAMES:blocks[name]=drain(name,counts[name])
		# Blocks drained in the same process frame are a coarse co-activity
		# witness, NOT sample-aligned proof of cancellation/perceived masking.
		var a:Dictionary=blocks.Music
		var e:Dictionary=blocks.Effects
		var w:Dictionary=blocks["Warning Signals"]
		if a.peak>FLOOR and e.peak>FLOOR:
			effect_mix_frames+=1
			effect_music_energy+=a.energy/maxf(1,a.frames)
			effect_signal_energy+=e.energy/maxf(1,e.frames)
		if a.peak>FLOOR and w.peak>FLOOR:
			warning_mix_frames+=1
			warning_music_energy+=a.energy/maxf(1,a.frames)
			warning_signal_energy+=w.energy/maxf(1,w.frames)
		if a.peak>FLOOR and e.peak>FLOOR and w.peak>FLOOR:overlap_frames+=1
		# Don't report timeout as a defeat or artificially prolong the target.
		if not scene.run.is_alive() and not terminal_seen:
			terminal_seen=true
			break
		if scene._waves.lab_packet_finished:break
	release_inputs(scene)
	var wall:=float(Time.get_ticks_msec()-start)/1000.0
	var elapsed:float=scene.run.elapsed_time-start_elapsed
	var core_counts:Dictionary=scene._core_sfx.counts.duplicate(true)
	var warning_counts:Dictionary=scene._core_sfx.warning_audio.counts.duplicate(true) if scene._core_sfx.warning_audio!=null else {}
	mounted.erase("scene")
	mounted.merge({"mode":item[0],"route":item[1],"rank":item[2],"wall_seconds":wall,"game_seconds":elapsed,"game_to_wall_ratio":elapsed/maxf(wall,.001),"renderer":DisplayServer.get_name(),"mix_rate":AudioServer.get_mix_rate(),"cyclic_export":Scope.cyclic_active(),"cue":last_key,"observed_boss":observed_boss,"source":scene.private_strategy_manifest().get("source_signature",""),"peak_actors":peak_actors,"peak_hostile_bolts":peak_bolts,"peak_active_players_by_bus":peak_players,"player_active_process_frames":playing_by_name,"coactive_process_frames_all_three":overlap_frames,"effects_with_music_process_frames":effect_mix_frames,"warnings_with_music_process_frames":warning_mix_frames,"effects_vs_music_db_when_coactive":db(sqrt(effect_signal_energy/maxf(effect_music_energy,1e-18))) if effect_mix_frames>0 else null,"warnings_vs_music_db_when_coactive":db(sqrt(warning_signal_energy/maxf(warning_music_energy,1e-18))) if warning_mix_frames>0 else null,"accepted_core_cues":core_counts,"accepted_special_warnings":warning_counts,"alive":scene.run.is_alive()})
	for name in NAMES:
		counts[name].discarded_frames=taps[name].get_discarded_frames()-discarded_start[name]
		close_metric(counts[name])
		check(counts[name].discarded_frames==0,"No capture overrun "+name+" "+str(item))
	check(counts.Master.nonzero_frames>0 and counts.Music.nonzero_frames>0 and counts.Effects.nonzero_frames>0,"Real audible mixer samples on Master/Music/Effects")
	check(counts.Master.frames>=int(AudioServer.get_mix_rate()*minf(wall,3.0)*.8),"Actual mixer output clock advances")
	check(not bool(item[3]) or observed_boss,"Actual boss cue observed")
	var profile_unchanged:bool=lab.profile==profile and not FileAccess.file_exists(lab.save_path)
	check(profile_unchanged,"Lab remains nonbanking")
	mounted.profile_unchanged=profile_unchanged
	mounted.buses=counts
	results.append(mounted)
	print("RC7 AUDIO C05 MIX ",JSON.stringify(mounted))
	# Keep capture and scene cleanup separate, allow the actual mixer to
	# acknowledge player stop before releasing stream resources.
	for p in scene.find_children("*","AudioStreamPlayer",true,false):p.stop()
	for i in 3:await process_frame
	OS.delay_msec(75)
	for i in 2:await process_frame
	for p in scene.find_children("*","AudioStreamPlayer",true,false):p.stream=null
	var weak:WeakRef=weakref(scene)
	scene.queue_free();await process_frame;await process_frame
	check(weak.get_ref()==null,"Actual sortie/player tree released")

func verify()->void:
	root.size=Vector2i(720,960)
	if not check(DisplayServer.get_name()!="headless","Native graphical driver required; no disabled headless score"):quit(1);return
	if not check(Scope.valid(),"Explicit isolated RC scope"):quit(1);return
	if OS.has_feature(Scope.FEATURE) and not check(Scope.cyclic_active(),"Exact current cyclic export scope"):quit(1);return
	live=root.get_node("LocalProfile")
	untouched=live.profile.duplicate(true)
	if not check(live.profile.settings.get("Primary fire mode","Hold")=="Hold","Isolated Hold input profile"):quit(1);return
	profile_disk={"local":disk_state(live.save_path),"campaign":disk_state(Scope.campaign_path()),"settings":disk_state(Scope.settings_path())}
	var lab:=Lab.fresh()
	if not check(lab!=null,"Actual isolated nonbanking Lab"):quit(1);return
	lab.set_meta("starfall_rc3_lab_strategy",true)
	if not install_taps():
		remove_taps();lab.free();quit(1);return
	for item in TEST_CASES:
		await witness_case(lab,item)
	remove_taps()
	var same_profile:bool=live.profile==untouched and profile_disk=={"local":disk_state(live.save_path),"campaign":disk_state(Scope.campaign_path()),"settings":disk_state(Scope.settings_path())}
	check(same_profile,"Live profile/settings bytes unchanged")
	check(results.size()==TEST_CASES.size(),"All real authored diagnostic cases captured")
	# If no warning bus output overlaps actual combat, this run has not
	# exercised warning audibility; do not silently infer it from gameplay.
	check(results.any(func(row):return row.buses["Warning Signals"].nonzero_frames>0 and row.warnings_with_music_process_frames>0),"At least one real warning coactivity observation")
	check(results.any(func(row):return int(row.accepted_core_cues.get("secondary",0))>0),"At least one actual paid secondary cue in mix")
	lab.free()
	print("RC7 AUDIO C05 RESULT ",JSON.stringify({"display":DisplayServer.get_name(),"cyclic_export":Scope.cyclic_active(),"mix_rate":AudioServer.get_mix_rate(),"cases":results.size(),"failures":failures,"profile_unchanged":same_profile}))
	print("RC7 AUDIO C05 actual post-routing Master capture cases=",results.size()," rate=",AudioServer.get_mix_rate()," failures=",failures)
	quit(int(failures>0))
