extends "q03c_threadbeam_cadence_probe.gd"
## Actual beam lock/damage path. A synthetic moving hurtbox is not a boss.
const FIXTURES:=["near_center","far_center","large_center","side_pair","moving_target","interrupted_window","reentry"]

func measure_geometry(scene:Sortie,rank:int,fixture:String)->Dictionary:
	reset_targets(scene)
	var location:=Vector2(360,440)
	var radius:=24.0
	match fixture:
		"near_center":location.y=650
		"far_center":location.y=240
		"large_center":radius=55
		"side_pair":location.x=270
	var target:=actor(scene,location,radius)
	target.health=100000
	target.max_health=100000
	var targets:=[target]
	if fixture=="side_pair":
		var second:=actor(scene,Vector2(450,440),radius)
		second.health=100000;second.max_health=100000;targets.append(second)
	var baseline:=100000*targets.size()
	var fire:=scene.control_action(&"primary_fire")
	var locked_ticks:=0
	for i in 1560:
		if i==120:
			baseline=0
			for enemy in targets:baseline+=enemy.health
		if fixture=="moving_target":target.position.x=360.0+120.0*sin(i*STEP*TAU/3.0)
		if fixture=="interrupted_window":target.position.x=360.0 if i%180<60 else 690.0
		if fixture!="reentry" or i%120<105:Input.action_press(fire)
		else:Input.action_release(fire)
		sample(scene,rank,1)
		if i>=120 and scene._beam_enemy!=null:locked_ticks+=1
	Input.action_release(fire)
	var hp:=0
	for enemy in targets:hp+=enemy.health
	return {"fixture":fixture,"radius_px":radius,"accepted_damage":baseline-hp,"lock_ticks":locked_ticks,"damage_per_second":float(baseline-hp)/24.0}

func verify()->void:
	root.size=Vector2i(720,960)
	var scene:=Fixture.instantiate() as Sortie
	root.add_child(scene)
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	scene._expert_threadbeam_enabled=true
	scene._extended_threadbeam_enabled=true
	scene.run.primary_tier_cap=30
	var rows:=0
	for rank in range(1,31):
		var cases:Array[Dictionary]=[]
		for fixture in FIXTURES:cases.append(measure_geometry(scene,rank,fixture))
		print("N02 row ",JSON.stringify({"id":"geometry/threadbeam:T%02d"%rank,"family":"threadbeam","rank":rank,"measurement_seconds":24.0,"warmup_seconds":2.0,"cases":cases}))
		rows+=1
	scene.queue_free()
	await process_frame
	check(rows==30,"N02 beam geometry rank count")
	print("N02 complete rows=%d failures=%d"%[rows,failures])
	quit(int(failures>0))
