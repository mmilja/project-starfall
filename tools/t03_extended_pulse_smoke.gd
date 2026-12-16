extends "x02_expert_pulse_smoke.gd"

const Extended:=preload("res://shared/extended_pulse_profile.gd")

func sample_extended(tier:int)->Dictionary:
	var gun:=Cannon.new()
	gun.deep_profile_enabled=true
	gun.expert_pulse_enabled=true
	gun.extended_rank_profiles=true
	gun.module_id="pulse_cannon"
	var seen:={}
	var emitted:Array[Dictionary]=[]
	var peak:=0
	for tick in 600:
		if tick>=121 and tick<135:Input.action_release(&"primary_fire")
		else:Input.action_press(&"primary_fire")
		gun.advance(STEP,MUZZLE,BOUNDS,Callable(),tier)
		peak=maxi(peak,gun.pulses.size())
		for shot in gun.pulses:
			if seen.has(shot):continue
			seen[shot]=true
			emitted.append({"shot":shot,"tick":tick,"volley":gun._profile_index,
				"x":snappedf(shot.position.x,.001),"speed":shot.profile_speed,
				"pierce":shot.profile_pierces,"range":shot.profile_range,
				"tier":shot.launch_tier,"payload":shot.profile_payload})
	Input.action_release(&"primary_fire")
	return {"rows":emitted,"peak":peak,"launches":emitted.size(),"volleys":gun._profile_index}

func verify()->void:
	var previous:=""
	var base:=sample_extended(15)
	previous=JSON.stringify(base.rows.map(func(row):return [row.tick,row.volley,row.x,row.speed,row.range,row.payload,row.pierce])).sha256_text()
	var max_peak:=0
	var max_payload:=0
	var example:Dictionary={}
	for tier in range(16,31):
		var sample:=sample_extended(tier)
		var signature:Array=sample.rows.map(func(row):return [row.tick,row.volley,row.x,row.speed,row.range,row.payload,row.pierce])
		var fingerprint:=JSON.stringify(signature).sha256_text()
		check(fingerprint!=previous,"Each adjacent real 60 Hz stream changes: "+str(tier))
		previous=fingerprint
		check(sample.launches>0 and sample.rows.all(func(row):return row.tier==tier and row.payload in [1,2]),"All launch snapshots retain actual rank and bounded payload")
		check(sample.peak<=ceili(base.peak*1.6),"Actual projectile budget bounded at "+str(tier))
		max_peak=maxi(max_peak,sample.peak)
		max_payload=maxi(max_payload,sample.rows.map(func(row):return row.payload).max())
		if tier==30:example=sample.rows.filter(func(row):return row.payload==2 and row.pierce==1)[0]
	var hit:=contact_probe(example,true,true)
	check(not hit.is_empty() and not hit.hit.is_empty() and hit.hit[0][0]=="near","Actual heavy periodic piercer contacts required authored actor")
	var gun:=Cannon.new();gun.deep_profile_enabled=true;gun.expert_pulse_enabled=true
	Input.action_press(&"primary_fire")
	gun.advance(STEP,MUZZLE,BOUNDS,Callable(),16)
	check(gun.pulses.is_empty(),"Unarmed extension fails closed")
	gun.extended_rank_profiles=true
	gun.advance(STEP,MUZZLE,BOUNDS,Callable(),31)
	check(gun.pulses.is_empty(),"Unsupported 31 fails closed")
	gun.advance(STEP,MUZZLE,BOUNDS,Callable(),30)
	check(not gun.pulses.is_empty(),"Armed rank 30 fires")
	var launched:Stream.Shot=gun.pulses.front()
	gun.advance(STEP,MUZZLE,BOUNDS,Callable(),29)
	check(launched.launch_tier==30 and gun._profile_tier==29 and gun._profile_pending.is_empty(),"Actual rank loss preserves already-fired snapshot and cancels unlaunched tails")
	Input.action_release(&"primary_fire")
	print("T03 Pulse absolute ranks=15 actual_peak=%d max_payload=%d failures=%d"%[max_peak,max_payload,failures])
	quit(1 if failures>0 else 0)
