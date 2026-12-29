extends SceneTree
const Sfx:=preload("res://rc/core_sfx.gd")
const RATE:=22050
func _initialize()->void:call_deferred("measure")
func measure()->void:
	var failures:=0
	var measured:Array=[]
	for sample in 5:
		var old_us:=0
		var new_us:=0
		for bank in [Sfx.SPECS,Sfx.VARIANTS]:
			for cue in bank:
				var start:=Time.get_ticks_usec()
				var a:=reference(bank[cue],cue)
				old_us+=Time.get_ticks_usec()-start
				start=Time.get_ticks_usec()
				var b:=Sfx._synth(bank[cue],cue)
				new_us+=Time.get_ticks_usec()-start
				if a.data!=b.data or a.format!=b.format or a.mix_rate!=b.mix_rate or a.stereo!=b.stereo or a==b:
					failures+=1
					printerr("SFX waveform mismatch ",cue)
		measured.append([old_us/1000.0,new_us/1000.0])
	print("RUNTIME SFX original vs current ms ",JSON.stringify(measured)," comparisons=105 failures=",failures)
	quit(int(failures>0))

static func reference(spec:Array,cue: StringName)->AudioStreamWAV:
	var duration:float=spec[0]
	var samples:=ceili(duration*RATE)
	var data:=PackedByteArray();data.resize(samples*2)
	for i in samples:
		var t:=float(i)/RATE
		var u:=clampf(t/duration,0,1)
		var envelope:=minf(t/.004,1.0)*pow(1.0-u,1.35)
		var phase:=TAU*(float(spec[1])*t+(float(spec[2])-float(spec[1]))*t*t/(2.0*duration))
		# Distinct synthetic timbres; deterministic texture without shared RNG.
		var noise:=sin(i*12.9898+78.233)*43758.5453
		noise=(noise-floor(noise))*2.0-1.0
		var signal_value:=sin(phase)+.18*sin(phase*2.0)
		if cue in [&"fatal",&"rank_loss",&"secondary",&"warden_plasma_cannon"]:
			signal_value=.85*sin(phase)+.30*sin(phase*.5)+.19*noise*exp(-5*u)
		elif cue in [&"enemy_hit",&"hostile",&"plasma_spreader",&"flare_cannon"]:
			signal_value=.85*sin(phase+.48*sin(phase*3.0)*exp(-4*u))+.25*noise*exp(-8*u)
		elif cue in [&"shield",&"capsule",&"pickup",&"weapon",&"missile",&"score"]:
			signal_value=.68*sin(phase)+.31*sin(phase*1.5)+.18*sin(phase*2.0)
			envelope*=.72+.28*sin(TAU*2.0*u)*sin(TAU*2.0*u)
		elif cue in [&"crossline_cannon",&"beam",&"volatile_fuse"]:
			signal_value=.8*sin(phase+.65*sin(phase*2))+.28*sin(phase*1.005)
		var sample:=.31*envelope*signal_value
		data.encode_s16(i*2,roundi(clampf(sample,-1,1)*32767))
	var stream:=AudioStreamWAV.new()
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate=RATE
	stream.stereo=false
	stream.data=data
	return stream
