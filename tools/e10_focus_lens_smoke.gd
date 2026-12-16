extends "e09_utility_progression_smoke.gd"

const Focus := preload("res://shared/focus_lens_profile.gd")
const Cannon := preload("res://shared/pulse_cannon.gd")
const Stream := preload("res://shared/projectile_stream.gd")
const PAIR_MODULES := ["pulse_cannon", "warden_plasma_cannon", "plasma_spreader", "crossline_cannon", "flare_cannon"]
const TEST_MUZZLE := Transform2D(0.0, Vector2(360, 800))
const TEST_BOUNDS := Rect2(-1000, -1000, 3000, 2000)

func focus_scene(module: String, path: String, focus := true, deep := false) -> Sortie:
	var scene := Fixture.instantiate() as Sortie
	scene.deep_weapon_pilot = deep
	check(scene.configure_utility_comparison(Focus.ID if focus else Utility.RIG, path, module), "Real eligible loaner: " + module)
	for audio in scene.find_children("*", "AudioStreamPlayer", true, false):
		audio.stream = null
	root.add_child(scene)
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	earn(scene)
	return scene

func launch(scene: Sortie, tier: int) -> Array:
	var cannon := scene._cannon
	cannon.reset()
	Input.action_press("primary_fire")
	var outputs: Array = []
	for i in 12:
		var old := cannon.pulses.duplicate()
		cannon.advance(STEP, TEST_MUZZLE, TEST_BOUNDS, Callable(), tier, Callable())
		for shot in cannon.pulses:
			if shot not in old:
				var active_speed: float = shot.profile_speed if cannon.deep_profile_enabled else Cannon.SPEED * (0.6 if cannon.module_id == "plasma_spreader" else 1.0)
				var origin: Vector2 = shot.position - shot.direction * active_speed * STEP
				outputs.append([i, origin.x - TEST_MUZZLE.origin.x, Vector2.UP.angle_to(shot.direction),
					shot.split_angle, active_speed, shot.profile_payload, shot.profile_pierces, shot.profile_range])
	Input.action_release("primary_fire")
	return outputs

func compare(a: Array, b: Array, module: String, factor: float, deep := false) -> void:
	check(not a.is_empty() and a.size() == b.size(), "Same bounded launch count")
	for i in mini(a.size(), b.size()):
		var stock: Array = a[i]
		var changed: Array = b[i]
		check(stock[0] == changed[0] and stock.slice(4) == changed.slice(4), "No cadence, range, speed or payload change")
		check(is_equal_approx(changed[1], Focus.offset(module, stock[1], factor))
			and is_equal_approx(changed[2], Focus.heading(module, stock[2], factor, deep))
			and is_equal_approx(changed[3], Focus.split(module, stock[3], factor, deep)), "Correct per-launch mapped geometry for " + module)

func verify() -> void:
	for rank in range(1, 6):
		check(is_equal_approx(Focus.width(rank, "A"), [0.95, 0.93, 0.90, 0.85, 0.80][rank - 1])
			and is_equal_approx(Focus.width(rank, "B"), [0.95, 0.93, 1.05, 1.10, 1.15][rank - 1]), "Exact rank-width rows")
	var reject := Fixture.instantiate() as Sortie
	check(not reject.configure_utility_comparison(Focus.ID, "B", "threadbeam"), "Reject Threadbeam ray; no invented cone")
	for audio in reject.find_children("*", "AudioStreamPlayer", true, false):
		audio.stream = null
	root.add_child(reject)
	reject.queue_free()
	await process_frame
	for module in PAIR_MODULES:
		var stock := focus_scene(module, "A", false)
		var stock_shots := launch(stock, 3)
		stock.queue_free()
		await process_frame
		for branch in ["A", "B"]:
			var variant := focus_scene(module, branch)
			compare(stock_shots, launch(variant, 3), module, Focus.width(5, branch))
			check(not "shield_energy" in variant.run and variant.run.passive_shields == 0
				and variant._utility.reach_bonus(State.Pickup.WEAPON) == 0.0 and variant._ship.movement_multiplier == 1.0,
				"No active shield, health, reach or movement effect")
			if module == "crossline_cannon":
				check(variant._cannon.next_side == -1, "Real next-side cadence unchanged after two launches")
			if module == "flare_cannon":
				variant._cannon.reset()
				Input.action_press("primary_fire")
				variant._cannon.advance(STEP, TEST_MUZZLE, TEST_BOUNDS, Callable(), 3)
				Input.action_release("primary_fire")
				var parent = variant._cannon.pulses[0]
				var frozen: float = parent.split_angle
				variant._utility.configure(Focus.ID, "A" if branch == "B" else "B")
				variant._cannon.advance(0.35, TEST_MUZZLE, TEST_BOUNDS, Callable(), 3)
				check(variant._cannon.pulses.size() == 2, "Real fork emits exactly two children")
				for child in variant._cannon.pulses:
					check(is_equal_approx(absf(Vector2.UP.angle_to(child.direction)), frozen), "Fork inherits exact launch angle after utility rank/path changed")
			variant.queue_free()
			await process_frame
	for module in PAIR_MODULES:
		var stock := focus_scene(module, "A", false, true)
		var stock_shots := launch(stock, 10)
		stock.queue_free()
		await process_frame
		var deep := focus_scene(module, "B", true, true)
		check(deep.run.primary_tier_cap == 10, "Actual compatible deep Core stream")
		compare(stock_shots, launch(deep, 10), module, 1.15, true)
		deep.queue_free()
		await process_frame
	if failures == 0:
		print("E10 Focus Lens verified: bounded real launch geometry on five primaries, GF05 snapshots, immutable Flare fork, same cadence and payload")
	quit(int(failures > 0))
