extends "c09_threadbeam_profile_smoke.gd"
const TAPS:=[[1,1],[4,4],[9,3],[12,12],[18,12],[36,12]]

func measure(scene:Sortie,rank:int,on_ticks:int,off_ticks:int)->int:
	reset_targets(scene)
	var target:=actor(scene,Vector2(360,650),24.0)
	target.health=100000
	target.max_health=100000
	var baseline:=100000
	var fire:=scene.control_action(&"primary_fire")
	for i in 1560:
		if i==120:baseline=target.health
		if off_ticks==0 or i%(on_ticks+off_ticks)<on_ticks:Input.action_press(fire)
		else:Input.action_release(fire)
		sample(scene,rank,1)
	Input.action_release(fire)
	return baseline-target.health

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
	var wins:=0
	for rank in range(1,31):
		var held:=measure(scene,rank,1,0)
		check(held>0,"Actual sustained Threadbeam contact")
		for spec in TAPS:
			var tapped:=measure(scene,rank,spec[0],spec[1])
			rows+=1
			if tapped>held:
				wins+=1
				print("Q03c beam_tap_win ",JSON.stringify({"rank":rank,"held":held,"tapped":tapped,"on_ticks":spec[0],"off_ticks":spec[1]}))
	scene.queue_free()
	await process_frame
	print("Q03c Threadbeam cadence baseline rows=%d tap_wins=%d failures=%d"%[rows,wins,failures])
	quit(1 if failures>0 or ("--require-parity" in OS.get_cmdline_user_args() and wins>0) else 0)
