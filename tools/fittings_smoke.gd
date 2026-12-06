extends SceneTree

const Sortie = preload("res://combat/sortie.gd")
const State = preload("res://combat/run_state.gd")
var failures := 0


func _initialize() -> void:
	verify.call_deferred()


func check(ok: bool, description: String) -> void:
	if not ok:
		printerr(description)
		failures += 1


func inspect_fit(fittings: Node2D, gear: Dictionary, tier: int) -> Array:
	var textures := []
	for slot in ["primary", "secondary", "utility"]:
		var part: Sprite2D = fittings.get_node(slot.capitalize())
		var stem: String = gear[slot]
		if slot == "primary":
			stem += "_t%d" % tier
		var suffix: String = {"primary": "_muzzle", "secondary": "_launch", "utility": "_signature"}[slot]
		var cue: Sprite2D = part.get_node("Cue")
		check(part.texture.resource_path.ends_with("/parts/" + stem + ".svg"), stem)
		check(cue.texture.resource_path.ends_with("/effects/" + stem + suffix + ".svg"), stem + suffix)
		textures.append([part.texture, cue.texture, part.position, part.scale])
	return textures


func verify() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	store.save_path = "user://fittings-%d.save" % OS.get_process_id()
	store.profile = store.fresh_profile()
	store.profile.owned_modules.append_array(store.RECOVERIES)
	for i in range(4):
		change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
		await scene_changed
		current_scene.find_child("CombatRun", true, false).pressed.emit()
		await scene_changed
		current_scene.find_child("Hangar", true, false).pressed.emit()
		await scene_changed
		var gear := {}
		for slot in store.SLOT_MODULES:
			var ids: Array = store.SLOT_MODULES[slot]
			gear[slot] = ids[i % ids.size()]
			var choice: CheckBox = current_scene.find_child(gear[slot], true, false)
			choice.button_pressed = true
			choice.pressed.emit()
		var previews := []
		var selector: OptionButton = current_scene.get_node("Content/Preview/Tier")
		for index in range(3):
			selector.select(index)
			selector.item_selected.emit(index)
			previews.append(inspect_fit(current_scene.get_node("Content/Preview/Frame/Fittings"), gear, index + 1))
		current_scene.get_node("Content/Launch").pressed.emit()
		await scene_changed
		var sortie := current_scene as Sortie
		sortie.set_physics_process(false)
		for tier in range(1, 4):
			if tier > 1:
				sortie._range._add_pickup(State.Pickup.WEAPON, sortie._ship.position)
				sortie._physics_process(0.016)
			check(inspect_fit(sortie._fittings, gear, tier) == previews[tier - 1], "Preview/sortie tier %d" % tier)
		for tier in [2, 1, 1]:
			sortie.run.advance(State.INVULNERABILITY_SECONDS)
			sortie._bolts.append(Sortie.HostileBolt.new(sortie._ship.position, Vector2.DOWN, 3, false))
			sortie._physics_process(0.016)
			inspect_fit(sortie._fittings, gear, tier)
		sortie._retry_button.pressed.emit()
		check(sortie.run.lives == State.STARTING_LIVES, "Retry")
		inspect_fit(sortie._fittings, gear, 1)
	quit(int(failures != 0))
