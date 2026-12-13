extends "access_smoke.gd"

const Cannon := preload("res://shared/pulse_cannon.gd")
const Rules := preload("res://ui/preference_rules.gd")
const STEP := 1.0 / 60.0


func verify() -> void:
	root.size = Vector2i(540, 720)
	var store := root.get_node("LocalProfile")
	var ctx := root.get_node("LaunchContext")
	var access := root.get_node("Access")
	store.save_path = "user://m05b-fire.save"
	if "--reopen" in OS.get_cmdline_user_args():
		check(store.load_profile() == OK and store.profile.settings.get("Primary fire mode") == "Toggle", "Cold Toggle persisted")
		access.apply()
		ctx.launch("orbital_defense")
		await scene_changed
		check(current_scene._cannon.toggle_mode_enabled() and not current_scene._cannon.fire_held(), "Cold launch starts off")
		quit(int(failures > 0))
		return
	var profile: Dictionary = store.fresh_profile()
	profile.sector_records["orbital_defense"] = {"best_score": 100}
	profile.settings = {"Reduced flash": true, "Music": 0, "primary_fire": {"key": KEY_V, "mouse": MOUSE_BUTTON_XBUTTON1}}
	check(store.save_profile(profile) == OK, "Save remapped starter")
	check(Rules.effective({"Primary fire mode": "bogus"}, "Primary fire mode") == "Hold", "Malformed mode defaults to Hold")
	access.apply()
	change_scene_to_file(ctx.TITLE)
	await scene_changed
	await process_frame
	ctx.sector_id = "dead_colony"
	ctx.choose_field("dead_colony", "Wide")
	ctx.launch("dead_colony")
	await scene_changed
	var scene := current_scene
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	var fired := [0]
	scene._cannon.fired.connect(func(): fired[0] += 1)
	check(not scene._cannon.toggle_mode_enabled(), "Migrated default Hold")
	key_event(KEY_V, true)
	step(scene, 30)
	check(fired[0] > 0, "Hold actual remapped keyboard press")
	key_event(KEY_V, false)
	var count: int = fired[0]
	step(scene, 30)
	check(fired[0] == count, "Hold release stops fire")
	mouse_event(MOUSE_BUTTON_XBUTTON1, true)
	step(scene, 30)
	check(fired[0] > count, "Hold actual remapped mouse press")
	mouse_event(MOUSE_BUTTON_XBUTTON1, false)
	# Toggle settings from the public paused menu, including failed writes.
	key(KEY_ESCAPE)
	await process_frame
	check(paused, "Paused sortie")
	activate("Settings", true)
	await process_frame
	activate("Controls", true)
	await process_frame
	var mode := scene.find_child("PrimaryFireMode", true, false) as OptionButton
	check(mode != null and mode.selected == 0, "Controls hold default visible")
	var path: String = store.save_path
	store.save_path += "/missing"
	mode.select(1)
	mode.item_selected.emit(1)
	check(mode.selected == 0 and not store.profile.settings.has("Primary fire mode"), "Failed mode save rolls back")
	store.save_path = path
	mode.select(1)
	mode.item_selected.emit(1)
	check(store.profile.settings.get("Primary fire mode") == "Toggle", "Toggle saved")
	key(KEY_ESCAPE)
	await process_frame
	activate("Resume", true)
	await process_frame
	check(not paused and scene._cannon.toggle_mode_enabled() and not scene._cannon.fire_held(), "Resume starts Toggle off")
	# Quick down/up between frames must latch and release alone must not stop.
	count = fired[0]
	key(KEY_V)
	step(scene, 30)
	check(scene._cannon.fire_held() and fired[0] > count, "Quick keyboard tap starts sustained fire")
	key(KEY_V)
	count = fired[0]
	step(scene, 30)
	check(not scene._cannon.fire_held() and fired[0] == count, "Second fresh press stops fire")
	# Press one binding, then overlap the other, including auto-repeat.
	key_event(KEY_V, true)
	key_event(KEY_V, true, true)
	mouse_event(MOUSE_BUTTON_XBUTTON1, true)
	check(scene._cannon.fire_held(), "Echo and overlapping binding are one gesture")
	key_event(KEY_V, false)
	step(scene, 1)
	check(scene._cannon.fire_held(), "Other held binding does not toggle")
	mouse_event(MOUSE_BUTTON_XBUTTON1, false)
	check(scene._cannon.fire_held(), "Release leaves latch on")
	mouse_event(MOUSE_BUTTON_XBUTTON1, true)
	mouse_event(MOUSE_BUTTON_XBUTTON1, false)
	check(not scene._cannon.fire_held(), "Fresh mouse tap stops")
	# Pause while held, apply actual settings, and Resume while still held.
	key_event(KEY_V, true)
	step(scene, 1)
	check(scene._cannon.fire_held(), "Before pause live toggle")
	key(KEY_ESCAPE)
	await process_frame
	check(paused and not scene._cannon.fire_held(), "Pause clears toggle")
	activate("Settings", false)
	await process_frame
	activate("Controls", false)
	await process_frame
	mode = scene.find_child("PrimaryFireMode", true, false)
	mode.item_selected.emit(1) # applies same mode, rebuilding InputMap
	key(KEY_ESCAPE)
	await process_frame
	activate("Resume", false)
	await process_frame
	check(not scene._cannon.fire_held(), "Settings rebuild while key physically held cannot resume fire")
	key_event(KEY_V, true, true)
	step(scene, 5)
	check(not scene._cannon.fire_held(), "Held echo after resume ignored")
	key_event(KEY_V, false)
	key(KEY_V)
	check(scene._cannon.fire_held(), "Fresh release/repress starts")
	root.focus_exited.emit()
	await process_frame
	check(paused and not scene._cannon.fire_held(), "Focus loss clears latch")
	root.focus_entered.emit()
	activate("Resume", true)
	await process_frame
	check(not scene._cannon.fire_held(), "Focus return waits for fresh")
	# The same shared input guard also protects keyboard confirm on defeat.
	var settings: Dictionary = store.profile.settings.duplicate(true)
	settings.primary_fire = {"key": KEY_ENTER, "mouse": MOUSE_BUTTON_LEFT}
	check(access.save(settings), "Remap primary to shared confirm")
	scene._refresh_fire_mode()
	key_event(KEY_ENTER, true)
	check(scene._cannon.fire_held(), "Shared key fires during active play")
	for remaining in [2, 1, 0]:
		scene.run.invulnerability_remaining = 0
		check(scene.run.try_take_hit() and scene.run.lives == remaining, "Accepted defeat hits")
	await process_frame
	check(scene.get_node("%RetryButton").has_focus() and not scene._cannon.fire_held(), "Results clear Toggle")
	key_event(KEY_ENTER, true, true)
	key_event(KEY_ENTER, false)
	await process_frame
	check(scene._defeat_menu.visible, "Held confirm cannot Retry")
	key(KEY_ENTER)
	await process_frame
	scene.set_physics_process(false)
	check(scene.run.lives == 3 and not scene._defeat_menu.visible and not scene._cannon.fire_held() and scene._cannon.pulses.is_empty() and scene.field_name() == "Wide", "Fresh Retry preserves field and no leaked fire")
	key(KEY_ENTER)
	step(scene, 1)
	check(scene._cannon.fire_held(), "Fresh post-Retry press arms")
	# Shared left click: a held combat press across defeat cannot start a
	# new run; a new click on the real focused button is consumed by GUI.
	mouse_event(MOUSE_BUTTON_LEFT, true)
	for remaining in [2, 1, 0]:
		scene.run.invulnerability_remaining = 0
		scene.run.try_take_hit()
	await process_frame
	mouse_event(MOUSE_BUTTON_LEFT, false)
	await process_frame
	check(scene._defeat_menu.visible and not scene._cannon.fire_held(), "Held mouse release cannot Retry")
	mouse(scene.get_node("%RetryButton").get_global_rect().get_center())
	await process_frame
	check(scene.run.lives == 3 and not scene._cannon.fire_held() and scene._cannon.pulses.is_empty(), "Fresh mouse Retry does not arm Toggle")
	# Unrelated secondary/shield continue their existing input paths.
	var charges: int = scene.run.missile_charges
	key(KEY_X)
	check(scene.run.missile_charges == charges - 1, "Secondary unaffected")
	key_event(KEY_SHIFT, true)
	scene._physics_process(STEP)
	check(scene._shield.mode() != 0, "Shield unaffected")
	key_event(KEY_SHIFT, false)
	key(KEY_ESCAPE)
	await process_frame
	activate("Leave sortie for sector select", true)
	await scene_changed
	await process_frame
	check(store.load_profile() == OK and store.profile.settings.get("Primary fire mode") == "Toggle", "Cold preference load")
	access.apply()
	ctx.launch("dead_colony")
	await scene_changed
	scene = current_scene
	check(scene._cannon.toggle_mode_enabled() and not scene._cannon.fire_held(), "New launch off")
	# Reset Controls only; preserve accessibility.
	key(KEY_ESCAPE)
	await process_frame
	activate("Settings", true)
	await process_frame
	activate("Controls", true)
	await process_frame
	activate("Restore default bindings", true)
	await process_frame
	check(not store.profile.settings.has("Primary fire mode") and not store.profile.settings.has("primary_fire") and store.profile.settings.get("Reduced flash") == true, "Controls reset only fire preference and mappings")
	key(KEY_ESCAPE)
	await process_frame
	activate("Resume", true)
	await process_frame
	check(not scene._cannon.toggle_mode_enabled() and not scene._cannon.fire_held(), "Restored Hold live")
	await verify_beam_and_offer(store, ctx, access)
	await verify_drill(store, access)
	print("M05b Hold/Toggle real keyboard, mouse, remap, pause/focus/Retry, failures=", failures)
	quit(int(failures > 0))


func verify_beam_and_offer(store: Node, ctx: Node, access: Node) -> void:
	var profile: Dictionary = store.profile.duplicate(true)
	profile.owned_modules.append("threadbeam")
	profile.equipment.primary = "threadbeam"
	profile.settings["Primary fire mode"] = "Toggle"
	check(store.save_profile(profile) == OK, "Save equipped beam Toggle")
	access.apply()
	ctx.launch("orbital_defense")
	await scene_changed
	var scene := current_scene
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	while scene._waves.live_enemies.is_empty():
		scene._physics_process(STEP)
	var target = scene._waves.live_enemies.front()
	target.health = 100
	var muzzle: Transform2D = scene._muzzle.global_transform
	target.position = muzzle.origin + Vector2.UP * 96
	key(KEY_SPACE)
	for i in 36:
		scene._advance_beam(STEP, muzzle, scene.field_rect)
	check(scene._beam_visible and is_equal_approx(scene._beam_time, 0.6) and target.health < 100, "Threadbeam ramp survives physical release")
	key(KEY_SPACE)
	check(not scene._beam_visible and scene._beam_time == 0, "Toggle off resets beam immediately")
	key(KEY_SPACE)
	scene._advance_beam(STEP, muzzle, scene.field_rect)
	check(is_equal_approx(scene._beam_time, STEP), "FreshToggle starts cold")
	# Use the actual terminal transition/offer, not a GUI-only fake.
	scene._waves.live_enemies.clear()
	scene._waves.wave_index = scene.encounter.waves.size() - 1
	scene._waves._begin_wave()
	scene.run.advance(scene.TERMINAL_WARNING_SECONDS)
	scene._physics_process(STEP)
	var boss = scene._terminal
	check(boss != null, "Actual authored terminal")
	if boss == null:
		return
	boss.hp[0] = 0
	scene._physics_process(STEP)
	check(boss.outcome == boss.Outcome.OFFER and not scene._cannon.fire_held() and not scene._beam_visible, "Terminal offer clears Toggle and beam")
	boss.confirm_salvage(boss.survivors.front())
	check(scene._victory_saved and not scene._cannon.fire_held(), "Victory clears Toggle")
	scene.retry()
	check(not scene._cannon.fire_held() and scene._visual_gear.primary == "threadbeam", "Victory Retry keeps gear but stops fire")


func verify_drill(store: Node, access: Node) -> void:
	change_scene_to_file("res://prototype/arena.tscn")
	await scene_changed
	var drill := current_scene.get_node("PracticeRange")
	var controls := current_scene.get_node("DrillControls")
	key(KEY_SPACE)
	check(drill._cannon.fire_held(), "Movement drill uses same Toggle setting")
	controls._pause_trial()
	check(paused and not drill._cannon.fire_held(), "Drill pause clears toggle")
	controls._resume_trial()
	check(not paused and not drill._cannon.fire_held(), "Drill resume requires fresh")
	key(KEY_SPACE)
	check(drill._cannon.fire_held(), "Fresh drill press")
	controls._restart_trial()
	check(not drill._cannon.fire_held(), "Drill restart clears toggle")


func step(scene: Node, count: int) -> void:
	for i in count:
		scene._physics_process(STEP)


func mouse_event(index: int, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = index
	event.position = Vector2(360, 800)
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()
