extends "x06_expert_threadbeam_smoke.gd"
const Extended:=preload("res://shared/extended_threadbeam_profile.gd")

func sample(scene:Sortie,tier:int)->Dictionary:
	clear_beam(scene)
	var target:=beam_actor(scene,Vector2(360,650))
	var farther:=beam_actor(scene,Vector2(360,600))
	var damage_ticks:=PackedInt32Array()
	for i in 200:
		beam_steps(scene,tier,1)
		damage_ticks.append(1000-target.health)
	var ramp:=scene._beam_ramp_seconds
	var held:int=1000-target.health
	check(farther.health==1000 and scene._beam_enemy==target,"Only actual nearest target receives sustained damage")
	clear_beam(scene);beam_steps(scene,tier,1)
	var reach:=scene._beam_start.distance_to(scene._beam_end)
	var gaps:=PackedInt32Array()
	for misses in range(3,8):
		var result:=beam_gap(scene,tier,misses)
		gaps.append(int(result.preserved))
	return {"damage":damage_ticks,"ramp":ramp,"held":held,"reach":reach,"gaps":gaps}

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	var scene:=BeamFixture.instantiate() as Sortie
	root.add_child(scene);await quiet(scene)
	Input.action_press(scene.control_action(&"primary_fire"))
	scene._expert_threadbeam_enabled=true
	scene.run.primary_tier=16
	scene._advance_beam(STEP,MUZZLE,BOUNDS)
	check(not scene._beam_visible,"Unarmed 16 fails closed")
	scene._extended_threadbeam_enabled=true
	scene.run.primary_tier_cap=30
	var base:=sample(scene,15)
	var previous:=JSON.stringify(base)
	var max_damage:=0
	var max_grace:=0
	for tier in range(16,31):
		var row:=sample(scene,tier)
		var signature:=JSON.stringify(row)
		check(signature!=previous,"Actual adjacent beam output/reach/grace changes "+str(tier))
		previous=signature
		check(row.held>=base.held and row.held<=ceili(base.held*1.35),"Bounded sustained exact target output")
		max_damage=maxi(max_damage,row.held)
		max_grace=maxi(max_grace,2+row.gaps.count(1))
		check(row.gaps[row.gaps.size()-1]==0,"No seven-tick gap is retained")
	scene.run.primary_tier=31
	scene._advance_beam(STEP,MUZZLE,BOUNDS)
	check(not scene._beam_visible,"Unsupported 31 fails closed")
	clear_beam(scene);var target:=beam_actor(scene,Vector2(360,650))
	beam_steps(scene,30,60)
	check(scene._beam_enemy==target and scene._beam_profile_rank==30,"Actual live rank30 lock")
	beam_steps(scene,29,1)
	check(scene._beam_profile_rank==29 and scene._beam_time<=STEP+.000001 and scene._beam_damage<1.0,"Rank loss cancels prior lock and fractional accumulation")
	Input.action_release(scene.control_action(&"primary_fire"))
	scene.queue_free();await process_frame
	print("T08 Threadbeam absolute ranks=15 max_200_tick_damage=%d max_grace_ticks=%d failures=%d"%[max_damage,max_grace,failures])
	quit(1 if failures>0 else 0)
