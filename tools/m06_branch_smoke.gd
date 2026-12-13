extends "access_smoke.gd"

const J := preload("j02_remix_smoke.gd")
const K := preload("k02_remix_smoke.gd")
const Objectives := preload("res://combat/objective_rules.gd")

func verify() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	var ctx := root.get_node("LaunchContext")
	store.save_path = "user://m06-branches.save"
	var profile: Dictionary = store.fresh_profile()
	for id in store.catalog.sectors:
		if not store.catalog.is_remix(id):
			profile.sector_records[id] = {"best_score": 100}
	check(store.save_profile(profile) == OK, "Isolated starters")
	for field in ["Classic", "Wide"]:
		for id in ["event_horizon_remix", "orbital_defense_remix", "final_armada_remix"]:
			var rule: Dictionary = Objectives.BY_ROUTE[id]
			for mouse in [false, true]:
				var matched := {}
				for branch in ([0, 1, 2] if not mouse and id != "event_horizon_remix" else [0, 1]):
					ctx.sector_id = id
					check(ctx.choose_field(id, field), "Public field")
					change_scene_to_file(ctx.SELECTOR)
					await scene_changed
					check(ctx.select_objective(id, rule.id), "Select actual mastery")
					ctx.launch(id)
					await scene_changed
					var scene := current_scene
					check(scene.field_name() == field and scene._waves.validation_errors.is_empty(), "Actual requested field")
					if id == "event_horizon_remix":
						var pilot := J.new()
						var evidence := await pilot.fly(scene, mouse, branch == 1, false)
						check(pilot.failures == 0 and not evidence.is_empty(), "Real curve and rail responses")
						pilot.free()
						if branch == 0:
							matched = evidence.entry
						else:
							check(evidence.entry == matched, "Matched curve entry")
						check(scene.completed_objective() == (rule.id if branch == 1 else ""), "Actual designated reflection only")
						var boss = scene._terminal
						if boss != null and boss.outcome == boss.Outcome.OFFER:
							boss.confirm_salvage(1)
						print("M06 paired ", id, " field=", field, " mouse=", mouse, " branch=", branch, " ", evidence)
					else:
						var pilot := K.new()
						var evidence := await pilot.fly(scene, mouse, 2 if branch == 1 else 0, id == "final_armada_remix", branch == 2)
						check(pilot.failures == 0 and not evidence.is_empty(), "Real formation branches")
						pilot.free()
						if branch == 0:
							matched = evidence
						else:
							check(evidence == matched, "Matched formation entry")
						print("M06 paired ", id, " field=", field, " mouse=", mouse, " branch=", branch, " ", evidence)
					check(scene._victory_saved and scene.run.lives > 0, "Both real branches banked")
					if failures:
						quit(1)
						return
	print("M06 matched branches complete")
	quit(int(failures > 0))
