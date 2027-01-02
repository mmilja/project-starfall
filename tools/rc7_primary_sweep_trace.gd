extends "rc7_measured_c14_frame_attribution.gd"
## Optional every-step proof for the existing unmodified dense pilot.
## Pair independent exported packs, comparing this digest AND the complete
## C14 outcome. Use the original C14 probe separately for elapsed timings.
var trace := HashingContext.new()
var steps := 0
var events: Array = []

func timed_pilot(scene: Sortie, shield_focus: bool) -> Array:
	if steps == 0:
		trace.start(HashingContext.HASH_SHA256)
		scene._waves.enemy_entered.connect(func(wave, actor):
			events.append(["enter", wave, actor.serial, actor.spawn.id, actor.spawn.at_seconds]))
		scene._waves.authored_enemy_hit.connect(func(wave, id, serial):
			events.append(["hit", wave, id, serial]))
		scene._waves.enemy_defeated.connect(func(serial): events.append(["kill", serial]))
		scene._range.primary_enemy_damage.connect(func(id): events.append(["primary", id]))
	var times := super.timed_pilot(scene, shield_focus)
	steps += 1
	var sample := richer_state(scene)
	var profiles: Array = []
	for shot in scene._cannon.pulses:
		profiles.append([shot.profile_speed, shot.profile_payload, shot.profile_pierces,
				shot.pierced_serials, shot.contact_t0, shot.contact_t1, shot.split_angle,
				shot.induction_profiled])
	sample["profiles"] = profiles
	sample["events"] = events
	sample["controls"] = [Input.is_action_pressed(&"steer_left"),
			Input.is_action_pressed(&"steer_right"),
			Input.is_action_pressed(scene.control_action(&"primary_fire"))]
	trace.update(var_to_bytes(sample))
	events.clear()
	if scene._terminal != null or not scene.run.is_alive() or steps == 36000:
		print("DENSE TRACE ", steps, " ", trace.finish().hex_encode())
	return times
