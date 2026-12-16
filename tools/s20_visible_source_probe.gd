extends "r32_integrated_candidate_smoke.gd"
const CurrentLab:=preload("res://rc/test_lab.gd")
func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	var store:=CurrentLab.fresh();store.set_meta("starfall_rc3_lab_strategy",true)
	var before:Dictionary=store.profile.duplicate(true)
	var count:=0
	for route in Session.CHAIN:
		var scene:=CurrentLab.mount_current(store,"Normal",route,20,Fit.current_draft(store)) as Sortie
		root.add_child(scene);await quiet(scene)
		for tick in 480:
			if scene._waves.live_enemies.any(func(enemy):return enemy.visibility>=1.0):break
			scene._physics_process(STEP)
		check(scene.private_strategy_manifest().get("ok",false) and scene._waves.live_enemies.any(func(enemy):return enemy.visibility>=1.0),"Actual visible actor for capture "+String(route))
		count+=1
		await close_scene(scene)
	check(store.profile==before and not FileAccess.file_exists(store.save_path),"No Lab bank")
	print("S20 actual six visible strategic entry rows=%d failures=%d"%[count,failures]);store.free();await process_frame;await process_frame;quit(int(failures>0))
