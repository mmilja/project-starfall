extends SceneTree
## C08: actual six-sector Normal flagship-practice score and Retry witness.
## No manual score selection, combat tick, source mutation or synthetic cue.
## Real Windows Dummy mixer only; not a physical listening test.
const Scope:=preload("res://rc/private_scope.gd")
const Lab:=preload("res://rc/test_lab.gd")
const Fit:=preload("res://profile/core_fit_contract.gd")
const Sortie:=preload("res://combat/sortie.gd")
const Score:=preload("res://rc/starfall_soundtrack.gd")
const Pacing:=preload("res://combat/pressure/hardening_pacing.gd")
const IronWarden:=preload("res://combat/iron_warden.gd")
const CASES:=[
	["orbital_defense",3,"warden_victory","warden_encounter"],
	["dead_colony",6,"foundry_sentinel"],
	["crimson_nebula",8,"veil_frigate"],
	["the_hive",8,"brood_regent"],
	["event_horizon",9,"gravity_custodian"],
	["final_armada",9,"command_bastion"]
]
const BUSES:=["Master","Music","Effects","Warning Signals"]
const PHASE_WALL_MS:=12000 # observation horizon, never a gameplay timer
const FLOOR:=0.0001
var failures:=0
var taps:Dictionary={}
var slots:Dictionary={}
var previous_buses:Dictionary={}
var rows:Array[Dictionary]=[]

func _initialize()->void:
	call_deferred("verify")

func check(ok:bool,label:String)->bool:
	if not ok:
		failures+=1
		printerr("C08 SCORE ROUTE FAIL ",label)
	return ok

func disk_facts(live:Node)->Dictionary:
	var facts:Dictionary={}
	for p:String in [live.save_path,Scope.settings_path(),Scope.campaign_path()]:
		facts[p]={"exists":FileAccess.file_exists(p),"sha":FileAccess.get_sha256(p) if FileAccess.file_exists(p) else ""}
	return facts

func bus_facts()->Dictionary:
	var facts:Dictionary={}
	for name:String in BUSES:
		var b:int=AudioServer.get_bus_index(name)
		if b>=0:facts[name]={"db":AudioServer.get_bus_volume_db(b),"mute":AudioServer.is_bus_mute(b),"send":AudioServer.get_bus_send(b),"effects":AudioServer.get_bus_effect_count(b)}
	return facts

func install()->bool:
	previous_buses=bus_facts()
	for name:String in BUSES:
		var idx:int=AudioServer.get_bus_index(name)
		if not check(idx>=0,"Existing named bus "+name):return false
		if not check(not AudioServer.is_bus_mute(idx) and is_zero_approx(AudioServer.get_bus_volume_db(idx)),"Fresh unity bus "+name):return false
		var tap:AudioEffectCapture=AudioEffectCapture.new()
		tap.buffer_length=2.0
		var slot:int=AudioServer.get_bus_effect_count(idx)
		AudioServer.add_bus_effect(idx,tap)
		taps[name]=tap;slots[name]=slot
	return true

func uninstall()->void:
	for name:String in taps:
		var idx:int=AudioServer.get_bus_index(name)
		check(AudioServer.get_bus_effect(idx,int(slots[name]))==taps[name],"Exact capture effect slot "+name)
		AudioServer.remove_bus_effect(idx,int(slots[name]))
	check(bus_facts()==previous_buses,"Every original bus field/effect chain restored")
	taps.clear();slots.clear()

func sound_row()->Dictionary:
	return {"frames":0,"energy":0.0,"peak":0.0,"nonzero_frames":0,"over_full_scale_samples":0,"discarded_frames":0}

func drain(name:String,row:Dictionary)->void:
	var tap:AudioEffectCapture=taps[name]
	var count:int=tap.get_frames_available()
	if count<=0:return
	var frames:PackedVector2Array=tap.get_buffer(count)
	for frame:Vector2 in frames:
		var peak:float=maxf(absf(frame.x),absf(frame.y))
		row.peak=maxf(float(row.peak),peak)
		row.energy+=frame.x*frame.x+frame.y*frame.y
		row.nonzero_frames+=int(peak>FLOOR)
		row.over_full_scale_samples+=int(absf(frame.x)>=1.0)+int(absf(frame.y)>=1.0)
	row.frames+=frames.size()

func attempt_facts(scene:Sortie)->Dictionary:
	# Boss-only Lab is a real nonbanking route, not a campaign packet. Record
	# any actual source/receipt facts that exist; never invent a certificate.
	var manifest:Dictionary=scene.private_strategy_manifest()
	var base:Dictionary=scene.private_rc2_manifest()
	var budget:Variant=scene._waves.budget
	var terminal_scene:PackedScene=scene._waves.terminal_scene()
	var seed:Dictionary=scene.internal_attempt_seed().duplicate(true)
	return {
		"route":String(scene.sector_id),
		"seed_hash":Pacing.signature(seed),
		"seed_root":str(seed.get("root","")),
		"seed_director":str(seed.get("director","")),
		"attempt_seed_present":not seed.is_empty(),
		"strategy_source":str(manifest.get("source_signature","")),
		"strategy_manifest_present":not manifest.is_empty(),
		"rc2_manifest_present":not base.is_empty(),
		"budget_present":budget!=null,
		"budget_receipt_hash":Pacing.signature(budget._receipts) if budget!=null else "",
		"budget_total_q":budget._total_q if budget!=null else -1,
		"wave_index":scene._waves.wave_index,
		"terminal_scene":terminal_scene.resource_path if terminal_scene!=null else "",
		"nonbanking":scene.is_private_lab(),
		"actual_boss_practice":scene._waves.private_lab_terminal_only
	}

func active_score_facts(score:Node)->Dictionary:
	var active:int=score.active
	var player:AudioStreamPlayer=score.players[active]
	return {"selected":String(score.current_key),"active_key":String(score.player_keys[active]),"active_bus":String(player.bus),
		"active_stream":player.stream.resource_path if player.stream!=null else "",
		"active_gain_db":player.volume_db,"playing":player.playing,"position":player.get_playback_position(),
		"other_key":String(score.player_keys[1-active]),"other_playing":score.players[1-active].playing}

func settled(score:Node,key:String)->bool:
	var p:Dictionary=active_score_facts(score)
	return p.selected==key and p.active_key==key and p.active_stream==Score.ROOT+key+".ogg" and p.active_bus=="Music" and p.playing and p.position>0.0 and absf(float(p.active_gain_db)-Score.LEVEL_DB)<.02 and p.other_key.is_empty() and not p.other_playing and score.transition==null

func terminal_path(scene:Sortie)->String:
	return str(scene._terminal.get_script().resource_path) if is_instance_valid(scene._terminal) and scene._terminal.get_script()!=null else ""

func observe(scene:Sortie,score:Node,key:String,label:String,want_terminal:bool,boss_file:String,expect_overlap:bool)->Dictionary:
	var started:int=Time.get_ticks_msec()
	var first_game:float=scene.run.elapsed_time
	var metrics:Dictionary={}
	var discard_start:Dictionary={}
	var overlap:int=0
	var max_voices:int=0
	var overlap_peak_error:float=0.0
	var selected_frames:int=0
	var real_terminal_ms:int=-1
	var real_key_ms:int=-1
	var max_other_music:int=0
	var phase_terminal:String=""
	for name:String in BUSES:
		metrics[name]=sound_row()
		var tap:AudioEffectCapture=taps[name]
		tap.clear_buffer();discard_start[name]=tap.get_discarded_frames()
	while Time.get_ticks_msec()-started<PHASE_WALL_MS:
		await process_frame
		var path:String=terminal_path(scene)
		if not path.is_empty():
			phase_terminal=path
			if real_terminal_ms<0:real_terminal_ms=Time.get_ticks_msec()-started
		if score.current_key==key:
			selected_frames+=1
			if real_key_ms<0:real_key_ms=Time.get_ticks_msec()-started
		var voices:int=0
		var other_music:int=0
		for p:Node in root.find_children("*","AudioStreamPlayer",true,false):
			var player:AudioStreamPlayer=p as AudioStreamPlayer
			if player.bus==&"Music" and player.playing and player.volume_db>-79.0:
				if player in score.players:voices+=1
				else:other_music+=1
		max_voices=maxi(max_voices,voices)
		max_other_music=maxi(max_other_music,other_music)
		if voices==2:
			overlap+=1
			var sum:float=score._relative_power(0)+score._relative_power(1)
			overlap_peak_error=maxf(overlap_peak_error,absf(sum-1.0))
		for name:String in BUSES:drain(name,metrics[name])
		# A real boss-only practice has a two-second warning interval. We
		# observe the settled original sector theme before that actual boss,
		# then the actual boss theme, including again after genuine Retry.
		if settled(score,key) and ((want_terminal and path.ends_with("/"+boss_file+".gd")) or (not want_terminal and path.is_empty())):break
		if not scene.run.is_alive():break
	var wall:float=float(Time.get_ticks_msec()-started)/1000.0
	for name:String in BUSES:
		var row:Dictionary=metrics[name]
		var tap:AudioEffectCapture=taps[name]
		row.discarded_frames=tap.get_discarded_frames()-int(discard_start[name])
		row.peak_dbfs=linear_to_db(maxf(1e-9,float(row.peak)))
		row.rms_dbfs=linear_to_db(maxf(1e-9,sqrt(float(row.energy)/maxf(1.0,2.0*float(row.frames)))))
		row.erase("energy")
		check(row.discarded_frames==0 and row.over_full_scale_samples==0,"Actual bounded mixer capture "+label+" "+name)
	check(settled(score,key) and selected_frames>0,"Actual original cue fully settled "+label)
	check((phase_terminal.ends_with("/"+boss_file+".gd") if want_terminal else phase_terminal.is_empty()),"Actual terminal presence/absence explains score "+label)
	check(real_key_ms>=0 and (not want_terminal or real_terminal_ms>=0),"Actual route observation timestamps "+label)
	# If both facts are seen on the first sampled frame, equality is valid.
	if want_terminal:check(real_key_ms+40>=real_terminal_ms,"No advance score disclosure before actual terminal "+label)
	check(max_voices<=2 and score.players.size()==2 and max_other_music==0,"Bounded original soundtrack voices only "+label)
	if expect_overlap:check(overlap>0 and overlap_peak_error<.025,"Actual equal-power overlapping cue transition "+label)
	check(metrics.Music.frames>=int(AudioServer.get_mix_rate()*minf(wall,.2)*.7) and metrics.Music.nonzero_frames>0 and metrics.Master.nonzero_frames>0,"Actual non-silent mixer output "+label)
	return {"label":label,"key":key,"terminal_script":phase_terminal,"first_game_time":first_game,"last_game_time":scene.run.elapsed_time,
		"wall_seconds":wall,"terminal_observed_ms":real_terminal_ms,"key_observed_ms":real_key_ms,"selected_frames":selected_frames,
		"max_audible_score_voices":max_voices,"max_other_music_voices":max_other_music,"overlap_frames":overlap,
		"max_overlap_power_error":overlap_peak_error,"settled":active_score_facts(score),"buses":metrics}

func retire(scene:Sortie)->void:
	var weak:WeakRef=weakref(scene)
	for p:Node in scene.find_children("*","AudioStreamPlayer",true,false):
		var player:AudioStreamPlayer=p as AudioStreamPlayer
		player.stop()
	for i in 3:await process_frame
	OS.delay_msec(75)
	for i in 2:await process_frame
	for p:Node in scene.find_children("*","AudioStreamPlayer",true,false):
		var player:AudioStreamPlayer=p as AudioStreamPlayer
		player.stream=null
	scene.queue_free()
	await process_frame
	await process_frame
	check(weak.get_ref()==null,"Actual practice scene and audio retired")

func route(lab:Node,item:Array)->void:
	var sector:String=item[0]
	var rank:int=item[1]
	var boss_file:String=item[2]
	# Orbital uses the authored encounter wrapper; its script derives from
	# IronWarden, while other routes use a same-stem scene and script.
	var scene_file:String=item[3] if item.size()>3 else boss_file
	var profile:Dictionary=lab.profile.duplicate(true)
	var scene:Sortie=Lab.mount_current(lab,"Normal",sector,rank,Fit.current_draft(lab),true) as Sortie
	if not check(scene!=null,"Admitted real current boss-only practice "+sector):return
	root.add_child(scene)
	var music:Node=scene.get_node("Music")
	var score:Node=music.director
	if not check(is_instance_valid(score) and scene.is_private_lab() and scene._waves.private_lab_terminal_only and String(scene.sector_id)==sector and scene.run.primary_tier==rank,"Real route/rank/score observer "+sector):
		await retire(scene)
		return
	var initial:Dictionary=attempt_facts(scene)
	check(str(initial.terminal_scene).ends_with("/"+scene_file+".tscn") and initial.attempt_seed_present and not str(initial.seed_root).is_empty() and scene._waves.validation_errors.is_empty(),"Actual authored terminal scene/attempt seed "+sector)
	var phases:Array[Dictionary]=[]
	var warden_identity:Array[bool]=[]
	phases.append(await observe(scene,score,sector,"sector_entry",false,boss_file,false))
	phases.append(await observe(scene,score,sector+"_boss","flagship_entry",true,boss_file,true))
	if sector=="orbital_defense":
		warden_identity.append(is_instance_valid(scene._terminal) and is_instance_of(scene._terminal,IronWarden))
		check(warden_identity[0],"Actual first Orbital flagship is the authored Iron Warden subclass")
	check(attempt_facts(scene)==initial and scene.run.is_alive(),"Source, existing receipts and route unchanged throughout first actual practice "+sector)
	scene.retry()
	check(scene._terminal==null and scene.run.primary_tier==rank and scene.run.is_alive(),"Actual Retry resets entry and terminal "+sector)
	var retry:Dictionary=attempt_facts(scene)
	check(retry.route==initial.route and retry.terminal_scene==initial.terminal_scene and retry.nonbanking and retry.actual_boss_practice and retry.attempt_seed_present and not str(retry.seed_root).is_empty() and scene._waves.validation_errors.is_empty(),"Actual Retry same authored practice, permitted attempt seed "+sector)
	phases.append(await observe(scene,score,sector,"retry_sector",false,boss_file,true))
	phases.append(await observe(scene,score,sector+"_boss","retry_flagship",true,boss_file,true))
	if sector=="orbital_defense":
		warden_identity.append(is_instance_valid(scene._terminal) and is_instance_of(scene._terminal,IronWarden))
		check(warden_identity[1],"Actual second Orbital flagship is the authored Iron Warden subclass")
	check(attempt_facts(scene)==retry and lab.profile==profile and not FileAccess.file_exists(lab.save_path),"Actual repeated source/receipt and Lab profile bytes unchanged "+sector)
	rows.append({"sector":sector,"rank":rank,"initial":initial,"retry":retry,"phases":phases,"iron_warden_identity":warden_identity})
	await retire(scene)

func verify()->void:
	root.size=Vector2i(720,960)
	if not check(DisplayServer.get_name()!="headless" and Scope.cyclic_active(),"Actual native Windows current cyclic export"):quit(1);return
	var live:Node=root.get_node("LocalProfile")
	var profile:Dictionary=live.profile.duplicate(true)
	var before:Dictionary=disk_facts(live)
	var lab:Node=Lab.fresh()
	if not check(lab!=null,"Actual isolated Lab"):quit(1);return
	if not install():lab.free();quit(1);return
	for item:Array in CASES:await route(lab,item)
	uninstall()
	var unchanged:bool=live.profile==profile and before==disk_facts(live)
	check(unchanged and rows.size()==6 and not FileAccess.file_exists(lab.save_path),"All six actual nonbanking profiles/settings remain unchanged")
	lab.free()
	print("RC7 AUDIO C08 FLAGSHIP SCORE ",JSON.stringify({"display":DisplayServer.get_name(),"cyclic_export":Scope.cyclic_active(),"mix_rate":AudioServer.get_mix_rate(),
		"profile_unchanged":unchanged,"profile_before":before,"profile_after":disk_facts(live),"routes":rows,"failures":failures}))
	quit(int(failures>0))
