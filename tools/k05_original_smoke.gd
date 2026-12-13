extends "campaign_smoke.gd"


func _verify() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	store.save_path = "user://k05-original.save"
	store.profile = store.fresh_profile()
	var empty: Dictionary[StringName, String] = {}
	for original: String in ORDER.slice(0, 5):
		_check(store.bank_victory(original, empty, 100) == OK, "Bank prerequisite")
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	current_scene.options.get_node("CombatRun").pressed.emit()
	await scene_changed
	for priority: StringName in [&"outer_signal", &"beacon_bastion"]:
		await _launch("final_armada", store)
		await _fly_sector(5, priority)
		_check(_combat._victory_saved and store.campaign_complete() and "Campaign complete" in _combat.get_node("%ResultTitle").text, "Original ending after starter flight")
		_combat.get_node("%SectorSelect").pressed.emit()
		await scene_changed
	for failure in _failures:
		printerr(failure)
	await _finish_progression()
