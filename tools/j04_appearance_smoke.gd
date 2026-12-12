extends "hangar_smoke.gd"

const Fittings := preload("res://art/vanguard/fittings.gd")
const OLD := {"exhaust": "bell", "livery": "roundel"}
const BRIGHT := {"exhaust": "bell", "livery": "roundel", "lights": "escort", "trail": "ion"}


func verify() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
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
