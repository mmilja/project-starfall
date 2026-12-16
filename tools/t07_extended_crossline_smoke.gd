extends "x07_expert_crossline_smoke.gd"
const Extended:=preload("res://shared/extended_crossline_profile.gd")

func sample_extended(tier:int,width:=1.0,bias:=0.0)->Dictionary:
	var gun:=Cannon.new()
	gun.deep_profile_enabled=true
	gun.crossline_profile_enabled=true
	gun.expert_crossline_enabled=true
	gun.extended_rank_profiles=true
	gun.module_id=ExpertCrossline.MODULE
	if width!=1.0:gun.own_pattern_width=func():return width
	if bias!=0.0:gun.own_motion_heading=func():return bias
	var seen:={}
	var emitted:Array[Dictionary]=[]
	var peak:=0
	var previous_side:=1
	for tick in 680:
		if tick>=121 and tick<135:Input.action_release(&"primary_fire")
		else:Input.action_press(&"primary_fire")
		var preview:=gun.expert_crossline_preview(tier)
		var heading:=gun.next_motion_axis(tier)
		gun.advance(STEP,MUZZLE,BOUNDS,Callable(),tier)
		peak=maxi(peak,gun.pulses.size())
		for shot in gun.pulses:
			if seen.has(shot):continue
			seen[shot]=true
			var origin:Vector2=shot.position-shot.direction*shot.profile_speed*STEP
			var angle:=Vector2.UP.angle_to(shot.direction)
			var side:=int(signf(origin.x-MUZZLE.origin.x))
			check(side==-previous_side and gun.next_side==-side,"Actual alternating side")
			previous_side=side
			check(preview.side==side and is_equal_approx(preview.angle,angle) and absf(preview.offset-(origin.x-MUZZLE.origin.x))<.001 and is_equal_approx(heading,angle),"Actual exact next-ray preview")
			emitted.append({"shot":shot,"tick":tick,"volley":gun._profile_index,
				"origin":origin,"heading":snappedf(rad_to_deg(angle),.001),
				"split":-1.0,"range":shot.profile_range+shot.profile_speed*STEP,"speed":shot.profile_speed,
				"tier":shot.launch_tier,"payload":shot.profile_payload,"side":side,"interval":preview.interval})
	Input.action_release(&"primary_fire")
	return {"rows":emitted,"peak":peak,"launches":emitted.size(),"volleys":gun._profile_index}

func digest(sample:Dictionary)->String:
	return JSON.stringify(sample.rows.map(func(row):return [row.tick,row.volley,row.origin,row.heading,row.speed,row.range,row.payload,row.interval])).sha256_text()

func verify()->void:
	var base:=sample_extended(15)
	var previous:=digest(base)
	var max_peak:=0
	var max_payload:=0
	var example:Dictionary={}
	for tier in range(16,31):
		var sample:=sample_extended(tier)
		var fingerprint:=digest(sample)
		check(fingerprint!=previous,"Each actual adjacent alternating stream changes: "+str(tier))
		previous=fingerprint
		check(sample.launches==sample.volleys and sample.rows.all(func(row):return row.tier==tier and row.payload in [1,2,3] and row.shot.profile_pierces==0 and row.heading!=0),"One actual immutable alternating ray, bounded payload")
		check(sample.peak<=ceili(base.peak*1.6),"Actual projectile budget bounded at "+str(tier))
		max_peak=maxi(max_peak,sample.peak)
		max_payload=maxi(max_payload,sample.rows.map(func(row):return row.payload).max())
		if tier==30:example=sample.rows.filter(func(row):return row.payload==3)[0]
	var shot:Stream.Shot=example.shot
	var target:Vector2=example.origin+shot.direction*300.0
	var hit:=fan_contact(example,target)
	check(not hit.is_empty() and not hit.hits.is_empty() and hit.hits[0][0]=="target","Actual trained wide-followup contact")
	check(sample_extended(30,.86,0.0).launches>0 and sample_extended(30,1.0,deg_to_rad(2.0)).launches>0,"Focus and Vector keep actual truthful previews")
	var gun:=Cannon.new();gun.module_id=ExpertCrossline.MODULE;gun.deep_profile_enabled=true;gun.crossline_profile_enabled=true;gun.expert_crossline_enabled=true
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
	check(launched.launch_tier==30 and gun._profile_tier==29 and gun._profile_pending.is_empty(),"Actual rank loss preserves fired ray snapshot")
	Input.action_release(&"primary_fire")
	print("T07 Crossline absolute ranks=15 actual_peak=%d max_payload=%d failures=%d"%[max_peak,max_payload,failures])
	quit(1 if failures>0 else 0)
