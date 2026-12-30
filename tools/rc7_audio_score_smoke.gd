extends SceneTree
const Score := preload("res://rc/starfall_soundtrack.gd")
const Sfx := preload("res://rc/core_sfx.gd")
const Catalog := preload("res://profile/module_catalog.gd")
# Exercise the exact graphical-player path through the dummy audio driver on
# mandatory headless CI; ordinary headless simulation still avoids score I/O.
class PlaybackScore extends Score:
	func _playback_enabled() -> bool: return true
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(v:bool,msg:String)->void:
	if not v: failures+=1;printerr(msg)
func check_mix(score: PlaybackScore, fraction: float, explanation: String) -> void:
	var sum_power := score._relative_power(0)+score._relative_power(1)
	check(absf(sum_power-1.0)<0.0001,explanation+" total power")
	check(absf(score._relative_power(score.active)-fraction)<0.0001,explanation+" incoming power")

func verify_playback()->void:
	var score:=PlaybackScore.new();root.add_child(score)
	var bus:=AudioServer.get_bus_index(&"Music")
	var warning:=AudioServer.get_bus_index(&"Warning Signals")
	var initial_mute:=AudioServer.is_bus_mute(bus)
	var initial_volume:=AudioServer.get_bus_volume_db(bus)
	var warning_before:=[AudioServer.is_bus_mute(warning),AudioServer.get_bus_volume_db(warning)]
	AudioServer.set_bus_mute(bus,false)
	score.select("orbital_defense")
	var original_slot:=score.active
	var original_stream:=score.players[original_slot].stream
	check(score.player_keys[original_slot]=="orbital_defense" and original_stream.resource_path.ends_with("orbital_defense.ogg"),"Actual sector asset selected")
	score.transition.custom_step(Score.FADE+0.001)
	check_mix(score,1.0,"Initial sector settled")
	await process_frame
	var original_playback:=score.players[original_slot].get_stream_playback()
	check(original_playback!=null and score.players[original_slot].playing,"Real original stream playback")
	score.select("orbital_defense",true)
	var boss_slot:=score.active
	check(score.players[boss_slot].stream.resource_path.ends_with("orbital_defense_boss.ogg"),"Actual boss stream selected")
	for fraction in [.25,.5,.75]:
		score.transition.custom_step(Score.FADE*.25)
		check_mix(score,fraction,"Boss fade %.2f"%fraction)
		if fraction==.5:
			check(absf(score.players[boss_slot].volume_db-(Score.LEVEL_DB-3.0103))<.001,"Constant-power midpoint −3 dB each")
	var prior_gains:=[score.players[0].volume_db,score.players[1].volume_db]
	score.select("orbital_defense")
	check(score.active==original_slot and score.players[original_slot].stream==original_stream and score.players[original_slot].get_stream_playback()==original_playback,"Reverse into resident stream without restarting playback")
	check([score.players[0].volume_db,score.players[1].volume_db]==prior_gains,"Interrupted reversal preserves exact gains")
	score.transition.custom_step(Score.FADE*.5)
	check(absf(score._relative_power(0)+score._relative_power(1)-1.0)<.0001,"Reversal constant total power")
	# While both slots are occupied, requests for a third/fourth cue retain
	# both current streams until retirement and then take only the latest.
	score.select("dead_colony");score.select("the_hive",true)
	check(score.current_key=="the_hive_boss" and score.player_keys.has("orbital_defense") and score.player_keys.has("orbital_defense_boss"),"Third cue does not abruptly cut either audible stream")
	score.transition.custom_step(Score.FADE)
	check(score.player_keys.has("the_hive_boss") and not score.player_keys.has("dead_colony"),"Latest queued actual cue replaces retired slot")
	AudioServer.set_bus_mute(bus,true)
	paused=true
	await create_timer(.8,true).timeout
	check(score.current_key=="the_hive_boss" and score.player_keys[score.active]=="the_hive_boss" and score.players[score.active].playing,"Muted and paused fade still settles on real requested cue")
	check(score.player_keys[1-score.active].is_empty() and score.players[1-score.active].stream==null and AudioServer.is_bus_mute(bus),"Muted pause retains only one score stream and leaves bus muted")
	paused=false
	AudioServer.set_bus_mute(bus,initial_mute)
	check(AudioServer.get_bus_volume_db(bus)==initial_volume and [AudioServer.is_bus_mute(warning),AudioServer.get_bus_volume_db(warning)]==warning_before,"Score leaves independent bus levels unchanged")
	score.silence()
	check(score.current_key.is_empty() and score.player_keys==["",""] and score.players.all(func(p):return not p.playing and p.stream==null),"Silence retires all actual audio players")
	original_stream=null;original_playback=null
	score.queue_free();await process_frame
	await create_timer(.35).timeout

func verify_secondaries(sfx: Node)->void:
	var ids:=Catalog.SLOT_MODULES["secondary"]
	var hashes:Dictionary={}
	var bytes:=0
	var min_peak:=INF
	var max_peak:=0.0
	var min_rms:=INF
	var max_rms:=0.0
	check(sfx.secondary_streams.size()==ids.size(),"Exact module roster represented")
	for id in ids:
		var stream:AudioStreamWAV=sfx.secondary_streams.get(StringName(id))
		check(stream!=null,"Secondary voice "+id)
		if stream==null:continue
		var peak:=0.0
		var energy:=0.0
		for i in range(0,stream.data.size(),2):
			var value:=float(stream.data.decode_s16(i))/32767.0
			peak=maxf(peak,absf(value));energy+=value*value
		var rms:=sqrt(energy/(stream.data.size()/2.0))
		check(peak>.1 and peak<.5 and stream.get_length()<=.15 and not stream.stereo and stream.mix_rate==Sfx.RATE,"Bounded unclipped secondary voice "+id)
		var hash:=stream.data.hex_encode().sha256_text()
		hashes[hash]=true;bytes+=stream.data.size()
		min_peak=minf(min_peak,peak);max_peak=maxf(max_peak,peak)
		min_rms=minf(min_rms,rms);max_rms=maxf(max_rms,rms)
		sfx.reset()
		check(sfx.play(&"secondary",1.0,StringName(id)) and sfx.feedback.stream==stream,"Actual selected secondary PCM "+id)
		check(not sfx.play(&"secondary",1.01,StringName(id)),"Bounded simultaneous secondary voice "+id)
	check(hashes.size()==ids.size(),"All eight secondary waveforms distinct")
	var second:=Sfx.new();root.add_child(second)
	for id in ids:check(second.secondary_streams.get(StringName(id))==sfx.secondary_streams.get(StringName(id)),"Secondary PCM resource reused "+id)
	check(second.get_child_count()==3 and sfx.get_child_count()==3,"No additional playback voices")
	second.queue_free()
	sfx.reset()
	check(sfx.play(&"secondary",0,&"missile_burst") and sfx.play(&"capsule",0.01),"Unique gear recovery preempts minor feedback")
	check(sfx.play(&"shield",0.02) and not sfx.play(&"capsule",0.03),"Accepted ship impact takes precedence over recovery")
	check(sfx.play(&"fatal",0.04) and not sfx.play(&"rank_loss",0.05),"Fatal accepted feedback takes precedence over all lesser events")
	print("RC7 AUDIO C01 secondary voices=",hashes.size()," pcm_bytes=",bytes," peak=",min_peak,"..",max_peak," rms=",min_rms,"..",max_rms)

func verify()->void:
	var score:=Score.new()
	root.add_child(score)
	score.select("menu")
	check(score.current_key=="menu" and score.players.size()==2,"Menu theme source")
	var keys: Dictionary={}
	for sector in Score.SECTORS:
		for boss in [false,true]:
			score.select(sector,boss)
			var key:=Score.key_for(sector,boss)
			check(score.current_key==key and not keys.has(key),"Distinct source selection "+key)
			keys[key]=true
			var stream:=load(Score.ROOT+key+".ogg") as AudioStreamOggVorbis
			check(stream!=null and stream.get_length()>20.0,"Actual loaded music asset "+key)
	var title:=load(Score.ROOT+"menu.ogg") as AudioStreamOggVorbis
	check(title!=null and title.get_length()>40.0,"Actual main theme")
	check(score.players.all(func(p):return p.bus==&"Music"),"Music bus ownership")
	await verify_playback()
	score.select("orbital_defense");check(score.current_key=="orbital_defense","Retry restores sortie theme")
	var sfx:=Sfx.new();root.add_child(sfx)
	var distinct:Dictionary={}
	for cue in Sfx.VARIANTS:
		var stream:AudioStreamWAV=sfx.variant_streams[cue]
		check(stream.get_length()<=.15 and stream.mix_rate==Sfx.RATE,"Bounded distinct cue")
		distinct[stream.data.hex_encode().sha256_text()]=true
	check(distinct.size()==Sfx.VARIANTS.size(),"Distinct waveforms")
	var effect_bus:=AudioServer.get_bus_index(&"Effects")
	var original:=AudioServer.is_bus_mute(effect_bus)
	AudioServer.set_bus_mute(effect_bus,false)
	check(sfx.play(&"primary",0,&"pulse_cannon"),"Primary actual voice")
	check(sfx.play(&"hostile",0.0),"Hostile cue")
	check(not sfx.play(&"hostile",.1),"Throttled hostile traffic")
	check(sfx.hostile.bus==&"Effects" and sfx.feedback.bus==&"Effects","Effects separate")
	verify_secondaries(sfx)
	AudioServer.set_bus_mute(effect_bus,true)
	check(not sfx.play(&"shield",1.0),"Mute suppresses feedback")
	check(not sfx.play(&"secondary",1.0,&"signal_dart"),"Mute suppresses fitted secondary")
	AudioServer.set_bus_mute(effect_bus,original)
	score.silence()
	check(score.current_key.is_empty(),"Clean music exit")
	sfx.reset();title=null
	score.queue_free();sfx.queue_free()
	await process_frame
	await create_timer(.20).timeout
	print("RC7 AUDIO score_tracks=%d variants=%d failures=%d"%[keys.size()+1,distinct.size(),failures])
	quit(int(failures>0))
