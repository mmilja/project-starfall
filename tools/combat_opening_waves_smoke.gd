extends SceneTree

const Sortie = preload("res://combat/sortie.gd")
const RunState = preload("res://combat/run_state.gd")
const WaveDirector = preload("res://combat/wave_director.gd")
const Boss = preload("res://combat/warden_victory.gd")
const PLASMA := &"plasma_spreader"
const ACCELERATOR := &"engine_accelerator"
const REFLECTION_LENS := &"reflection_lens"

var _combat: Sortie
var _failures: PackedStringArray


func _initialize() -> void:
	_verify.call_deferred()


func _verify() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	store.save_path = "user://victory-test-%d.save" % OS.get_process_id()
	if "--d07" in OS.get_cmdline_user_args() or "--d07-relaunch" in OS.get_cmdline_user_args():
		store.save_path = "user://d07-progression.save"
	if "--d07-relaunch" in OS.get_cmdline_user_args():
		await _relaunch_colony_profile(store)
		for failure in _failures:
			printerr(failure)
		await _finish_progression()
		return
	_check(store.save_profile(store.fresh_profile()) == OK, "Create isolated starter profile")
	if change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene")) != OK:
		printerr("The game’s main scene failed to load")
		quit(1)
		return
	await scene_changed
	await process_frame
	_click(current_scene.find_child("CombatRun", true, false))
	await scene_changed
	await process_frame
	_click(current_scene.find_child("LaunchSortie", true, false))
	await scene_changed
	_combat = current_scene as Sortie
	_check(_combat._waves.validation_errors.is_empty(), "The authored encounter passes resource validation")
	if not _combat._waves.validation_errors.is_empty():
		quit(1)
		return
	if "--d07" in OS.get_cmdline_user_args():
		await _verify_colony_progression(store)
		for failure in _failures:
			printerr(failure)
		await _finish_progression()
		return
	var banked: Dictionary = store.profile.duplicate(true)
	_combat.run.record_recovery(PLASMA, "Plasma Spreader")
	_combat.run.score = 200000
	_restart()
	_check(store.load_profile() == OK and store.profile == banked, "Abandoned score and rewards discarded")
	_combat.run.record_recovery(PLASMA, "Plasma Spreader")
	_combat.run.score = 200000
	while _combat.run.lives > 0:
		_combat.run.try_take_hit()
		_combat.run.advance(RunState.INVULNERABILITY_SECONDS)
	_check(_combat._defeat_menu.visible and store.load_profile() == OK and store.profile == banked,
			"Defeat preserves previous profile")
	_restart()
	await _wait_for_wave(1)
	await _until(_combat.run.elapsed_time + 1.4)
	_check(_combat.run.primary_tier == 2, "The opening clear pickup upgrades center-lane pulses")
	_restart()
	var first_best := 0
	for survivor in [Boss.Part.PLASMA, Boss.Part.MISSILE, Boss.Part.SHIELD, -1]:
		var mouse: bool = survivor != Boss.Part.MISSILE
		store.profile.settings["Reduced flash"] = not mouse
		store.profile.settings["Reduced shake"] = not mouse
		_check(store.save_profile(store.profile) == OK, "Persist visual mode before sortie")
		await _play_opening(mouse, survivor in [Boss.Part.SHIELD, -1])
		await _play_warden(mouse, survivor)
		var expected: Array = store.STARTERS.values() + [String(PLASMA), String(ACCELERATOR), String(REFLECTION_LENS)]
		for part in [Boss.Part.PLASMA, Boss.Part.MISSILE, Boss.Part.SHIELD]:
			expected.append(String(Boss.MODULE_IDS[part]))
			if part == survivor:
				break
		_check(store.load_profile() == OK and store.profile.owned_modules == expected
				and store.profile.sector_records.keys() == ["orbital_defense"], "Exactly the confirmed rewards persisted")
		var styles := [store.STANDARD_STYLE, "saffron_guard", store.CERAMIC]
		if survivor in [Boss.Part.SHIELD, -1]:
			styles.append("eclipse_wing")
		if survivor == -1:
			styles.append_array(["prism_veil", store.FOUNDRY])
		_check(store.profile.owned_styles == styles, "Bank styles from the launch loadout")
		if survivor == Boss.Part.PLASMA:
			_check(store.profile.sector_records.orbital_defense.best_score == _combat.run.score, "First clear sets best score")
			first_best = _combat.run.score
		elif survivor == Boss.Part.MISSILE:
			_check(_combat.run.score < first_best and store.profile.sector_records.orbital_defense.best_score == first_best,
					"Lower-scoring replay preserves the previous clear's personal best")
		if survivor == Boss.Part.SHIELD:
			await process_frame
			_click(_combat.get_node("%SectorSelect"))
			await scene_changed
			await process_frame
			var briefing := current_scene.find_child("Briefing", true, false) as Label
			_check(briefing.text.contains("Completed") and briefing.text.contains(str(first_best)),
					"Saved victory opens briefing with committed sector best")
			store.profile.equipment.utility = "reflection_lens"
			_check(store.save_profile(store.profile) == OK, "Fit an owned recovery before launch")
			_click(current_scene.find_child("LaunchSortie", true, false))
			await scene_changed
			_combat = current_scene as Sortie
		elif survivor == -1:
			await process_frame
			_click(_combat.get_node("%DefeatReturnButton"))
			await scene_changed
			_check(current_scene.scene_file_path == "res://profile/hangar.tscn", "Results open hangar")
			await process_frame
			_click(current_scene.get_node("Content/Launch"))
			await scene_changed
			_combat = current_scene as Sortie
		else:
			await process_frame
			_click(_combat.get_node("%RetryButton"))
		_check(_combat._terminal == null and _combat._waves.wave_index == 0 and
				_combat.run.pending_unlocks.is_empty() and _combat.run.score == 0, "Clean sector retry")
	await _verify_needle_contact()
	await _verify_sweep_contact()
	_verify_recovery_lifecycle()

	for suffix in ["", ".bak"]:
		DirAccess.remove_absolute(store.save_path + suffix)
	for failure in _failures:
		printerr(failure)
	if _failures.is_empty():
		print("Ten waves, three salvage routes, both steering inputs, authored attacks, required carriers, pickups, and pending recovery passed.")
	await _finish_progression()


func _play_opening(mouse: bool, reflect_carrier: bool) -> void:
	var input := "Mouse" if mouse else "Keyboard"
	await _until(1.0)
	_check(_combat._waves.live_enemies.size() == 2, input + " sees the first Needle group")
	await _until(12.0)
	_check(_combat._waves.live_enemies.size() == 4 and _combat.run.lives == 3,
			input + " sees both staggered groups and can stay clear in the center")
	await _wait_for_wave(1)
	var wave_two := _combat.run.elapsed_time
	_check(_combat.run.score == RunState.WAVE_CLEAR_POINTS, "Needle exits clear wave one without kill points")
	_check(_combat._range._pickups.any(func(pickup) -> bool: return pickup.kind == RunState.Pickup.WEAPON),
			"Wave one clear launches its scripted weapon pickup")
	await _steer_to(590.0, mouse)
	_check(_combat.run.primary_tier == 1, input + " skips the optional weapon pickup")
	if reflect_carrier:
		await _steer_to(438, mouse)
		await _until(wave_two + 8.27)
		_key(KEY_SHIFT, true)
		_key(KEY_SHIFT, false)
	await _until(wave_two + 8.3)
	_check(reflect_carrier or _combat._bolts.any(func(bolt: Sortie.HostileBolt) -> bool: return absf(bolt.position.x - 438.0) < 10.0),
			"The Rook carrier fires a shieldable lane from its position")
	_check(_combat._bolts.any(func(bolt: Sortie.HostileBolt) -> bool: return absf(bolt.position.x - 275.0) < 10.0),
			"The Rook escort fires a separate lane")
	if reflect_carrier:
		await _until(wave_two + 8.45)
		_check(_combat._reflected.size() == 2, "Tap returned both Rook bolts")
		await _until(wave_two + 9.8)
		_check(_enemy(&"rook_carrier") == null and _combat.run.score == 350,
				"Returned bolts alone credit one carrier kill and trigger its recovery")
	else:
		# Flat aim enters the carrier's firing lane; wait for its volley to pass the ship.
		await _until(wave_two + 8.9)
		await _steer_to(_aim_at(Vector2(438, 335)), mouse)
		await _hold_fire(0.80, mouse)
		await _steer_to(590.0, mouse)
		await _until(wave_two + 10.85)
	_check(_combat.run.pending_unlocks.keys() == [PLASMA] and _combat._waves.wave_index == 1,
			input + " can defeat the Rook carrier while the remaining enemies gate the clear")
	await _wait_for_wave(2)
	var wave_three := _combat.run.elapsed_time
	await _steer_to(360.0, mouse)
	await _until(wave_three + 24.2)
	_check(_combat._waves.live_enemies.size() == 1 and _combat._waves.wave_index == 2,
			"The staggered Needles exit and the required carrier holds the wave")
	if _combat._waves.live_enemies.size() == 1:
		var carrier := _combat._waves.live_enemies[0]
		_check(carrier.required and carrier.position == Vector2(290, 310), "The Needle carrier holds a reachable endpoint")
	await _steer_to(_aim_at(Vector2(290, 310)), mouse)
	# Two pulses kill the Needle without flooding the next formation's lane.
	await _hold_fire(0.20, mouse)
	await _until(_combat.run.elapsed_time + 0.80)
	_check(_combat._waves.wave_index == 3 and _combat._wave_label.text == "Wave 4 / 10",
			input + " can defeat the Needle carrier and advance to wave four")
	_check(_combat.run.pending_unlocks.keys() == [PLASMA, ACCELERATOR] and _combat.run.score == 950,
			input + " earns one pending recovery per carrier and one clear per wave")
	await _play_relay_wave(mouse)
	await _play_bastion_wave(mouse)
	_check(_combat.run.lives == 3, input + " can clear all five waves without losing a life")
	_check(_combat.run.pending_unlocks.keys() == [PLASMA, ACCELERATOR, REFLECTION_LENS] and _combat.run.score == 1650,
			input + " earns three recoveries and one clear per wave")
	await _play_wraith_wave(mouse)
	await _play_mixed_waves(mouse)
	print("%s cleared the opening waves. Lives %d, score %d, recoveries %s." % [
		input, _combat.run.lives, _combat.run.score, _combat.run.pending_unlocks.values(),
	])


func _play_relay_wave(mouse: bool) -> void:
	var wave_start := _combat.run.elapsed_time
	await _until(wave_start + 2.5)
	var left_rook := _enemy(&"relay_left_rook")
	var right_rook := _enemy(&"relay_right_rook")
	var relay := _enemy(&"relay_carrier")
	if left_rook == null or right_rook == null or relay == null:
		_check(false, "The Relay carrier and its two escorts enter wave four")
		return
	_check(_combat._waves.protecting_relay(left_rook) == null, "The formation enters exposed")
	await _until(wave_start + 5.2)
	_check(_combat._waves.protecting_relay(left_rook) == relay and
			_combat._waves.protecting_relay(right_rook) == relay and _combat._waves.protecting_relay(relay) == null,
			"The Relay protects both authored escorts while remaining exposed")
	await _steer_to(_aim_at(left_rook.position), mouse)
	await _hold_fire(0.55, mouse)
	await _steer_to(_aim_at(relay.position), mouse)
	_check(left_rook.health == left_rook.max_health, "Primary pulses cannot damage an actively protected escort")
	if not mouse:
		await _until(wave_start + 12.35)
		_check(_combat._waves.protecting_relay(left_rook) == null and _combat._waves.live_enemies.has(relay),
				"Escort protection expires on schedule while the Relay carrier is still alive")
	await _hold_fire(1.45, mouse)
	_check(not _combat._waves.live_enemies.has(relay) and _combat.run.pending_unlocks.has(REFLECTION_LENS),
			"The required Relay can be destroyed with primary fire and awards the Reflection Lens")
	_check(_combat._waves.protecting_relay(left_rook) == null and _combat._waves.protecting_relay(right_rook) == null,
			"Both escorts lose their protection when the Relay falls")
	if not mouse:
		await _until(wave_start + 14.45)
	await _steer_to(360.0, mouse)
	await _wait_for_wave(4)


func _play_bastion_wave(mouse: bool) -> void:
	var wave_start := _combat.run.elapsed_time
	await _until(wave_start + 2.95)
	var bastion := _enemy(&"bastion")
	if bastion == null:
		_check(false, "Bastion enters wave five and holds the center lane")
		return
	await _hold_fire(0.75, mouse)
	_check(bastion.health == bastion.max_health and not _combat._waves.core_is_open(bastion),
			"Starter pulses hit Bastion's closed armor without damaging the core")
	await _steer_to(426.0, mouse)
	await _until(wave_start + 4.12)
	_check(_combat._waves.core_is_open(bastion) and _combat._bolts.any(func(bolt: Sortie.HostileBolt) -> bool:
		return not bolt.shieldable and is_equal_approx(bolt.position.x, 360.0)),
			"Bastion fires a heavy center-lane shot and then opens its core")
	await _until(wave_start + 7.0)
	_check(not _combat._waves.core_is_open(bastion), "Bastion closes its core between attacks")
	await _until(wave_start + 9.58)
	await _steer_to(360.0, mouse)
	await _hold_fire(1.32, mouse)
	_check(_combat._waves.wave_index == 5 and _combat._wave_label.text == "Wave 6 / 10",
			"Starter pulses destroy Bastion during its next opening")
	_check(_combat._range._pickups.size() == 1 and _combat._range._pickups[0].kind == RunState.Pickup.SHIELD,
			"Wave five spawns exactly one shield-energy pickup on clear")
	_key(KEY_SHIFT, true)
	await _until(_combat.run.elapsed_time + 0.78)
	_key(KEY_SHIFT, false)
	var shield_before := _combat.run.shield_energy
	await _until(_combat.run.elapsed_time + 0.75)
	_check(is_equal_approx(_combat.run.shield_energy, minf(shield_before + RunState.SHIELD_PICKUP_ENERGY, 100.0)),
			"The scripted pickup restores shield energy when it reaches the player")


func _play_wraith_wave(mouse: bool) -> void:
	var wave_start := _combat._waves._wave_started_at
	for side in [&"left_sweep", &"right_sweep"]:
		var from_left: bool = side == &"left_sweep"
		var starts := wave_start + (2.0 if from_left else 7.0)
		await _until(starts + 0.1)
		var enemy := _enemy(side)
		if enemy == null:
			_check(false, "Missing Wraith on " + String(side))
			return
		var sign_x := 1.0 if from_left else -1.0
		var edge := 0.0 if from_left else 720.0
		_check(_combat._threats.sweep_warning_active(enemy) and
				(edge - enemy.position.x) * sign_x > enemy.definition.sprite_size * 0.5,
				"Flank warning is active before any part of the Wraith enters")
		await _steer_to(575.0 if from_left else 145.0, mouse)
		await _until(starts + 1.6)
		_check(not _combat._threats.sweep_warning_active(enemy) and
				(enemy.position.x - edge) * sign_x > 0.0, "The warned Wraith crosses the matching edge")
		await _until(starts + 3.0)
		_check(_combat.run.lives == 3, "Steering into the opening clears the sweep")
		await _steer_to(360.0, mouse)
	if mouse:
		_key(KEY_X, true)
		_key(KEY_X, false)
	var before := _combat.run.missile_charges
	await _wait_for_wave(6)
	_check(_combat._wave_label.text == "Wave 7 / 10" and _combat.run.score == 1900,
			"Both sweeps exit and award one wave clear")
	_check(_combat._range._pickups.size() == 1 and _combat._range._pickups[0].kind == RunState.Pickup.MISSILE,
			"Wave six launches exactly one charge")
	await _until(_combat.run.elapsed_time + 2.0)
	_check(_combat._range._pickups.is_empty() and _combat.run.missile_charges == mini(before + 1, RunState.MAX_MISSILE_CHARGES),
			"The scripted pickup restores a spent charge and respects the cap")


func _play_mixed_waves(mouse: bool) -> void:
	var start := _combat._waves._wave_started_at
	await _steer_to(575.0, mouse)
	await _until(start + 2.15)
	var sweep := _enemy(&"left_sweep")
	_check(sweep != null and _combat._threats.sweep_warning_active(sweep)
			and _combat._ship.position.x > 500, "Left warning leaves the opposite flank reachable")
	await _until(start + 5.4)
	_check(_enemy(&"left_sweep") != null and not _combat._bolts.is_empty(),
			"Rook fire overlaps the first warned flank")
	await _steer_to(_aim_at(Vector2(438, 335)), mouse)
	await _hold_fire(0.80, mouse)
	await _steer_to(145.0, mouse)
	await _wait_for_wave(7)
	_check(_combat._range._pickups.any(func(p) -> bool: return p.kind == RunState.Pickup.WEAPON),
			"Wave seven releases its weapon pickup")
	start = _combat._waves._wave_started_at
	await _steer_to(575.0, mouse)
	await _until(start + 4.2)
	var bastion := _enemy(&"bastion")
	_check(bastion != null and _combat._waves.protecting_relay(bastion) == _enemy(&"bastion_support")
			and _enemy(&"cross_right") != null, "Relay guards the Bastion during the Needle formation")
	var support := _enemy(&"bastion_support")
	if support == null:
		_check(false, "Missing guarded-dives support at the expected decision")
		return
	await _steer_to(_aim_at(support.position), mouse)
	await _hold_fire(1.5, mouse)
	await _steer_to(426.0, mouse)
	await _until(start + 9.58)
	await _steer_to(360.0, mouse)
	await _hold_fire(1.4, mouse)
	await _wait_for_wave(8)
	_check(_combat._range._pickups.any(func(p) -> bool: return p.kind == RunState.Pickup.SCORE),
			"Wave eight offers its score pickup")
	start = _combat._waves._wave_started_at
	await _steer_to(575.0 if mouse else 635.0, mouse)
	var score_before := _combat.run.score
	await _until(start + 2.1)
	_check(_combat.run.score == score_before + (RunState.SCORE_PICKUP_POINTS if mouse else 0),
			"Only collecting the optional pickup awards score")
	await _until(start + 5.4)
	_check(_enemy(&"left_sweep") != null and _enemy(&"bastion") != null
			and _enemy(&"shield_rook") != null, "The offset pass overlaps both lane threats")
	await _steer_to(410.0, mouse)
	await _until(start + 7.8)
	var right_pass := _enemy(&"right_sweep")
	bastion = _enemy(&"bastion")
	_check(right_pass != null and _combat._threats.sweep_warning_active(right_pass)
			and bastion != null and bastion.next_attack_at - _combat.run.elapsed_time < _combat._threats.BASTION_WARNING,
			"The right-edge warning and heavy warning leave room between their lanes")
	await _until(start + 9.58)
	await _steer_to(360.0, mouse)
	await _hold_fire(1.4, mouse)
	await _steer_to(_aim_at(Vector2(275, 345)), mouse)
	await _hold_fire(0.80, mouse)
	await _steer_to(410.0, mouse)
	await _until(_combat.run.elapsed_time + 0.70)
	_check(_combat._range._pickups.any(func(p) -> bool: return p.kind == RunState.Pickup.SHIELD),
			"The wave nine Rook releases shield energy")
	await _wait_for_wave(9)
	_check(_combat._wave_label.text.contains("Iron Warden inbound") and _combat.run.lives == 3
			and _combat.run.primary_tier == 1, "Starter loadout and steering clear the mixed waves without a hit")
	_check(_combat._range._pickups.any(func(p) -> bool: return p.kind == RunState.Pickup.WEAPON),
			"Wave nine releases its clear weapon pickup")


func _play_warden(mouse: bool, survivor: int) -> void:
	# Aim using the actual live path; leave each marked lane before it fires.
	await _steer_to(640.0, mouse)
	await _until(_combat._waves._wave_started_at + 2.1)
	var boss := _combat._terminal as Boss
	_check(boss != null, "Wave ten deployed the boss")
	if boss == null:
		return
	var status := _combat.get_node("%SalvageStatus") as Label
	_check(status.is_visible_in_tree() and status.text.count("intact") == 3,
			"All live salvage options are identified on deployment")
	var aims := []
	for part in boss.hp.size():
		var point := boss.target_center(part)
		# Flat fire through the inner edge of the missile mount can hit
		# the valuable shield behind it after the rack is destroyed.
		# Use the exposed outer edge when preserving that shield.
		if survivor == Boss.Part.SHIELD and part == Boss.Part.MISSILE:
			point.x += 12.0
		aims.append(_aim_at(point))
	for target in [Boss.Part.PLASMA, Boss.Part.MISSILE, Boss.Part.SHIELD, Boss.Part.CORE]:
		if target == survivor:
			continue
		for part in Boss.MODULES:
			var state := "intact" if boss.hp[part] > 0 else "lost"
			_check(status.text.contains("%s %s" % [Boss.NAMES[part], state]), "Salvage HUD matches subsystem health")
		for frame in 4200:
			if boss.hp[target] == 0 or _combat.run.lives == 0:
				break
			var aim: float = aims[target]
			var firing := true
			if boss.hp[Boss.Part.PLASMA] > 0 and boss.beat in [Boss.Beat.PLASMA_WARNING, Boss.Beat.SWEEP]:
				aim = 640
				firing = false
			elif boss.hp[Boss.Part.MISSILE] > 0 and (boss.beat == Boss.Beat.VOLLEY or
					(boss.beat == Boss.Beat.MISSILE_WARNING and boss.elapsed > 0.65)):
				if absf(aim - boss.missile_lane) < 65:
					aim += -85 if aim > 360 else 85
					firing = false
			if absf(_combat._ship.position.x - aim) > 10:
				_fire(false, mouse)
				await _steer_to(aim, mouse)
			_fire(firing, mouse)
			await _tick()
		_fire(false, mouse)
		_check(boss.hp[target] == 0, "Could not destroy %s with mouse=%s" % [Boss.NAMES[target], mouse])
	_check(boss.contacts == 0, "Both boss warnings provide a contact-free route")
	if survivor == -1:
		_check(boss.survivors.is_empty() and _combat._defeat_menu.visible and _combat._victory_saved,
				"No-salvage victory banks carrier recoveries")
		return
	_check(boss.survivors == [survivor], "Only the selected subsystem survives")
	if boss.outcome != Boss.Outcome.OFFER:
		return
	var store := root.get_node("LocalProfile")
	var path: String = store.save_path
	var before: Dictionary = store.profile.duplicate(true)
	if survivor == Boss.Part.PLASMA:
		store.save_path = path + "/unwritable"
	(boss.results.get_child(1) as Button).pressed.emit()
	if survivor == Boss.Part.PLASMA:
		var pending := _combat.run.pending_unlocks.duplicate()
		_restart()
		_check(_combat.get_node("%SaveRetry").is_visible_in_tree() and _combat._terminal == boss
				and not _combat.get_node("%SectorSelect").is_visible_in_tree()
				and boss.survivors == [survivor] and _combat.run.pending_unlocks == pending
				and _combat._final_score.text.contains("Ceramic Patrol")
				and store.profile == before, "Failed save preserves confirmed offer, earnings and previous profile")
		store.save_path = path
		_check(store.load_profile() == OK and _combat._final_score.text.contains("Ceramic Patrol")
				and store.profile == before, "Failed save leaves disk intact")
		await process_frame
		_click(_combat.get_node("%SaveRetry"))
		_combat.get_node("%SaveRetry").pressed.emit()
		_check(store._read_valid(path + ".bak") == before, "Repeat confirmation did not publish twice")
	_check(_combat._defeat_menu.visible and _combat._waves.wave_index == 10 and
			_combat.run.pending_unlocks.has(Boss.MODULE_IDS[survivor]), "Victory confirms the chosen module")
	print("Integrated clear: ", Boss.MODULE_IDS[survivor], " mouse=", mouse, " contacts=", boss.contacts,
			" lives=", _combat.run.lives, " time=", _combat.run.elapsed_time, " score=", _combat.run.score)


func _enemy(id: StringName) -> WaveDirector.LiveEnemy:
	for enemy in _combat._waves.live_enemies:
		if enemy.spawn.id == id:
			return enemy
	return null


func _verify_needle_contact() -> void:
	await _steer_to(188.0, true)
	await _until(11.0)
	_key(KEY_SHIFT, true)
	await _until(12.55)
	_key(KEY_SHIFT, false)
	_check(_combat.run.lives == 2 and _combat._waves.wave_index == 0 and _combat._reflected.is_empty(),
			"A Needle dive makes one unshieldable hull contact")
	_restart()
	_check(_combat.run.lives == 3 and _combat.run.pending_unlocks.is_empty(), "Retry starts a new recovery ledger")


func _verify_sweep_contact() -> void:
	# Isolate the authored wave six for a deliberate collision on each flank.
	var final_wave := _combat.encounter.duplicate() as CombatEncounter
	final_wave.requires_terminal = false
	final_wave.waves.assign([_combat.encounter.waves[5]])
	var sweep_scene := preload("res://combat/sortie.tscn").instantiate() as Sortie
	sweep_scene.encounter = final_wave
	change_scene_to_node(sweep_scene)
	await scene_changed
	_combat = sweep_scene
	for from_left in [true, false]:
		await _steer_to(225.0 if from_left else 495.0, true)
		_key(KEY_SHIFT, true)
		await _until(4.4 if from_left else 9.4)
		_key(KEY_SHIFT, false)
		_check(_combat.run.lives == 2, "Holding the warned flank costs one life through the shield")
		_restart()


func _verify_recovery_lifecycle() -> void:
	var run := RunState.new()
	run.record_recovery(PLASMA, "Plasma Spreader")
	run.record_recovery(PLASMA, "Plasma Spreader")
	_check(run.pending_unlocks.size() == 1, "Duplicate recovery events are ignored")
	for life in range(RunState.STARTING_LIVES):
		run.try_take_hit()
		run.advance(RunState.INVULNERABILITY_SECONDS)
	_check(run.lives == 0 and run.pending_unlocks.is_empty(), "Defeat discards the pending recovery ledger")


func _aim_at(target: Vector2) -> float:
	var path = _combat._ship._flight_path
	var left := ceili(path.position_at_distance(-path.half_length).x)
	var right := floori(path.position_at_distance(path.half_length).x)
	var best := INF
	var aim: float = path.position_at_distance(0.0).x
	for x in range(left, right + 1):
		var origin: Vector2 = path.position_at_distance(path.distance_at_x(x))
		var direction: Vector2 = path.upward_normal_at_x(x)
		var miss := absf((target - origin).cross(direction))
		if miss < best:
			best = miss
			aim = x
	return aim


func _steer_to(x: float, mouse: bool) -> void:
	if absf(_combat._ship.position.x - x) <= 0.02:
		return
	if mouse:
		var event := InputEventMouseMotion.new()
		event.position = root.get_final_transform() * (_combat.get_global_transform_with_canvas() * Vector2(x, 500.0))
		event.global_position = event.position
		event.relative = Vector2.RIGHT
		event.screen_relative = Vector2.RIGHT
		root.push_input(event)
		for step in range(72):
			await _tick()
			if absf(_combat._ship.position.x - x) <= 0.02:
				return
	else:
		var direction := signf(x - _combat._ship.position.x)
		var code := KEY_RIGHT if direction > 0 else KEY_LEFT
		_key(code, true)
		for step in range(72):
			await _tick()
			if direction * (x - _combat._ship.position.x) <= 0.02:
				_key(code, false)
				return
		_key(code, false)
	_check(false, "Steering did not reach x = %d" % x)


func _hold_fire(seconds: float, mouse: bool) -> void:
	_fire(true, mouse)
	await _until(_combat.run.elapsed_time + seconds)
	_fire(false, mouse)


func _fire(pressed: bool, mouse: bool) -> void:
	if not mouse:
		_key(KEY_SPACE, pressed)
		return
	var event := InputEventMouseButton.new()
	event.position = Vector2(400, 500)
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _wait_for_wave(index: int) -> void:
	for step in range(2100):
		if _combat._waves.wave_index >= index or _combat.run.lives == 0:
			break
		await _tick()
	if _combat._waves.wave_index != index:
		print("Expected wave ", index, " actual ", _combat._waves.wave_index, " live=", _combat._waves.live_enemies.map(func(e): return [e.spawn.id, e.health, e.position]), " lives=", _combat.run.lives)
	_check(_combat._waves.wave_index == index, "The encounter did not advance to wave %d" % (index + 1))


func _until(seconds: float) -> void:
	for step in range(2100):
		if _combat.run.elapsed_time + RunState.TIME_EPSILON >= seconds or _combat.run.lives == 0:
			return
		await _tick()


func _restart() -> void:
	_key(KEY_R, true)
	_key(KEY_R, false)


func _click(button: Button) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = button.get_global_rect().get_center()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event, true)


func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _tick() -> void:
	await physics_frame
	await process_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _verify_colony_progression(store: Node) -> void:
	var context := root.get_node("LaunchContext")
	_check(not context.available("dead_colony"), "Fresh profile locks Dead Colony")
	await _play_opening(true, false)
	await _play_warden(true, -1)
	var orbital_score := _combat.run.score
	await process_frame
	_click(_combat.get_node("%NextSector"))
	await scene_changed
	await process_frame
	_check(context.sector_id == "dead_colony" and context.available("dead_colony"), "No-salvage victory opens Colony briefing")
	_click(current_scene.find_child("LaunchSortie", true, false))
	await scene_changed
	_combat = current_scene as Sortie
	_check(_combat._visual_gear == store.STARTERS and _combat.run.score == 0, "New starter sortie")
	_fly_colony(false)
	if _combat._terminal == null or _combat._terminal.outcome != _combat._terminal.Outcome.OFFER:
		_check(false, "Colony starter route failed at wave %d, lives %d, terminal hp %s" % [_combat._waves.wave_index, _combat.run.lives, str(_combat._terminal.hp) if _combat._terminal else "unreached"])
		return
	var path: String = store.save_path
	var before: Dictionary = store.profile.duplicate(true)
	store.save_path += "/unwritable"
	(_combat._terminal.results.get_child(1) as Button).pressed.emit()
	var rewards := _combat.run.pending_unlocks.duplicate()
	_check(rewards.size() == 2 and rewards.has(&"rail_capacitor") and rewards.has(&"induction_coil"), "Both actual recoveries pending")
	_check(store.profile == before and context.sector_id == "dead_colony" and not _combat._victory_saved, "Failed save retains selected run")
	store.save_path = path
	_check(store.load_profile() == OK and store.profile == before, "Failed save leaves disk intact")
	context.sector_id = "orbital_defense"
	_combat.get_node("%SaveRetry").pressed.emit()
	_combat.get_node("%SaveRetry").pressed.emit()
	_check(_combat.sector_id == "dead_colony" and _combat._terminal.outcome == _combat._terminal.Outcome.VICTORY, "Retry retains the victorious sortie")
	_check(store._read_valid(path + ".bak") == before and store.load_profile() == OK, "One atomic publication")
	for id in rewards:
		_check(store.profile.owned_modules.count(String(id)) == 1, "Bank once: " + String(id))
	_check(store.profile.sector_records.orbital_defense.best_score == orbital_score and store.profile.sector_records.dead_colony.best_score == _combat.run.score, "Independent sector scores")
	_combat.get_node("%NextSector").pressed.emit()
	await scene_changed
	_check(context.sector_id == "crimson_nebula" and context.available("crimson_nebula"), "Colony Results opens Crimson briefing")
	current_scene.find_child("DeadColony", true, false).pressed.emit()
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	current_scene.find_child("CombatRun", true, false).pressed.emit()
	await scene_changed
	current_scene.find_child("Hangar", true, false).pressed.emit()
	await scene_changed
	for id in rewards:
		var button := current_scene.find_child(String(id), true, false) as CheckBox
		button.button_pressed = true
		button.pressed.emit()
	current_scene.get_node("Content/Launch").pressed.emit()
	await scene_changed
	for sector in ["dead_colony", "orbital_defense"]:
		_combat = current_scene as Sortie
		_check(_combat.sector_id == sector and _combat._visual_gear.utility == "induction_coil" and _combat._secondary == "rail_capacitor", "Persisted equipment in " + sector)
		_verify_colony_modules()
		if sector == "dead_colony":
			change_scene_to_file(context.SELECTOR)
			await scene_changed
			current_scene.find_child("OrbitalDefense", true, false).pressed.emit()
			current_scene.find_child("LaunchSortie", true, false).pressed.emit()
			await scene_changed
	print("D07 starter clears, atomic recovery, equipment and sector replays completed.")


func _verify_colony_modules() -> void:
	_combat.set_physics_process(false)
	_check(_combat.run.missile_capacity == 1 and _combat.run.try_spend_missile() and not _combat.run.try_spend_missile(), "Rail stores one charge")
	_combat._launch_missiles()
	var shot := _combat._missiles.front() as Sortie.RailShot
	_check(shot != null and _combat._missiles.size() == 1, "Single forward rail")
	var director := _combat._waves
	director.advance(12.1)
	var enemies := director.live_enemies.duplicate()
	if enemies.size() >= 2:
		shot.position = Vector2(320, 600)
		shot.direction = Vector2.UP
		for i in enemies.size():
			var enemy := enemies[i] as WaveDirector.LiveEnemy
			enemy.health = 10
			enemy.position = Vector2(320, 400 + 50 * i)
			enemy.previous_position = enemy.position
		_combat._advance_contact_shots(400, Rect2(0, 0, 720, 960))
		for i in enemies.size():
			_check(enemies[i].health == (7 if i >= enemies.size() - 2 else 10), "Two nearest contacts in travel order")
	else:
		_check(false, "Need two wave-one targets")
	_combat.retry()
	_check(_combat.run.missile_charges == 1 and _combat._missiles.is_empty(), "Charge and shots reset")
	var shield := _combat._shield
	for utility in ["standard_shield", "induction_coil"]:
		shield.equip(utility)
		shield.reset(false)
		_combat.run.set_shield_energy(100)
		shield.set_held(true)
		_combat.run.advance(0.119)
		_check(shield.mode() == shield.Mode.REFLECT, "Reflection at 119 ms")
		_combat.run.advance(0.001)
		_check(shield.intercept() == shield.Mode.ABSORB and _combat.run.shield_energy == (88.0 if utility == "standard_shield" else 82.0), "Standard window and absorption trade-off")

	# Deploy the sector's real boss and aim along a line through two exposed mounts.
	_combat._waves.wave_index = _combat.encounter.waves.size() - 1
	_combat._waves._begin_wave()
	while _combat._terminal == null:
		_combat._physics_process(1.0 / 60)
	var boss := _combat._terminal
	if boss is Boss:
		(boss as Boss).beat = Boss.Beat.MISSILE_WARNING
	var first := boss.target_center(1)
	var second := boss.target_center(2)
	var direction := first.direction_to(second)
	var start := first - direction * (boss.target_radius(1) + 10)
	var bounds := Rect2(0, 0, 720, 960)
	var enemy := enemies.front() as WaveDirector.LiveEnemy
	for enemy_first in [true, false]:
		boss.hp[1] = 20
		var behind_hp: int = boss.hp[2]
		enemy.health = 10
		enemy.radius = 2
		enemy.position = start + direction if enemy_first else first + direction * 4
		enemy.previous_position = enemy.position
		director.live_enemies.assign([enemy])
		_combat._missiles.append(Sortie.RailShot.new(start, direction))
		_combat._advance_contact_shots(300, bounds)
		_check(boss.hp[1] == 17 and boss.hp[2] == behind_hp and _combat._missiles.is_empty(), "Stop at first exposed boss part")
		_check(enemy.health == (7 if enemy_first else 10), "Order boss and enemy contacts in the same step")
	director.live_enemies.clear()
	for utility in ["standard_shield", "induction_coil"]:
		shield.equip(utility)
		shield.reset(false)
		shield.set_held(true)
		_combat.run.set_shield_energy(100)
		_combat.run.advance(0.32)
		shield.advance(0.32)
		_check(is_equal_approx(_combat.run.shield_energy, 84 if utility == "standard_shield" else 81), "Absorb hold drain")
		shield.reset(false)
		shield.set_held(true)
		_combat._bolts.clear()
		_combat._reflected.clear()
		var ship := _combat._ship.position
		_combat._bolts.append(Sortie.HostileBolt.new(ship + Vector2.UP * 32, Vector2.DOWN * 440, 5, true))
		_combat._advance_bolts(0.02, bounds, ship)
		_check(_combat._reflected.size() == 1, "Shield returns incoming bolt")
		if _combat._reflected.is_empty():
			continue
		var returned := _combat._reflected[0]
		returned.position = first + Vector2.DOWN * (boss.target_radius(1) + 2)
		var hp: int = boss.hp[1]
		_combat._physics_process(1.0 / 60)
		_check(hp - boss.hp[1] == (3 if utility == "standard_shield" else 6), "Actual returned-shot damage")


func _relaunch_colony_profile(store: Node) -> void:
	_check(store.load_profile() == OK and store.profile.sector_records.size() == 2, "Both clears survived process restart")
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	current_scene.find_child("CombatRun", true, false).pressed.emit()
	await scene_changed
	current_scene.find_child("DeadColony", true, false).pressed.emit()
	current_scene.find_child("LaunchSortie", true, false).pressed.emit()
	await scene_changed
	_combat = current_scene as Sortie
	_check(_combat._secondary == "rail_capacitor" and _combat._visual_gear.utility == "induction_coil", "Saved fittings survived process restart")
	var before: Dictionary = store.profile.duplicate(true)
	_combat.run.record_recovery(&"rail_capacitor", "Rail Capacitor")
	_combat.get_node("Navigation")._pause()
	current_scene.find_child("LeaveSortieForSectorSelect", true, false).pressed.emit()
	await scene_changed
	current_scene.find_child("LaunchSortie", true, false).pressed.emit()
	await scene_changed
	_combat = current_scene as Sortie
	_check(_combat.run.pending_unlocks.is_empty() and _combat.run.score == 0, "Abandonment discards recovery")
	_combat.run.record_recovery(&"induction_coil", "Induction Coil")
	while _combat.run.lives > 0:
		_combat.run.try_take_hit()
		_combat.run.advance(RunState.INVULNERABILITY_SECONDS)
	_check(_combat.run.pending_unlocks.is_empty() and store.load_profile() == OK and before == store.profile, "Defeat discards recovery without publishing")


func _finish_progression() -> void:
	current_scene.queue_free()
	# Allow active sortie voices to drain before the engine releases audio resources.
	var deadline := Time.get_ticks_msec() + 350
	while Time.get_ticks_msec() < deadline:
		await process_frame
	quit(int(not _failures.is_empty()))


func _fly_colony(destroy_coil: bool, mouse := true, far_flank := 648.0) -> void:
	_combat.set_physics_process(false)
	_combat._ship.set_physics_process(false)
	var dt := 1.0 / 60
	var motion := InputEventMouseMotion.new()
	motion.screen_relative = Vector2.RIGHT
	var aim_cache := {}
	for tick in 24000:
		var wave := _combat._waves.wave_index
		var age := _combat.run.elapsed_time - _combat._waves._wave_started_at
		var aim := 570.0
		var fire := true
		match wave:
			1:
				if age < 6:
					aim = 72
					fire = false
				else:
					var carrier := _enemy(&"rook_carrier")
					if carrier != null:
						aim = _aim_at(carrier.position)
						for bolt in _combat._bolts:
							if absf(bolt.position.x - aim) < 30 and bolt.position.y > _combat._ship.position.y - 145 and bolt.position.y < _combat._ship.position.y + 20:
								aim = 570
								fire = false
			3: aim = 360
			4:
				var relay := _enemy(&"gantry_relay")
				aim = _aim_at(relay.position) if age > 10 and relay != null else 570
			5: aim = far_flank if age < 20 else 570
			6: fire = false
		if _combat._terminal != null:
			var boss := _combat._terminal
			if boss.outcome != boss.Outcome.FIGHTING:
				break
			var part: int = 1 if boss.hp[1] > 0 else 0
			if destroy_coil and boss.hp[2] > 0:
				part = 2
			var pos := boss.target_center(part)
			if not aim_cache.has(pos):
				var miss := INF
				var path = _combat._ship._flight_path
				var left := ceili(path.position_at_distance(-path.half_length).x)
				var right := floori(path.position_at_distance(path.half_length).x)
				for x in range(left, right + 1):
					var origin: Vector2 = path.position_at_distance(path.distance_at_x(x))
					var error := absf(path.upward_normal_at_x(x).cross(pos - origin))
					if error < miss:
						miss = error
						aim_cache[pos] = float(x)
			aim = aim_cache[pos]
			fire = boss.exposed(part) and absf(_combat._ship.position.x - aim) < 7
			if not boss.exposed(part):
				aim = 640
		if _combat.run.lives == 0:
			break
		if fire:
			Input.action_press("primary_fire")
		else:
			Input.action_release("primary_fire")
		if mouse:
			motion.position = _combat.get_global_transform_with_canvas() * Vector2(aim, 800)
			_combat._ship._input(motion)
		else:
			Input.action_release("steer_left")
			Input.action_release("steer_right")
			var delta := aim - _combat._ship.position.x
			if absf(delta) > 4.6:
				Input.action_press("steer_right" if delta > 0 else "steer_left")
		_combat._ship._physics_process(dt)
		_combat._physics_process(dt)
	Input.action_release("primary_fire")
	Input.action_release("steer_left")
	Input.action_release("steer_right")
