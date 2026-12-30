extends SceneTree
## Actual authored boss warning routing/mute witness. Never invokes a cue
## directly or changes attack timing. Isolated preview-only bus settings.
const Scope:=preload("res://rc/private_scope.gd")
const Lab:=preload("res://rc/test_lab.gd")
const Fit:=preload("res://profile/core_fit_contract.gd")
const Sortie:=preload("res://combat/sortie.gd")
const TARGETS:=["Warning","RailWarning"]
const NAMES:=["Master","Music","Effects","Warning Signals"]
var taps:Dictionary={}
var slots:Dictionary={}
var original_bus:Dictionary={}
var failures:=0
var rows:Array[Dictionary]=[]
var strict:=false

func _initialize()->void:
	strict="--require-correct-routing" in OS.get_cmdline_user_args()
	call_deferred("verify")

func check(ok:bool,label:String)->bool:
	if not ok:
		failures+=1
		printerr("C07 ROUTING FAIL ",label)
	return ok

func bus_facts()->Dictionary:
	var facts:Dictionary={}
	for name:String in NAMES:
		var b:int=AudioServer.get_bus_index(name)
		if b>=0:facts[name]={"db":AudioServer.get_bus_volume_db(b),"mute":AudioServer.is_bus_mute(b),"effects":AudioServer.get_bus_effect_count(b),"send":AudioServer.get_bus_send(b)}
	return facts

func disk_facts(live:Node)->Dictionary:
	var facts:Dictionary={}
	for p:String in [live.save_path,Scope.settings_path(),Scope.campaign_path()]:
		facts[p]={"exists":FileAccess.file_exists(p),"sha":FileAccess.get_sha256(p) if FileAccess.file_exists(p) else ""}
	return facts

func install()->bool:
	original_bus=bus_facts()
	for name:String in NAMES:
		var b:int=AudioServer.get_bus_index(name)
		if not check(b>=0,"Existing named bus "+name):return false
		var tap:AudioEffectCapture=AudioEffectCapture.new()
		tap.buffer_length=2.0
		var slot:int=AudioServer.get_bus_effect_count(b)
		AudioServer.add_bus_effect(b,tap)
		taps[name]=tap;slots[name]=slot
	return true

func remove()->void:
	for name:String in taps:
		var b:int=AudioServer.get_bus_index(name)
		AudioServer.remove_bus_effect(b,int(slots[name]))
	check(bus_facts()==original_bus,"Exact original bus gains/mute/effects/sends restored")

func metric()->Dictionary:
	return {"frames":0,"energy":0.0,"peak":0.0,"nonzero_frames":0,"discarded_frames":0,"over_full_scale_samples":0}

func drain(name:String,row:Dictionary)->void:
	var tap:AudioEffectCapture=taps[name]
	var n:int=tap.get_frames_available()
	if n<=0:return
	var frames:PackedVector2Array=tap.get_buffer(n)
	for frame:Vector2 in frames:
		var level:float=maxf(absf(frame.x),absf(frame.y))
		row.peak=maxf(float(row.peak),level)
		row.energy+=frame.x*frame.x+frame.y*frame.y
		row.nonzero_frames+=int(level>0.0001)
		row.over_full_scale_samples+=int(absf(frame.x)>=1.0)+int(absf(frame.y)>=1.0)
	row.frames+=frames.size()

func witness(lab:Node,access:Node,settings:Dictionary,warning_level:int)->void:
	var preview:Dictionary=settings.duplicate(true)
	preview["Music"]=0
	preview["Effects"]=0
	preview["Warning Signals"]=warning_level
	access.preview_audio(preview)
	var expected_bus:Dictionary=bus_facts()
	check(expected_bus.Music.mute and expected_bus.Effects.mute and expected_bus["Warning Signals"].mute==(warning_level==0),"Actual isolated warning control and independent Effects/Music mute")
	if warning_level>0:check(is_equal_approx(float(expected_bus["Warning Signals"].db),linear_to_db(float(warning_level)/100.0)),"Actual warning gain follows preview setting")
	var scene:Sortie=Lab.mount_current(lab,"Normal","dead_colony",8,Fit.current_draft(lab),true) as Sortie
	if not check(scene!=null,"Actual normal Foundry practice entry"):return
	var profile:Dictionary=lab.profile.duplicate(true)
	root.add_child(scene)
	var entry_rank:int=scene.run.primary_tier
	check(String(scene.sector_id)=="dead_colony" and entry_rank==8 and scene.is_private_lab(),"Actual admitted nonbanking Foundry route/rank")
	var counts:Dictionary={}
	var discarded_start:Dictionary={}
	for name:String in NAMES:
		counts[name]=metric()
		var tap:AudioEffectCapture=taps[name]
		tap.clear_buffer();discarded_start[name]=tap.get_discarded_frames()
	var seen:Dictionary={}
	var declared:Dictionary={}
	var other_master:Dictionary={}
	var start:int=Time.get_ticks_msec()
	while Time.get_ticks_msec()-start<14000:
		await process_frame
		for p:Node in scene.find_children("*","AudioStreamPlayer",true,false):
			var player:AudioStreamPlayer=p as AudioStreamPlayer
			var key:String=String(player.name)
			var fact:Dictionary={"bus":String(player.bus),"volume_db":player.volume_db,
				"stream":player.stream.resource_path if player.stream!=null else ""}
			if key in TARGETS:
				declared[key]=fact
				if player.playing and not seen.has(key):
					seen[key]=fact
					seen[key].game_time=scene.run.elapsed_time
		for p:Node in root.find_children("*","AudioStreamPlayer",true,false):
			var player:AudioStreamPlayer=p as AudioStreamPlayer
			if scene.is_ancestor_of(player) and String(player.name) in TARGETS:continue
			if player.playing and player.bus==&"Master" and player.volume_db>-79.0:
				other_master[String(player.get_path())]={"bus":String(player.bus),"volume_db":player.volume_db,
					"stream":player.stream.resource_path if player.stream!=null else ""}
		for name:String in NAMES:drain(name,counts[name])
		# Let both actual source cues naturally play to completion. The
		# diagnostic wall deadline is not a game timer or failure mechanic.
		if seen.size()==2:
			var playing_target:bool=false
			for p:Node in scene.find_children("*","AudioStreamPlayer",true,false):
				var player:AudioStreamPlayer=p as AudioStreamPlayer
				if String(player.name) in TARGETS and player.playing:playing_target=true
			if not playing_target:break
		if not scene.run.is_alive():break
	var wall:float=float(Time.get_ticks_msec()-start)/1000.0
	for name:String in NAMES:
		counts[name].discarded_frames=int(taps[name].get_discarded_frames())-int(discarded_start[name])
		counts[name].rms_dbfs=linear_to_db(maxf(1e-9,sqrt(float(counts[name].energy)/maxf(1.0,float(counts[name].frames)*2.0))))
		counts[name].erase("energy")
		counts[name].peak_dbfs=linear_to_db(maxf(1e-9,float(counts[name].peak)))
		check(counts[name].discarded_frames==0,"Actual capture did not overrun "+name)
	check(seen.size()==2 and scene._terminal!=null,"Both independently observed actual accepted warning sources")
	var terminal_script:String=str(scene._terminal.get_script().resource_path) if scene._terminal!=null and scene._terminal.get_script()!=null else ""
	check(terminal_script.ends_with("/foundry_sentinel.gd"),"Actual mounted authored Foundry terminal")
	check(other_master.is_empty(),"No unrelated audible Master player can contaminate warning witness")
	check(counts.Master.frames>=int(AudioServer.get_mix_rate()*minf(wall,3.0)*.8),"Actual engine Master capture clock advances")
	if warning_level>0:check(counts.Master.nonzero_frames>0,"Actual audible engine warning samples at nonzero warning setting")
	check(seen.get("Warning",{}).get("stream","").ends_with("/boss_warning.wav") and seen.get("RailWarning",{}).get("stream","").ends_with("/rail_warning.wav"),"Exact original warning assets already owned by scene")
	check(bus_facts()==expected_bus,"Only explicit isolated bus preview; scene altered no user setting")
	check(lab.profile==profile and not FileAccess.file_exists(lab.save_path),"Actual isolated practice remains nonbanking")
	var correct:bool=seen.size()==2 and seen.get("Warning",{}).get("bus","")=="Warning Signals" and seen.get("RailWarning",{}).get("bus","")=="Warning Signals"
	var silent:bool=counts.Master.nonzero_frames==0 and counts.Master.peak<0.0001
	if strict:
		check(correct,"Both actual declared warning players retain independent warning bus in packaged runtime")
		check(silent if warning_level==0 else counts.Master.nonzero_frames>0,"Actual Master warning mute or audible output")
	rows.append({"route":String(scene.sector_id),"entry_rank":entry_rank,"terminal_script":terminal_script,"warning_level":warning_level,"source_cues":seen,"player_facts":declared,"other_active_master_players":other_master,"routing_correct":correct,
		"master_silent":silent,"bus_state":expected_bus,"buses":counts,"wall_seconds":wall,"game_seconds":scene.run.elapsed_time})
	for p:Node in scene.find_children("*","AudioStreamPlayer",true,false):
		var player:AudioStreamPlayer=p as AudioStreamPlayer
		player.stop()
	for i in 3:await process_frame
	OS.delay_msec(75)
	for i in 2:await process_frame
	for p:Node in scene.find_children("*","AudioStreamPlayer",true,false):
		var player:AudioStreamPlayer=p as AudioStreamPlayer
		player.stream=null
	scene.queue_free();await process_frame;await process_frame

# An explicit source scene starts deferred PrivateCoreBoot after SceneTree
# _initialize. Wait for the ordinary fresh campaign file and real title
# before measuring nonbanking practice; never include startup in the
# before/after witness. Retire only that title's own audio in both variants
# so title mixer activity cannot masquerade as an encounter teardown leak.
func settle_explicit_source_boot()->bool:
	if not Scope.editor_requested():return true
	for i in 120:
		await process_frame
		if FileAccess.file_exists(Scope.campaign_path()) and is_instance_valid(current_scene) and current_scene.has_method("_private_open"):break
	var title:Node=current_scene
	if not check(FileAccess.file_exists(Scope.campaign_path()) and is_instance_valid(title) and title.has_method("_private_open") and is_instance_valid(root.get_node_or_null("PrivateCoreBoot")),"Actual deferred source title/campaign boot settled"):return false
	var players:Array[Node]=title.find_children("*","AudioStreamPlayer",true,false)
	for p:Node in players:
		var player:AudioStreamPlayer=p as AudioStreamPlayer
		player.stop()
	for i in 3:await process_frame
	OS.delay_msec(75)
	for i in 2:await process_frame
	for p:Node in players:
		var player:AudioStreamPlayer=p as AudioStreamPlayer
		player.stream=null
	players.clear()
	var weak:WeakRef=weakref(title)
	title.queue_free()
	await process_frame
	await process_frame
	return check(weak.get_ref()==null,"Only ordinary source title retired before audio witness")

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
	check(not original_bus.Master.mute and is_zero_approx(float(original_bus.Master.db)),"Isolated Master has default unity gain")
	for level:int in [100,0,25]:
		await witness(lab,access,settings,level)
	var ratio_25:float=-1.0
	var ratio_mute:float=-1.0
	if rows.size()==3:
		ratio_25=float(rows[2].buses.Master.peak)/maxf(1e-9,float(rows[0].buses.Master.peak))
		ratio_mute=float(rows[1].buses.Master.peak)/maxf(1e-9,float(rows[0].buses.Master.peak))
		if strict:check(ratio_25>=.19 and ratio_25<=.33,"25% independent warning gain measured at actual post-routing Master")
	access.preview_audio(settings)
	remove()
	var unchanged:bool=live.profile==profile and disk_facts(live)==before
	check(unchanged and rows.size()==3,"All real cases preserve actual saved settings/profile bytes")
	lab.free()
	print("RC7 AUDIO C07 BOSS ROUTING ",JSON.stringify({"display":DisplayServer.get_name(),"cyclic_export":Scope.cyclic_active(),"editor_source":Scope.editor_requested(),"strict":strict,"mix_rate":AudioServer.get_mix_rate(),"master_peak_ratio_25_to_100":ratio_25,"master_peak_ratio_mute_to_100":ratio_mute,"cases":rows,"startup_before":startup_before,"profile_before":before,"profile_after":disk_facts(live),"profile_unchanged":unchanged,"failures":failures}))
	quit(int(failures>0))
