extends "hangar_smoke.gd"

const GUN := "warden_plasma_cannon"
const RACK := "warden_missile_rack"
const STYLES := ["saffron_guard", "crimson_comet"]


func verify() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	var path := "user://k04-styles.save"
	store.save_path = path
	if "--reopen" in OS.get_cmdline_user_args():
		check(store.load_profile() == OK, "Reopen victory save")
		for style in STYLES:
			check(style in store.profile.owned_styles, "Durable ownership " + style)
		quit(int(failed))
		return
	for trial in 5:
		var candidate: Dictionary = store.fresh_profile()
		candidate.owned_modules.append_array([GUN, RACK])
		candidate.sector_records["orbital_defense"] = {"best_score": 123}
		candidate.equipment.primary = GUN if trial != 2 else "pulse_cannon"
		candidate.equipment.secondary = RACK if trial != 1 else "missile_burst"
		check(store.save_profile(candidate) == OK and store.load_profile() == OK, "Seed prior score and weapons")
		check(store.profile.owned_styles.count(STYLES[0]) + store.profile.owned_styles.count(STYLES[1]) == 0, "No historical proof from score or inventory")
		root.get_node("LaunchContext").sector_id = "orbital_defense"
		await open_hangar()
		click(current_scene.get_node("Content/View"))
		await process_frame
		var panel := current_scene.get_node("Content/Appearance")
		var styles: ItemList = panel.get_node("Styles")
		for style in STYLES:
			click_at(styles.get_global_transform() * styles.get_item_rect(store.STYLES.find(style)).get_center())
			check(current_scene.preview_style == style and panel.get_node("Equip").disabled and panel.get_node("Hint").text.contains("original Orbital Defense"), "Locked preview " + style)
		if trial == 0:
			root.get_node("LaunchContext").launch_remix("orbital_defense_remix")
		else:
			click(current_scene.get_node("Content/Launch"))
		await scene_changed
		var sortie := current_scene as Sortie
		sortie.set_physics_process(false)
		sortie._ship.set_physics_process(false)
		if trial == 3:
			sortie.run.try_take_hit()
			sortie.run.lives = sortie.run.STARTING_LIVES
		# Advance to the encounter's real terminal, then resolve its core and salvage.
		sortie._waves.wave_index = sortie.encounter.waves.size() - 1
		sortie.run.advance(3.0)
		sortie._physics_process(0.016)
		var boss := sortie._terminal
		if not boss:
			check(false, "Missing route terminal")
			quit(1)
			return
		boss.hp[0] = 0
		sortie._physics_process(0.016)
		store.profile.equipment = store.STARTERS.duplicate()
		if trial == 4:
			store.save_path = path + "/unwritable"
		(boss.results.get_child(1) as Button).pressed.emit()
		if trial == 4:
			check(sortie.get_node("%SaveRetry").visible and STYLES[0] not in store.profile.owned_styles and STYLES[1] not in store.profile.owned_styles, "Neither style published on failure")
			store.save_path = path
			click(sortie.get_node("%SaveRetry"))
		check(sortie._victory_saved and store.load_profile() == OK, "Bank and reload trial %d" % trial)
		check((STYLES[0] in store.profile.owned_styles) == (trial in [1, 2, 4]), "Actual loss and original route trial %d" % trial)
		check((STYLES[1] in store.profile.owned_styles) == (trial in [3, 4]), "Launch pair and original route trial %d" % trial)
	await open_hangar()
	click(current_scene.get_node("Content/View"))
	await process_frame
	var panel := current_scene.get_node("Content/Appearance")
	var styles: ItemList = panel.get_node("Styles")
	for style in STYLES:
		click_at(styles.get_global_transform() * styles.get_item_rect(store.STYLES.find(style)).get_center())
		check(store.profile.equipped_style != style, "Preview before Apply")
		click(panel.get_node("Equip"))
		click(panel.get_node("Presets/Save"))
		check(store.profile.preset_slots[0].style == style, "Save owned style preset")
		click_at(styles.get_global_transform() * styles.get_item_rect(0).get_center())
		click(panel.get_node("Presets/Preview"))
		check(current_scene.preview_style == style, "Recall owned style preset")
	current_scene.queue_free()
	await process_frame
	await create_timer(0.5).timeout
	quit(int(failed))
