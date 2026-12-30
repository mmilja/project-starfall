extends "rc7_foundry_effects_bus_probe.gd"
## C12 real source-mix study, not a production gain edit. Two temporary
## unity sub-buses permit independent per-cue capture while still sending
## the actual original cues to the existing Effects bus. Only the candidate
## routine CoilBolt local gain differs (-6/-12 dB); CoreOpen and warning unchanged.
const SUBS:=["C12 Coil Witness","C12 Core Witness"]
const MIX_NAMES:=["Master","Music","Effects","Warning Signals","C12 Coil Witness","C12 Core Witness"]
const TRIALS:=[['original_first',0.0],['gentle_first',-6.0],['strong_first',-12.0],['strong_second',-12.0],['gentle_second',-6.0],['original_second',0.0]]
const TARGET_ROUTE:={"CoilBolt":"C12 Coil Witness","CoreOpen":"C12 Core Witness"}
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
		check(row.discarded_frames==0 and row.over_full_scale_samples==0 and row.frames>0,"Actual bounded per-cue mixer capture "+name)

func natural_mix(lab:Node,access:Node,settings:Dictionary,coil_db:float,label:String)->void:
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
	var other_master:Dictionary={}
	var start:int=Time.get_ticks_msec()
	while Time.get_ticks_msec()-start<20000:
		await process_frame
		if is_instance_valid(scene._terminal) and target_nodes.is_empty():
			var terminal:Node=scene._terminal
			check(str(terminal.get_script().resource_path).ends_with("/foundry_sentinel.gd"),"Actual mounted authored Foundry terminal")
			for key:String in TARGETS:
				var p:AudioStreamPlayer=terminal.get_node_or_null(key) as AudioStreamPlayer
				if not check(p!=null and p.bus==&"Effects" and is_zero_approx(p.volume_db) and not p.playing and p.stream!=null,"Actual original cue before natural emission "+key):continue
				original[key]={"stream":p.stream.resource_path,"bus":String(p.bus),"volume_db":p.volume_db,"duration":p.stream.get_length()}
				target_nodes[key]=p
				# This is a diagnostic tap, not an installed production bus
				# or call-site substitution. Both still reach real Effects.
				p.bus=StringName(TARGET_ROUTE[key])
				p.volume_db=coil_db if key=="CoilBolt" else 0.0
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
			var still_playing:=false
			for key:String in target_nodes:
				if target_nodes[key].playing:still_playing=true
			if not still_playing:break
		if not scene.run.is_alive():break
	var wall:float=float(Time.get_ticks_msec()-start)/1000.0
	finish_counts(counts,discarded)
	for name:String in SUBS:
		var row:Dictionary=coactive[name]
		check(row.blocks>0 and row.cue_frames>0 and row.music_frames>0 and counts[name].nonzero_frames>0,"Actual naturally emitted independent cue over continuing score")
		row.rms_delta_db=linear_to_db(maxf(1e-9,sqrt(float(row.cue_energy)/maxf(1.0,float(row.cue_frames)*2.0))))-linear_to_db(maxf(1e-9,sqrt(float(row.music_energy)/maxf(1.0,float(row.music_frames)*2.0))))
	var coil:Dictionary=seen.get("CoilBolt",{})
	var opened:Dictionary=seen.get("CoreOpen",{})
	check(seen.size()==2 and original.size()==2 and coil.get("stream","")=="res://art/dead_colony/coil_bolt.wav" and opened.get("stream","")=="res://art/dead_colony/core_open.wav","Exact original two naturally played WAV files")
	check(coil.get("bus","")==SUBS[0] and opened.get("bus","")==SUBS[1] and is_equal_approx(float(coil.get("volume_db",99.0)),coil_db) and is_zero_approx(float(opened.get("volume_db",99.0))),"Only candidate routine coil attenuation, identical CoreOpen gain")
	check(coil.get("phase",-1)==2 and int(coil.get("bolts_fired",0))>0 and opened.get("phase",-1)==3 and opened.get("core_exposed",false),"Actual accepted coil emission and exposed core-open phase")
	check(float(opened.get("game_time",0.0))>float(coil.get("game_time",0.0)) and scene.run.is_alive(),"Real phase order and valid alive witness")
	check(other_master.is_empty() and bus_facts()==expected_bus,"Actual named master routing and original mixer faders unchanged")
	check(counts["Warning Signals"].nonzero_frames>0 and counts.Music.nonzero_frames>0 and counts.Effects.nonzero_frames>0 and counts.Master.nonzero_frames>0,"Actual continuing original full mixed output")
	var source_after:Dictionary=attempt_facts(scene)
	check(source_after==source_before and lab.profile==profile and not FileAccess.file_exists(lab.save_path),"Actual existing source/receipt facts and isolated profile unchanged")
	var terminal_script:String=str(scene._terminal.get_script().resource_path) if scene._terminal!=null else ""
	studies.append({"label":label,"route":String(scene.sector_id),"entry_rank":entry_rank,"terminal_script":terminal_script,
		"source_before":source_before,"source_after":source_after,"original_players":original,"actual_cues":seen,
		"candidate_coil_db":coil_db,"buses":counts,"coactive":coactive,"other_master":other_master,
		"wall_seconds":wall,"game_seconds":scene.run.elapsed_time,"mixed_faders":expected_bus})
	# Restore exact original routing/local gains before normal drain/free.
	for key:String in target_nodes:
		var p:AudioStreamPlayer=target_nodes[key]
		p.bus=StringName(original[key].bus);p.volume_db=float(original[key].volume_db)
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
	root.size=Vector2i(720,960)
	if not check(DisplayServer.get_name()!="headless" and Scope.valid() and (Scope.editor_requested() or Scope.cyclic_active()),"Actual native graphical isolated source/export scope"):quit(1);return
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
	# Counterbalanced order from separate exact fresh route attempts:
	# try the smallest attenuation before a stronger candidate, then reverse.
	for trial:Array in TRIALS:
		await natural_mix(lab,access,settings,float(trial[1]),String(trial[0]))
		if failures>0:break
	var comparisons:Array[Dictionary]=[]
	var justified:Dictionary={"-6":studies.size()==6 and failures==0,"-12":studies.size()==6 and failures==0}
	if studies.size()==6 and failures==0:
		for pair:Array in [[0,1],[5,4],[0,2],[5,3]]:
			var a:Dictionary=studies[pair[0]]
			var b:Dictionary=studies[pair[1]]
			var coil_peak:float=float(b.buses[SUBS[0]].peak)/maxf(1e-9,float(a.buses[SUBS[0]].peak))
			var core_peak:float=float(b.buses[SUBS[1]].peak)/maxf(1e-9,float(a.buses[SUBS[1]].peak))
			var coil_energy:float=float(b.buses[SUBS[0]].energy)/maxf(1e-9,float(a.buses[SUBS[0]].energy))
			var core_energy:float=float(b.buses[SUBS[1]].energy)/maxf(1e-9,float(a.buses[SUBS[1]].energy))
			var warning_peak:float=float(b.buses["Warning Signals"].peak)/maxf(1e-9,float(a.buses["Warning Signals"].peak))
			var gain_db:float=float(b.candidate_coil_db)
			var gain:float=db_to_linear(gain_db)
			check(absf(coil_peak-gain)<=.02 and absf(coil_energy-gain*gain)<=maxf(.015,gain*gain*.2),"Actual isolated natural CoilBolt gain/energy follows proposed attenuation")
			check(absf(core_peak-1.0)<=.035 and absf(core_energy-1.0)<=.12 and absf(warning_peak-1.0)<=.035,"Actual isolated CoreOpen and existing warning peak preserved")
			check(a.entry_rank==b.entry_rank and a.source_before.total_q==b.source_before.total_q and a.terminal_script==b.terminal_script and a.source_before.terminal_scene==b.source_before.terminal_scene and a.source_before.wave_index==b.source_before.wave_index,"Matched actual fresh route/rank/Q/terminal")
			for key:String in TARGETS:
				check(a.actual_cues[key].phase==b.actual_cues[key].phase and a.actual_cues[key].bolts_fired==b.actual_cues[key].bolts_fired and a.actual_cues[key].core_exposed==b.actual_cues[key].core_exposed and absf(float(a.actual_cues[key].game_time)-float(b.actual_cues[key].game_time))<=.1,"Exact natural source phase and matched timing "+key)
			var original_delta:float=float(a.coactive[SUBS[0]].rms_delta_db)
			var candidate_delta:float=float(b.coactive[SUBS[0]].rms_delta_db)
			var useful:bool=original_delta>=-3.0 and candidate_delta<-3.0 and candidate_delta<=original_delta-3.0
			var key_db:String=str(int(gain_db))
			justified[key_db]=bool(justified[key_db]) and useful
			comparisons.append({"original":a.label,"candidate":b.label,"candidate_coil_db":gain_db,"coil_peak_ratio":coil_peak,"coil_energy_ratio":coil_energy,
				"core_peak_ratio":core_peak,"core_energy_ratio":core_energy,"warning_peak_ratio":warning_peak,
				"original_coactive_coil_to_music_db":original_delta,"candidate_coactive_coil_to_music_db":candidate_delta,
				"routine_effect_below_music_improved":useful})
	var recommended:Variant=null
	if failures==0:
		if justified["-6"]:recommended=-6.0
		elif justified["-12"]:recommended=-12.0
	access.preview_audio(settings)
	remove_subs()
	remove()
	var unchanged:bool=live.profile==profile and disk_facts(live)==before
	check(unchanged and studies.size()==6,"All six real cases preserve actual saved settings/profile bytes")
	lab.free()
	print("RC7 AUDIO C12 FOUNDRY MIX STUDY ",JSON.stringify({"display":DisplayServer.get_name(),"cyclic_export":Scope.cyclic_active(),"editor_source":Scope.editor_requested(),
		"mix_rate":AudioServer.get_mix_rate(),"cases":studies,"comparisons":comparisons,"profile_before":before,"profile_after":disk_facts(live),
		"profile_unchanged":unchanged,"candidate_gain_justified_by_coarse_mix":justified,"recommended_candidate_coil_db":recommended,"production_mutated":false,"human_listening_qualified":false,"failures":failures}))
	quit(int(failures>0))
