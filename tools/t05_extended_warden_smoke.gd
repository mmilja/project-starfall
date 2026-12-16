extends "x04_expert_warden_smoke.gd"
const Extended:=preload("res://shared/extended_warden_profile.gd")

func sample_extended(tier:int)->Dictionary:
	var gun:=Cannon.new()
	gun.deep_profile_enabled=true
	gun.warden_profile_enabled=true
	gun.expert_warden_enabled=true
	gun.extended_rank_profiles=true
	gun.module_id=ExpertWarden.MODULE
	var seen:={}
	var emitted:Array[Dictionary]=[]
	var peak:=0
	for tick in 680:
		if tick>=121 and tick<135:Input.action_release(&"primary_fire")
		else:Input.action_press(&"primary_fire")
		gun.advance(STEP,MUZZLE,BOUNDS,Callable(),tier)
		peak=maxi(peak,gun.pulses.size())
		for shot in gun.pulses:
			if seen.has(shot):continue
			seen[shot]=true
			var origin:Vector2=shot.position-shot.direction*shot.profile_speed*STEP
			emitted.append({"shot":shot,"tick":tick,"volley":gun._profile_index,
				"origin":origin,"heading":0.0,"split":-1.0,
				"range":shot.profile_range+shot.profile_speed*STEP,"speed":shot.profile_speed,"tier":shot.launch_tier,"payload":shot.profile_payload})
	Input.action_release(&"primary_fire")
	return {"rows":emitted,"peak":peak,"launches":emitted.size(),"volleys":gun._profile_index}

func digest(sample:Dictionary)->String:
	return JSON.stringify(sample.rows.map(func(row):return [row.tick,row.volley,row.origin,row.speed,row.range,row.payload])).sha256_text()

func verify()->void:
	var base:=sample_extended(15)
	var previous:=digest(base)
	var max_peak:=0
	var max_payload:=0
	var example:Dictionary={}
	for tier in range(16,31):
		var sample:=sample_extended(tier)
		var fingerprint:=digest(sample)
		check(fingerprint!=previous,"Each actual adjacent heavy stream changes: "+str(tier))
		previous=fingerprint
		check(sample.launches>0 and sample.rows.all(func(row):return row.tier==tier and row.payload in [3,4]),"All launch snapshots retain actual rank and bounded payload")
		check(sample.peak<=ceili(base.peak*1.6),"Actual projectile budget bounded at "+str(tier))
		var groups:={}
		for row in sample.rows:groups[row.volley]=groups.get(row.volley,0)+1
		check(groups.values().all(func(n):return n<=3),"Never adds a fourth heavy projectile")
		max_peak=maxi(max_peak,sample.peak)
		max_payload=maxi(max_payload,sample.rows.map(func(row):return row.payload).max())
		if tier==30:example=sample.rows.filter(func(row):return row.payload==4 and absf(row.origin.x-360.0)<8.0)[0]
	var hit:Dictionary={}
	for age in range(0,346,10):
		hit=boss_contact(example,age)
		if not hit.is_empty() and not hit.hits.is_empty() and hit.hits[0][0]==0:break
	check(not hit.is_empty() and hit.hp[0]==20 and hit.hits[0][0]==0,"Actual natural Bastion open core accepts four damage")
	var gun:=Cannon.new();gun.module_id=ExpertWarden.MODULE;gun.deep_profile_enabled=true;gun.warden_profile_enabled=true;gun.expert_warden_enabled=true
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
	check(launched.launch_tier==30 and gun._profile_tier==29 and gun._profile_pending.is_empty(),"Actual rank loss preserves fired heavy snapshot")
	Input.action_release(&"primary_fire")
	print("T05 Warden absolute ranks=15 actual_peak=%d max_payload=%d failures=%d"%[max_peak,max_payload,failures])
	quit(1 if failures>0 else 0)
