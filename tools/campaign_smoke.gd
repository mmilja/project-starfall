extends "combat_opening_waves_smoke.gd"

const Crimson = preload("crimson_nebula_smoke.gd")
const Hive = preload("hive_smoke.gd")
const Horizon = preload("event_horizon_smoke.gd")
const Armada = preload("final_armada_smoke.gd")
const ORDER := ["orbital_defense", "dead_colony", "crimson_nebula", "the_hive", "event_horizon", "final_armada"]
const CARRIERS := ["plasma_spreader", "engine_accelerator", "reflection_lens", "rail_capacitor"]


var matched_relay := []


func _returning_module(sector: String) -> String:
	return "reflection_lens" if sector in ["orbital_defense", "the_hive"] else "engine_accelerator"


func _fit_for_replay(sector: String, store: Node) -> void:
	var module := _returning_module(sector)
	if store.profile.equipment.utility == module:
		return
	current_scene.find_child("Hangar", true, false).pressed.emit()
	await scene_changed
	current_scene.find_child(module, true, false).pressed.emit()
	current_scene.get_node("Content/Back").pressed.emit()
	await scene_changed


func _verify() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	var context := root.get_node("LaunchContext")
	if "--l03-colony" in OS.get_cmdline_user_args():
		await _verify_colony_handoff(store, context)
		return
	var older := "--older" in OS.get_cmdline_user_args()
	var returning := "--returning" in OS.get_cmdline_user_args()
	var replay := "--replay" in OS.get_cmdline_user_args()
	store.save_path = "user://g06-%s.save" % ("older" if older else "starter")
	if older and not replay:
		var old: Dictionary = store.fresh_profile()
		for i in 4:
			old.sector_records[ORDER[i]] = {"best_score": 120001 + i}
		old.owned_styles.append("carbon_circuit")
		old.equipped_style = "carbon_circuit"
		old.owned_modules.append("reflection_lens")
		old.equipment.utility = "reflection_lens"
		_check(store.save_profile(old) == OK, "Write pre-Horizon profile")
	_check(store.load_profile() == OK, "Read route profile")
	if older:
		_check("ceramic_patrol" in store.profile.owned_styles and "heatbloom_titanium" in store.profile.owned_styles, "Backfilled clear styles")
		for i in 4:
			_check(store.profile.sector_records[ORDER[i]].best_score == 120001 + i, "Independent old best " + ORDER[i])
	elif not replay and not returning:
		_check(store.profile == store.fresh_profile(), "Start with empty campaign")
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	current_scene.find_child("CombatRun", true, false).pressed.emit()
	await scene_changed
	if returning:
		_check(store.campaign_complete(), "Replay the banked starter profile")
	if replay:
		_check(store.campaign_complete() and store.profile.owned_styles.count("glacier_stencil") == 1, "Relaunched ending")
		await _launch(ORDER[0], store)
	else:
		for i in range(4 if older else 0, ORDER.size()):
			if i > (4 if older else 0):
				_check(context.sector_id == ORDER[i], "Next sector selected in order")
			if returning:
				await _fit_for_replay(ORDER[i], store)
			await _launch(ORDER[i], store)
			var before: Dictionary = store.profile.duplicate(true)
			var path: String = store.save_path
			if older and i == 5:
				store.save_path += "/missing"
			var losses := []
			_combat.run.lives_changed.connect(func(left: int): losses.append([_combat.run.elapsed_time, _combat._waves.wave_index, left]))
			await _fly_sector(i)
			print("H01 ", ORDER[i], " fit=", _combat._visual_gear.utility, " active_s=", snappedf(_combat.run.elapsed_time, 0.01), " losses=", losses, " score=", _combat.run.score, " recoveries=", _combat.run.pending_unlocks.keys())
			if older and i == 5:
				_check(store.profile == before and not store.campaign_complete() and _combat.get_node("%SaveRetry").visible, "Ending remains pending")
				store.save_path = path
				_check(store.load_profile() == OK and store.profile == before, "Failed save preserved disk")
				context.sector_id = "orbital_defense"
				_combat.get_node("%SaveRetry").pressed.emit()
				_check(_combat.sector_id == "final_armada" and _combat._terminal.outcome == _combat._terminal.Outcome.VICTORY, "Retry retains the victorious sortie")
			_check(_combat._victory_saved and store.load_profile() == OK, "Saved " + ORDER[i])
			_check(store.profile.sector_records.get(ORDER[i], {}).get("best_score") == maxi(before.sector_records.get(ORDER[i], {}).get("best_score", 0), _combat.run.score), "Sector score " + ORDER[i])
			for id in before.sector_records:
				_check(id == ORDER[i] or store.profile.sector_records[id] == before.sector_records[id], "Preserved " + id)
			if not older:
				var expected: Array = store.STARTERS.values() + CARRIERS.slice(0, 3 if i == 0 and not returning else 4)
				_check(store.profile.owned_modules == expected, "Only banked carrier recoveries in " + ORDER[i])
			if "--i05" in OS.get_cmdline_user_args() and i in [2, 3]:
				_combat.get_node("%SectorSelect").pressed.emit()
				await scene_changed
				current_scene.options.get_node("ChooseRemix").pressed.emit()
				_check(not current_scene.options.get_node("LaunchSortie").disabled, "Fresh bank opens remix")
				current_scene.options.get_node("LaunchSortie").pressed.emit()
				await scene_changed
				_check(current_scene.sector_id == ORDER[i] + "_remix", "Fresh public remix launch")
				change_scene_to_file(context.SELECTOR)
				await scene_changed
				current_scene.find_child(ORDER[i + 1].to_pascal_case(), true, false).pressed.emit()
				continue
			if i < 5:
				_combat.get_node("%NextSector").pressed.emit()
				await scene_changed
			else:
				_check(store.campaign_complete() and "Campaign complete" in _combat.get_node("%ResultTitle").text, "Ending published")
				_combat.get_node("%SectorSelect").pressed.emit()
				await scene_changed
				if returning:
					await _fit_for_replay(ORDER[0], store)
				await _launch(ORDER[0], store)
	for message in _failures:
		printerr(message)
	print("G06 older=", older, " replay=", replay, " records=", store.profile.sector_records)
	await _finish_progression()


func _verify_colony_handoff(store: Node, context: Node) -> void:
	store.save_path = "user://l03-colony-%d.save" % OS.get_process_id()
	for trial in range(3):
		var value: Dictionary = store.fresh_profile()
		value.sector_records["orbital_defense"] = {"best_score": 100}
		if trial > 0:
			value.owned_modules.append("engine_accelerator")
		if trial == 2:
			value.equipment.utility = "engine_accelerator"
		_check(store.save_profile(value) == OK, "Save isolated Colony profile")
		context.sector_id = "orbital_defense"
		change_scene_to_file(context.TITLE)
		await scene_changed
		current_scene.find_child("CombatRun", true, false).pressed.emit()
		await scene_changed
		current_scene.find_child("DeadColony", true, false).pressed.emit()
		var briefing: String = current_scene.options.get_node("Briefing").text
		_check("marked gap" in briefing and "take a shot at the Rook" in briefing, "All builds get the starter rail answer")
		_check(("Engine Accelerator" in briefing) == (trial > 0), "Accelerator note follows ownership")
		if trial > 0:
			var state := "fitted" if trial == 2 else "available in Hangar"
			_check(state in briefing and "optional utility" in briefing and "25% faster steering" in briefing and "avoid the rail" in briefing, "Optional utility text describes " + state)
		current_scene.options.get_node("Hangar").pressed.emit()
		await scene_changed
		current_scene.get_node("Content/Back").pressed.emit()
		await scene_changed
		_check(current_scene.options.get_node("Briefing").text == briefing, "Hangar returns to the same briefing")
		_check(not current_scene.options.get_node("LaunchSortie").disabled and not context.available("crimson_nebula"), "Only the original prerequisite gates launch")
		current_scene.options.get_node("LaunchSortie").pressed.emit()
		await scene_changed
		_combat = current_scene as Sortie
		_check(_combat._visual_gear == value.equipment, "Public launch keeps saved utility")
		_fly_colony(true)
		_check(_combat._victory_saved and context.available("crimson_nebula"), "Colony victory opens Crimson with saved utility")
		_check(not "induction_coil" in store.profile.owned_modules, "Crimson unlock does not need coil salvage")
		_combat.get_node("%NextSector").pressed.emit()
		await scene_changed
		_check(context.sector_id == "crimson_nebula" and current_scene.selector, "Continue opens Crimson briefing")
		print("L03 Colony completed with utility state ", trial)
	quit(int(not _failures.is_empty()))


func _launch(id: String, store: Node) -> void:
	var ctx := root.get_node("LaunchContext")
	if ctx.sector_id != id:
		current_scene.find_child(id.to_pascal_case(), true, false).pressed.emit()
	if "--i05" in OS.get_cmdline_user_args() and id in ["crimson_nebula", "the_hive"]:
		current_scene.options.get_node("ChooseRemix").pressed.emit()
		_check(current_scene.options.get_node("LaunchSortie").disabled == not store.profile.sector_records.has(id), "Original clear gates public remix")
		current_scene.options.get_node("ChooseOriginal").pressed.emit()
	current_scene.find_child("LaunchSortie", true, false).pressed.emit()
	await scene_changed
	_combat = current_scene as Sortie
	_check(ctx.sector_id == id and _combat.sector_id == id and not _combat.fixture_results, "Public launch " + id)
	_check(_combat._visual_gear == store.profile.equipment and _combat._launch_style == store.profile.equipped_style, "Persisted launch fittings")
	if "--older" in OS.get_cmdline_user_args():
		_check(_combat._visual_gear.utility == "reflection_lens" and _combat._launch_style == "carbon_circuit", "Retained older fitting and style")
	elif "--returning" in OS.get_cmdline_user_args():
		_check(_combat._visual_gear.utility == _returning_module(id), "Recovered module fitted")
	else:
		_check(_combat._visual_gear == store.STARTERS, "Starter equipment")


func _fly_sector(index: int, first_target: StringName = &"") -> void:
	if index == 0:
		await _play_opening(true, false)
		await _play_warden(true, -1)
		return
	_combat.set_physics_process(false)
	_combat._ship.set_physics_process(false)
	match index:
		1:
			_fly_colony(true)
		2:
			var pilot := Crimson.new()
			await pilot.fly(_combat, true, false, false)
			await pilot.check_frigate(_combat, true, false, true, true)
			_check(pilot.failures == 0, "Crimson flight")
			pilot.free()
		3:
			var pilot := Hive.new()
			await pilot.pilot(_combat, true, false, false)
			await pilot.fly_regent(_combat, 2, false, false)
			_check(pilot.failures == 0, "Hive flight")
			pilot.free()
		4:
			var pilot := Horizon.new()
			await pilot.flight(_combat, true)
			_check(pilot.failures == 0, "Horizon flight")
			pilot.free()
		5:
			var pilot := Armada.new()
			if first_target.is_empty():
				await pilot.flight(_combat, "--mixed" not in OS.get_cmdline_user_args(), false)
			else:
				var entry := await pilot.flight(_combat, false, false, first_target)
				if matched_relay.is_empty():
					matched_relay = entry
				else:
					_check(entry == matched_relay, "Matched original Relay Wall entries")
			for tick in 180:
				if _combat._terminal != null:
					break
				_combat._physics_process(pilot.STEP)
			var boss = _combat._terminal
			var core_lane := pilot.firing_x(_combat._ship, boss.target_center(0))
			for tick in 6500:
				var aim := core_lane if boss.exposed(0) else 360.0
				pilot.steer(_combat._ship, aim, true)
				if boss.exposed(0) and absf(_combat._ship.position.x - aim) < 6:
					Input.action_press("primary_fire")
				else:
					Input.action_release("primary_fire")
				_combat._physics_process(pilot.STEP)
				if boss.core_destroyed():
					break
			Input.action_release("primary_fire")
			_check(pilot.failures == 0 and boss.core_destroyed(), "Armada flight")
			pilot.free()
