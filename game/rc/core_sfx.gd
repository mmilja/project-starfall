extends Node
## Short original synthesized cues. Only accepted combat facts call play().
## All cues stay on Effects; warning/music buses are never modified here.
const RATE:=22050
const WarningAudio:=preload("res://rc/core_warning_audio.gd")
const SPECS:={
	&"primary":[0.052,740.0,430.0,-25.0],
	&"beam":[0.100,410.0,690.0,-24.0],
	&"secondary":[0.126,245.0,110.0,-22.0],
	&"enemy_hit":[0.042,280.0,105.0,-30.0],
	&"shield":[0.118,1060.0,580.0,-20.0],
	&"rank_loss":[0.125,295.0,92.0,-19.0],
	&"fatal":[0.150,165.0,52.0,-18.0],
	&"pickup":[0.122,520.0,850.0,-22.0],
	&"capsule":[0.140,410.0,920.0,-20.0],
	&"volatile_fuse":[0.135,360.0,820.0,-23.0],
	&"hostile":[0.070,265.0,195.0,-31.0]
}
const VARIANTS:={
	&"pulse_cannon": [0.052,740.0,430.0,-25.0],
	&"plasma_spreader": [0.070,420.0,215.0,-25.0],
	&"warden_plasma_cannon": [0.067,215.0,125.0,-25.0],
	&"crossline_cannon": [0.058,980.0,610.0,-26.0],
	&"flare_cannon": [0.072,570.0,320.0,-26.0],
	&"threadbeam": [0.080,550.0,550.0,-26.0],
	&"weapon": [0.122,440.0,880.0,-22.0],
	&"shield": [0.102,780.0,1040.0,-23.0],
	&"missile": [0.083,380.0,620.0,-23.0],
	&"score": [0.068,780.0,930.0,-26.0]
}
# Authored short voices for all eight fitted secondaries. Their names are
# authoritative module IDs from the live sortie, not UI labels or paths.
# Generic fallback remains for historic/standalone callers.
const SECONDARY_VARIANTS:={
	&"missile_burst": [0.126,245.0,110.0,-22.0],
	&"sweep_disc": [0.138,690.0,350.0,-22.0],
	&"warden_missile_rack": [0.148,190.0,80.0,-21.0],
	&"relay_pod": [0.135,410.0,720.0,-22.0],
	&"rail_capacitor": [0.092,1100.0,290.0,-22.0],
	&"interceptor_pod": [0.115,810.0,460.0,-22.0],
	&"signal_dart": [0.086,950.0,1450.0,-24.0],
	&"anchor_shot": [0.145,325.0,170.0,-22.0]
}
# Synthesized PCM and format are immutable after construction. Share the
# exact resources across sortie lifetimes; playback players and cue
# dispatch/rate-limit state remain local to each scene.
static var _shared_streams: Dictionary={}
static var _shared_variant_streams: Dictionary={}
static var _shared_secondary_streams: Dictionary={}
var secondary_streams: Dictionary={}
var variant_streams: Dictionary={}
var hostile: AudioStreamPlayer
var warning_audio: WarningAudio
var _last_hostile := -INF
var _pickup_variant: StringName = &""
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
	hostile=AudioStreamPlayer.new();hostile.name="HostileCue";hostile.bus=&"Effects";add_child(hostile)
	if _shared_streams.is_empty():
		for cue in SPECS:_shared_streams[cue]=_synth(SPECS[cue],cue)
	if _shared_variant_streams.is_empty():
		for cue in VARIANTS:_shared_variant_streams[cue]=_synth(VARIANTS[cue],cue)
	if _shared_secondary_streams.is_empty():
		for cue in SECONDARY_VARIANTS:_shared_secondary_streams[cue]=_synth(SECONDARY_VARIANTS[cue],cue)
	# Keep dictionaries per instance: _exit_tree clears only these references.
	streams=_shared_streams.duplicate()
	variant_streams=_shared_variant_streams.duplicate()
	secondary_streams=_shared_secondary_streams.duplicate()
	# Observe existing accepted facts; never mutate the owning combat scene.
	var scene := get_parent()
	if scene.has_signal("hostile_bolt_committed"):
		scene.hostile_bolt_committed.connect(func(_bolt):play(&"hostile",scene.run.elapsed_time))
		scene.run.pickup_applied.connect(func(kind:int,_before:Dictionary,_after:Dictionary):
			_pickup_variant=StringName(["weapon","shield","missile","score"][kind]))
		# Historical thread-probe fixtures already have an independent warning
		# presentation. Current Core sorties attach to the same actual facts
		# only after their parent has created the real director.
		if not scene._core_thread_probe:
			warning_audio=WarningAudio.new()
			warning_audio.name="CoreWarningAudio"
			add_child(warning_audio)
			scene.ready.connect(func():warning_audio.bind(scene._waves,scene.run,scene.field_rect),CONNECT_ONE_SHOT)

static func _synth(spec:Array,cue: StringName)->AudioStreamWAV:
	var duration:float=spec[0]
	var samples:=ceili(duration*RATE)
	var data:=PackedByteArray();data.resize(samples*2)
	# Each cue keeps its exact original envelope and oscillator arithmetic.
	# Decide its timbre once, not for every sample. The deterministic noise
	# term is needed only for the two timbres that actually consume it.
	var timbre:=0
	if cue in [&"fatal",&"rank_loss",&"secondary",&"warden_plasma_cannon",&"missile_burst",&"warden_missile_rack",&"anchor_shot"]:timbre=1
	elif cue in [&"enemy_hit",&"hostile",&"plasma_spreader",&"flare_cannon",&"rail_capacitor",&"interceptor_pod"]:timbre=2
	elif cue in [&"shield",&"capsule",&"pickup",&"weapon",&"missile",&"score",&"relay_pod",&"signal_dart"]:timbre=3
	elif cue in [&"crossline_cannon",&"beam",&"volatile_fuse",&"sweep_disc"]:timbre=4
	var start_frequency:float=spec[1]
	var end_frequency:float=spec[2]
	var secondary_voice:=SECONDARY_VARIANTS.has(cue)
	for i in samples:
		var t:=float(i)/RATE
		var u:=clampf(t/duration,0,1)
		var envelope:=minf(t/.004,1.0)*pow(1.0-u,1.35)
		var phase:=TAU*(start_frequency*t+(end_frequency-start_frequency)*t*t/(2.0*duration))
		# Distinct synthetic timbres; deterministic texture without shared RNG.
		var noise:=0.0
		if timbre==1 or timbre==2:
			noise=sin(i*12.9898+78.233)*43758.5453
			noise=(noise-floor(noise))*2.0-1.0
		var signal_value:=0.0
		if timbre==1:
			signal_value=.85*sin(phase)+.30*sin(phase*.5)+.19*noise*exp(-5*u)
		elif timbre==2:
			signal_value=.85*sin(phase+.48*sin(phase*3.0)*exp(-4*u))+.25*noise*exp(-8*u)
		elif timbre==3:
			signal_value=.68*sin(phase)+.31*sin(phase*1.5)+.18*sin(phase*2.0)
			envelope*=.72+.28*sin(TAU*2.0*u)*sin(TAU*2.0*u)
		elif timbre==4:
			signal_value=.8*sin(phase+.65*sin(phase*2))+.28*sin(phase*1.005)
		else:
			signal_value=sin(phase)+.18*sin(phase*2.0)
		# Secondary identities differ in texture and envelope as well as pitch.
		# No other cue takes this path; the existing 21 PCM assets stay exact.
		if secondary_voice:
			match cue:
				&"missile_burst": envelope*=.68+.32*absf(sin(TAU*2.5*u))
				&"sweep_disc": signal_value+=.16*sin(phase*1.5+sin(TAU*u))
				&"warden_missile_rack": signal_value+=.11*sin(phase*.75)
				&"relay_pod": envelope*=.54+.46*absf(sin(TAU*1.5*u))
				&"rail_capacitor": envelope*=exp(-2.2*u)
				&"interceptor_pod": envelope*=.55+.45*absf(sin(TAU*3.0*u))
				&"signal_dart": signal_value*=.78
				&"anchor_shot": signal_value+=.20*sin(phase*.8)*u
		var sample:=.31*envelope*signal_value
		data.encode_s16(i*2,roundi(clampf(sample,-1,1)*32767))
	var stream:=AudioStreamWAV.new()
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate=RATE
	stream.stereo=false
	stream.data=data
	return stream

func reset()->void:
	shot.stop();feedback.stop();hostile.stop()
	if is_instance_valid(warning_audio):warning_audio.reset()
	counts.clear()
	_last_shot=-INF;_last_impact=-INF;_last_focus=-INF;_last_hostile=-INF;_focus_priority=0
	_pickup_variant=&""

func play(cue:StringName,time:float,variant: StringName=&"")->bool:
	# The existing accepted-event dispatch supplies the cue. Choose only
	# its sound from the current fitting or the accepted pickup receipt.
	if variant.is_empty() and cue==&"primary" and get_parent().has_signal("hostile_bolt_committed"):
		variant=StringName(get_parent()._cannon.module_id)
	if variant.is_empty() and cue==&"secondary" and get_parent().has_signal("hostile_bolt_committed"):
		variant=StringName(get_parent()._secondary)
	if cue==&"pickup":
		if variant.is_empty():variant=_pickup_variant
		_pickup_variant=&""
	var bus:=AudioServer.get_bus_index(&"Effects")
	if bus<0 or AudioServer.is_bus_mute(bus) or not streams.has(cue):return false
	var channel:=feedback
	if cue==&"hostile":
		if time-_last_hostile<.26 or time-_last_focus<.12:return false
		_last_hostile=time
		channel=hostile
	elif cue in [&"primary",&"beam"]:
		if time-_last_shot<.16 or time-_last_focus<.10:return false
		_last_shot=time
		channel=shot
	elif cue==&"enemy_hit":
		if time-_last_impact<.15 or time-_last_focus<.15:return false
		_last_impact=time
	else:
		var priority:=2
		match cue:
			&"capsule":priority=3
			&"shield",&"rank_loss":priority=4
			&"fatal":priority=5
		# Contact takes priority over a simultaneous pickup. Later
		# accepted strong feedback may replace a low-level impact.
		if time-_last_focus<.08 and priority<=_focus_priority:return false
		_last_focus=time;_focus_priority=priority
	if cue==&"secondary" and SECONDARY_VARIANTS.has(variant):
		channel.stream=secondary_streams[variant]
		channel.volume_db=float(SECONDARY_VARIANTS[variant][3])
	else:
		channel.stream=variant_streams.get(variant,streams[cue])
		channel.volume_db=float(VARIANTS[variant][3]) if VARIANTS.has(variant) else float(SPECS[cue][3])
	channel.play()
	counts[cue]=int(counts.get(cue,0))+1
	return true

func _exit_tree()->void:
	if is_instance_valid(shot):
		shot.stop();shot.stream=null
	if is_instance_valid(feedback):
		feedback.stop();feedback.stream=null
	if is_instance_valid(hostile):
		hostile.stop();hostile.stream=null
	streams.clear()
	variant_streams.clear()
	secondary_streams.clear()
