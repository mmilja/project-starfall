extends SceneTree
const Score := preload("res://rc/starfall_soundtrack.gd")
const Sfx := preload("res://rc/core_sfx.gd")
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(v:bool,msg:String)->void:
	if not v: failures+=1;printerr(msg)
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
	AudioServer.set_bus_mute(effect_bus,true)
	check(not sfx.play(&"shield",1.0),"Mute suppresses feedback")
	AudioServer.set_bus_mute(effect_bus,original)
	score.silence()
	check(score.current_key.is_empty(),"Clean music exit")
	sfx.reset();title=null
	score.queue_free();sfx.queue_free()
	await process_frame
	await create_timer(.20).timeout
	print("RC7 AUDIO score_tracks=%d variants=%d failures=%d"%[keys.size()+1,distinct.size(),failures])
	quit(int(failures>0))
