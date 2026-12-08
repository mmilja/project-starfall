extends "hangar_smoke.gd"

const Fittings := preload("res://art/vanguard/fittings.gd")
const CHOICES := {"wingtips": "fork", "exhaust": "bell", "livery": "roundel"}


func verify() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	store.save_path = "user://i04-synthetic.save"
	if "--missing-art" in OS.get_cmdline_user_args():
		check(store.save_profile(store.fresh_profile()) == OK, "Seed missing art pilot")
		await open_hangar()
		click(current_scene.get_node("Content/View"))
		await process_frame
		click(current_scene.selectors.livery)
		click(current_scene.selectors.exhaust)
		check(current_scene.preview_choices == {"livery": "patrol_bars"} and current_scene.get_node("Content/Status").text.contains("Stock exhaust"), "Missing bell falls back alone")
		click(current_scene.selectors.exhaust)
		check(current_scene.preview_choices.get("exhaust") == "slot", "Next compatible shroud remains reachable")
		quit(int(failed))
		return
	if "--reopen" in OS.get_cmdline_user_args():
		check(store.load_profile() == OK, "Cold reopen")
		check(store.profile.preset_slots[0].name == "Beta" and store.profile.preset_slots[1] == null, "Named and empty slots retained")
		check(store.profile.settings.get("Music") == 37 and store.profile.sector_records.orbital_defense.best_score == 42, "Preferences and record survive")
		quit(int(failed))
		return
	var candidate: Dictionary = store.fresh_profile()
	candidate.owned_modules.append_array(["warden_shield_core", "warden_missile_rack", "reflection_lens"])
	candidate.equipment.utility = "reflection_lens"
	candidate.settings.Music = 37
	check(store.save_profile(candidate) == OK, "Seed synthetic pilot")
	var rewards: Dictionary[StringName, String] = {&"warden_plasma_cannon": "Warden Plasma Cannon"}
	check("eclipse_wing" not in store.victory_styles("orbital_defense", candidate.equipment), "Incomplete Warden set")
	for probe in [["orbital_defense", candidate.equipment, false], ["orbital_defense", store.STARTERS, true], ["dead_colony", candidate.equipment, true]]:
		check("prism_veil" not in store.victory_styles(probe[0], probe[1], probe[2]), "Prism negative condition")
	var path: String = store.save_path
	store.save_path += "/unwritable"
	check(store.bank_victory("orbital_defense", rewards, 42, candidate.equipment, true) != OK and store.profile == candidate, "Failed victory publishes nothing")
	store.save_path = path
	check(store.bank_victory("orbital_defense", rewards, 42, candidate.equipment, true) == OK, "Retry victory")
	check("eclipse_wing" in store.profile.owned_styles and "prism_veil" in store.profile.owned_styles, "Two banked unlocks")
	candidate = store.profile.duplicate(true)
	candidate.owned_styles.erase("eclipse_wing")
	candidate.owned_styles.erase("prism_veil")
	check(store.save_profile(candidate) == OK and store.load_profile() == OK, "Reopen prior ownership")
	check("eclipse_wing" in store.profile.owned_styles and "prism_veil" not in store.profile.owned_styles, "Only ownership reconstructed")
	check(store.bank_victory("orbital_defense", rewards, 42, candidate.equipment, true) == OK, "Bank Prism again")

	for style: String in ["eclipse_wing", "prism_veil"]:
		await open_hangar()
		click(current_scene.get_node("Content/View"))
		await process_frame
		var panel := current_scene.get_node("Content/Appearance")
		var styles: ItemList = panel.get_node("Styles")
		click_at(styles.get_global_transform() * styles.get_item_rect(store.STYLES.find(style)).get_center())
		for slot: String in CHOICES:
			var button: Button = current_scene.selectors[slot]
			for step in range(Fittings.OPTIONS[slot].size() + 1):
				if current_scene.preview_choices.get(slot) == CHOICES[slot]:
					break
				if slot == "exhaust":
					click(button)
				else:
					button.grab_focus()
					key(KEY_SPACE)
		click(panel.get_node("Equip"))
		check(store.profile.equipped_style == style and store.profile.appearance_choices == CHOICES, "Applied fitted hull " + style)
		var fit := current_scene.get_node("Content/Preview/Frame/Fittings")
		for slot: String in CHOICES:
			check(fit.get_node(slot.capitalize()).texture != null, "Visible " + slot)
		var name_field: LineEdit = panel.get_node("Presets/Name")
		click(name_field)
		name_field.select_all()
		type_name("Alpha" if style == "eclipse_wing" else "Beta")
		var save: Button = panel.get_node("Presets/Save")
		if style == "prism_veil":
			var before: Dictionary = store.profile.duplicate(true)
			store.save_path = path + "/unwritable"
			save.grab_focus()
			key(KEY_SPACE)
			check(store.profile == before, "Failed overwrite preserves saved slot")
			store.save_path = path
			name_field.text = "Beta"
			key(KEY_SPACE)
		else:
			click(save)
		if store.profile.preset_slots[0] == null:
			check(false, "Preset save from visible control")
			quit(1)
			return
		check(store.profile.preset_slots[0].style == style, "Save current and explicit overwrite")
		var expected: Dictionary = store.profile.preset_slots[0].duplicate(true)
		styles.grab_focus()
		key(KEY_HOME)
		click(panel.get_node("Cancel"))
		check(current_scene.preview_style == style and store.profile.preset_slots[0] == expected, "Cancel preserves preset")
		panel.get_node("Presets/Preview").grab_focus()
		key(KEY_SPACE)
		var frame_data := {}
		for tier in range(1, 4):
			current_scene.get_node("Content/Preview/Tier").select(tier - 1)
			current_scene._preview(tier - 1)
			frame_data[tier] = signature(fit)
			await capture("%s-hangar-t%d" % [style, tier])
		await process_frame
		click(current_scene.get_node("Content/Launch"))
		await scene_changed
		var sortie := current_scene as Sortie
		sortie.set_physics_process(false)
		sortie._ship.set_physics_process(false)
		for tier in range(1, 4):
			if tier > 1:
				sortie.run.collect_pickup(sortie.run.Pickup.WEAPON)
				sortie._physics_process(0.016)
			check(signature(sortie._fittings) == frame_data[tier], "Identical Hangar and sortie tier %d" % tier)
			for reduced in [false, true]:
				store.profile.settings["Reduced flash"] = reduced
				store.profile.settings["Reduced shake"] = reduced
				sortie._show_damage_feedback()
				await capture("%s-sortie-t%d-%s" % [style, tier, "reduced" if reduced else "full"])
		sortie._shield.set_held(true)
		sortie._bolts.append(Sortie.HostileBolt.new(sortie._ship.position + Vector2.UP * 18, Vector2.DOWN, 3, true))
		sortie._physics_process(0.016)
		check(sortie._successful_reflect, "Real bolt intersection records reflect")
		var before_loss: Dictionary = store.profile.duplicate(true)
		while sortie.run.lives > 0:
			sortie.run.advance(sortie.run.INVULNERABILITY_SECONDS + 0.1)
			sortie.run.try_take_hit()
		check(sortie._defeat_menu.visible and store.profile == before_loss, "Reflecting then losing publishes nothing")
		sortie.retry()
		check(not sortie._successful_reflect, "Retry clears run-local evidence")
	await open_hangar()
	click(current_scene.get_node("Content/View"))
	candidate = store.profile.duplicate(true)
	candidate.preset_slots[0].gear.primary = "retired_cannon"
	candidate.preset_slots[0].choices.exhaust = "retired_exhaust"
	check(store.save_profile(candidate) == OK, "Seed stale references")
	await process_frame
	var presets := current_scene.get_node("Content/Appearance/Presets")
	click(presets.get_node("Preview"))
	var status: String = current_scene.get_node("Content/Status").text
	check(status.contains("Stock exhaust") and status.contains("Pulse Cannon"), "Stale substitutions shown before Apply")
	check(current_scene.preview_choices.get("wingtips") == "fork" and current_scene.preview_choices.get("exhaust") == null, "Only stale layer falls back")
	click(current_scene.get_node("Content/Appearance/Equip"))
	check(store.profile.preset_slots[0] == candidate.preset_slots[0], "Apply preserves snapshot")
	current_scene.queue_free()
	await process_frame
	var until := Time.get_ticks_msec() + 400
	while Time.get_ticks_msec() < until:
		await process_frame
	print("I04 failures: ", failed)
	quit(int(failed))


func type_name(label: String) -> void:
	for character in label:
		for pressed in [true, false]:
			var event := InputEventKey.new()
			event.keycode = character.to_upper().unicode_at(0)
			event.unicode = character.unicode_at(0)
			event.pressed = pressed
			root.push_input(event)


func signature(fit: Node) -> Array:
	var result := []
	for layer in fit.get_children():
		result.append([layer.texture, layer.transform, layer.get_index()])
	return result


func capture(label: String) -> void:
	if "--capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("user://i04-" + label + ".png") == OK, "Capture " + label)
