extends SceneTree

const STEP := 1.0 / 60.0
const Fixture := preload("res://combat/hive_fixture.tscn")
const Catalog := preload("res://combat/encounters/encounter_catalog.gd")
const Director := preload("res://combat/wave_director.gd")
const Pilot := preload("dead_colony_smoke.gd")
var failures := 0

func _initialize() -> void:
	verify.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr(message)

func restart(scene: Node) -> void:
	scene.retry()
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	scene._waves.wave_index = 1
	scene._waves._begin_wave()

func step(scene: Node, count: int) -> void:
	for tick in count:
		scene._physics_process(STEP)

func member(scene: Node, id: StringName):
	for enemy in scene._waves.live_enemies:
		if enemy.spawn.id == id:
			return enemy
	return null

func kill(scene: Node, id: StringName) -> void:
	var enemy = member(scene, id)
	check(enemy != null, "Living target " + String(id))
	if enemy == null:
		return
	var before: int = scene.run.score
	var pos: Vector2 = enemy.position
	check(scene._range.hit_target(pos + Vector2.DOWN * (enemy.radius + 3.0), pos + Vector2.UP * (enemy.radius + 3.0), enemy.health), "Actual hit test " + String(id))
	check(member(scene,id) == null and scene.run.score > before, "Only actual contact removes and scores " + String(id))

func withdrawing(scene: Node) -> Array:
	var ids := []
	for enemy in scene._waves.live_enemies:
		if enemy.withdrawing():
			ids.append(String(enemy.spawn.id))
	ids.sort()
	return ids

func verify() -> void:
	root.size = Vector2i(720,960)
	var store := root.get_node("LocalProfile")
	store.profile = store.fresh_profile()
	store.profile.settings["Music"] = 0
	store.profile.settings["Effects"] = 0
	root.get_node("Access").apply()
	var scene := Fixture.instantiate()
	scene.encounter = scene.encounter.duplicate_deep()
	scene.preserve_curved_fixture = false
	for node in scene.find_children("*", "AudioStreamPlayer", true, false):
		node.stream = null
	root.add_child(scene)
	var wave = scene.encounter.waves[1]
	check(wave.id == &"split_brood" and scene._waves.validation_errors.is_empty(), "Authored Split Brood validates")
	validate_eligibility(scene)
	for right_first in [false, true]:
		store.profile.settings["Reduced flash"] = right_first
		store.profile.settings["Reduced shake"] = right_first
		store.profile.settings["Gameplay Effects"] = "Low" if right_first else "Standard"
		store.profile.settings["High contrast"] = right_first
		store.profile.settings["Warning outlines"] = right_first
		root.get_node("Access").apply()
		restart(scene)
		step(scene, 286 if right_first else 106)
		var primary := "right" if right_first else "left"
		var opposite := "left" if right_first else "right"
		var first: StringName = StringName(primary + "_first")
		var second: StringName = StringName(primary + "_second")
		var signal_id: StringName = StringName(primary + "_signal")
		var expected := [String(first), String(second)]
		var committed = null
		for bolt in scene._bolts:
			if bolt.linked_at >= 0.0:
				committed = bolt
		check(committed != null, "Actual linked shot already committed")
		var first_enemy = member(scene,first)
		var second_enemy = member(scene,second)
		var start: Vector2 = first_enemy.position
		kill(scene,signal_id)
		check(withdrawing(scene) == expected and scene._waves.clear_blockers().all(func(e): return not e.withdrawing()), "Only owning group's eligible escorts withdraw")
		check(scene._waves.withdrawal_notices.size() == 1 and scene._waves.withdrawal_notices[0].count == 2, "Visible non-target notice")
		check(scene._bolts.has(committed) and scene._waves.wave_index == 1, "Committed shot kept; other group or scheduled spawns block")
		step(scene, 3)
		check(first_enemy.position.distance_to(start) > 0.0 and first_enemy.position.y < start.y, "Visible upward exit path")
		check(scene._waves._member(first, scene.run.elapsed_time) == null and scene._waves.can_damage(first_enemy), "Not a linked member but still shootable")
		if "--capture" in OS.get_cmdline_user_args():
			scene.queue_redraw()
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			check(img.get_size() == Vector2i(720,960) and img.save_png("user://gf03-%s.png" % primary) == OK, "Save real disengagement cue")
		kill(scene,first)
		var score_after: int = scene.run.score
		step(scene, 57)
		check(member(scene,second) == null and scene.run.score == score_after, "Normal exit emits no kill or reward")
		if not right_first:
			# Right side spawns at three seconds; first group exit cannot erase it.
			step(scene, 90)
		check(member(scene,StringName(opposite + "_signal")) != null and not member(scene,StringName(opposite + "_first")).withdrawing(), "Unrelated group remains normal")
		# Let the opposite side fire while living. Clear must retain the actual
		# already emitted shot but not carry any withdrawing actors forward.
		var due := 4.75 if not right_first else 5.0
		while scene.run.elapsed_time < due:
			step(scene,1)
		var retained = null
		for bolt in scene._bolts:
			if bolt.linked_at >= 0.0:
				retained = bolt
		var reward_count := [0]
		var count_reward := func(kind, pos):
			if kind == scene.run.Pickup.WEAPON and pos == wave.clear_reward_position:
				reward_count[0] += 1
		scene._waves.pickup_spawned.connect(count_reward)
		kill(scene,StringName(opposite + "_signal"))
		check(withdrawing(scene).size() == 2 and scene._waves.clear_blockers().is_empty(), "Both orders: last two disengaging do not block")
		score_after = scene.run.score
		scene._waves.resolve_clear()
		scene._waves.resolve_clear()
		check(scene._waves.wave_index == 2 and scene._waves.live_enemies.is_empty() and reward_count[0] == 1 and scene.run.score == score_after + scene.run.WAVE_CLEAR_POINTS, "One clear/reward, no carried actors or fake kills")
		if not right_first:
			check(retained != null, "Real right-side shot present at final clear")
		if retained != null:
			check(scene._bolts.has(retained), "Committed bolt persists across actual clear")
		scene._waves.pickup_spawned.disconnect(count_reward)
		print("GF03 order=",primary," first, score=",scene.run.score," lives=",scene.run.lives," next=",scene._waves.wave_index)
		check(scene.run.lives == 3, "Safe test route")
	compare_actual(scene)
	# Dodge-first: actual linked attack occurs; killing ordinary escorts while
	# coordinator lives does not withdraw or remove any other actor.
	restart(scene)
	step(scene,106)
	kill(scene,&"left_first")
	check(withdrawing(scene).is_empty() and member(scene,&"left_signal") != null and member(scene,&"left_second") != null, "Escort defeat never triggers group withdrawal")
	check(not scene._bolts.is_empty(), "Dodge-first committed shot remains")
	scene.retry()
	check(scene._waves.wave_index == 0 and scene._waves.withdrawal_notices.is_empty() and withdrawing(scene).is_empty(), "Retry resets withdrawal and feedback")
	for player in scene.find_children("*", "AudioStreamPlayer", true, false):
		player.stop()
	await process_frame
	OS.delay_msec(80)
	await process_frame
	for player in scene.find_children("*", "AudioStreamPlayer", true, false):
		player.stream = null
	scene.queue_free()
	await process_frame
	await create_timer(.1).timeout
	quit(int(failures > 0))

func validate_eligibility(scene: Node) -> void:
	var invalid = scene.encounter.duplicate_deep()
	var wave = invalid.waves[1]
	var clear = invalid.clear_conditions[0]
	clear.required_carriers.append(&"left_first")
	check(not Catalog.new(invalid).errors.is_empty(), "Reject required-carrier withdrawal declaration")
	clear.required_carriers.clear()
	wave.groups[0].withdraw_on_coordinator_loss.append(&"right_first")
	check(not Catalog.new(invalid).errors.is_empty(), "Reject unrelated group declaration")
	wave.groups[0].withdraw_on_coordinator_loss.erase(&"right_first")
	for route in invalid.routes:
		if route.id == &"left_first_route":
			route.exits_on_completion = true
	check(not Catalog.new(invalid).errors.is_empty(), "Reject already-departing route declaration")
	var mixed = scene.encounter.duplicate_deep()
	mixed.clear_conditions[0].required_carriers.append(&"left_second")
	# The normal Hive clear ID is shared by other waves, so isolate just
	# Split Brood in the validation/eligibility fixture.
	var only = mixed.waves[1]
	mixed.waves.clear()
	mixed.waves.append(only)
	mixed.requires_terminal = false
	mixed.waves[0].groups[0].withdraw_on_coordinator_loss.erase(&"left_second")
	var director := Director.new(mixed)
	check(director.validation_errors.is_empty(), "Valid opt-in group with required non-opt-in escort")
	director.reset()
	director.advance(STEP)
	var coordinator = director._member(&"left_signal", STEP)
	director.damage(coordinator, coordinator.health)
	check(director._member(&"left_second",STEP) != null and director._member(&"left_second",STEP).required and director.clear_blockers().size() == 1, "Required ineligible escort stays a blocker")
	director.resolve_clear()
	check(director.wave_index == 0, "Ineligible carrier still holds clear")

func compare_actual(scene: Node) -> void:
	var pilot := Pilot.new()
	var groups = scene.encounter.waves[1].groups
	var authored := [groups[0].withdraw_on_coordinator_loss.duplicate(), groups[1].withdraw_on_coordinator_loss.duplicate()]
	# Disable only the new group opt-ins on this isolated encounter copy for
	# the baseline. All actual actors, clocks, input and resources are matched.
	for mouse in [false,true]:
		var times := []
		for enabled in [false,true]:
			for index in 2:
				groups[index].withdraw_on_coordinator_loss.assign(authored[index] if enabled else [])
			restart(scene)
			var order := [&"left_signal",&"left_first",&"left_second",&"right_signal",&"right_first",&"right_second"]
			var defeated := []
			var names := {}
			var record := func(serial): defeated.append(names.get(serial, str(serial)))
			scene._waves.enemy_defeated.connect(record)
			for tick in range(1200):
				if scene._waves.wave_index != 1 or scene.run.lives == 0:
					break
				var target = null
				for e in scene._waves.live_enemies:
					names[e.serial] = e.spawn.id
				for id in order:
					var e = member(scene,id)
					if e != null and not e.withdrawing():
						target = e
						break
				var aim: float = 360.0 if target == null else target.position.x
				var fire := target != null
				for bolt in scene._bolts:
					if absf(bolt.position.x - aim) < 24 and bolt.position.y > scene._ship.position.y-130 and bolt.position.y < scene._ship.position.y+20:
						aim = 360.0
						fire = false
				pilot.steer(scene._ship,aim,mouse)
				if fire and absf(aim-scene._ship.position.x) < 5:
					Input.action_press("primary_fire")
				else:
					Input.action_release("primary_fire")
				step(scene,1)
			scene._waves.enemy_defeated.disconnect(record)
			times.append(scene.run.elapsed_time)
			print("GF03 actual enabled=",enabled," mouse=",mouse," clear=",scene.run.elapsed_time," kills=",defeated," lives=",scene.run.lives," score=",scene.run.score)
			check(scene._waves.wave_index == 2 and scene.run.lives == 3, "Actual starter flight through Split Brood")
			check(&"left_signal" in defeated and &"right_signal" in defeated, "Both real coordinator kills")
			if enabled:
				check(defeated.size() == 2, "No mandatory escort cleanup or false kills")
			for action in ["primary_fire","steer_left","steer_right"]:
				Input.action_release(action)
		check(times[1] < times[0], "Coordinator choice saves cleanup time")
	for index in 2:
		groups[index].withdraw_on_coordinator_loss.assign(authored[index])
	pilot.free()
