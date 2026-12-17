extends Node
## Short original synthesized cues. Only accepted combat facts call play().
## All cues stay on Effects; warning/music buses are never modified here.
const RATE:=22050
const SPECS:={
	&"primary":[0.045,620.0,440.0,-25.0],
	&"beam":[0.080,540.0,430.0,-24.0],
	&"secondary":[0.095,390.0,230.0,-23.0],
	&"enemy_hit":[0.045,230.0,150.0,-29.0],
	&"shield":[0.090,720.0,460.0,-21.0],
	&"rank_loss":[0.110,280.0,155.0,-19.0],
	&"fatal":[0.150,185.0,85.0,-18.0],
	&"pickup":[0.085,440.0,680.0,-22.0],
	&"capsule":[0.115,390.0,780.0,-21.0],
	&"volatile_fuse":[0.125,360.0,740.0,-24.0]
}
var streams:Dictionary={}
var shot:AudioStreamPlayer
var feedback:AudioStreamPlayer
var counts:Dictionary={}
var _last_shot:=-INF
var _last_impact:=-INF
var _last_focus:=-INF
var _focus_priority:=0

func _ready()->void:
	shot=AudioStreamPlayer.new();shot.name="PrimaryCue";shot.bus=&"Effects";add_child(shot)
	feedback=AudioStreamPlayer.new();feedback.name="FeedbackCue";feedback.bus=&"Effects";add_child(feedback)
	for cue in SPECS:streams[cue]=_synth(SPECS[cue])

static func _synth(spec:Array)->AudioStreamWAV:
	var duration:float=spec[0]
	var samples:=ceili(duration*RATE)
	var data:=PackedByteArray();data.resize(samples*2)
	for i in samples:
		var t:=float(i)/RATE
		var envelope:=pow(sin(PI*clampf(t/duration,0,1)),2)
		var phase:=TAU*(float(spec[1])*t+(float(spec[2])-float(spec[1]))*t*t/(2.0*duration))
		var sample:=.32*envelope*(sin(phase)+.18*sin(phase*2.0))
		data.encode_s16(i*2,roundi(clampf(sample,-1,1)*32767))
	var stream:=AudioStreamWAV.new()
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate=RATE
	stream.stereo=false
	stream.data=data
	return stream

func reset()->void:
	shot.stop();feedback.stop()
	counts.clear()
	_last_shot=-INF;_last_impact=-INF;_last_focus=-INF;_focus_priority=0

func play(cue:StringName,time:float)->bool:
	var bus:=AudioServer.get_bus_index(&"Effects")
	if bus<0 or AudioServer.is_bus_mute(bus) or not streams.has(cue):return false
	var channel:=feedback
	if cue in [&"primary",&"beam"]:
		if time-_last_shot<.16 or time-_last_focus<.10:return false
		_last_shot=time
		channel=shot
	elif cue==&"enemy_hit":
		if time-_last_impact<.15 or time-_last_focus<.15:return false
		_last_impact=time
	else:
		var priority:=3 if cue in [&"shield",&"rank_loss",&"fatal"] else 2
		# Contact takes priority over a simultaneous pickup. Later
		# accepted strong feedback may replace a low-level impact.
		if time-_last_focus<.08 and priority<=_focus_priority:return false
		_last_focus=time;_focus_priority=priority
	channel.stream=streams[cue]
	channel.volume_db=float(SPECS[cue][3])
	channel.play()
	counts[cue]=int(counts.get(cue,0))+1
	return true

func _exit_tree()->void:
	if is_instance_valid(shot):
		shot.stop();shot.stream=null
	if is_instance_valid(feedback):
		feedback.stop();feedback.stream=null
	streams.clear()
