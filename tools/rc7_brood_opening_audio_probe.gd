extends "rc7_foundry_effects_bus_probe.gd"
## Real current Brood openings, matched predecessor/candidate. No forced
## phase, shot, exposure, attack, hit or cue. Headless logic is not audio.
const Brood:=preload("res://combat/brood_regent.gd")
const TEST_ROUTE:="the_hive"
const WINDS:=3
const MIX_NAMES:=["Effects","Master"]
var logic_only:=false
var expect_original:=false
var witnesses:Array[Dictionary]=[]

func disk_facts(live:Node)->Dictionary:
	var facts:Dictionary={}
	for p:String in [live.save_path,live.save_path+".bak",Scope.settings_path(),Scope.settings_path()+".bak",Scope.campaign_path(),Scope.campaign_path()+".bak"]:
		facts[p]={"exists":FileAccess.file_exists(p),"sha":FileAccess.get_sha256(p) if FileAccess.file_exists(p) else ""}
	return facts

func expected_voice()->Dictionary:
	# Exact original PCM identity and gain are verified independently from
	# the actual mounted player, not by constructing another sample.
	return {"db":-12.0,"duration_min":.144,"duration_max":.146,"rate":22050}

func capture_begin()->Dictionary:
	var state:Dictionary={}
	for name:String in MIX_NAMES:
		var t:AudioEffectCapture=taps[name]
		t.clear_buffer()
		state[name]=metric()
		state[name]["discard_begin"]=t.get_discarded_frames()
	return state

func capture_finish(state:Dictionary)->Dictionary:
	for name:String in MIX_NAMES:
		var row:Dictionary=state[name]
		var t:AudioEffectCapture=taps[name]
		row.discarded_frames=t.get_discarded_frames()-int(row.discard_begin)
		row.erase("discard_begin")
		row.rms_dbfs=linear_to_db(maxf(1e-9,sqrt(float(row.energy)/maxf(1.0,float(row.frames)*2.0))))
		row.erase("energy")
		check(row.frames>0 and row.discarded_frames==0 and row.over_full_scale_samples==0,"Actual bounded opening capture "+name)
	return state

func actual_player_facts(p:AudioStreamPlayer)->Dictionary:
	var sample:AudioStreamWAV=p.stream as AudioStreamWAV
	if sample==null:return {}
	var spec:Dictionary=expected_voice()
	check(p.bus==&"Effects" and is_equal_approx(p.volume_db,float(spec.db)) and sample.mix_rate==spec.rate and not sample.stereo and sample.format==AudioStreamWAV.FORMAT_16_BITS and sample.get_length()>=spec.duration_min and sample.get_length()<=spec.duration_max,"Actual original mounted Brood cue")
	var peak:int=0
	for i in range(0,sample.data.size(),2):peak=maxi(peak,absi(sample.data.decode_s16(i)))
	check(peak>1000 and peak<16384 and sample.data.decode_s16(0)==0,"Original bounded deterministic opening waveform")
	return {"stream_sha256":sample.data.hex_encode().sha256_text(),"duration":sample.get_length(),"db":p.volume_db,"bus":String(p.bus),"pcm_peak":peak}

func route_case(lab:Node,access:Node,settings:Dictionary,initial_mute:bool,label:String)->void:
	var preview:Dictionary=settings.duplicate(true)
	preview["Music"]=0;preview["Warning Signals"]=0;preview["Effects"]=0 if initial_mute else 100
	access.preview_audio(preview)
	var scene:Sortie=Lab.mount_current(lab,"Normal",TEST_ROUTE,8,Fit.current_draft(lab),true) as Sortie
	if not check(scene!=null,"Actual normal Brood practice entry"):return
	var profile:Dictionary=lab.profile.duplicate(true)
	root.add_child(scene)
	var source_before:Dictionary=attempt_facts(scene)
	check(String(scene.sector_id)==TEST_ROUTE and scene.run.primary_tier==8 and scene.is_private_lab() and scene._waves.private_lab_terminal_only and scene._waves.validation_errors.is_empty(),"Actual admitted nonbanking Brood route/rank")
	check(source_before.seed_present and source_before.budget_present and source_before.terminal_scene=="res://combat/brood_regent.tscn","Actual existing Brood attempt seed and terminal")
	var terminal:Brood
	var cue:AudioStreamPlayer
	var cue_checked:=false
	var previous_open:=false
	var pending_close:Dictionary={}
	var closure_witnesses:Array[Dictionary]=[]
	var previous_phase:=-1
	var windows:Array[Dictionary]=[]
	var phases:Array[Dictionary]=[]
	var observations:=0
	var last_count:=0
	var last_play:=0
	var muted_first:=initial_mute
	var first_unmuted_during_open:=false
	var capture:Dictionary={}
	var capturing:=false
	var capture_index:=-1
	var other_active:Dictionary={}
	var deadline:int=Time.get_ticks_msec()+30000
	while Time.get_ticks_msec()<deadline and scene.run.elapsed_time<30.0 and scene.run.is_alive():
		await process_frame
		if not is_instance_valid(scene._terminal):continue
		if terminal==null:
			terminal=scene._terminal as Brood
			if not check(terminal!=null and terminal.core_threat_sources and terminal.rc2_redesign,"Actual current visible Brood terminal"):break
			cue=terminal.get_node_or_null("BroodOpeningCue") as AudioStreamPlayer
			cue_checked=check(cue==null if expect_original else cue!=null,"Only candidate has the authored presentation audio child")
			if not cue_checked:break
		if not is_instance_valid(terminal):break
		var exposed:bool=terminal.beat==Brood.Beat.OPEN and terminal.exposed(Brood.Part.CORE) and terminal.is_visible_in_tree() and terminal.field_rect.has_point(terminal.target_center(Brood.Part.CORE))
		observations+=1
		if terminal.beat!=previous_phase:
			phases.append({"phase":int(terminal.beat),"time":scene.run.elapsed_time,"exposed":exposed,"hp":terminal.hp.duplicate(),"core_center":str(terminal.target_center(Brood.Part.CORE))})
			previous_phase=terminal.beat
		if exposed and not previous_open:
			windows.append({"time":scene.run.elapsed_time,"phase":int(terminal.beat),"exposed":true,"hp":terminal.hp.duplicate(),
				"source":source_before.seed_hash,"observed_count":0,"played_count":0,
				"mute_at_open":AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Effects")),"voice":{},"buses":{},"other_active_players":{}})
			if not logic_only:
				capture=capture_begin();capturing=true;capture_index=windows.size()-1;other_active={}
		var falling:=not exposed and previous_open
		previous_open=exposed
		if cue!=null:
			var accepted:int=int(cue.get("accepted_windows"))
			var played:int=int(cue.get("played_windows"))
			check(accepted<=windows.size() and played<=accepted,"No cue ahead of actual visible opening or duplicate")
			if accepted>last_count:
				check(accepted==last_count+1 and exposed and windows.size()==accepted and absf(float(cue.get("last_window_at"))-float(windows.back().time))<=.051,"Single observed cue only at actual rising visible CORE OPEN")
				var row:Dictionary=windows.back()
				var expected_play:=not bool(row.mute_at_open)
				check(played==last_play+int(expected_play),"Actual Effects mute suppresses only playback")
				row.observed_count=accepted;row.played_count=played
				if expected_play:
					check(cue.playing or logic_only,"Actual candidate opening player began")
					row.voice=actual_player_facts(cue)
				last_count=accepted;last_play=played
			else:
				check(played==last_play,"No silent stale opening replay")
			if not exposed:
				check(accepted==last_count and played==last_play,"Show, fire and sealed never emit a new cue")
				# process_frame may sample after the parent physics change but
				# before its child observer's process notification. A falling
				# edge permits exactly that one observer-pending frame, never
				# silence being skipped after the observer sees the closure.
				if falling:
					pending_close={"time":scene.run.elapsed_time,"observer_open_before":bool(cue.get("_observed_open")),"playing_before":cue.playing,"checked_after":-1.0,"stopped":false}
				if not bool(cue.get("_observed_open")):
					check(not cue.playing,"Actual closed Brood voice stopped after observer saw closure")
					if not pending_close.is_empty():
						pending_close.checked_after=scene.run.elapsed_time
						pending_close.stopped=not cue.playing
						check(scene.run.elapsed_time-float(pending_close.time)<=.051,"Brood close observed by next process frame")
						closure_witnesses.append(pending_close)
						pending_close={}
				else:
					check(falling and not pending_close.is_empty(),"Only one actual process-frame closure observation may precede child observer")
			else:
				check(pending_close.is_empty(),"No unobserved closure carried into next actual opening")
		if capturing:
			for node:Node in root.find_children("*","AudioStreamPlayer",true,false):
				var player:AudioStreamPlayer=node as AudioStreamPlayer
				if player!=cue and player.playing and player.volume_db>-79.0 and (player.bus==&"Master" or player.bus==&"Effects"):other_active[str(player.get_path())]={"bus":String(player.bus),"db":player.volume_db}
			for name:String in MIX_NAMES:drain(name,capture[name])
			if scene.run.elapsed_time-float(windows[capture_index].time)>=.25:
				var row:Dictionary=windows[capture_index]
				row.buses=capture_finish(capture);row.other_active_players=other_active
				if not expect_original and not row.mute_at_open:
					check(row.buses.Effects.nonzero_frames>0 and row.buses.Master.nonzero_frames>0,"Actual emitted opening reaches Effects and Master")
				if row.mute_at_open:
					check(row.buses.Master.nonzero_frames==0,"Actual muted opening has zero post-routing Master output")
				capturing=false
		if muted_first and not first_unmuted_during_open and exposed and windows.size()==1 and scene.run.elapsed_time-float(windows[0].time)>=.35:
			# Actual volume preview changes during the same still-open
			# window. It must not replay the already-consumed event.
			preview["Effects"]=100
			access.preview_audio(preview)
			first_unmuted_during_open=true
			if cue!=null:check(int(cue.get("accepted_windows"))==1 and int(cue.get("played_windows"))==0,"Unmute within same actual window does not replay")
		if windows.size()>=WINDS and not exposed and not capturing and pending_close.is_empty():break
	check(cue_checked and windows.size()==WINDS and observations>0 and scene.run.is_alive(),"Exactly three naturally observed real visible Brood windows")
	if not expect_original:
		check(last_count==WINDS and last_play==WINDS-int(initial_mute),"One actual opening cue per visible edge except muted first")
		check(closure_witnesses.size()==WINDS and pending_close.is_empty(),"All three actual closures reached child observer and voice stopped")
		check(first_unmuted_during_open==initial_mute,"Actual mid-window volume test accounted")
	if initial_mute:check(first_unmuted_during_open,"Actual unmute in same visible window exercised")
	var source_after:Dictionary=attempt_facts(scene)
	check(source_after==source_before and lab.profile==profile and not FileAccess.file_exists(lab.save_path),"Actual existing source/receipt facts and isolated profile unchanged")
	witnesses.append({"label":label,"route":String(scene.sector_id),"source_before":source_before,"source_after":source_after,
		"entry_rank":8,"phase_samples":phases,"windows":windows,"closure_witnesses":closure_witnesses,"accepted_count":last_count,"played_count":last_play,
		"original_has_no_cue":cue==null,"initial_mute":initial_mute,"unmuted_during_open":first_unmuted_during_open,
		"game_seconds":scene.run.elapsed_time,"hp":terminal.hp.duplicate() if terminal!=null else [],"alive":scene.run.is_alive(),
		"run_values":scene.run.pickup_values(),"unshielded_contacts":scene.run.core_unshielded_contacts,
		"terminal_contacts":terminal.contacts if terminal!=null else -1})
	for node:Node in scene.find_children("*","AudioStreamPlayer",true,false):
		var player:AudioStreamPlayer=node as AudioStreamPlayer
		player.stop()
	for i in 3:await process_frame
	OS.delay_msec(75)
	for i in 2:await process_frame
	for node:Node in scene.find_children("*","AudioStreamPlayer",true,false):
		var player:AudioStreamPlayer=node as AudioStreamPlayer
		player.stream=null
	cue=null;terminal=null
	scene.queue_free();await process_frame;await process_frame

func verify()->void:
	logic_only="--logic-only" in OS.get_cmdline_user_args()
	expect_original="--expect-original" in OS.get_cmdline_user_args()
	root.size=Vector2i(720,960)
	if not check(Scope.valid() and (Scope.editor_requested() or Scope.cyclic_active()) and (logic_only or DisplayServer.get_name()!="headless"),"Actual current isolated source/export scope; logic mode explicitly separate"):quit(1);return
	var live:Node=root.get_node("LocalProfile")
	var access:Node=root.get_node("Access")
	var profile:Dictionary=live.profile.duplicate(true)
	var startup_before:Dictionary=disk_facts(live)
	if not await settle_explicit_source_boot():quit(1);return
	var before:Dictionary=disk_facts(live)
	check(live.profile==profile and before[live.save_path]==startup_before[live.save_path] and before[Scope.settings_path()]==startup_before[Scope.settings_path()],"Deferred source boot leaves live profile/settings bytes unchanged")
	var settings:Dictionary=profile.settings.duplicate(true)
	var lab:Node=Lab.fresh()
	if not check(lab!=null,"Actual Lab"):quit(1);return
	if not logic_only and not install():lab.free();quit(1);return
	await route_case(lab,access,settings,false,"audible")
	await route_case(lab,access,settings,true,"mute_then_unmute")
	access.preview_audio(settings)
	if not logic_only:remove()
	var unchanged:bool=live.profile==profile and disk_facts(live)==before
	check(unchanged and witnesses.size()==2,"Both real cases preserve actual saved settings/profile bytes")
	lab.free()
	print("RC7 AUDIO C14 BROOD OPENING ",JSON.stringify({"display":DisplayServer.get_name(),"cyclic_export":Scope.cyclic_active(),"editor_source":Scope.editor_requested(),
		"logic_only":logic_only,"expect_original":expect_original,"cases":witnesses,"profile_before":before,"profile_after":disk_facts(live),
		"profile_unchanged":unchanged,"physical_audio":false,"failures":failures}))
	quit(int(failures>0))
