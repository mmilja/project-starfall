extends SceneTree

const FIXTURE := "res://combat/ambush_fixture.tscn"
const Catalog = preload("res://combat/encounters/encounter_catalog.gd")
const STEP := 1.0 / 60
var failures := 0
var shots := 0
var contacts := 0

func _initialize() -> void:
	verify.call_deferred()

func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr(detail)

func entrant(waves, id: StringName):
	for enemy in waves.live_enemies:
		if enemy.spawn.id == id:
			return enemy
	return null

func capture(scene: Node2D, side: String, reduced: bool) -> void:
	if not "--capture" in OS.get_cmdline_user_args():
		return
	scene.queue_redraw()
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var expected := Color("ffcf81")
	var left := side == "left"
	var y := 240 if left else 355
	for x in [35, 685]:
		var point := Vector2i(Vector2(x, y) * Vector2(image.get_size()) / Vector2(720, 960))
		var sample := image.get_pixelv(point)
		var marker := Vector3(sample.r, sample.g, sample.b).distance_to(Vector3(expected.r, expected.g, expected.b)) < 0.16
		check(marker == (left == (x == 35)), "Rendered marker on " + side)
	check(image.save_png("user://ambush-%s-%s.png" % [side, "reduced" if reduced else "normal"]) == OK, "Save capture")

func verify() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	for reduced in [false, true]:
		store.profile.settings["Reduced flash"] = reduced
		store.profile.settings["Reduced shake"] = reduced
		root.get_node("Access").apply()
		change_scene_to_file(FIXTURE)
		await scene_changed
		var scene := current_scene
		scene.set_physics_process(false)
		scene._ship.set_physics_process(false)
		var waves = scene._waves
		check(waves.validation_errors.is_empty(), "Fixture validation")
		var invalid = scene.encounter.duplicate_deep(Resource.DEEP_DUPLICATE_ALL)
		invalid.waves[0].ambushes[0].spawn_id = &"missing"
		check(not Catalog.new(invalid).errors.is_empty(), "Missing reference accepted")
		invalid.waves[0].ambushes[0].spawn_id = &"left"
		invalid.waves[0].ambushes[0].first_attack = 2.0
		check(not Catalog.new(invalid).errors.is_empty(), "Attack at reveal accepted")
		shots = 0
		contacts = 0
		scene._threats.lane_fired.connect(func(_at): shots += 1)
		scene._threats.dive_contact.connect(func(): contacts += 1)
		for tick in range(1, 402):
			scene._physics_process(STEP)
			var left = entrant(waves, &"left")
			if tick == 30:
				check(left.visibility == 0 and entrant(waves, &"ordinary").visibility == 1, "Staging and regular enemy")
				check(not scene._hit_target(left.position, left.position + Vector2.DOWN, 1), "Staged target absorbed shot")
				await capture(scene, "left", reduced)
				var before: float = scene.run.elapsed_time
				var nav = scene.get_node("Navigation")
				scene.set_physics_process(true)
				nav.opener.pressed.emit()
				await physics_frame
				await physics_frame
				check(paused and scene.run.elapsed_time == before, "Pause changed encounter time")
				scene.set_physics_process(false)
				nav._resume()
			if tick == 90:
				check(left.visibility > 0 and left.visibility < 1, "Reveal interval")
			if tick == 135:
				check(left.visibility == 1 and scene._hit_target(left.position, left.position + Vector2.DOWN, 1), "Visible before attack")
			if tick == 170:
				check(shots == 0, "Early shot")
			if tick == 195:
				check(shots == 1, "First eligible shot")
			if tick == 240:
				check(entrant(waves, &"right").ambush.side == AmbushEvent.Side.RIGHT, "Right event")
				await capture(scene, "right", reduced)
			if tick >= 240:
				var right = entrant(waves, &"right")
				scene._threats.advance(waves.live_enemies, scene.run.elapsed_time, right.position, right.position)
				if tick == 375:
					check(right.visibility == 1 and contacts == 0, "Visible before contact")
				if tick == 390:
					scene._ship.position = right.position
		check(contacts == 1, "Single eligible contact")
		var restart := InputEventAction.new()
		restart.action = &"drill_restart"
		restart.pressed = true
		scene._unhandled_input(restart)
		check(scene.run.elapsed_time == 0 and waves.live_enemies.is_empty(), "Retry clock and enemies")
		scene._physics_process(0.5)
		check(entrant(waves, &"left").visibility == 0, "Retry staging")
		shots = 0
		for delta in [2.8, 0.0]:
			scene._physics_process(delta)
			check(waves.live_enemies.size() == 2 and entrant(waves, &"left").visibility == 1 and shots == 0, "Coarse reveal or duplicate evaluation")
		scene._physics_process(STEP)
		check(shots == 1, "Coarse first attack")
	print("E01 ambush fixture failures: ", failures)
	quit(int(failures > 0))
