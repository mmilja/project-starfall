extends "q03d_projectile_cadence_probe.gd"
## Fixed-muzzle geometry probes. These are deliberately not enemy AI or
## human policies. Use the actual projectile stream, including collisions.
const FIXTURES := ["near_center","far_center","large_center","side_pair","moving_target","short_opening","reentry"]

func measure_geometry(module:String,rank:int,fixture:String)->Dictionary:
	var weapon:=Cannon.new()
	weapon.module_id=module
	weapon.deep_profile_enabled=true
	weapon.flare_profile_enabled=true
	weapon.warden_profile_enabled=true
	weapon.crossline_profile_enabled=true
	weapon.expert_pulse_enabled=true
	weapon.expert_spreader_enabled=true
	weapon.expert_warden_enabled=true
	weapon.expert_flare_enabled=true
	weapon.expert_crossline_enabled=true
	weapon.extended_rank_profiles=true
	var state:=[0,0,0,0] # accepted damage, tick, accepted contacts, launches
	weapon.fired.connect(func():if state[1]>=120:state[3]+=1)
	var targets:Array[Vector2]=[Vector2(360,440)]
	var radius:=24.0
	match fixture:
		"near_center":targets=[Vector2(360,650)]
		"far_center":targets=[Vector2(360,240)]
		"large_center":radius=55.0
		"side_pair":targets=[Vector2(270,440),Vector2(450,440)]
	var contact:=func(shot,from:Vector2,to:Vector2)->bool:
		var found:Array=[]
		if fixture=="short_opening" and state[1]%180>=60:return false
		for i in targets.size():
			if i in shot.pierced_serials:continue
			var fraction:=Geometry2D.segment_intersects_circle(from,to,targets[i],radius)
			if fraction>=0.0:found.append([fraction,i])
		found.sort_custom(func(a,b):return a[0]<b[0])
		for pair in found:
			if state[1]>=120:state[0]+=shot.profile_payload;state[2]+=1
			if shot.profile_pierces==0:return true
			shot.pierced_serials.append(pair[1])
			shot.profile_pierces-=1
		return false
	for i in 1560:
		state[1]=i
		if fixture=="moving_target":targets[0].x=360.0+120.0*sin(i*STEP*TAU/3.0)
		if fixture!="reentry" or i%120<105:Input.action_press(weapon.fire_action)
		else:Input.action_release(weapon.fire_action)
		weapon.advance(STEP,Transform2D(0.0,Vector2(360,800)),Rect2(0,0,720,960),Callable(),rank,contact)
	Input.action_release(weapon.fire_action)
	return {"fixture":fixture,"radius_px":radius,"accepted_damage":state[0],"accepted_contacts":state[2],"fired_signals":state[3],"damage_per_second":state[0]/24.0}

func run_probe()->void:
	var rows:=0
	for module in GUNS:
		for rank in range(1,31):
			var cases:Array[Dictionary]=[]
			for fixture in FIXTURES:cases.append(measure_geometry(module,rank,fixture))
			print("N02 row ",JSON.stringify({"id":"geometry/%s:T%02d"%[module,rank],"family":module,"rank":rank,"measurement_seconds":24.0,"warmup_seconds":2.0,"cases":cases}))
			rows+=1
	print("N02 complete rows=%d failures=%d"%[rows,int(rows!=150)])
	quit(int(rows!=150))
