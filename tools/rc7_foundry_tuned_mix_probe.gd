extends "rc7_foundry_effects_bus_probe.gd"
## C13 exact authored gain verification. Diagnostic unity taps capture
## the actual authored production gains; never change them.
## Historical C09/C12 original-gain witnesses remain immutable.
const SUBS:=["C13 Coil Witness","C13 Core Witness"]
const MIX_NAMES:=["Master","Music","Effects","Warning Signals","C13 Coil Witness","C13 Core Witness"]
const TRIALS:=["tuned_first","tuned_second"]
const AUTHORED_COIL_DB:=-12.0
var logic_only:=false
const TARGET_ROUTE:={"CoilBolt":"C13 Coil Witness","CoreOpen":"C13 Core Witness"}
var studies:Array[Dictionary]=[]
var old_bus_count:=0

func install_subs()->bool:
	old_bus_count=AudioServer.bus_count
	for name:String in SUBS:
		var b:int=AudioServer.bus_count
		AudioServer.add_bus(-1)
		AudioServer.set_bus_name(b,name)
		AudioServer.set_bus_send(b,&"Effects")
		AudioServer.set_bus_mute(b,false)
		AudioServer.set_bus_volume_db(b,0.0)
		var tap:=AudioEffectCapture.new()
		tap.buffer_length=2.0
		AudioServer.add_bus_effect(b,tap)
		taps[name]=tap;slots[name]=0
		if not check(AudioServer.get_bus_index(name)==b and AudioServer.get_bus_send(b)==&"Effects" and is_zero_approx(AudioServer.get_bus_volume_db(b)),"Temporary unity per-cue tap sends only actual Effects"):return false
	return true

func remove_subs()->void:
	for i in range(SUBS.size()-1,-1,-1):
		var name:String=SUBS[i]
		var b:int=AudioServer.get_bus_index(name)
		if b>=0:AudioServer.remove_bus(b)
		taps.erase(name);slots.erase(name)
	check(AudioServer.bus_count==old_bus_count,"Temporary diagnostic buses fully removed")

func finish_counts(counts:Dictionary,discarded:Dictionary)->void:
	for name:String in MIX_NAMES:
		var row:Dictionary=counts[name]
		row.discarded_frames=int(taps[name].get_discarded_frames())-int(discarded[name])
		row.rms_dbfs=linear_to_db(maxf(1e-9,sqrt(float(row.energy)/maxf(1.0,float(row.frames)*2.0))))
		row.peak_dbfs=linear_to_db(maxf(1e-9,float(row.peak)))
		if not logic_only:check(row.discarded_frames==0 and row.over_full_scale_samples==0 and row.frames>0,"Actual bounded per-cue mixer capture "+name)

func natural_mix(lab:Node,access:Node,settings:Dictionary,label:String)->void:
	var preview:Dictionary=settings.duplicate(true)
	preview["Music"]=100;preview["Effects"]=100;preview["Warning Signals"]=100
	access.preview_audio(preview)
	var expected_bus:Dictionary=bus_facts()
	check(not expected_bus.Music.mute and not expected_bus.Effects.mute and not expected_bus["Warning Signals"].mute,"Actual independent unity Music/Effects/Warning faders")
	for bus:String in ["Master","Music","Effects","Warning Signals"]:
		check(is_zero_approx(float(expected_bus[bus].db)),"Original unity mixer fader "+bus)
	var scene:Sortie=Lab.mount_current(lab,"Normal","dead_colony",8,Fit.current_draft(lab),true) as Sortie
	if not check(scene!=null,"Actual normal Foundry practice entry"):return
	var profile:Dictionary=lab.profile.duplicate(true)
	root.add_child(scene)
	var entry_rank:int=scene.run.primary_tier
	var source_before:Dictionary=attempt_facts(scene)
	check(String(scene.sector_id)=="dead_colony" and entry_rank==8 and scene.is_private_lab() and scene._waves.private_lab_terminal_only and scene._waves.validation_errors.is_empty(),"Actual admitted nonbanking Foundry route/rank")
	check(source_before.seed_present and not str(source_before.seed_root).is_empty() and str(source_before.terminal_scene).ends_with("/foundry_sentinel.tscn"),"Actual existing attempt seed and terminal")
	var counts:Dictionary={}
	var discarded:Dictionary={}
	var coactive:Dictionary={}
	for name:String in MIX_NAMES:
		counts[name]=metric()
		var tap:AudioEffectCapture=taps[name]
		tap.clear_buffer();discarded[name]=tap.get_discarded_frames()
	for name:String in SUBS:coactive[name]={"blocks":0,"cue_energy":0.0,"cue_frames":0,"music_energy":0.0,"music_frames":0}
	var original:Dictionary={}
	var seen:Dictionary={}
	var target_nodes:Dictionary={}
	var rail:Dictionary={}
	var rail_seen:Dictionary={}
	var other_master:Dictionary={}
	var start:int=Time.get_ticks_msec()
	while Time.get_ticks_msec()-start<20000:
		await process_frame
		if is_instance_valid(scene._terminal) and target_nodes.is_empty():
			var terminal:Node=scene._terminal
			check(str(terminal.get_script().resource_path).ends_with("/foundry_sentinel.gd"),"Actual mounted authored Foundry terminal")
			for key:String in TARGETS:
				var p:AudioStreamPlayer=terminal.get_node_or_null(key) as AudioStreamPlayer
				var expected_gain:float=AUTHORED_COIL_DB if key=="CoilBolt" else 0.0
				if not check(p!=null and p.bus==&"Effects" and is_equal_approx(p.volume_db,expected_gain) and not p.playing and p.stream!=null,"Actual authored cue before natural emission "+key):continue
				original[key]={"stream":p.stream.resource_path,"bus":String(p.bus),"volume_db":p.volume_db,"duration":p.stream.get_length()}
				target_nodes[key]=p
				# This is a diagnostic tap, not an installed production bus
				# or call-site substitution. Both still reach real Effects.
				p.bus=StringName(TARGET_ROUTE[key])
		if is_instance_valid(scene._terminal):
			var warning:AudioStreamPlayer=scene._terminal.get_node_or_null("RailWarning") as AudioStreamPlayer
			if rail.is_empty() and check(warning!=null and warning.bus==&"Warning Signals" and is_zero_approx(warning.volume_db) and warning.stream!=null,"Exact existing RailWarning routing and gain"):
				rail={"stream":warning.stream.resource_path,"bus":String(warning.bus),"volume_db":warning.volume_db,"duration":warning.stream.get_length()}
			if rail_seen.is_empty() and warning!=null and warning.playing:
				rail_seen=rail.duplicate()
		for key:String in target_nodes:
			var p:AudioStreamPlayer=target_nodes[key]
			if p.playing and not seen.has(key):
				var terminal:Node=scene._terminal
				seen[key]={"stream":p.stream.resource_path,"bus":String(p.bus),"volume_db":p.volume_db,
					"game_time":scene.run.elapsed_time,"phase":int(terminal.phase),
					"bolts_fired":int(terminal.bolts_fired),"core_exposed":bool(terminal.exposed(0))}
		for node:Node in root.find_children("*","AudioStreamPlayer",true,false):
			var p:AudioStreamPlayer=node as AudioStreamPlayer
			if p.playing and p.volume_db>-79.0 and p.bus==&"Master":other_master[String(p.get_path())]=true
		var previous:Dictionary={}
		for name:String in MIX_NAMES:
			previous[name]={"energy":counts[name].energy,"frames":counts[name].frames}
			drain(name,counts[name])
		# Coactive coarse process-block RMS, as in C05. No claim of
		# sample alignment, masking, audibility or subjective preference.
		var dm:float=float(counts.Music.energy)-float(previous.Music.energy)
		var fm:int=int(counts.Music.frames)-int(previous.Music.frames)
		for name:String in SUBS:
			var dc:float=float(counts[name].energy)-float(previous[name].energy)
			var fc:int=int(counts[name].frames)-int(previous[name].frames)
			if dc>1e-9 and dm>1e-9 and fc>0 and fm>0:
				var row:Dictionary=coactive[name]
				row.blocks+=1;row.cue_energy+=dc;row.cue_frames+=fc;row.music_energy+=dm;row.music_frames+=fm
		if seen.size()==2:
			# Structural headless proof observes both genuine cue starts;
			# it cannot wait for real-time mixer tails on fixed simulation FPS.
			# Native graphical capture below still waits for both actual tails.
			if logic_only and not rail_seen.is_empty():break
			var still_playing:=false
			for key:String in target_nodes:
				if target_nodes[key].playing:still_playing=true
			if not still_playing:break
		if not scene.run.is_alive():break
	var wall:float=float(Time.get_ticks_msec()-start)/1000.0
	finish_counts(counts,discarded)
	for name:String in SUBS:
		var row:Dictionary=coactive[name]
		if not logic_only:check(row.blocks>0 and row.cue_frames>0 and row.music_frames>0 and counts[name].nonzero_frames>0,"Actual naturally emitted independent cue over continuing score")
		row.rms_delta_db=linear_to_db(maxf(1e-9,sqrt(float(row.cue_energy)/maxf(1.0,float(row.cue_frames)*2.0))))-linear_to_db(maxf(1e-9,sqrt(float(row.music_energy)/maxf(1.0,float(row.music_frames)*2.0))))
	var coil:Dictionary=seen.get("CoilBolt",{})
	var opened:Dictionary=seen.get("CoreOpen",{})
	check(seen.size()==2 and original.size()==2 and coil.get("stream","")=="res://art/dead_colony/coil_bolt.wav" and opened.get("stream","")=="res://art/dead_colony/core_open.wav","Exact original two naturally played WAV files")
	check(coil.get("bus","")==SUBS[0] and opened.get("bus","")==SUBS[1] and is_equal_approx(float(coil.get("volume_db",99.0)),AUTHORED_COIL_DB) and is_zero_approx(float(opened.get("volume_db",99.0))),"Actual authored routine coil attenuation, identical CoreOpen gain")
	check(coil.get("phase",-1)==2 and int(coil.get("bolts_fired",0))>0 and opened.get("phase",-1)==3 and opened.get("core_exposed",false),"Actual accepted coil emission and exposed core-open phase")
	check(float(opened.get("game_time",0.0))>float(coil.get("game_time",0.0)) and scene.run.is_alive(),"Real phase order and valid alive witness")
	check(rail.get("stream","")=="res://art/dead_colony/rail_warning.wav" and rail_seen==rail,"Exact existing actual naturally played RailWarning source")
	check(other_master.is_empty() and bus_facts()==expected_bus,"Actual named master routing and original mixer faders unchanged")
	if not logic_only:check(counts["Warning Signals"].nonzero_frames>0 and counts.Music.nonzero_frames>0 and counts.Effects.nonzero_frames>0 and counts.Master.nonzero_frames>0,"Actual continuing original full mixed output")
	if not logic_only:
		var coil_peak_ratio:float=float(counts[SUBS[0]].peak)/.244239628314972
		var coil_energy_ratio:float=float(counts[SUBS[0]].energy)/256.115039947503
		check(absf(coil_peak_ratio-db_to_linear(AUTHORED_COIL_DB))<=.02 and absf(coil_energy_ratio-pow(db_to_linear(AUTHORED_COIL_DB),2.0))<=.015,"Actual authored CoilBolt output matches C12 adopted candidate")
		check(absf(float(counts[SUBS[1]].peak)/.244083225727081-1.0)<=.035 and absf(float(counts[SUBS[1]].energy)/413.739466227967-1.0)<=.12 and absf(float(counts["Warning Signals"].peak)/.244113743305206-1.0)<=.035,"Original CoreOpen and warning output remain unchanged from C12")
		check(float(coactive[SUBS[0]].rms_delta_db)<-3.0,"Actual authored routine effect remains below continuing music by the C12 criterion")
	var source_after:Dictionary=attempt_facts(scene)
	check(source_after==source_before and lab.profile==profile and not FileAccess.file_exists(lab.save_path),"Actual existing source/receipt facts and isolated profile unchanged")
	var terminal_script:String=str(scene._terminal.get_script().resource_path) if scene._terminal!=null else ""
	studies.append({"label":label,"route":String(scene.sector_id),"entry_rank":entry_rank,"terminal_script":terminal_script,
		"source_before":source_before,"source_after":source_after,"original_players":original,"actual_cues":seen,
		"authored_coil_db":AUTHORED_COIL_DB,"rail":rail,"rail_seen":rail_seen,"buses":counts,"coactive":coactive,"other_master":other_master,
		"wall_seconds":wall,"game_seconds":scene.run.elapsed_time,"mixed_faders":expected_bus})
	# Restore exact original routing/local gains before normal drain/free.
	for key:String in target_nodes:
		var p:AudioStreamPlayer=target_nodes[key]
		p.bus=StringName(original[key].bus)
		check(is_equal_approx(p.volume_db,float(original[key].volume_db)),"No diagnostic gain override "+key)
	target_nodes.clear()
	for node:Node in scene.find_children("*","AudioStreamPlayer",true,false):
		var p:AudioStreamPlayer=node as AudioStreamPlayer
		p.stop()
	for i in 3:await process_frame
	OS.delay_msec(75)
	for i in 2:await process_frame
	for node:Node in scene.find_children("*","AudioStreamPlayer",true,false):
		var p:AudioStreamPlayer=node as AudioStreamPlayer
		p.stream=null
	scene.queue_free();await process_frame;await process_frame

func verify()->void:
	logic_only="--logic-only" in OS.get_cmdline_user_args()
	root.size=Vector2i(720,960)
	if not check((logic_only or DisplayServer.get_name()!="headless") and Scope.valid() and (Scope.editor_requested() or Scope.cyclic_active()),"Actual native graphical isolated source/export scope"):quit(1);return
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
	if not install():lab.free();quit(1);return
	if not install_subs():remove_subs();remove();lab.free();quit(1);return
	# Two independent actual attempts, no diagnostic gain setting.
	for trial:String in TRIALS:
		await natural_mix(lab,access,settings,trial)
		if failures>0:break
	access.preview_audio(settings)
	remove_subs()
	remove()
	var unchanged:bool=live.profile==profile and disk_facts(live)==before
	check(unchanged and studies.size()==2,"Both real cases preserve actual saved settings/profile bytes")
	lab.free()
	print("RC7 AUDIO C13 FOUNDRY TUNED ",JSON.stringify({"display":DisplayServer.get_name(),"cyclic_export":Scope.cyclic_active(),"editor_source":Scope.editor_requested(),
		"mix_rate":AudioServer.get_mix_rate(),"cases":studies,"logic_only":logic_only,"profile_before":before,"profile_after":disk_facts(live),
		"profile_unchanged":unchanged,"authored_coil_db":AUTHORED_COIL_DB,"production_gain_overridden":false,"human_listening_qualified":false,"failures":failures}))
	quit(int(failures>0))
