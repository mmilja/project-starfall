extends "hangar_smoke.gd"

const Fittings := preload("res://art/vanguard/fittings.gd")
const OLD := {"exhaust": "bell", "livery": "roundel"}
const BRIGHT := {"exhaust": "bell", "livery": "roundel", "lights": "escort", "trail": "ion"}


func verify() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	if "--l04-chain" in OS.get_cmdline_user_args():
		await verify_l04_chain(store)
		return
	store.save_path = "user://j04-synthetic.save"
	if "--reopen" in OS.get_cmdline_user_args():
		check(store.load_profile() == OK and store.profile.preset_slots[0].choices == BRIGHT, "Durable preset")
		await open_hangar()
		click(current_scene.get_node("Content/Launch"))
		await scene_changed
		check(current_scene._fittings._choices == BRIGHT, "Relaunched combat uses saved layers")
		# Simulate interruption after rotation and before publishing the next write.
		check(DirAccess.rename_absolute(store.save_path, store.save_path + ".bak") == OK, "Rotate synthetic save")
		var partial := FileAccess.open(store.save_path + ".123.tmp", FileAccess.WRITE)
		partial.store_string("{")
		partial.close()
		check(store.load_profile() == OK and store.profile.appearance_choices == BRIGHT and store.profile.preset_slots[0].choices == BRIGHT, "Recover active and preset layers from backup")
		await finish_appearance()
		return
	var candidate: Dictionary = store.fresh_profile()
	candidate.owned_styles.assign(store.STYLES)
	candidate.owned_modules.append_array(["sweep_disc", "vector_lens"])
	candidate.equipment.secondary = "sweep_disc"
	candidate.equipment.utility = "vector_lens"
	candidate.appearance_choices = OLD.duplicate()
	candidate.preset_slots[0] = {"name": "Prior", "choices": OLD.duplicate(), "gear": candidate.equipment.duplicate(), "style": store.STANDARD_STYLE}
	check(store.save_profile(candidate) == OK, "Seed prior profile")
	await open_hangar()
	click(current_scene.get_node("Content/View"))
	await process_frame
	var panel := current_scene.get_node("Content/Appearance")
	var fit := current_scene.get_node("Content/Preview/Frame/Fittings")
	check(current_scene.preview_choices == OLD and fit.get_node("Lights").texture == null and fit.get_node("Trail").texture == null, "Old active appearance preserves shroud and livery")
	click(panel.get_node("Presets/Preview"))
	check(current_scene.preview_choices == OLD and current_scene.preview_gear == candidate.equipment, "Old preset preserves appearance and equipment")
	if "--missing-art" in OS.get_cmdline_user_args():
		click(current_scene.selectors.lights)
		click(current_scene.selectors.trail)
		check(current_scene.preview_choices == OLD, "Absent light and trail independently resolve to Stock")
		click(current_scene.selectors.trail)
		check(current_scene.preview_choices.get("trail") == "pulse", "Available trail follows missing option")
		await finish_appearance()
		return
	var styles: ItemList = panel.get_node("Styles")
	for index in store.STYLES.size():
		var style: String = store.STYLES[index]
		click_at(styles.get_global_transform() * styles.get_item_rect(index).get_center())
		for slot in ["lights", "trail"]:
			for id in Fittings.OPTIONS[slot]:
				choose(slot, id)
				check(fit.get_node(slot.capitalize()).texture.resource_path == Fittings.overlay_path(style, slot, id), "Preview %s %s" % [style, id])
		choose("lights", "escort")
		choose("trail", "ion")
		for exhaust in ["", "iris", "slot", "bell"]:
			choose("exhaust", exhaust)
			check(fit.get_node("Trail").position.y == 16.0 + Fittings.TRAIL_OFFSET_Y[exhaust], "Trail alignment " + exhaust)
		check(fit.get_node("Secondary").texture.resource_path.ends_with("/%s/parts/sweep_disc.svg" % style) and fit.get_node("Utility").texture.resource_path.ends_with("/%s/parts/vector_lens.svg" % style), "J03 fittings " + style)
		click(panel.get_node("Equip"))
		check(store.profile.equipped_style == style and store.profile.appearance_choices == BRIGHT, "Apply " + style)
	click(panel.get_node("Presets/Save"))
	check(store.profile.preset_slots[0].choices == BRIGHT, "Save brightest combination")
	click(current_scene.get_node("Content/Launch"))
	await scene_changed
	var sortie := current_scene as Sortie
	sortie.set_physics_process(false)
	sortie._ship.set_physics_process(false)
	sortie._bolts.append(Sortie.HostileBolt.new(sortie._ship.position + Vector2(-18, -30), Vector2.DOWN, 3, true))
	sortie.queue_redraw()
	var full_alpha := Vector2.ZERO
	for reduced in [false, true]:
		store.profile.settings["Reduced flash"] = reduced
		sortie._show_damage_feedback()
		var alpha := Vector2(sortie._fittings.get_node("Lights").self_modulate.a, sortie._fittings.get_node("Trail").self_modulate.a)
		if reduced:
			check(alpha.x < full_alpha.x and alpha.y < full_alpha.y, "Reduced intensity for both layers")
		else:
			full_alpha = alpha
		if "--capture" in OS.get_cmdline_user_args():
			await RenderingServer.frame_post_draw
			check(root.get_texture().get_image().save_png("user://j04-%s.png" % ("reduced" if reduced else "normal")) == OK, "Save combat capture")
	await finish_appearance()


# Run with the isolated earlier-profile objective chain, not a seeded mastery list.
func verify_l04_chain(store: Node) -> void:
	store.save_path = "user://i02-remix-test.save"
	check(store.load_profile() == OK and store.profile.completed_objectives.size() == 6 and store.profile.remix_records.size() == 6, "Cold open six actual objective completions")
	check(store.has_livery(store.profile, "mastery_triad") and store.has_livery(store.profile, "mastery_sixfold"), "Both masteries available")
	var before: Dictionary = store.profile.duplicate(true)
	var bright := {"wingtips": "fork", "exhaust": "bell", "livery": "mastery_sixfold", "lights": "escort", "trail": "ion"}
	var gear := {"primary": "threadbeam", "secondary": "sweep_disc", "utility": "vector_lens"}
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	await process_frame
	click(current_scene.find_child("CombatRun", true, false))
	await scene_changed
	await process_frame
	click(current_scene.options.get_node("FinalArmada"))
	await process_frame
	click(current_scene.options.get_node("ChooseRemix"))
	await process_frame
	click(current_scene.options.get_node("Hangar"))
	await scene_changed
	await process_frame
	if "--reopen" in OS.get_cmdline_user_args():
		check(store.profile.preset_slots[1] != null and store.profile.preset_slots[1].choices == bright and store.profile.preset_slots[1].gear == gear, "Cold reopen actual mastery preset")
		click(current_scene.get_node("Content/View"))
		await process_frame
		var slots: OptionButton = current_scene.get_node("Content/Appearance/Presets/Slot")
		slots.select(1)
		slots.item_selected.emit(1)
		click(current_scene.get_node("Content/Appearance/Presets/Preview"))
		check(current_scene.preview_choices == bright and current_scene.preview_gear == gear, "Preview cold saved mastery preset")
	else:
		var scroll: ScrollContainer = current_scene.get_node("Content/EquipmentScroll")
		for slot in gear:
			check(gear[slot] in store.profile.owned_modules, "Actual recovered module " + gear[slot])
			var button: Control = current_scene.find_child(gear[slot], true, false)
			if button == null:
				check(false, "Missing recovered equipment control")
				await finish_appearance()
				return
			scroll.ensure_control_visible(button)
			await process_frame
			click(button)
		click(current_scene.get_node("Content/View"))
		await process_frame
		for slot in bright:
			choose(slot, bright[slot])
		var panel := current_scene.get_node("Content/Appearance")
		check(current_scene.preview_choices == bright and (not panel.get_node("Equip").disabled or store.profile.appearance_choices == bright), "Earned livery and fitted layer preview")
		if not panel.get_node("Equip").disabled:
			click(panel.get_node("Equip"))
		await process_frame
		check(store.profile.appearance_choices == bright, "Apply actual earned mastery livery")
		var selector: OptionButton = panel.get_node("Presets/Slot")
		selector.select(1)
		selector.item_selected.emit(1)
		panel.get_node("Presets/Name").text = "Sixfold patrol"
		await process_frame
		click(panel.get_node("Presets/Save"))
		check(store.profile.preset_slots[1] != null and store.profile.preset_slots[1].choices == bright and store.profile.preset_slots[1].gear == gear, "Save second named mastery preset")
		check(store.profile.preset_slots[0] == before.preset_slots[0], "Prior recovered preset remains unchanged")
	click(current_scene.get_node("Content/Back"))
	await scene_changed
	await process_frame
	click(current_scene.options.get_node("LaunchWithClearPassage"))
	await scene_changed
	var sortie := current_scene as Sortie
	check(sortie.sector_id == "final_armada_remix", "Select Final Armada Remix through briefing")
	check(sortie._launch_choices == bright and sortie._visual_gear == gear, "Public launch uses earned mastery gear and look")
	check(sortie._fittings.get_node("Livery").texture.resource_path.ends_with("/mastery_sixfold.png"), "Mastery livery actual fitting")
	check(store.profile.sector_records == before.sector_records and store.profile.remix_records == before.remix_records and store.profile.completed_objectives == before.completed_objectives, "Cosmetics and preset preserve all records")
	# Use actual authored Command Screen geometry and a real curve warning.
	# Isolate this wave, without claiming a full fitted flight or a goal completion.
	sortie.set_physics_process(false)
	sortie._ship.set_physics_process(false)
	sortie._waves.live_enemies.clear()
	sortie._waves.wave_index = 2
	sortie._waves._begin_wave()
	sortie._waves.wave_changed.emit(2, sortie.encounter.waves.size())
	for tick in range(408):
		sortie._physics_process(1.0 / 60.0)
	var ids := []
	for enemy in sortie._waves.live_enemies:
		ids.append(enemy.spawn.id)
	check(sortie.run.lives > 0 and sortie._waves.wave_index == 2 and sortie._waves.warning_curve != null, "Dense authored Command Screen warning")
	check(&"command_screen_guard" in ids and &"command_screen_port" in ids and &"command_screen_starboard" in ids, "Guard and both called escorts remain")
	print("L04 authored visual fixture: ", ids, " wave age=", sortie.run.elapsed_time - sortie._waves._wave_started_at, " lives=", sortie.run.lives)
	if "--capture" in OS.get_cmdline_user_args():
		# No simulation advancement between normal and reduced captures.
		sortie.queue_redraw()
		var full_alpha := Vector2.ZERO
		for reduced in [false, true]:
			store.profile.settings["Reduced flash"] = reduced
			sortie._show_damage_feedback()
			var alpha := Vector2(sortie._fittings.get_node("Lights").self_modulate.a, sortie._fittings.get_node("Trail").self_modulate.a)
			check(alpha.x < full_alpha.x and alpha.y < full_alpha.y if reduced else alpha.x > 0 and alpha.y > 0, "Reduced decorative intensity")
			if not reduced:
				full_alpha = alpha
			await RenderingServer.frame_post_draw
			check(root.get_texture().get_image().save_png("user://l04-mastery-%s.png" % ("reduced" if reduced else "normal")) == OK, "Save exact-build mastery capture")
	await finish_appearance()


func choose(slot: String, id: String) -> void:
	for step in Fittings.OPTIONS[slot].size() + 1:
		if current_scene.preview_choices.get(slot, "") == id:
			return
		click(current_scene.selectors[slot])
	check(current_scene.preview_choices.get(slot, "") == id, "Select " + slot + " " + id)


func finish_appearance() -> void:
	current_scene.queue_free()
	await process_frame
	var until := Time.get_ticks_msec() + 400
	while Time.get_ticks_msec() < until:
		await process_frame
	quit(int(failed))
