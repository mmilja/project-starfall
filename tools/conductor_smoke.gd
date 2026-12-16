extends SceneTree

const Catalog = preload("res://combat/encounters/encounter_catalog.gd")
const Director = preload("res://combat/wave_director.gd")
const Fixture = preload("res://combat/encounters/conductor_fixture.tres")
var failures := 0
var events: Array[String] = []

func _initialize() -> void:
	verify.call_deferred()

func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr(detail)

func watch(waves) -> void:
	waves.linked_announced.connect(func(id, time): events.append("cue %s %.2f" % [id, time]))
	waves.linked_fired.connect(func(id, _at, time): events.append("fire %s %.2f" % [id, time]))

func step(waves, time: float) -> void:
	waves.advance(time)
	waves.resolve_groups()

func model(mode: String, coarse: bool) -> Array[String]:
	var fixture = Fixture.duplicate_deep(Resource.DEEP_DUPLICATE_ALL)
	if mode == "exit":
		fixture.routes[1].exits_on_completion = true
		fixture.routes[1].travel_seconds = 3.6
	var waves = Director.new(fixture)
	check(waves.validation_errors.is_empty(), "fixture validation")
	watch(waves)
	events.clear()
	waves.reset()
	step(waves, 0.5)
	if mode in ["escort", "coordinator"]:
		waves.advance(1.25)
		var id := &"west" if mode == "escort" else &"queen"
		var member = waves._member(id, 1.25)
		waves.damage(member, member.health)
		check(waves.cued_escort(waves.sequences[0]) == null, "stale cue after hit")
		waves.resolve_groups()
	if not coarse:
		for tick in range(76, 301):
			step(waves, tick / 60.0)
	step(waves, 5.0)
	return events.duplicate()

func verify() -> void:
	var expected := ["cue west 0.50","fire west 1.25","cue east 1.25","fire east 2.00","cue west 3.00","fire west 3.75","cue east 3.75","fire east 4.50"]
	for mode in ["intact","escort","coordinator","exit"]:
		var order := expected.duplicate()
		match mode:
			"escort":
				for skipped in ["fire west 1.25","cue west 3.00","fire west 3.75"]:
					order.erase(skipped)
			"coordinator":
				order.resize(1)
			"exit":
				order.erase("fire west 3.75")
		for coarse in [true,false]:
			check(model(mode,coarse) == order, "%s coarse=%s events=%s" % [mode,coarse,events])
	for issue in ["unknown","duplicate","self","lead","late","exit"]:
		var invalid = Fixture.duplicate_deep(Resource.DEEP_DUPLICATE_ALL)
		var group = invalid.waves[0].groups[0]
		match issue:
			"unknown": group.coordinator = &"missing"
			"duplicate": group.escorts[1] = group.escorts[0]
			"self": group.escorts[0] = group.coordinator
			"lead": group.lead = 0
			"late": invalid.waves[0].spawns[2].at_seconds = 1.5
			"exit":
				invalid.routes[0].exits_on_completion = true
				invalid.routes[0].travel_seconds = 1.25
		check(not Catalog.new(invalid).errors.is_empty(), "accepted " + issue)
	root.size = Vector2i(720,960)
	var store := root.get_node("LocalProfile")
	for setting in ["Reduced flash","Reduced shake"]:
		store.profile.settings[setting] = true
	root.get_node("Access").apply()
	change_scene_to_file("res://combat/conductor_fixture.tscn")
	await scene_changed
	var scene := current_scene
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	scene.retry()
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	scene._physics_process(0.6)
	var waves = scene._waves
	var cued = waves.cued_escort(waves.sequences[0])
	check(cued.spawn.id == &"west", "first cue")
	var cue_muzzle: Vector2 = cued.position + Vector2.DOWN * cued.radius
	if "--capture" in OS.get_cmdline_user_args():
		scene.queue_redraw()
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		# The amber intent is now at the real gunner muzzle, not the
		# removed arrow tip. Keep the second blue visual sample unchanged.
		for sample in [[cue_muzzle,Color("ffcf81")],[Vector2(210,500),Color("81c7ff")]]:
			var pixel := img.get_pixelv(Vector2i(sample[0] * Vector2(img.get_size()) / Vector2(720,960)))
			var expected_color: Color = sample[1]
			check(Vector3(pixel.r,pixel.g,pixel.b).distance_to(Vector3(expected_color.r,expected_color.g,expected_color.b)) < 0.2, "rendered cue at %s" % sample[0])
		check(img.save_png("user://conductor-reduced.png") == OK, "save reduced capture")
	var nav = scene.get_node("Navigation")
	scene.set_physics_process(true)
	nav.opener.pressed.emit()
	var before: float = scene.run.elapsed_time
	await physics_frame
	await physics_frame
	check(paused and scene.run.elapsed_time == before, "pause")
	scene.set_physics_process(false)
	nav._resume()
	scene._physics_process(0.65)
	check(scene._bolts.size() == 1, "first actual bolt")
	var bolt = scene._bolts[0]
	var start: Vector2 = bolt.position
	check(bolt.threat_source != null and bolt.threat_source.authored_id == &"west" and bolt.threat_source.launch_anchor == cue_muzzle,
		"actual committed gunner source matches the rendered muzzle")
	waves.damage(waves._member(&"queen",1.25), 100)
	scene._physics_process(0.25)
	check(scene._bolts.has(bolt) and bolt.position.is_equal_approx(start + Vector2.DOWN * scene.BOLT_SPEED * 0.25), "pending bolt trajectory")
	scene.retry()
	check(scene._bolts.is_empty() and scene.run.elapsed_time == 0, "retry clears shot and time")
	scene._physics_process(1.25)
	check(scene._bolts.size() == 1 and waves.cued_escort(waves.sequences[0]).spawn.id == &"east", "retry replays sequence")
	print("F01 Conductor failures: ",failures)
	quit(int(failures > 0))
