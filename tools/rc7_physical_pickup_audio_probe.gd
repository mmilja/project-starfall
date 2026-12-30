extends "rc7_combat_feedback_capture.gd"
## C11: actual authored physical pickup feedback, no insertion, acquisition
## or cue forced by the probe. Fixed-step existing pilot chooses only input.
## Real mixer output is an internal Effects-bus observation, not listening.
const PickupState:=preload("res://combat/run_state.gd")
const Sfx:=preload("res://rc/core_sfx.gd")
const SEARCH_ROUTES:=["orbital_defense","dead_colony","the_hive","final_armada"]
const SEARCH_TICKS:=7200
const KINDS:=["weapon","shield","missile","score"]
const MIX_BUSES:=["Effects","Master"]
var taps:Dictionary={}
var slots:Dictionary={}
var saved_bus:Dictionary={}
var cases:Array[Dictionary]=[]
var coverage:Array[Dictionary]=[]
var emitted:Dictionary={}
var observed_silent:Dictionary={}

func bus_snapshot()->Dictionary:
	var state:Dictionary={}
	for name:String in ["Master","Music","Effects","Warning Signals"]:
		var idx:int=AudioServer.get_bus_index(name)
		if idx>=0:state[name]={"mute":AudioServer.is_bus_mute(idx),"db":AudioServer.get_bus_volume_db(idx),"effects":AudioServer.get_bus_effect_count(idx)}
	return state

func profile_disk()->Dictionary:
	var state:Dictionary={}
	for path:String in [live.save_path,live.save_path+".bak",store.save_path,store.save_path+".bak"]:
		state[path]={"exists":FileAccess.file_exists(path),"sha":FileAccess.get_sha256(path) if FileAccess.file_exists(path) else ""}
	return state

func install_mix()->bool:
	saved_bus=bus_snapshot()
	if not check(saved_bus.size()==4,"Actual four independent audio buses"):return false
	for name:String in ["Music","Warning Signals","Effects","Master"]:
		var b:int=AudioServer.get_bus_index(name)
		# Diagnostic-only isolation of actual Effects, no settings authority.
		AudioServer.set_bus_mute(b,name=="Music" or name=="Warning Signals")
		if name=="Effects" or name=="Master":AudioServer.set_bus_volume_db(b,0.0)
	for name:String in MIX_BUSES:
		var b:int=AudioServer.get_bus_index(name)
		var tap:=AudioEffectCapture.new()
		tap.buffer_length=2.0
		var slot:int=AudioServer.get_bus_effect_count(b)
		AudioServer.add_bus_effect(b,tap)
		taps[name]=tap;slots[name]=slot
	return true

func restore_mix()->void:
	for name:String in taps:
		var b:int=AudioServer.get_bus_index(name)
		check(AudioServer.get_bus_effect(b,int(slots[name]))==taps[name],"Original capture slot "+name)
		AudioServer.remove_bus_effect(b,int(slots[name]))
	for name:String in saved_bus:
		var b:int=AudioServer.get_bus_index(name)
		AudioServer.set_bus_mute(b,bool(saved_bus[name].mute))
		AudioServer.set_bus_volume_db(b,float(saved_bus[name].db))
	check(bus_snapshot()==saved_bus,"Original mixer controls restored")
	taps.clear();slots.clear()

func prep_window()->Dictionary:
	var rows:Dictionary={}
	for name:String in MIX_BUSES:
		var tap:AudioEffectCapture=taps[name]
		tap.clear_buffer()
		rows[name]={"frames":0,"nonzero_frames":0,"peak":0.0,
			"over_full_scale_samples":0,"discarded_frames":0,"discard_begin":tap.get_discarded_frames()}
	return rows

func take_mix(rows:Dictionary)->Dictionary:
	# The actual cue was selected and played by the receipt during the
	# immediately preceding game tick. Let the mixer consume it without
	# advancing the actual scene or restarting/forcing any cue.
	var deadline:=Time.get_ticks_msec()+260
	while Time.get_ticks_msec()<deadline:
		await process_frame
		OS.delay_msec(8)
		for name:String in MIX_BUSES:
			var t:AudioEffectCapture=taps[name]
			var n:int=t.get_frames_available()
			if n<=0:continue
			var data:PackedVector2Array=t.get_buffer(n)
			var row:Dictionary=rows[name]
			for sample:Vector2 in data:
				var p:float=maxf(absf(sample.x),absf(sample.y))
				row.peak=maxf(float(row.peak),p)
				row.nonzero_frames+=int(p>.0001)
				row.over_full_scale_samples+=int(absf(sample.x)>=1.0)+int(absf(sample.y)>=1.0)
			row.frames+=data.size()
	for name:String in MIX_BUSES:
		var row:Dictionary=rows[name]
		var t:AudioEffectCapture=taps[name]
		row.discarded_frames=t.get_discarded_frames()-int(row.discard_begin)
		row.erase("discard_begin")
		check(row.frames>0 and row.discarded_frames==0 and row.over_full_scale_samples==0,"Actual bounded pickup mixer window "+name)
	return rows

func witness_route(scene:Sortie)->void:
	var applied:Array[Dictionary]=[]
	var acquired:Array[String]=[]
	var on_pickup:=func(kind:int,before:Dictionary,after:Dictionary):applied.append({"kind":kind,"before":before,"after":after})
	var on_gear:=func(id:StringName,_label:String):acquired.append(str(id))
	scene.run.pickup_applied.connect(on_pickup)
	scene._range.equipment_collected.connect(on_gear)
	var observed:Dictionary={}
	var ambiguous:=0
	var actual_receipts:=0
	var sfx:Sfx=scene._core_sfx
	if not check(sfx!=null and sfx.feedback.bus==&"Effects","Actual mounted current pickup Effects observer"):return
	# Actual navigation may restore committed profile mixer values; only
	# this diagnostic window reapplies its own isolated bus controls.
	for name:String in ["Music","Warning Signals","Effects","Master"]:
		var b:int=AudioServer.get_bus_index(name)
		AudioServer.set_bus_mute(b,name=="Music" or name=="Warning Signals")
		if name=="Effects" or name=="Master":AudioServer.set_bus_volume_db(b,0.0)
	for _tick in SEARCH_TICKS:
		if not scene.run.is_alive() or scene._terminal!=null:break
		applied.clear();acquired.clear()
		var old_pickups:Array=scene._range._pickups.duplicate()
		var old_counts:Dictionary=sfx.counts.duplicate(true)
		# Clear old mixer frames immediately before the receipt tick.
		var mix:Dictionary=prep_window()
		pilot_step(scene,false)
		if applied.is_empty():continue
		actual_receipts+=applied.size()
		if applied.size()!=1 or not acquired.is_empty():
			ambiguous+=1;continue
		var receipt:Dictionary=applied[0]
		var kind:int=receipt.kind
		var candidates:Array=[]
		for item in old_pickups:
			if not scene._range._pickups.has(item) and item.kind==kind and item.physical and not str(item.origin_id).is_empty() and not str(item.provenance).is_empty():candidates.append(item)
		if candidates.size()!=1:
			ambiguous+=1;continue
		var item=candidates[0]
		var before:Dictionary=receipt.before
		var after:Dictionary=receipt.after
		var name:String=KINDS[kind]
		var changed:bool=after.primary>before.primary or after.shield>before.shield or after.missiles>before.missiles or (kind==PickupState.Pickup.SCORE and after.score>before.score)
		var delta:int=int(sfx.counts.get(&"pickup",0))-int(old_counts.get(&"pickup",0))
		var label:String=name if changed else ("converted_weapon" if kind==PickupState.Pickup.WEAPON and after.score>before.score else "no_benefit_"+name)
		observed[label]=int(observed.get(label,0))+1
		var chosen:AudioStreamWAV=sfx.feedback.stream as AudioStreamWAV
		# Other accepted events can preempt this feedback channel by design.
		# Retain a count of suppressed/ambiguous receipts, not an invented
		# identity. A paid accepted receipt with actual cue count and no
		# later same-tick event must select the exact existing variant.
		if not changed:
			check(delta==0,"No false pickup sound for "+label)
			if not observed_silent.has(label):
				observed_silent[label]=true
				cases.append({"label":label,"route":scene.sector_id,"kind":kind,"time":scene.run.elapsed_time,
					"origin_id":str(item.origin_id),"proof":str(item.provenance),"before":before,"after":after,"cue_delta":delta,
					"source":scene.private_strategy_manifest().source_signature,"receipts_sha256":snapshot(scene).receipts_sha256})
			continue
		if delta!=1 or emitted.has(label):continue
		var overwritten:=false
		for other in sfx.counts:
			if other in [&"pickup",&"primary",&"beam",&"hostile"]:continue
			if int(sfx.counts[other])>int(old_counts.get(other,0)):overwritten=true
		if overwritten:
			ambiguous+=1;continue
		var variant:=StringName(name)
		if not check(chosen!=null and chosen==sfx.variant_streams[variant] and sfx.feedback.playing and sfx.feedback.bus==&"Effects" and is_equal_approx(sfx.feedback.volume_db,float(Sfx.VARIANTS[variant][3])),"Real emitted physical pickup selects exact authored voice "+name):continue
		var frozen:Dictionary=snapshot(scene)
		var other_players:Dictionary={}
		for player:Node in root.find_children("*","AudioStreamPlayer",true,false):
			var audio:AudioStreamPlayer=player as AudioStreamPlayer
			if audio!=sfx.feedback and audio.playing and audio.volume_db>-79.0:
				other_players[str(audio.get_path())]={"bus":str(audio.bus),"db":audio.volume_db}
		var captured:Dictionary=await take_mix(mix)
		check(snapshot(scene)==frozen,"Audio capture does not advance source, receipt, progress or run")
		check(captured.Effects.nonzero_frames>0 and captured.Master.nonzero_frames>0,"Actual emitted pickup has nonzero internal Effects/Master mix")
		emitted[label]=true
		cases.append({"label":label,"route":scene.sector_id,"kind":kind,"time":scene.run.elapsed_time,
			"origin_id":str(item.origin_id),"proof":str(item.provenance),"before":before,"after":after,"cue_delta":delta,
			"voice_sha256":chosen.data.hex_encode().sha256_text(),"voice_duration":chosen.get_length(),"voice_db":sfx.feedback.volume_db,
			"source":scene.private_strategy_manifest().source_signature,"receipts_sha256":frozen.receipts_sha256,
			"other_active_players_at_acceptance":other_players,"buses":captured,"isolated_cue":false})
		chosen=null
		if not failures.is_empty():break
	release_controls(scene)
	scene.run.pickup_applied.disconnect(on_pickup)
	scene._range.equipment_collected.disconnect(on_gear)
	coverage.append({"route":scene.sector_id,"actual_receipts":actual_receipts,"ambiguous":ambiguous,"observed":observed,"elapsed":scene.run.elapsed_time,"alive":scene.run.is_alive(),"terminal_reached":scene._terminal!=null})

func verify()->void:
	if not check(Scope.cyclic_active() and DisplayServer.get_name()!="headless","Expected exact graphical current cyclic export"):quit(2);return
	var fixture:String=OS.get_environment("PERF_FIXTURE")
	if not check(FileAccess.get_sha256(fixture)==FIXTURE_SHA,"Pinned generated profile"):quit(2);return
	root.size=Vector2i(720,960)
	live=root.get_node("LocalProfile");live_before=live.profile.duplicate(true)
	store=Store.new();store.save_path=Scope.campaign_path()
	for key in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(key,true)
	store.profile=store._read_valid(fixture)
	if not check(not store.profile.is_empty(),"Actual validated historical profile"):await finish();quit(2);return
	profile_before=store.profile.duplicate(true)
	save_existed=FileAccess.file_exists(store.save_path)
	save_sha=FileAccess.get_sha256(store.save_path) if save_existed else ""
	var disk_before:Dictionary=profile_disk()
	if not install_mix():await finish();quit(1);return
	for route:String in SEARCH_ROUTES:
		var scene:Sortie=await open_route(route)
		if scene==null:break
		await witness_route(scene)
		await leave(scene)
		if not failures.is_empty():break
	restore_mix()
	live.profile.settings=live_before.settings
	var unchanged:bool=store.profile==profile_before and live.profile==live_before and FileAccess.file_exists(store.save_path)==save_existed and (not save_existed or FileAccess.get_sha256(store.save_path)==save_sha) and FileAccess.get_sha256(fixture)==FIXTURE_SHA and profile_disk()==disk_before
	check(unchanged,"Fixture, save bytes and memory unchanged")
	check(sources.size()==SEARCH_ROUTES.size() and coverage.size()==SEARCH_ROUTES.size(),"All requested authentic routes observed")
	# Missing types are explicit coverage gaps, not permission to insert
	# drops, alter priority or assert a nonexistent audible cue.
	var missing:Array[String]=[]
	for kind:String in KINDS:
		if not emitted.has(kind):missing.append(kind)
	check(not emitted.is_empty(),"At least one actual emitted physical pickup witness")
	print("RC7 AUDIO C11 PHYSICAL PICKUP ",JSON.stringify({"display":DisplayServer.get_name(),"cyclic_export":Scope.cyclic_active(),"mix_rate":AudioServer.get_mix_rate(),
		"sources":sources,"coverage":coverage,"cases":cases,"emitted_kinds":emitted.keys(),"missing_kinds":missing,
		"observed_silent":observed_silent.keys(),"profile_before":disk_before,"profile_after":profile_disk(),"profile_unchanged":unchanged,"failures":failures,"human_listening_qualified":false}))
	await finish()
	quit(int(not failures.is_empty()))
