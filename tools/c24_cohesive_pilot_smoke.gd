extends SceneTree

const BRIEFING := "res://ui/c24_cohesive_briefing.tscn"
const PRACTICE := "res://ui/c14_practice_briefing.tscn"
const Fixture := preload("res://combat/c24_cohesive_fixture.tscn")
const Sortie := preload("res://combat/sortie.gd")
const Terminal := preload("res://combat/terminal_encounter.gd")
const Sentinel := preload("res://combat/foundry_sentinel.gd")
const State := preload("res://combat/run_state.gd")
const Field := preload("res://combat/combat_field.gd")
const Store := preload("res://profile/local_profile.gd")
const STEP := 1.0 / 60.0
const PATH := "user://c16-probe/c24.save"
var failures := 0


func _initialize() -> void:
	go.call_deferred()


func expect(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr(message)


func button(node: Node, title: String) -> Button:
	for child in node.find_children("*", "Button", true, false):
		if child.text == title:
			return child
	return null


func stop_motion(scene: Sortie) -> void:
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)


func practice_path() -> void:
	change_scene_to_file(BRIEFING)
	await scene_changed
	var prompt := button(current_scene, "Optional flight practice")
	expect(prompt != null and button(current_scene, "Launch Core pilot").has_focus(), "Actual briefing focused launch and optional practice")
	if prompt == null:
		return
	prompt.pressed.emit()
	await scene_changed
	expect(current_scene.scene_file_path == PRACTICE, "Opens existing no-bank teaching briefing")
	var skip := button(current_scene, "Skip practice")
	if skip == null:
		expect(false, "Optional actual teaching can skip")
		return
	skip.pressed.emit()
	await scene_changed
	expect(current_scene.scene_file_path == BRIEFING, "Skip returns to Core selection, not an automatic launch")


func from_briefing(module: String, local_store: Node = null) -> Sortie:
	var briefing := (load(BRIEFING) as PackedScene).instantiate()
	if local_store != null:
		briefing.configure_cohesive_probe(local_store)
	change_scene_to_node(briefing)
	await scene_changed
	var choices: OptionButton = briefing.options.get_node("CorePrimaryLoaner")
	expect(choices.item_count == 6, "All six actual eligible primary paths selectable")
	for i in choices.item_count:
		if choices.get_item_metadata(i) == module:
			choices.select(i)
			choices.item_selected.emit(i)
			break
	button(briefing, "Launch Core pilot").pressed.emit()
	await scene_changed
	var scene := current_scene as Sortie
	stop_motion(scene)
	return scene


func shot_case(scene: Sortie, module: String) -> void:
	expect(scene.is_core_cohesive_pilot() and scene.field_rect == Field.CLASSIC and scene.run.uses_core_rules()
		and scene.run.primary_tier_cap == 10 and scene.run.primary_tier == 3 and scene.run.passive_shields == 0
		and scene.internal_attempt_seed().launch.gear.primary == module
		and scene._secondary == "missile_burst" and scene._core_bindings != null,
		"Actual stock loaner and rules match the selected primary: " + module)
	var high_charge := [0]
	var hit := [0]
	scene._cannon.fired.connect(func(): high_charge[0] += 1)
	scene._waves.authored_enemy_hit.connect(func(_wave, _actor, _serial): hit[0] += 1)
	scene.run.primary_tier = 8
	scene.run.loadout_changed.emit()
	var primary: StringName = scene.control_action(&"primary_fire")
	scene._ship.position.x = 280.0
	scene._physics_process(STEP)
	Input.action_press(primary)
	for tick in 360:
		if not scene._waves.live_enemies.is_empty():
			var first := scene._waves.live_enemies[0]
			var aim: float = first.position.x
			# Test pilot intentionally flies the authored off-axis solution
			# for the two profile families that don't promise center coverage.
			if module in ["crossline_cannon", "flare_cannon"]:
				var top: float = scene.to_local(scene._muzzle.global_position).y
				var distance := maxf(0.0, top - first.position.y)
				var age: float = scene.run.elapsed_time - first.started_at
				var predicted: Vector2 = first.route.position_at(age + distance / 800.0)
				distance = maxf(0.0, top - predicted.y)
				predicted = first.route.position_at(age + distance / 800.0)
				var volley := scene._cannon.DeepProfiles.volley(module, 8, scene._cannon._profile_index + 1, false, scene._cannon.next_side)
				var event: Dictionary = volley[0]
				var offset: float = event.offset + tan(event.angle) * distance
				if event.split >= 0.0:
					offset += tan(event.split_angle) * maxf(0.0, distance - event.split)
				aim = predicted.x - offset
			scene._ship.position.x = clampf(aim, 72.0, 648.0)
		scene._physics_process(STEP)
		if hit[0] > 0 and (high_charge[0] > 0 or module == "threadbeam"):
			break
	Input.action_release(primary)
	expect(hit[0] > 0 and (high_charge[0] > 0 or module == "threadbeam"),
		"Rank 8 actually fires into a live authored target: " + module)
	scene.retry()
	stop_motion(scene)
	expect(scene._cannon.module_id == module and scene.run.primary_tier == 3 and scene.run.passive_shields == 0,
		"Real reroll preserves loaner and discards power: " + module)


func shield_and_fatal(scene: Sortie) -> void:
	var record := scene.internal_attempt_seed()
	for i in 2:
		scene._range._add_pickup(State.Pickup.SHIELD, scene._ship.position)
		scene._physics_process(STEP)
	expect(scene.run.passive_shields == 2, "Two real pickup contacts stack automatically")
	for i in 5:
		if not scene.run.is_alive():
			break
		# Isolated actual hostile projectile contacts wait out grace.
		while scene.run.invulnerability_remaining > 0:
			scene._physics_process(STEP)
		scene._launch_terminal_bolt(scene._ship.position, Vector2.DOWN)
		scene._physics_process(STEP)
		if i < 2:
			expect(scene.run.passive_shields == 1 - i and scene.run.primary_tier == 3, "Passive charge precedes tier loss")
		elif i < 4:
			expect(scene.run.primary_tier == 4 - i and scene.run.is_alive(), "Actual unshielded tier 3→2→1, no hidden life")
	expect(not scene.run.is_alive() and scene._retry_button.text == "New variation"
		and scene._final_score.text.contains("layout and loot"), "T1 final contact and truthful real Results reroll label")
	scene.retry()
	stop_motion(scene)
	expect(scene.internal_attempt_seed().root != record.root and scene.run.primary_tier == 3, "Loss rerolls without carrying weapon rank")


func controlled_route(scene: Sortie) -> Terminal:
	var drive := scene._waves
	var relay_observed := false
	for tick in range(1, 15000):
		if not scene.run.is_alive() or drive.wave_index >= 6:
			break
		var rail := drive.current_rail()
		scene._ship.position.x = rail.escape_x if rail != null else 120.0
		for enemy in drive.live_enemies.duplicate():
			if drive.wave_index == 4 and enemy.spawn.id in [&"p04_gantry_relay", &"p04_gantry_left", &"p04_gantry_right"]:
				if enemy.spawn.id == &"p04_gantry_relay" and scene._manifest_tactics._protecting_now:
					relay_observed = true
				elif not relay_observed:
					continue
			drive.damage(enemy, 1000)
		scene._physics_process(STEP)
	expect(relay_observed and drive.wave_index == 6 and scene.run.is_alive(), "Actual reserved gates and protected relay branch live")
	for tick in 700:
		if not scene.run.is_alive():
			break
		scene._ship.position.x = 120.0
		var boss := scene._terminal as Sentinel
		if boss != null:
			var part := Sentinel.Part.CONTROLLER if boss.hp[Sentinel.Part.CONTROLLER] > 0 else Sentinel.Part.CORE
			if boss.exposed(part):
				var center := boss.target_center(part)
				boss.hit_target(center + Vector2.DOWN * 60, center, 99)
		scene._physics_process(STEP)
		if boss != null and boss.outcome != Terminal.Outcome.FIGHTING:
			break
	expect(scene._terminal != null and scene._terminal.outcome == Terminal.Outcome.OFFER
		and scene._manifest_score.get("evaluated", false) and "rail_capacitor" in scene.run.pending_unlocks,
		"Actual Foundry opening, six proofs and carrier recovery")
	return scene._terminal


func go() -> void:
	root.size = Vector2i(720, 960)
	node_added.connect(func(node: Node) -> void:
		if node is AudioStreamPlayer:
			node.stream = null)
	var live := root.get_node("LocalProfile")
	live.profile = live.fresh_profile()
	live.profile.settings["UI scale"] = 175
	live.profile.settings["High contrast"] = true
	live.profile.settings["Reduced Flash"] = true
	live.profile.settings["Reduced Shake"] = true
	var live_before: Dictionary = live.profile.duplicate(true)
	await practice_path()
	var store := Store.new()
	DirAccess.make_dir_recursive_absolute("user://c16-probe")
	for file in [PATH, PATH + ".bak"]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
	store.save_path = PATH
	expect(store.load_profile() == OK, "Isolated writable probe profile")
	for module: String in Sortie.CORE_PILOT_PRIMARIES:
		var atomic := module == "pulse_cannon"
		root.size = Vector2i(540, 720) if atomic else Vector2i(1280, 720)
		var scene := await from_briefing(module, store if atomic else null)
		expect(scene.field_rect == Field.CLASSIC, "Different client sizes preserve C24 Classic world")
		shot_case(scene, module)
		if atomic:
			shield_and_fatal(scene)
		var boss := controlled_route(scene)
		if boss != null and boss.outcome == Terminal.Outcome.OFFER:
			if atomic:
				store.save_path = "user://c16-probe/missing/c24.save"
			boss.confirm_salvage(Sentinel.Part.COIL)
			var score: Dictionary = scene._manifest_score
			if atomic:
				var recorded: Dictionary = scene.internal_attempt_seed()
				expect(scene.get_node("%SaveRetry").visible and not scene._victory_saved, "Failed probe save cannot mark progress banked")
				scene.retry()
				expect(scene.internal_attempt_seed() == recorded and scene._manifest_score == score, "Pending Retry Save does not reroll")
				store.save_path = PATH
				scene.get_node("%SaveRetry").pressed.emit()
				expect(scene._victory_saved and "induction_coil" in store.profile.owned_modules
					and "rail_capacitor" in store.profile.owned_modules and scene._core_record_probe_snapshot.score == score.score,
					"Actual atomic Retry Save freezes selected score and stable module rewards")
			else:
				expect(scene._final_score.text.contains("/1000") and scene._final_score.text.contains("not banked"),
					"Actual normalized proof and honest no-bank Results")
	expect(live.profile == live_before, "No live profile settings, ownership or record writes")
	var cold := Store.new()
	cold.save_path = PATH
	expect(cold.load_profile() == OK and cold.profile == store.profile, "Cold scratch store reopens exact selected rewards and receipt")
	cold.free()
	store.free()
	if failures == 0:
		print("C24 tested six actual primary paths through real briefing/Route/Foundry; practice, shields, defeat, reroll and isolated Retry Save")
	quit(failures)
