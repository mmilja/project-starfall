extends "dead_colony_smoke.gd"

const Trials := preload("res://combat/trial_catalog.gd")
var scene: Node


# Shared authored-trial helper retained for current Core Thread probe.
func verify() -> void:
	check(false,"Historical Legacy trial snapshot test has been retired")
	quit(1)


func quiet() -> void:
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	for child in scene.get_children():
		if child is AudioStreamPlayer:
			child.stop()
	await process_frame
	OS.delay_msec(60)
	await process_frame
	for child in scene.get_children():
		if child is AudioStreamPlayer:
			child.stream = null
	await process_frame


func trace() -> Array:
	var result := []
	for i in 180:
		steer(scene._ship, 280.0 if i < 90 else 435.0, false)
		scene._physics_process(STEP)
		result.append([scene.run.elapsed_time, scene.run.lives, scene.run.score, scene._ship.position, scene._waves.live_enemies.map(func(e): return [e.spawn.id, e.position, e.health])])
	Input.action_release("steer_left")
	Input.action_release("steer_right")
	return result
