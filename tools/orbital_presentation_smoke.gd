extends SceneTree

var failures := 0


func _initialize() -> void:
	verify.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		printerr(message)
		failures += 1


func verify() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	store.profile = store.fresh_profile()
	store.profile.owned_styles.assign(store.STYLES)
	store.profile.owned_modules.append_array(["rail_capacitor", "induction_coil"])
	store.profile.equipment.secondary = "rail_capacitor"
	store.profile.equipment.utility = "induction_coil"
	for style: String in store.STYLES:
		store.profile.equipped_style = style
		await capture_style(store, style)
	quit(int(failures != 0))


func capture_style(store: Node, style: String) -> void:
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	current_scene.find_child("CombatRun", true, false).pressed.emit()
	await scene_changed
	current_scene.find_child("LaunchSortie", true, false).pressed.emit()
	await scene_changed
	var sortie := current_scene
	sortie.set_physics_process(false)
	var ship: Node2D = sortie._ship
	check(sortie._fittings._style == style, "Sortie launches with " + style)
	var music: AudioStreamPlayer = sortie.get_node("Music")
	check(music.playing and music.bus == &"Music" and music.stream.loop, "Looped sortie music")
	sortie._launch_missiles()
	check(sortie.get_node("Launch").playing and sortie.get_node("Launch").bus == &"Effects", "Missile launch cue")
	for slot in ["primary", "secondary", "utility"]:
		var decal: Sprite2D = ship.get_node("Fittings/" + slot.capitalize())
		check(decal.texture.resource_path.get_file().get_basename() == store.profile.equipment[slot] + ("_t1" if slot == "primary" else ""), "Equipped " + slot)
	ship.set_physics_process(false)
	ship.rotation = 0.3
	check(ship.get_node("Fittings/Primary").global_position.is_equal_approx(ship.to_global(Vector2(0, -16))), "Banked primary socket")
	ship._update_pose() # Capture the actual live steering orientation after the socket check.

	# Wave nine overlaps the right-edge Wraith with the Bastion lane at 7.8 seconds.
	sortie._waves.wave_index = 8
	sortie._waves._begin_wave()
	sortie._show_wave(8, 10)
	for tick in range(1, 469):
		sortie._physics_process(1.0 / 60.0)
	var sweep_found := false
	for enemy in sortie._waves.live_enemies:
		if enemy.spawn.id == &"right_sweep":
			sweep_found = sortie._threats.sweep_warning_active(enemy)
	check(sweep_found, "Wave nine right-edge warning")
	sortie.run.try_take_hit()
	var indicator_event := InputEventAction.new()
	indicator_event.action = &"drill_hitboxes"
	indicator_event.pressed = true
	sortie._unhandled_input(indicator_event)
	for reduced in [false, true]:
		store.profile.settings["Reduced flash"] = reduced
		store.profile.settings["Reduced shake"] = reduced
		sortie._show_damage_feedback()
		check(ship.get_node("PortPlume").visible != reduced, "Engine effects preference")
		check(sortie._invulnerability_label.visible, "Damage cue remains present")
		sortie.queue_redraw()
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			var frame := root.get_texture().get_image()
			var center := Vector2i(ship.global_position)
			var ring_pixels := 0
			for y in range(-14, 15):
				for x in range(-14, 15):
					if absf(Vector2(x, y).length() - ship.CONTACT_RADIUS) <= 1:
						var color := frame.get_pixel(center.x + x, center.y + y)
						if color.r > 0.55 and color.g > 0.70 and color.b > 0.90:
							ring_pixels += 1
			check(ring_pixels >= 35, "Visible contact ring at collision radius")
			var warning_pixels := 0
			var lane_pixels := 0
			for y in range(465, 800):
				var pixel := frame.get_pixel(347, y)
				if pixel.r > 0.8 and pixel.b > 0.85 and pixel.g < 0.72:
					lane_pixels += 1
			check(lane_pixels >= 75, "Rendered dashed heavy lane in wave nine")
			for x in range(675, 720):
				for y in range(100, 850):
					var pixel := frame.get_pixel(x, y)
					if pixel.r > 0.8 and pixel.b > 0.85 and pixel.g < 0.72:
						warning_pixels += 1
			check(warning_pixels >= 60, "Rendered right-edge warning in wave nine")
			if "--capture" in OS.get_cmdline_user_args():
				var path := "user://wave-nine-%s-%s.png" % [style, "reduced" if reduced else "full"]
				check(frame.save_png(path) == OK, "Save " + path)
	if style == store.STANDARD_STYLE:
		sortie.retry()
		ship.set_physics_process(false)
		sortie._waves.wave_index = 9
		sortie._waves._begin_wave()
		for tick in 240:
			sortie._physics_process(1.0 / 60.0)
			if sortie._terminal != null:
				break
		check(sortie._terminal != null, "Warden warning reached")
		if "--capture" in OS.get_cmdline_user_args():
			await RenderingServer.frame_post_draw
			check(root.get_texture().get_image().save_png("user://warden-warning.png") == OK, "Save Warden warning")
	# Release active voices while the audio server is still processing frames.
	current_scene.queue_free()
	var deadline := Time.get_ticks_msec() + 350
	while Time.get_ticks_msec() < deadline:
		await process_frame
