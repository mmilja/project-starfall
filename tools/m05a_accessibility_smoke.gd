extends "access_smoke.gd"

const Rules := preload("res://ui/preference_rules.gd")
const Field := preload("res://combat/combat_field.gd")
const Sortie := preload("res://combat/sortie.gd")
const State := preload("res://combat/run_state.gd")
const STEP := 1.0 / 60.0


func verify() -> void:
	root.size = Vector2i(540, 720)
	var store := root.get_node("LocalProfile")
	var ctx := root.get_node("LaunchContext")
	var access := root.get_node("Access")
	store.save_path = "user://m05a-accessibility.save"
	var profile: Dictionary = store.fresh_profile()
	profile.sector_records["orbital_defense"] = {"best_score": 100}
	profile.settings = {"Music": 0, "Effects": 0, "Reduced flash": true, "Reduced shake": true}
	check(store.save_profile(profile) == OK, "Save migrated muted profile")
	access.apply()
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Warning Signals")), "Old muted Effects inherits muted warnings")
	change_scene_to_file(ctx.TITLE)
	await scene_changed
	await process_frame
	activate("Settings", true)
	await process_frame
	activate("Accessibility", true)
	await process_frame
	for percent in [100, 125, 150, 175]:
		var choice := current_scene.find_child("UIScale", true, false) as OptionButton
		check(choice != null, "Scale chooser available")
		choice.select([100, 125, 150, 175].find(percent))
		choice.item_selected.emit(choice.selected)
		await process_frame
		await process_frame
		check(store.profile.settings.get("UI scale") == percent, "Actual saved scale")
		check(current_scene.options.theme.default_font_size == roundi(16 * percent / 100.0), "Local menu scale")
		check(root.content_scale_size == Vector2i(720, 960), "Viewport not scaled")
		var focused := root.gui_get_focus_owner()
		await process_frame
		check(focused != null and Rect2(Vector2.ZERO, root.get_visible_rect().size).encloses(focused.get_global_rect()), "Focused scale chooser visible")
	var before: Dictionary = store.profile.duplicate(true)
	var preview := current_scene.find_child("RailPreview", true, false)
	var toggle: CheckButton
	for button in current_scene.find_children("*", "CheckButton", true, false):
		if button.text == "Preview high contrast":
			toggle = button
	check(toggle != null and preview != null, "Live sample controls")
	toggle.button_pressed = true
	check(preview.visual.get("High contrast") == true and store.profile == before, "Preview edits are not saved")
	var sample := current_scene.find_child("PreviewBrightness", true, false) as HSlider
	sample.value = 25
	check(preview.visual.get("Background Brightness") == 25 and store.profile == before, "Preview brightness isolated")
	if "--capture" in OS.get_cmdline_user_args():
		current_scene.find_child("OptionsScroll", true, false).ensure_control_visible(preview)
		await process_frame
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("user://m05a-preview.png") == OK, "Preview capture")
	for page in Rules.PAGES:
		activate(page, true)
		await process_frame
		await process_frame
		check(current_scene.settings_page == page, "Max-scale keyboard page " + page)
		var focus := root.gui_get_focus_owner()
		check(focus != null and Rect2(Vector2.ZERO, root.get_visible_rect().size).encloses(focus.get_global_rect()), "Page focus visible " + page)
	activate("Accessibility", true)
	await process_frame
	activate("High contrast", true)
	await process_frame
	activate("Warning outlines", true)
	await process_frame
	check(store.profile.settings.get("High contrast") == true and store.profile.settings.get("Warning outlines") == true, "Actual max-scale visual toggle buttons")
	root.size = Vector2i(1280, 720)
	await process_frame
	check(root.content_scale_size == Vector2i(720, 960) and current_scene.options.theme.default_font_size == 28, "Larger requested aspect preserves world and UI scale")
	root.size = Vector2i(540, 720)
	await process_frame
	key(KEY_ESCAPE)
	await process_frame
	activate("Combat run", true)
	await scene_changed
	await process_frame
	activate("Dead Colony", true)
	await process_frame
	activate("Hangar", true)
	await scene_changed
	await process_frame
	activate("Appearance", true)
	await process_frame
	activate("Back to sector select", true)
	await scene_changed
	await process_frame
	# All gameplay visual settings use the existing save/apply transaction.
	var settings: Dictionary = store.profile.settings.duplicate(true)
	settings["High contrast"] = true
	settings["Warning outlines"] = true
	settings["Background Brightness"] = 30
	settings["Background Motion"] = false
	settings["Gameplay Effects"] = "Low"
	check(access.save(settings), "Save visual settings")
	settings["Warning Signals"] = 40
	check(access.save(settings) and not AudioServer.is_bus_mute(AudioServer.get_bus_index("Warning Signals")) and AudioServer.is_bus_mute(AudioServer.get_bus_index("Effects")), "Independent warning bus")
	settings["Warning Signals"] = 0
	check(access.save(settings), "Mute warning bus independently")
	for field in ["Classic", "Wide"]:
		check(ctx.choose_field("dead_colony", field), "Field selection")
		ctx.launch("dead_colony")
		await scene_changed
		await process_frame
		var scene := current_scene as Sortie
		scene.set_physics_process(false)
		scene._ship.set_physics_process(false)
		check(scene.field_name() == field and scene.get_node("%Lives").get_theme_font_size("font_size") == 47, "175% HUD and actual field")
		check(scene._ship.modulate == Color.WHITE and scene.get_node("Backdrop/Planet").modulate.r < 0.4, "Only scenery brightness")
		check(not scene._ship.get_node("PortPlume").visible and AudioServer.is_bus_mute(AudioServer.get_bus_index("Warning Signals")), "Muted cues and decorative Low")
		# Actual pickup collection through existing range/ship overlap.
		for index in 3:
			scene._range._add_pickup(State.Pickup.WEAPON, scene._ship.position)
			scene._range.advance_pickups(STEP, scene.field_rect, scene._ship.position, scene._ship.position)
			check(scene.get_node("%PickupFact").visible, "Real pickup feedback")
		check(scene.run.primary_tier == 3 and scene.run.score == 50 and "Tier max" in scene.get_node("%PickupFact").text, "Capped tier gives actual score")
		scene.run.set_shield_energy(10)
		scene._range._add_pickup(State.Pickup.SHIELD, scene._ship.position)
		scene._range.advance_pickups(STEP, scene.field_rect, scene._ship.position, scene._ship.position)
		check("Shield +35%" == scene.get_node("%PickupFact").text, "Real shield recovery")
		scene.run.set_shield_energy(scene.run.shield_capacity)
		scene.run.collect_pickup(State.Pickup.SHIELD)
		check(scene.get_node("%PickupFact").text == "Shield already full", "Capped shield")
		scene.run.collect_pickup(State.Pickup.MISSILE)
		check(scene.get_node("%PickupFact").text == "Secondary already full", "Capped secondary")
		scene.run.record_recovery(&"plasma_spreader", "Plasma Spreader")
		await process_frame
		check(scene.get_node("%Recovery").visible and Rect2(Vector2.ZERO, root.get_visible_rect().size).encloses(scene.get_node("%Recovery").get_global_rect()), "Pending recovery visible at maximum scale")
		scene.retry()
		scene._shield.set_held(true)
		contact(scene, true)
		check(scene._contact_kind == &"Reflected" and scene.run.lives == 3, "Actual reflect fact")
		scene.run.advance(0.2)
		scene.run.set_shield_energy(1)
		contact(scene, true)
		check(scene._contact_kind == &"Absorbed" and scene.run.shield_energy == 0 and scene.run.lives == 3, "Depleting absorb reported from resolved result")
		contact(scene, false)
		check(scene._contact_kind == &"Life lost" and scene.run.lives == 2 and "Unblockable shot" in scene.get_node("%ContactFact").text, "Actual accepted damage reason")
		contact(scene, false)
		check(scene.run.lives == 2, "Invulnerability does not create second loss")
		check(scene._ship.modulate == Color.WHITE and scene.get_node("Backdrop").position == Vector2.ZERO, "Muted Reduced Flash/Shake")
		scene.retry()
		check(not scene.get_node("%ContactFact").visible and not scene.get_node("%PickupFact").visible and not scene.get_node("%ClearFact").visible, "Retry clears transient facts")
		# Render actual live rail warning, both layouts at max scale.
		scene.run.elapsed_time = 5.0
		scene._physics_process(STEP)
		check(scene._waves.current_rail() != null, "Actual warning after authored timestep")
		if "--capture" in OS.get_cmdline_user_args():
			await RenderingServer.frame_post_draw
			check(root.get_texture().get_image().save_png("user://m05a-%s.png" % field.to_lower()) == OK, "Actual rail capture")
		check(Rect2(Vector2.ZERO, root.get_visible_rect().size).encloses(scene.get_node("%Lives").get_global_rect()), "Lives readable within viewport")
		# Same authored dense approach at its real Wraith/rail warning overlap,
		# with default and low/contrast styling, no timing or spawn edits.
		for reduced in [false, true]:
			var presentation: Dictionary = settings.duplicate(true)
			presentation["High contrast"] = reduced
			presentation["Warning outlines"] = reduced
			presentation["Gameplay Effects"] = "Low" if reduced else "Standard"
			presentation["Reduced flash"] = reduced
			presentation["Reduced shake"] = reduced
			check(access.save(presentation), "Save matched presentation")
			scene.retry()
			scene._waves.wave_index = 5
			scene._waves._begin_wave()
			scene.run.elapsed_time = scene._waves._wave_started_at + 20.2
			scene._physics_process(STEP)
			var rail = scene._waves.current_rail()
			check(rail != null and not scene._waves.rail_active(rail), "Actual overlap rail warning")
			var wraith := false
			for enemy in scene._waves.live_enemies:
				if enemy.spawn.id == &"furnace_pass":
					wraith = scene._threats.sweep_warning_active(enemy)
			check(wraith, "Actual simultaneous Wraith tell")
			scene.run.collect_pickup(State.Pickup.SCORE)
			scene.run.try_take_hit(false, &"Incoming shot")
			scene._show_damage_feedback()
			if "--capture" in OS.get_cmdline_user_args():
				scene.queue_redraw()
				await RenderingServer.frame_post_draw
				var img := root.get_texture().get_image()
				check(img.save_png("user://m05a-overlap-%s-%s.png" % [field.to_lower(), "low" if reduced else "standard"]) == OK, "Dense cue capture")
		check(access.save(settings), "Restore chosen settings")
		scene.retry()
		scene.run.invulnerability_remaining = 0
		for remaining in [2, 1, 0]:
			scene.run.invulnerability_remaining = 0
			scene.run.try_take_hit(false, &"Rail")
		await process_frame
		check("Life lost: Rail" in scene._final_score.text, "Defeat explains last accepted contact")
		var retry_button := scene.get_node("%RetryButton") as Button
		check(Rect2(Vector2.ZERO, root.get_visible_rect().size).encloses(retry_button.get_global_rect()), "Retry within max-scale viewport")
		retry_button.pressed.emit()
		check(scene.run.lives == 3, "Retry restores scene")
		change_scene_to_file(ctx.SELECTOR)
		await scene_changed
		await process_frame
	await verify_hint_ui()
	check(store.load_profile() == OK and store.profile.settings.get("UI scale") == 175 and store.profile.settings.get("High contrast") == true, "Settings persisted")
	print("M05a access, preview isolation, actual contacts, pickups and retry: ", failures, " failures")
	quit(int(failures > 0))


func verify_hint_ui() -> void:
	change_scene_to_file("res://combat/flat_fixture.tscn")
	await scene_changed
	var scene := current_scene
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	var waves = scene._waves
	waves.advance(0.0)
	for enemy in waves.live_enemies.duplicate():
		waves.damage(enemy, 100)
	waves.resolve_clear()
	waves.advance(0.1)
	scene._update_clear_hint()
	check(not scene.get_node("%ClearFact").visible, "Future carrier must not be disclosed")
	waves.advance(1.71)
	waves.resolve_clear()
	scene._update_clear_hint()
	check(scene.get_node("%ClearFact").visible and "marked carrier" in scene.get_node("%ClearFact").text, "Visible last carrier HUD")
	await process_frame
	check(Rect2(Vector2.ZERO, root.get_visible_rect().size).encloses(scene.get_node("%ClearFact").get_global_rect()), "Carrier hint within max scale viewport")
	waves.damage(waves.live_enemies.front(), 100)
	waves.resolve_clear()
	scene._update_clear_hint()
	check(not scene.get_node("%ClearFact").visible, "Resolve dismisses carrier hint")
	change_scene_to_file("res://combat/mine_layer_fixture.tscn")
	await scene_changed
	scene = current_scene
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	for i in 90:
		scene._physics_process(STEP)
	waves = scene._waves
	waves.damage(waves.live_enemies.front(), 100)
	scene._update_clear_hint()
	check(scene.get_node("%ClearFact").visible and "disarm mine" in scene.get_node("%ClearFact").text, "Actual arming mine hint")
	for i in 42:
		scene._physics_process(STEP)
	check(scene.get_node("%ClearFact").visible and "avoid mine" in scene.get_node("%ClearFact").text, "Active mine hint does not tell player to shoot")
	scene.retry()
	check(not scene.get_node("%ClearFact").visible, "Retry dismisses clear hint")


func contact(scene: Sortie, shieldable: bool) -> void:
	var ship := scene._ship.position
	scene._previous_ship_position = ship
	scene._bolts.append(Sortie.HostileBolt.new(ship - Vector2(0, 40), Vector2.DOWN * 440.0, 5, shieldable))
	for index in 8:
		scene._advance_bolts(STEP, scene.field_rect, ship)
