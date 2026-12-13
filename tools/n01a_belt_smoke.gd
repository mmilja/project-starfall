extends "dead_colony_smoke.gd"

const Fields := preload("res://combat/combat_field.gd")
const CatalogCheck := preload("res://combat/encounters/encounter_catalog.gd")
const Shot := preload("res://shared/projectile_stream.gd").Shot
var scene: Node


func verify() -> void:
	root.size = Vector2i(540, 720)
	var store := root.get_node("LocalProfile")
	store.profile = store.fresh_profile()
	store.profile.settings = {"Music": 0, "Effects": 0, "Warning Signals": 0}
	root.get_node("Access").apply()
	for field in [Fields.CLASSIC, Fields.WIDE]:
		await open_fixture("grappler", field)
		verify_invalid_tether()
		var event = scene.encounter.waves[0].tethers[0]
		var at: float = event.active_at() + 0.4
		var point := Vector2(event.x_at(at), 864)
		check(event.contact(point, point, at, at, 12), "Actual live visible line contacts")
		check(not event.contact(point + Vector2(100,0), point + Vector2(100,0), at, at, 12), "Outside live line is safe")
		check(not event.contact(Vector2(event.x_at(at) + event.width / 2 + 11, event.top - 11), Vector2(event.x_at(at) + event.width / 2 + 11, event.top - 11), at, at, 12), "Rounded hitbox corner avoids invisible square")
		step_frames(179)
		check(scene._waves.belt.tethers[0].resolved == false, "Tether charging up to commitment")
		var anchor = scene._waves.belt_member(&"exposed_anchor")
		check(anchor != null, "Exposed anchor visible")
		# Two ordinary hits, then a lethal real primary on commitment step.
		scene._range.hit_target(anchor.position + Vector2.DOWN * 30, anchor.position, 2, null, true)
		scene._cannon.pulses.append(Shot.new(anchor.position + Vector2.DOWN * 8, Vector2.UP))
		step_frames(1)
		check(scene._waves.belt.tethers[0].resolved and not scene._waves.belt.tethers[0].committed and scene.run.lives == 3, "Commitment-step anchor hit cancels actual tether")
		kill(&"grappler_body")
		step_frames(1)
		check(scene._waves.wave_index == 1, "Interrupted tether has no phantom blocker")
		restart()
		step_frames(180)
		check(scene._waves.belt.tethers[0].committed, "Tether commits at step 180")
		kill(&"grappler_body")
		kill(&"exposed_anchor")
		step_frames(1)
		check(scene._waves.wave_index == 0 and scene._waves.belt.blocks_clear(scene.run.elapsed_time), "Committed tether survives both kills")
		step_frames(50)
		check(scene.run.lives == 2 and scene._waves.wave_index == 1 and scene._last_loss == "Tether sweep", "Real accepted tether contact, then normal expiry")
		for mouse in [false, true]:
			restart()
			var far: float = field.end.x - Fields.EDGE_INSET
			for i in 100:
				steer(scene._ship, far, mouse)
			# Wait until the authored warning starts. Then reach the marked
			# escape, from even the opposite extreme, before commitment.
			step_frames(60)
			if not mouse:
				await capture("tether-warning-" + scene.field_name().to_lower())
			var arrival := -1
			for i in 120:
				steer(scene._ship, 180, mouse)
				step_frames(1)
				if arrival < 0 and absf(scene._ship.position.x - 180) <= 5:
					arrival = i + 1
			check(arrival > 0 and arrival < 120 and scene.run.lives == 3, "Worst-flank actual starter escape before tether")
			if not mouse:
				await capture("tether-live-" + scene.field_name().to_lower())
			step_frames(60)
			check(scene.run.lives == 3, "Outside danger takes no contact")
			print("N01a ", scene.field_name(), " tether escape mouse=", mouse, " ticks=", arrival, " margin=", 2.0 - arrival / 60.0)
		await check_pause()
		await open_fixture("salvage_barge", field)
		verify_invalid_barge()
		step_frames(119)
		check(scene._waves.live_enemies.size() == 1 and not scene._waves.belt.releases[0].resolved, "First visible pod warns before release")
		lethal_next_step(&"salvage_barge")
		step_frames(1)
		check(scene._waves.wave_index == 1 and scene._waves.live_enemies.is_empty(), "Interrupted first release cancels both")
		restart()
		step_frames(120)
		check(scene._waves.belt.releases[0].committed and not scene._waves.belt.releases[1].resolved, "First release committed separately")
		step_frames(15)
		check(scene._waves.belt_member(&"port_pod") != null and scene._waves.belt_member(&"starboard_pod") == null, "First pod enters once")
		step_frames(104)
		check(not scene._waves.belt.releases[1].resolved, "Second pod not released early")
		lethal_next_step(&"salvage_barge")
		step_frames(1)
		check(scene._waves.belt.releases[0].committed and scene._waves.belt.releases[1].resolved and not scene._waves.belt.releases[1].committed, "Committed first escort survives interrupted second")
		kill(&"port_pod")
		step_frames(1)
		check(scene._waves.wave_index == 1, "No phantom second escort")
		for mouse in [false, true]:
			restart()
			step_frames(60)
			if not mouse:
				await capture("barge-warning-" + scene.field_name().to_lower())
			step_frames(60)
			if not mouse:
				await capture("barge-release-" + scene.field_name().to_lower())
			step_frames(120)
			check(scene._waves.belt.releases[0].committed and scene._waves.belt.releases[1].committed, "Both ordered releases")
			kill(&"salvage_barge")
			step_frames(15)
			check(scene._waves.belt_member(&"port_pod") != null and scene._waves.belt_member(&"starboard_pod") != null, "Both committed escorts survive barge removal")
			# Each escort's initial fire is delayed relative to arrival.
			var second = scene._waves.belt_member(&"starboard_pod")
			check(second.started_at + 1.4 >= second.next_attack_at - .001 and second.next_attack_at > scene.run.elapsed_time, "Second escort cannot fire immediately")
			for i in 100:
				steer(scene._ship, 360, mouse)
				step_frames(1)
			check(scene.run.lives == 3, "Starter safe lane between the two escorts")
			kill(&"port_pod")
			kill(&"starboard_pod")
			step_frames(1)
			check(scene._waves.wave_index == 1, "Both escorts resolve normally")
		await check_pause()
	if current_scene:
		current_scene.queue_free()
	await process_frame
	print("N01a Belt fixture failures=", failures)
	quit(int(failures > 0))


func open_fixture(name: String, field: Rect2) -> void:
	var next := (load("res://combat/%s_fixture.tscn" % name) as PackedScene).instantiate()
	next.field_rect = field
	change_scene_to_node(next)
	await scene_changed
	scene = current_scene
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	check(scene._waves.validation_errors.is_empty(), "Encounter validation: " + str(scene._waves.validation_errors))


func restart() -> void:
	scene.retry()
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	check(scene._waves.live_enemies.is_empty() and not scene._waves.belt.tethers.any(func(s): return s.resolved) and not scene._waves.belt.releases.any(func(s): return s.resolved), "Retry resets all authored special events")


func step_frames(count: int) -> void:
	for i in count:
		scene._physics_process(STEP)


func kill(id: StringName) -> void:
	var enemy = scene._waves.belt_member(id)
	check(enemy != null, "Actual enemy present " + String(id))
	if enemy != null:
		scene._range.hit_target(enemy.position + Vector2.DOWN * 30, enemy.position, 100, null, true)


func lethal_next_step(id: StringName) -> void:
	var enemy = scene._waves.belt_member(id)
	check(enemy != null, "Actual release source present")
	if enemy != null:
		scene._range.hit_target(enemy.position + Vector2.DOWN * 30, enemy.position, enemy.health - 1, null, true)
		scene._cannon.pulses.append(Shot.new(enemy.position + Vector2.DOWN * 8, Vector2.UP))


func capture(label: String) -> void:
	if "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		scene.queue_redraw()
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("user://n01a-%s.png" % label) == OK, "Capture " + label)


func check_pause() -> void:
	restart()
	step_frames(60)
	var before: float = scene.run.elapsed_time
	scene.set_physics_process(true)
	paused = true
	for i in 6:
		await physics_frame
	check(scene.run.elapsed_time == before, "Pause freezes authored clock")
	paused = false
	scene.set_physics_process(false)
	restart()


func verify_invalid_tether() -> void:
	var invalid = scene.encounter.duplicate_deep(Resource.DEEP_DUPLICATE_ALL)
	invalid.waves[0].tethers[0].anchor_id = &"missing"
	check(not CatalogCheck.new(invalid, scene.field_rect).errors.is_empty(), "Reject absent anchor")
	invalid = scene.encounter.duplicate_deep(Resource.DEEP_DUPLICATE_ALL)
	invalid.waves[0].tethers[0].escape_x = 360
	check(not CatalogCheck.new(invalid, scene.field_rect).errors.is_empty(), "Reject escape inside sweep")


func verify_invalid_barge() -> void:
	var invalid = scene.encounter.duplicate_deep(Resource.DEEP_DUPLICATE_ALL)
	invalid.waves[0].escort_releases[1].release_at = 1.5
	check(not CatalogCheck.new(invalid, scene.field_rect).errors.is_empty(), "Reject reversed release order")
