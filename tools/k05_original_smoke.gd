extends "campaign_smoke.gd"


func _verify() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	var chain := "--l04-chain" in OS.get_cmdline_user_args()
	store.save_path = "user://i02-remix-test.save" if chain else "user://k05-original.save"
	var empty: Dictionary[StringName, String] = {}
	if chain:
		_check(store.load_profile() == OK and store.profile.completed_objectives.size() == 6 and store.profile.remix_records.size() == 6, "Cold open all six actual objectives")
		_check(store.profile.sector_records.size() == 6 and store.resolved_equipment(store.profile) == store.STARTERS, "Older campaign and starter gear")
	else:
		store.profile = store.fresh_profile()
		for original: String in ORDER.slice(0, 5):
			_check(store.bank_victory(original, empty, 100) == OK, "Bank prerequisite")
	var before: Dictionary = store.profile.duplicate(true)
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
	if chain:
		_check(store.load_profile() == OK and store.profile.remix_records == before.remix_records, "Earlier remix bests preserved after original replay")
		for id in before.sector_records:
			var actual: int = store.profile.sector_records[id].best_score
			_check(actual >= before.sector_records[id].best_score if id == "final_armada" else actual == before.sector_records[id].best_score, "Original best preserved " + id)
		_check(store.profile.completed_objectives == before.completed_objectives and store.profile.preset_slots == before.preset_slots, "All objectives and presets durable")
		_check(store.has_livery(store.profile, "mastery_triad") and store.has_livery(store.profile, "mastery_sixfold"), "Both actual threshold liveries available")
	for failure in _failures:
		printerr(failure)
	await _finish_progression()
