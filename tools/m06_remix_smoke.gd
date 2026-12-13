extends "access_smoke.gd"

const I := preload("remix_smoke.gd")
const J := preload("j02_remix_smoke.gd")
const K := preload("k02_remix_smoke.gd")
const Objectives := preload("res://combat/objective_rules.gd")
const ROUTES := ["crimson_nebula_remix", "the_hive_remix", "dead_colony_remix", "event_horizon_remix", "orbital_defense_remix", "final_armada_remix"]


func verify() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	var ctx := root.get_node("LaunchContext")
	var args := OS.get_cmdline_user_args()
	var requested: String = args[0] if not args.is_empty() else ""
	for field in ["Classic", "Wide"]:
		store.save_path = "user://m06-remix-%s.save" % field
		var profile: Dictionary = store.fresh_profile()
		for id in store.catalog.sectors:
			if not store.catalog.is_remix(id):
				profile.sector_records[id] = {"best_score": 123456}
		profile.settings["Music"] = 0
		profile.settings["primary_fire"] = {"key": KEY_V}
		check(store.save_profile(profile) == OK, "Seed previous original records only")
		root.get_node("Access").apply()
		for id in ROUTES:
			if not requested.is_empty() and requested != id:
				continue
			var rule: Dictionary = Objectives.BY_ROUTE[id]
			for mouse in [false, true]:
				ctx.sector_id = id
				check(ctx.choose_field(id, field), "Public verified field")
				change_scene_to_file(ctx.SELECTOR)
				await scene_changed
				check(ctx.select_objective(id, rule.id), "Actual objective choice")
				ctx.launch(id)
				await scene_changed
				var scene := current_scene
				verify_rail_reach(scene, mouse)
				scene.retry()
				scene.set_physics_process(false)
				scene._ship.set_physics_process(false)
				check(scene.field_name() == field and scene._waves.validation_errors.is_empty() and scene._visual_gear == store.STARTERS, "Starter public layout")
				match id:
					"crimson_nebula_remix", "the_hive_remix":
						var pilot := I.new()
						await pilot.fly_route(scene, mouse)
						if id == "crimson_nebula_remix":
							await pilot.check_frigate(scene, mouse, false, false, true)
						else:
							await pilot.fly_regent(scene, 0, mouse, false)
						check(pilot.failures == 0, "Phase I matched flight")
						pilot.free()
						check(scene.completed_objective() == ("" if mouse else rule.id), "Actual Phase I goal/missed outcome")
					"dead_colony_remix", "event_horizon_remix":
						var pilot := J.new()
						var dc: bool = id == "dead_colony_remix"
						var alternate: bool = (not mouse) if not dc else mouse
						var evidence := await pilot.fly(scene, mouse, alternate, dc)
						check(pilot.failures == 0 and not evidence.is_empty(), "Phase J actual paired response")
						pilot.free()
						check(scene.completed_objective() == (rule.id if not mouse else ""), "Actual Phase J goal/missed outcome")
						var boss = scene._terminal
						if boss != null and boss.outcome == boss.Outcome.OFFER:
							boss.confirm_salvage(2 if dc else 1)
					_:
						var pilot := K.new()
						var final: bool = id == "final_armada_remix"
						var trial := 2 if final else (2 if mouse else 0)
						var evidence := await pilot.fly(scene, mouse, trial, final, false)
						check(pilot.failures == 0 and not evidence.is_empty(), "Phase K actual formation")
						pilot.free()
						check(scene.completed_objective() == (rule.id if final or not mouse else ""), "Actual Phase K goal/missed outcome")
				print("M06 remix ", id, " field=", field, " mouse=", mouse, " lives=", scene.run.lives, " goal=", scene.completed_objective(), " score=", scene.run.score)
				check(scene._victory_saved and store.route_best(id, field) >= scene.run.score and rule.id in store.profile.completed_objectives, "Banked actual mastery and field victory")
				check(scene._ship.used_mouse if mouse else scene._ship.used_keyboard, "Actual selected input")
				if failures:
					quit(1)
					return
		check(store.load_profile() == OK, "Cold reopen banked field profile")
		if requested.is_empty():
			check(store.profile.completed_objectives.size() == 6 and store.profile.remix_records.size() == 6 and store.has_livery(store.profile, "mastery_sixfold"), "All six actual objectives on same profile")
	print("M06 remix coverage complete ", requested)
	quit(int(failures > 0))


func verify_rail_reach(scene: Node, mouse: bool) -> void:
	check(preload("m06_rail_probe.gd").verify(scene, mouse), "Actual starter rail escape margin")
