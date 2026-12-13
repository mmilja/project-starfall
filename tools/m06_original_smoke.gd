extends "campaign_smoke.gd"

func _verify() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	var ctx := root.get_node("LaunchContext")
	var args := OS.get_cmdline_user_args()
	var requested: String = args[0] if not args.is_empty() else ""
	for field in ["Classic", "Wide"]:
		for mouse in [false, true]:
			store.save_path = "user://m06-original-%s-%s.save" % [field, mouse]
			var profile: Dictionary = store.fresh_profile()
			# Earlier banked clears seed prerequisites, not the current sortie.
			for id in ORDER:
				profile.sector_records[id] = {"best_score": 100}
			profile.settings["Music"] = 0
			_check(store.save_profile(profile) == OK, "Isolated starter profile")
			root.get_node("Access").apply()
			for index in ORDER.size():
				var id: String = ORDER[index]
				if not requested.is_empty() and id != requested:
					continue
				ctx.sector_id = id
				_check(ctx.choose_field(id, field), "Public verified field " + id)
				change_scene_to_file(ctx.SELECTOR)
				await scene_changed
				await _launch(id, store)
				_check(_combat.field_name() == field and _combat._waves.validation_errors.is_empty(), "Layout " + id)
				verify_rail_reach(_combat, mouse)
				_combat.retry()
				var lives := []
				_combat.run.lives_changed.connect(func(left: int): lives.append([_combat.run.elapsed_time, _combat._waves.wave_index, left]))
				await fly_actual(index, mouse)
				print("M06 original ", id, " field=", field, " mouse=", mouse, " lives=", _combat.run.lives, " time=", _combat.run.elapsed_time, " losses=", lives, " score=", _combat.run.score)
				_check(_combat._victory_saved and store.route_best(id, field) >= _combat.run.score and (_combat._ship.used_mouse if mouse else _combat._ship.used_keyboard), "Public starter victory and input " + id + " " + field)
				if not _failures.is_empty():
					for failure in _failures:
						printerr(failure)
					quit(1)
					return
				_check(store.profile.equipment == store.STARTERS, "Starter remains fitted")
				_check(store.load_profile() == OK, "Durable field record")
		if requested.is_empty() or requested == "final_armada":
			matched_relay.clear()
			for priority: StringName in [&"outer_signal", &"beacon_bastion"]:
				ctx.sector_id = "final_armada"
				_check(ctx.choose_field("final_armada", field), "Original finale field")
				change_scene_to_file(ctx.SELECTOR)
				await scene_changed
				await _launch("final_armada", store)
				await _fly_sector(5, priority)
				_check(_combat._victory_saved and store.campaign_complete(), "Actual original ending after matched " + String(priority))
				print("M06 original matched finale field=", field, " priority=", priority, " entry=", matched_relay)
	for failure in _failures:
		printerr(failure)
	print("M06 original coverage complete ", requested)
	quit(int(not _failures.is_empty()))


func fly_actual(index: int, mouse: bool) -> void:
	if index == 0:
		await _play_opening(mouse, false)
		await _play_warden(mouse, Boss.Part.SHIELD if mouse else -1)
		return
	_combat.set_physics_process(false)
	_combat._ship.set_physics_process(false)
	match index:
		1:
			_fly_colony(false, mouse, _combat.field_rect.end.x - 72.0 if mouse else _combat.field_rect.position.x + 72.0)
			if _combat._terminal != null and _combat._terminal.outcome == _combat._terminal.Outcome.OFFER:
				_combat._terminal.confirm_salvage(2)
		2:
			var pilot := Crimson.new()
			await pilot.fly(_combat, mouse, false, false)
			await pilot.check_frigate(_combat, mouse, false, not mouse, true)
			_check(pilot.failures == 0, "Crimson flight")
			pilot.free()
		3:
			var pilot := Hive.new()
			await pilot.pilot(_combat, true, mouse, false)
			await pilot.fly_regent(_combat, 0, mouse, false)
			_check(pilot.failures == 0, "Hive flight")
			pilot.free()
		4:
			var pilot := Horizon.new()
			await pilot.flight(_combat, mouse)
			_check(pilot.failures == 0, "Horizon flight")
			pilot.free()
		5:
			var pilot := Armada.new()
			await pilot.flight(_combat, mouse, false)
			for tick in 180:
				if _combat._terminal != null:
					break
				_combat._physics_process(pilot.STEP)
			var boss = _combat._terminal
			if boss == null:
				_check(false, "Armada boss reached")
				pilot.free()
				return
			var core_lane := pilot.firing_x(_combat._ship, boss.target_center(0))
			for tick in 6500:
				var aim := core_lane if boss.exposed(0) else 360.0
				pilot.steer(_combat._ship, aim, mouse)
				if boss.exposed(0) and absf(_combat._ship.position.x - aim) < 6:
					Input.action_press("primary_fire")
				else:
					Input.action_release("primary_fire")
				_combat._physics_process(pilot.STEP)
				if boss.core_destroyed():
					break
			Input.action_release("primary_fire")
			Input.action_release("steer_left")
			Input.action_release("steer_right")
			_check(pilot.failures == 0 and boss.core_destroyed(), "Original Armada flight")
			pilot.free()


func verify_rail_reach(scene: Node, mouse: bool) -> void:
	_check(preload("m06_rail_probe.gd").verify(scene, mouse), "Actual starter rail escape margin")
