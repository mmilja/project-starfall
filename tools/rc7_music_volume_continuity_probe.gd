extends "rc7_campaign_tabs_smoke.gd"
## C10: actual native Audio settings Music drag and abandoned preview.
## Reuses real title, Campaign/Hangar/Launch and pause navigation from the
## existing exported UI fixture. No direct score selection or manual combat
## advancement. The actual HSlider drag signal/value route is used exactly
## as in the existing settings test; no user save on an unfinished drag.
const AudioScore:=preload("res://rc/starfall_soundtrack.gd")
const CAPTURE_BUSES:=["Master","Music"]
const FLOOR:=0.0001
var taps:Dictionary={}
var slots:Dictionary={}
var original_bus_state:Dictionary={}
var records:Array[Dictionary]=[]

func require(ok:bool,detail:String)->bool:
	check(ok,detail)
	return ok

func music_bus_state()->Dictionary:
	var state:Dictionary={}
	for name:String in ["Master","Music","Effects","Warning Signals"]:
		var idx:int=AudioServer.get_bus_index(name)
		if idx>=0:state[name]={"db":AudioServer.get_bus_volume_db(idx),"mute":AudioServer.is_bus_mute(idx),"effects":AudioServer.get_bus_effect_count(idx),"send":AudioServer.get_bus_send(idx)}
	return state

func install_taps()->bool:
	original_bus_state=music_bus_state()
	for name:String in CAPTURE_BUSES:
		var b:int=AudioServer.get_bus_index(name)
		if not require(b>=0,"Actual "+name+" capture bus"):return false
		var tap:AudioEffectCapture=AudioEffectCapture.new()
		tap.buffer_length=2.0
		var slot:int=AudioServer.get_bus_effect_count(b)
		AudioServer.add_bus_effect(b,tap)
		taps[name]=tap;slots[name]=slot
	return true

func uninstall_taps()->void:
	for name:String in taps:
		var b:int=AudioServer.get_bus_index(name)
		check(AudioServer.get_bus_effect(b,int(slots[name]))==taps[name],"Original capture slot "+name)
		AudioServer.remove_bus_effect(b,int(slots[name]))
	check(music_bus_state()==original_bus_state,"Actual bus levels/chain restored from committed fixture")
	taps.clear();slots.clear()

func accumulator()->Dictionary:
	return {"frames":0,"energy":0.0,"peak":0.0,"nonzero_frames":0,"over_full_scale_samples":0,"discarded_frames":0}

func drain_music(name:String,row:Dictionary)->void:
	var tap:AudioEffectCapture=taps[name]
	var n:int=tap.get_frames_available()
	if n<=0:return
	var frames:PackedVector2Array=tap.get_buffer(n)
	for frame:Vector2 in frames:
		var p:float=maxf(absf(frame.x),absf(frame.y))
		row.peak=maxf(float(row.peak),p)
		row.energy+=frame.x*frame.x+frame.y*frame.y
		row.nonzero_frames+=int(p>FLOOR)
		row.over_full_scale_samples+=int(absf(frame.x)>=1.0)+int(absf(frame.y)>=1.0)
	row.frames+=frames.size()

func disk_facts(live:Node)->Dictionary:
	var state:Dictionary={}
	for path:String in [live.save_path,live.save_path+".bak",Scope.campaign_path(),Scope.campaign_path()+".bak"]:
		state[path]={"exists":FileAccess.file_exists(path),"sha":FileAccess.get_sha256(path) if FileAccess.file_exists(path) else ""}
	return state

func combat_facts(scene:Node)->Dictionary:
	if scene==null:return {}
	var run:Variant=scene.run
	return {"time":run.elapsed_time,"tier":run.primary_tier,"missiles":run.missile_charges,"shields":run.passive_shields,"score":run.score,"contacts":run.core_unshielded_contacts,"alive":run.is_alive()}

func wait_settled(score:Node,key:String)->bool:
	var deadline:int=Time.get_ticks_msec()+4000
	while Time.get_ticks_msec()<deadline:
		await process_frame
		if not is_instance_valid(score):return false
		var p:AudioStreamPlayer=score.players[score.active]
		if score.current_key==key and score.transition==null and p.playing and p.get_playback_position()>.05 and absf(p.volume_db-AudioScore.LEVEL_DB)<.02:return true
	return false

func sample(score:Node,key:String,level:int,label:String)->Dictionary:
	# Allow the actual mixer to acknowledge a slider update, then capture
	# one continuing segment, not a separately restarted identical loop.
	for i in 3:await process_frame
	OS.delay_msec(75)
	await process_frame
	var p:AudioStreamPlayer=score.players[score.active]
	var playback:AudioStreamPlayback=p.get_stream_playback()
	var pos_before:float=p.get_playback_position()
	var duration:float=p.stream.get_length()
	var bus:Dictionary=music_bus_state()
	check(score.current_key==key and p.stream.resource_path==AudioScore.ROOT+key+".ogg" and p.bus==&"Music" and p.playing and playback!=null and absf(p.volume_db-AudioScore.LEVEL_DB)<.02 and score.players.size()==2,"Actual original continuing score "+label)
	check(bus.Music.mute==(level==0) and bus.Effects.mute and bus["Warning Signals"].mute and not bus.Master.mute,"Actual Music level isolated at "+label)
	if level>0:check(is_equal_approx(float(bus.Music.db),linear_to_db(float(level)/100.0)),"Actual Music preview gain "+label)
	var result:Dictionary={}
	var discard_start:Dictionary={}
	var max_music:int=0
	var same_playback:bool=true
	var other_master:Dictionary={}
	for name:String in CAPTURE_BUSES:
		result[name]=accumulator()
		var tap:AudioEffectCapture=taps[name]
		tap.clear_buffer();discard_start[name]=tap.get_discarded_frames()
	var started:int=Time.get_ticks_msec()
	while Time.get_ticks_msec()-started<650:
		await process_frame
		same_playback=same_playback and is_instance_valid(p) and score.players[score.active]==p and p.playing and p.get_stream_playback()==playback and score.current_key==key
		var active_music:int=0
		for node:Node in root.find_children("*","AudioStreamPlayer",true,false):
			var player:AudioStreamPlayer=node as AudioStreamPlayer
			if not player.playing or player.volume_db<=-79.0:continue
			if player.bus==&"Music":active_music+=1
			elif player.bus==&"Master":other_master[String(player.get_path())]=true
		max_music=maxi(max_music,active_music)
		for name:String in CAPTURE_BUSES:drain_music(name,result[name])
	var wall:float=float(Time.get_ticks_msec()-started)/1000.0
	for name:String in CAPTURE_BUSES:
		var row:Dictionary=result[name]
		var tap:AudioEffectCapture=taps[name]
		row.discarded_frames=tap.get_discarded_frames()-int(discard_start[name])
		row.rms=sqrt(float(row.energy)/maxf(1.0,float(row.frames)*2.0))
		row.erase("energy")
		row.peak_dbfs=linear_to_db(maxf(1e-9,float(row.peak)))
		row.rms_dbfs=linear_to_db(maxf(1e-9,float(row.rms)))
		check(row.discarded_frames==0 and row.over_full_scale_samples==0 and row.frames>0,"Actual bounded capture "+label+" "+name)
	var pos_after:float=p.get_playback_position()
	var advanced:float=fposmod(pos_after-pos_before,duration)
	var ratio:float=float(result.Master.rms)/maxf(1e-9,float(result.Music.rms))
	var peak_ratio:float=float(result.Master.peak)/maxf(1e-9,float(result.Music.peak))
	check(same_playback and advanced>.05 and advanced<3.0,"Same actual playback advances during gain change "+label)
	check(max_music==1 and other_master.is_empty(),"Only one audible score source and no Master contamination "+label)
	check(result.Music.nonzero_frames>0 and result.Music.frames>=int(AudioServer.get_mix_rate()*minf(wall,.3)*.65),"Real decoded continuing pre-gain score "+label)
	if level==0:
		check(result.Master.nonzero_frames==0 and result.Master.peak<FLOOR and ratio<=.001,"Actual post-routing Master mute "+label)
	else:
		var target:float=float(level)/100.0
		check(result.Master.nonzero_frames>0 and absf(ratio-target)<=.08 and absf(peak_ratio-target)<=.12,"Actual post-routing gain relative to simultaneous pre-gain Music "+label)
	check(music_bus_state()==bus,"No unrelated gain or bus change during capture")
	playback=null
	return {"label":label,"key":key,"level":level,"route_asset":AudioScore.ROOT+key+".ogg",
		"same_playback":same_playback,"position_before":pos_before,"position_after":pos_after,"advanced_seconds":advanced,
		"max_audible_music":max_music,"other_active_master":other_master,"bus_state":bus,"buses":result,
		"master_to_music_rms_ratio":ratio,"master_to_music_peak_ratio":peak_ratio,"wall_seconds":wall}

func open_audio(nav:Node)->HSlider:
	var settings:=nav.options.get_node_or_null("Settings") as Button
	if not require(settings!=null,"Actual Settings action available"):return null
	await activate(settings)
	var audio:=nav.options.get_node_or_null("OptionsPages/OptionsPageAudio") as Button
	if not require(audio!=null,"Actual Audio page action available"):return null
	await activate(audio)
	var slider:=nav.options.find_child("Music",true,false) as HSlider
	if not require(slider!=null and slider.is_visible_in_tree() and nav.settings_open and nav.settings_page=="Audio","Actual visible Music Settings slider"):return null
	check(nav.options.find_child("MusicAudition",true,false)==null,"Already playing music needs no duplicate preview player")
	return slider

func exercise(nav:Node,score:Node,key:String,context:String,live:Node,combat:Node=null)->void:
	if not require(await wait_settled(score,key),"Actual score settled before Music Settings "+context):return
	var p:AudioStreamPlayer=score.players[score.active]
	var playback:AudioStreamPlayback=p.get_stream_playback()
	var slider:HSlider=await open_audio(nav)
	if slider==null:return
	var saved:Dictionary=live.profile.duplicate(true)
	var disk:Dictionary=disk_facts(live)
	var career:Dictionary=store.profile.duplicate(true)
	var before_combat:Dictionary=combat_facts(combat)
	var readout:=slider.get_parent().get_node("SettingReadout") as Label
	var phases:Array[Dictionary]=[]
	check(slider.value==100 and readout.text=="100%","Fresh committed Music fixture displayed "+context)
	phases.append(await sample(score,key,100,context+"_committed_100"))
	# Actual visible HSlider signal and value-change handlers, as used in
	# the existing UI smoke for real settings previews. No drag release.
	slider.drag_started.emit()
	for level:int in [0,25]:
		slider.value=level
		check(slider.value==level and readout.text==str(level)+"%" and live.profile==saved and disk_facts(live)==disk,"Unsaved actual slider preview and readout "+context+" "+str(level))
		phases.append(await sample(score,key,level,context+"_preview_"+str(level)))
		check(live.profile==saved and disk_facts(live)==disk and p.get_stream_playback()==playback,"Preview leaves profile/active playback unchanged "+context)
	# Leaving the actual settings body while the drag is still active must
	# discard that preview and restore the committed volume; no fake save.
	await activate(nav.options.get_node("Back"))
	check(not is_instance_valid(slider) and not nav.settings_open and not AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music")) and is_zero_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Music"))),"Actual Back abandons unfinished preview and restores committed Music "+context)
	phases.append(await sample(score,key,100,context+"_back_restored_100"))
	check(live.profile==saved and disk_facts(live)==disk and store.profile==career and p.get_stream_playback()==playback,"Actual page exit preserves settings/career bytes and same score playback "+context)
	if combat!=null:check(paused and combat_facts(combat)==before_combat and _menu_score_child(nav)==null,"Actual paused combat facts unchanged; no second menu score")
	records.append({"context":context,"key":key,"phases":phases,"profile_before":disk,"profile_after":disk_facts(live),
		"profile_unchanged":live.profile==saved and store.profile==career,"combat_before":before_combat,"combat_after":combat_facts(combat)})
	playback=null

func verify()->void:
	if not Scope.cyclic_active() or DisplayServer.get_name()=="headless":printerr("Expected actual graphical current RC7 cyclic export");quit(2);return
	root.size=Vector2i(720,960)
	store=Store.new();store.save_path=Scope.campaign_path()
	for k:String in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(k,true)
	var history:Dictionary=store._read_valid(OS.get_environment("PERF_FIXTURE"))
	if history.is_empty():printerr("Missing exact generated historical profile");store.free();quit(2);return
	store.profile=history.duplicate(true)
	var live:Node=root.get_node("LocalProfile")
	var access:Node=root.get_node("Access")
	var original:Dictionary=live.profile.settings.duplicate(true)
	var isolated:Dictionary=original.duplicate(true)
	isolated["Music"]=100;isolated["Effects"]=0;isolated["Warning Signals"]=0
	if not require(access.save(isolated),"Commit isolated generated volume baseline"):store.free();quit(1);return
	var before:Dictionary=disk_facts(live)
	var campaign:Dictionary=store.profile.duplicate(true)
	if not install_taps():store.free();quit(1);return
	var menu:Node=await title_for()
	await activate(menu.campaign_back_control())
	var menu_score:Node=_menu_score_child(menu)
	if require(menu_score!=null and menu_score.current_key=="menu","Actual current title Music"):
		await exercise(menu,menu_score,"menu","title_settings",live)
		if require(current_scene==menu and menu.options.has_node("Campaign"),"Actual Back returns to main title"):
			await activate(menu.options.get_node("Campaign"))
			await activate(menu.campaign_tabs_control().get_node("CampaignTabNormal"))
			await activate(menu.options.get_node("StartNormalRouteQualification"))
			await process_frame
			var hangar:Node=current_scene
			if require(hangar!=menu and hangar.options.has_node("LaunchLiveRoute"),"Actual Normal live Hangar"):
				await activate(hangar.options.get_node("LaunchLiveRoute"))
				await process_frame;await process_frame
				var sortie:Node=current_scene
				if require(sortie!=hangar and sortie.has_node("Music"),"Actual campaign sortie"):
					var combat_score:Node=sortie.get_node("Music").director
					var nav:Node=sortie.get_node("Navigation")
					await click(nav.opener)
					if require(paused and combat_score!=null and combat_score.current_key=="orbital_defense" and _menu_score_child(nav)==null,"Actual Pause has sector score only"):
						await exercise(nav,combat_score,"orbital_defense","paused_settings",live,sortie)
						if paused and nav.options.has_node("BackToCampaign"):
							await activate(nav.options.get_node("BackToCampaign"))
							await process_frame
	check(not paused and records.size()==2 and store.profile==campaign and disk_facts(live)==before,"Both actual settings routes preserve committed fixture/career bytes")
	if is_instance_valid(current_scene):
		var score:Node=_menu_score_child(current_scene)
		for p:Node in current_scene.find_children("*","AudioStreamPlayer",true,false):
			var player:AudioStreamPlayer=p as AudioStreamPlayer
			player.stop()
		for i in 3:await process_frame
		OS.delay_msec(75);await process_frame;await process_frame
		for p:Node in current_scene.find_children("*","AudioStreamPlayer",true,false):
			var player:AudioStreamPlayer=p as AudioStreamPlayer
			player.stream=null
		if score!=null:score.silence()
		current_scene.queue_free()
		await process_frame;await process_frame
	uninstall_taps()
	check(access.save(original) and live.profile.settings==original,"Restore original isolated generated settings after diagnostic")
	store.free()
	print("RC7 AUDIO C10 MUSIC CONTROL ",JSON.stringify({"display":DisplayServer.get_name(),"cyclic_export":Scope.cyclic_active(),"mix_rate":AudioServer.get_mix_rate(),
		"checks":checks,"failures":failures,"contexts":records,"fixture_bytes_unchanged_before_restore":records.size()==2 and records[0].profile_before==records[0].profile_after and records[1].profile_before==records[1].profile_after}))
	quit(int(failures>0))
