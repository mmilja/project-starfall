extends "x05_expert_flare_smoke.gd"
const Extended:=preload("res://shared/extended_flare_profile.gd")

func sample_extended(tier:int)->Dictionary:
	var gun:=Cannon.new()
	gun.deep_profile_enabled=true
	gun.flare_profile_enabled=true
	gun.expert_flare_enabled=true
	gun.extended_rank_profiles=true
	gun.module_id=ExpertFlare.MODULE
	var seen:={}
	var emitted:Array[Dictionary]=[]
	var peak:=0
	var parent_count:=0
	for tick in 680:
		if tick>=121 and tick<135:Input.action_release(&"primary_fire")
		else:Input.action_press(&"primary_fire")
		gun.advance(STEP,MUZZLE,BOUNDS,Callable(),tier)
		peak=maxi(peak,gun.pulses.size())
		for shot in gun.pulses:
			if seen.has(shot):continue
			seen[shot]=true
			var origin:Vector2=shot.position-shot.direction*shot.profile_speed*STEP
			var split:=shot.split_remaining+shot.profile_speed*STEP if shot.split_remaining>=0 else -1.0
			if split>=0:parent_count+=1
			emitted.append({"shot":shot,"tick":tick,"volley":gun._profile_index,
				"origin":origin,"heading":snappedf(rad_to_deg(Vector2.UP.angle_to(shot.direction)),.001),
				"split":split,"split_angle":snappedf(rad_to_deg(shot.split_angle),.001),
				"range":shot.profile_range+shot.profile_speed*STEP,"speed":shot.profile_speed,"tier":shot.launch_tier,"payload":shot.profile_payload})
	Input.action_release(&"primary_fire")
	return {"rows":emitted,"peak":peak,"launches":emitted.size(),"volleys":gun._profile_index,"parents":parent_count}

func digest(sample:Dictionary)->String:
	return JSON.stringify(sample.rows.map(func(row):return [row.tick,row.volley,row.origin,row.split,row.split_angle,row.speed,row.range,row.payload])).sha256_text()

func verify()->void:
	var base:=sample_extended(15)
	var previous:=digest(base)
	var max_peak:=0
	var max_payload:=0
	var example:Dictionary={}
	for tier in range(16,31):
		var sample:=sample_extended(tier)
		var fingerprint:=digest(sample)
		check(fingerprint!=previous,"Each actual adjacent Flare stream changes: "+str(tier))
		previous=fingerprint
		check(sample.launches>0 and sample.rows.all(func(row):return row.tier==tier and row.payload in [1,2]),"All launch snapshots retain actual rank and bounded payload")
		check(sample.parents==sample.volleys and sample.launches<=sample.parents*3,"One parent per volley, at most two nonrecursive children")
		check(sample.peak<=ceili(base.peak*1.6),"Actual projectile budget bounded at "+str(tier))
		max_peak=maxi(max_peak,sample.peak)
		max_payload=maxi(max_payload,sample.rows.map(func(row):return row.payload).max())
		if tier==30:example=sample.rows.filter(func(row):return row.split>=0 and row.split<160 and row.split_angle==13.0)[0]
	var shot:Stream.Shot=example.shot
	var target:Vector2=example.origin+shot.direction*example.split+shot.direction.rotated(shot.split_angle)*200.0
	var hit:=fan_contact(example,target)
	check(not hit.is_empty() and not hit.hits.is_empty() and hit.hits[0][0]=="target" and hit.hits[0][2],"Actual Flare child contacts real source-sized target")
	var blocked:=fork_pair(example,true)
	check(not blocked.is_empty() and blocked.hits.size()==1 and blocked.hits[0][0]=="blocker" and blocked.peak_live==1,"Actual parent interception prevents fork")
	var gun:=Cannon.new();gun.module_id=ExpertFlare.MODULE;gun.deep_profile_enabled=true;gun.flare_profile_enabled=true;gun.expert_flare_enabled=true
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
	check(launched.launch_tier==30 and gun._profile_tier==29 and gun._profile_pending.is_empty(),"Actual rank loss preserves fired Flare snapshot")
	Input.action_release(&"primary_fire")
	print("T06 Flare absolute ranks=15 actual_peak=%d max_payload=%d failures=%d"%[max_peak,max_payload,failures])
	quit(1 if failures>0 else 0)
