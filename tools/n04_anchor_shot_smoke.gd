extends "n03_breaker_rig_smoke.gd"

const Anchor := preload("res://combat/anchor_line.gd")
const Sectors := preload("res://profile/sector_catalog.gd")
const Fittings := preload("res://art/vanguard/fittings.gd")
const Frigate := preload("res://combat/veil_frigate.gd")


func verify() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	store.save_path = "user://n04-anchor-%d.save" % OS.get_process_id()
	var seed: Dictionary = store.fresh_profile()
	seed.sector_records = {"orbital_defense": {"best_score": 321}, "dead_colony": {"best_score": 456}}
	seed.settings = {"Music": 0, "Effects": 0, "Warning Signals": 0}
	check(store.save_profile(seed) == OK, "First original records")
	check(not root.get_node("LaunchContext").available(Sectors.BELT.id), "N04 route remains internal")
	check(not store.has_livery(seed, store.BELT_LIVERY) and not store.available_appearance(seed, store.STANDARD_STYLE, {"livery": store.BELT_LIVERY}).has("livery"), "Unbanked livery cannot be fitted")
	check(store.pending_liveries(Sectors.BELT.id, "") == [store.BELT_LIVERY], "First clear livery pending")
	await hangar(false)
	await bank_run(Fields.CLASSIC, true)
	check(store.load_profile() == OK and "anchor_shot" in store.profile.owned_modules and store.has_livery(store.profile, store.BELT_LIVERY), "Atomic cold reopen ownership")
	var original_best: int = store.route_best(Sectors.BELT.id, "Classic")
	await bank_run(Fields.WIDE, false)
	check(store.load_profile() == OK and store.profile.owned_modules.count("anchor_shot") == 1 and store.route_best(Sectors.BELT.id, "Classic") == original_best and store.route_best(Sectors.BELT.id, "Wide") >= 0, "Independent bests and single durable reward")
	check(store.profile.sector_records.orbital_defense.best_score == 321 and store.profile.sector_records.dead_colony.best_score == 456 and not store.campaign_complete(), "Original progression untouched")
	var no_reward: Dictionary[StringName, String] = {}
	check(store.bank_victory(Sectors.BELT.id, no_reward, 0) == OK and store.route_best(Sectors.BELT.id, "Classic") == original_best, "Lower replay cannot overwrite best")
	await hangar(true)
	check(store.load_profile() == OK and store.resolved_equipment(store.profile).secondary == "anchor_shot" and store.profile.appearance_choices.livery == store.BELT_LIVERY, "Owned Anchor Shot and livery persist")
	fittings(store.resolved_equipment(store.profile))
	geometry()
	for field in [Fields.CLASSIC, Fields.WIDE]:
		await open_test(Sectors.ORBITAL.id, field, Sectors.ORBITAL.encounter, true)
		await crossing()
		await open_test(Sectors.CRIMSON.id, field, boss_only(Sectors.CRIMSON.encounter), true)
		await moving_boss()
	if current_scene:
		current_scene.queue_free()
	await process_frame
	print("N04 Anchor Shot and banking failures=", failures)
	quit(int(failures > 0))


func hangar(owned: bool) -> void:
	var store := root.get_node("LocalProfile")
	change_scene_to_file("res://profile/hangar.tscn")
	await scene_changed
	var panel := current_scene
	var inspect: OptionButton = panel.compare_selectors.secondary
	inspect.item_selected.emit(inspect.item_count - 1)
	check("Anchor Shot" in panel.get_node("Content/Comparison").text and "Derelict Belt" in panel.get_node("Content/Comparison").text, "Real Hangar inspect and unlock hint")
	if owned:
		var button := panel.find_child("anchor_shot", true, false) as CheckBox
		check(button != null, "Owned equipment option")
		button.button_pressed = true
		button.pressed.emit()
	else:
		check(panel.find_child("anchor_shot", true, false) == null and store.profile.equipment.secondary == "missile_burst", "Locked inspect never equips")
	panel.get_node("Content/View").toggled.emit(true)
	for i in Fittings.OPTIONS.livery.size():
		if panel.preview_choices.get("livery", "") == store.BELT_LIVERY:
			break
		panel.selectors.livery.pressed.emit()
	var apply: Button = panel.get_node("Content/Appearance/Equip")
	check(panel.preview_choices.get("livery", "") == store.BELT_LIVERY and apply.disabled != owned, "Actual Belt livery lock or Apply")
	if owned:
		apply.pressed.emit()
	else:
		check("Derelict Belt" in panel.get_node("Content/Appearance/Hint").text, "Correct livery unlock hint")


func fittings(gear: Dictionary) -> void:
	var model := preload("res://art/vanguard/fittings.tscn").instantiate()
	root.add_child(model)
	for style in Fittings.STYLES:
		for tier in [1, 2, 3]:
			model.fit(style, gear, tier, {"livery": "belt_salvager"})
			check(model._style == style and model.get_node("Secondary").texture.resource_path.ends_with("/%s/parts/anchor_shot.svg" % style), "Fitted launcher " + style)
			check(model.get_node("Secondary/Cue").texture.resource_path.ends_with("/%s/effects/anchor_shot_launch.svg" % style), "Fitted cue " + style)
			check(model.get_node("Livery").texture.resource_path.ends_with("/%s/livery/belt_salvager.svg" % style), "First-clear livery " + style)
	model.free()


func geometry() -> void:
	var line := Anchor.new(Vector2.ZERO, Vector2.UP, 0)
	var center := (line.a + line.b) / 2
	var p := center + Vector2.UP * 30
	var q := center + Vector2.DOWN * 30
	check(line.entry_fraction(p, q, 8, 0.1, 0.2) < 0, "No hit during arming")
	check(line.entry_fraction(p, q, 8, 0.4, 0.5) > 0, "Continuous crossing enters line")
	check(line.entry_fraction(center, center, 8, 0.3, 0.4) < 0, "Already-overlapping stationary body not hit")
	check(line.entry_fraction(p, q, 8, 2.5, 2.6) < 0, "No hit after expiry")
	var end := line.a
	check(line.entry_fraction(end + Vector2(-40, -40), end + Vector2(40, 40), 8, 0.4, 0.5) >= 0, "Rounded endpoint crossing")


func boss_only(source: CombatEncounter) -> CombatEncounter:
	var copy := source.duplicate_deep(Resource.DEEP_DUPLICATE_ALL) as CombatEncounter
	copy.waves = [copy.waves.back()]
	return copy


func open_test(id: String, field: Rect2, source: CombatEncounter, fixture: bool) -> void:
	var next := (load("res://combat/sortie.tscn") as PackedScene).instantiate()
	for child in next.get_children():
		if child is AudioStreamPlayer:
			child.stream = null
	next.sector_id = id
	next.encounter = source
	next.field_rect = field
	next.fixture_results = fixture
	if id == Sectors.BELT.id:
		next.internal_backdrop = preload("res://art/derelict_belt/belt.svg")
	change_scene_to_node(next)
	await scene_changed
	scene = current_scene
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	check(scene._waves.validation_errors.is_empty(), "Real scene encounter validation")


func launch_anchor() -> void:
	var press := InputEventAction.new()
	press.action = &"secondary_fire"
	press.pressed = true
	scene._unhandled_input(press)
	# Held event cannot spend again.
	scene._unhandled_input(press)
	var release := InputEventAction.new()
	release.action = &"secondary_fire"
	release.pressed = false
	scene._unhandled_input(release)


func crossing() -> void:
	check(scene._secondary == "anchor_shot" and scene.run.missile_charges == 2, "Actual equipped slot and charge capacity")
	for tick in 270:
		control(360, false, false)
	var left = scene._waves.belt_member(&"first_left")
	var right = scene._waves.belt_member(&"first_right")
	check(left != null and right != null, "Two actual moving earlier-sector targets")
	var before: int = scene.run.score
	launch_anchor()
	check(scene.run.missile_charges == 1 and scene._anchors.size() == 1 and scene.run.score == before, "Spend one, no immediate damage or repeat hold")
	await anchor_capture("arming")
	for tick in 19:
		control(360, false, false)
	check(scene._anchors.size() == 1 and scene.run.score == before, "Arms with no automatic damage")
	await anchor_capture("ready")
	for tick in 156:
		control(360, false, false)
		if scene._anchors.is_empty():
			break
	check(scene._anchors.is_empty() and scene._waves.belt_member(&"first_left") == null and scene._waves.belt_member(&"first_right") != null and scene.run.score == before + 100, "First actual crossing consumes line, second remains")
	for tick in 100:
		control(72, false, false)
	launch_anchor()
	check(scene.run.missile_charges == 0 and scene._anchors.size() == 1, "Second charge spent")
	for tick in 150:
		control(72, false, false)
	check(scene._anchors.is_empty() and scene.run.missile_charges == 0 and scene.run.score == before + 100, "Unused line expires, no refund")
	launch_anchor()
	check(scene._anchors.is_empty() and scene.run.missile_charges == 0, "No zero-charge launch")
	scene.retry()
	check(scene._anchors.is_empty() and scene.run.missile_charges == 2, "Retry resets transient line and ordinary charges")
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)


func moving_boss() -> void:
	for tick in 600:
		control(450, false, true)
		var rig := scene._terminal as Frigate
		if rig != null and rig.phase == Frigate.Phase.OPEN and rig.elapsed > 0.35:
			break
	var boss := scene._terminal as Frigate
	check(boss != null and boss.phase == Frigate.Phase.OPEN, "Actual moving exposed boss")
	var before: Array = boss.hp.duplicate()
	launch_anchor()
	check(boss.hp == before and scene._anchors.size() == 1, "Boss not hit at deployment")
	for tick in 145:
		control(450, false, true)
		if scene._anchors.is_empty():
			break
	print("N04 moving boss ", scene.field_name(), " hp before=",before," after=",boss.hp)
	check(boss.hp[0] + boss.hp[1] == before[0] + before[1] - Anchor.DAMAGE and scene._anchors.is_empty(), "One eligible moving boss part crosses line")


func bank_run(field: Rect2, fail_first: bool) -> void:
	await open_test(Sectors.BELT.id, field, boss_only(Belt), false)
	var store := root.get_node("LocalProfile")
	for tick in 2000:
		var boss := scene._terminal as Rig
		if boss != null and boss.outcome == Terminal.Outcome.OFFER:
			break
		var aim := 180.0
		var fire := false
		if boss != null:
			aim = 360 if boss.phase == Rig.Phase.OPEN else boss.sweep.escape_x
			fire = boss.phase == Rig.Phase.OPEN
		control(aim, fire, false)
	Input.action_release("primary_fire")
	var rig := scene._terminal as Rig
	check(rig != null and rig.outcome == Terminal.Outcome.OFFER and rig.hp[1] > 0, "Actual preserved winch offer")
	var path: String = store.save_path
	var original: Dictionary = store.profile.duplicate(true)
	if fail_first:
		store.save_path += "/missing"
	rig.confirm_salvage(Rig.Part.WINCH)
	if fail_first:
		check(not scene._victory_saved and scene.get_node("%SaveRetry").visible and store.profile == original and "Pending livery" in scene._final_score.text, "Failed write does not publish module, livery, or best")
		store.save_path = path
		scene.get_node("%SaveRetry").pressed.emit()
	check(scene._victory_saved and scene._final_score.text.contains("Derelict Belt") and store.profile.owned_modules.count("anchor_shot") == 1 and store.has_livery(store.profile, store.BELT_LIVERY), "Normal bank transaction publishes reward and route best")
	check(not scene.get_node("%NextSector").visible and not root.get_node("LaunchContext").available(Sectors.BELT.id), "Internal optional mission cannot unlock next campaign or public launch")
	check(("Unlocked livery" in scene._final_score.text) == fail_first, "First-clear livery awarded once")
	check(("Already owned" in scene._final_score.text) != fail_first, "Recovered module is not duplicated on replay")


func anchor_capture(cue: String) -> void:
	if "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		scene.queue_redraw()
		await RenderingServer.frame_post_draw
		var name := "n04-%s-%s.png" % [cue, scene.field_name().to_lower()]
		check(root.get_texture().get_image().save_png("user://" + name) == OK, "Actual gameplay capture " + name)
