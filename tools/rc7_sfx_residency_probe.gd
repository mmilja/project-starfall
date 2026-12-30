extends SceneTree
## Deterministic generated-PCM, resource reuse and local playback isolation.
const Sfx=preload("res://rc/core_sfx.gd")
var failures:=0
func _initialize()->void:
	call_deferred("verify")
func check(valid:bool,label:String)->void:
	if not valid:failures+=1;printerr(label)
func verify()->void:
	var host:=Node.new();root.add_child(host)
	var first:=Sfx.new();host.add_child(first)
	var second:=Sfx.new();host.add_child(second)
	var bytes:=0;var count:=0
	for table in ["streams","variant_streams"]:
		var specs:=Sfx.SPECS if table=="streams" else Sfx.VARIANTS
		check(first[table].size()==specs.size() and second[table].size()==specs.size(),"Complete cue dictionary")
		check(not is_same(first[table],second[table]),"Independent per-scene dictionaries")
		for cue in specs:
			var wav:AudioStreamWAV=first[table][cue]
			var other:AudioStreamWAV=second[table][cue]
			var fresh:=Sfx._synth(specs[cue],cue)
			check(is_same(wav,other),"Reuse immutable cue resource "+String(cue))
			check(wav.data==fresh.data and wav.mix_rate==fresh.mix_rate and wav.format==fresh.format and wav.stereo==fresh.stereo and wav.loop_mode==fresh.loop_mode,"Exact generated PCM and format "+String(cue))
			bytes+=wav.data.size();count+=1
	var bus:=AudioServer.get_bus_index(&"Effects")
	var old_mute:=AudioServer.is_bus_mute(bus)
	AudioServer.set_bus_mute(bus,false)
	check(first.play(&"primary",0.0) and second.play(&"primary",0.0),"Independent simultaneous starting cue")
	check(first.shot!=second.shot and first.shot.stream==second.shot.stream,"Separate playback players share sample only")
	first.reset()
	check(first.counts.is_empty() and second.counts.get(&"primary",0)==1,"Reset does not clear another scene’s dispatch state")
	first.queue_free();await process_frame
	check(second.streams.size()==Sfx.SPECS.size() and second.variant_streams.size()==Sfx.VARIANTS.size(),"First teardown preserves second scene dictionaries")
	check(second.play(&"primary",0.2) and second.counts.get(&"primary",0)==2,"Second scene remains playable after first exit")
	var third:=Sfx.new();host.add_child(third)
	check(is_same(third.streams[&"primary"],second.streams[&"primary"]) and third.counts.is_empty(),"New scene reuses PCM, not old queue state")
	second.queue_free();third.queue_free();await process_frame
	AudioServer.set_bus_mute(bus,old_mute)
	host.queue_free();await process_frame
	# Let Godot’s audio thread retire stopped playback before process exit.
	await create_timer(.2).timeout
	print("RC7 SFX RESIDENCY cues=",count," bytes=",bytes," failures=",failures)
	quit(int(failures>0))
