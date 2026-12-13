extends SceneTree

const STEP := 1.0 / 60.0
const Pilot := preload("dead_colony_smoke.gd")
const Fixture := preload("res://combat/dead_colony_fixture.tscn")
var failures := 0

func _initialize() -> void:
	verify.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr(message)

func verify() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	store.profile = store.fresh_profile()
	store.profile.settings["Music"] = 0
	store.profile.settings["Effects"] = 0
	root.get_node("Access").apply()
	var scene := Fixture.instantiate()
	scene.preserve_curved_fixture = false
	for node in scene.find_children("*", "AudioStreamPlayer", true, false):
		node.stream = null
	root.add_child(scene)
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	var wave = scene.encounter.waves[5]
	var rail = wave.rails[0]
	var baseline := "--baseline" in OS.get_cmdline_user_args()
	var expected := 24.0 if baseline else 20.0
	check(wave.id == &"furnace_approach" and wave.spawns[1].id == &"furnace_pass" and is_equal_approx(wave.spawns[1].at_seconds, expected), "Pinned Wraith absolute start")
	check(is_equal_approx(rail.warning_at, expected - 2.5) and rail.warning_seconds == 4.0 and rail.active_seconds == 0.8 and rail.left == 110.0 and rail.right == 460.0 and rail.escape_x == 570.0, "Pinned rail absolute timing and safe geometry")
	check(wave.spawns[0].id == &"furnace_rook" and wave.spawns[0].at_seconds == 0.0 and wave.spawns[0].attack_at_seconds == 3.5 and wave.clear_reward_id == &"opening_weapon", "Rook and clear reward unchanged")
	var pilot := Pilot.new()
	for mouse in [false, true]:
		for late in [false, true]:
			scene.retry()
			scene.set_physics_process(false)
			scene._ship.set_physics_process(false)
			scene._waves.wave_index = 5
			scene._waves._begin_wave()
			Input.action_release("active_shield")
			var reward_positions := []
			var on_reward := func(kind, position):
				if kind == scene.run.Pickup.WEAPON:
					reward_positions.append(position)
			scene._waves.pickup_spawned.connect(on_reward)
			var rook_kill := -1.0
			var first_warning := -1.0
			var first_wraith := -1.0
			var activation := -1.0
			var arrival := -1.0
			var quiet := 0.0
			var quiet_max := 0.0
			var rook_at_warning := false
			var last_blockers := []
			var ship: Node2D = scene._ship
			for tick in range(2400):
				var age: float = scene.run.elapsed_time
				var rook = null
				for enemy in scene._waves.live_enemies:
					if enemy.spawn.id == &"furnace_rook":
						rook = enemy
				# Fast flight actually kills the Rook; late flight deliberately leaves
				# it alive through the overlap and holds the safe side until it exits.
				var fire: bool = not late and rook_kill < 0 and age < 10.0
				var target := 275.0 if fire else (72.0 if age < expected else 570.0)
				if fire:
					Input.action_press("primary_fire")
				else:
					Input.action_release("primary_fire")
				pilot.steer(ship, target, mouse)
				var rook_serial: int = rook.serial if rook != null else -1
				var kills := [false]
				var note_kill := func(serial: int):
					if serial == rook_serial:
						kills[0] = true
				scene._waves.enemy_defeated.connect(note_kill)
				scene._physics_process(STEP)
				scene._waves.enemy_defeated.disconnect(note_kill)
				var now: float = scene.run.elapsed_time
				if kills[0] and rook_kill < 0:
					rook_kill = now
				if scene._waves.wave_index != 5:
					check(scene._waves.wave_index == 6 and scene.run.lives == 3, "Actual wave clear with no life loss")
					break
				var current = scene._waves.current_rail()
				var wraith := false
				var alive := []
				for enemy in scene._waves.live_enemies:
					alive.append(String(enemy.spawn.id))
					if enemy.spawn.id == &"furnace_pass":
						if first_wraith < 0:
							first_wraith = now
						wraith = scene._threats.sweep_warning_active(enemy)
				if current != null and first_warning < 0:
					first_warning = now
					rook_at_warning = "furnace_rook" in alive
				if current != null and scene._waves.rail_active(current) and activation < 0:
					activation = now
				if now >= expected and arrival < 0 and absf(ship.position.x - 570.0) < 5.0:
					arrival = now
				if first_wraith >= 0 and now < expected + 0.3 and now > expected + 0.1:
					check(current != null and not scene._waves.rail_active(current) and wraith, "Actual warning overlap")
				var blockers := [alive, scene._waves._spawns.size() - scene._waves._next_spawn, scene._waves._pending_authored_hazard()]
				if blockers != last_blockers:
					print("GF01 blockers at %.3f: " % now, blockers)
					last_blockers = blockers
				if alive.is_empty() and current == null and scene._bolts.is_empty():
					quiet += STEP
					quiet_max = maxf(quiet, quiet_max)
				else:
					quiet = 0.0
				if scene.run.lives != 3:
					check(false, "Life lost during actual flight")
					break
			print("GF01 baseline=", baseline, " mouse=", mouse, " late=", late, " kill=", rook_kill, " warning=", first_warning, " wraith=", first_wraith, " active=", activation, " gap=", arrival, " quiet=", quiet_max, " clear=", scene.run.elapsed_time, " lives=", scene.run.lives)
			scene._waves.pickup_spawned.disconnect(on_reward)
			check(reward_positions == [wave.clear_reward_position], "Exactly one unchanged clear weapon reward")
			if not late:
				check(absf(quiet_max - (19.8 if baseline else 15.8)) <= .1, "Matched maximum quiet interval")
			check(scene._waves.wave_index == 6 and absf(first_warning - rail.warning_at) <= STEP + .001 and absf(first_wraith - expected) <= STEP + .001 and absf(activation - rail.active_at()) <= STEP + .001, "Actual scheduled events and clear")
			check(arrival >= expected and arrival < rail.active_at(), "Far-flank starter reaches gap before activation")
			check(rook_at_warning == late and (late or rook_kill > 0.0 and rook_kill < rail.warning_at), "Fast Rook kill and late Rook survives into warning")
			check(not Input.is_action_pressed("active_shield") and scene.run.lives == 3, "No shield or life loss")
			Input.action_release("primary_fire")
			Input.action_release("steer_left")
			Input.action_release("steer_right")
	pilot.free()
	for player in scene.find_children("*", "AudioStreamPlayer", true, false):
		player.stop()
	await process_frame
	OS.delay_msec(80)
	await process_frame
	for player in scene.find_children("*", "AudioStreamPlayer", true, false):
		player.stream = null
	scene.queue_free()
	await process_frame
	await create_timer(.1).timeout
	quit(int(failures > 0))
