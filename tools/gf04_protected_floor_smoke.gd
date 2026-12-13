extends "combat_opening_waves_smoke.gd"

const STEP := 1.0 / 60.0
const Fixture := preload("res://combat/gf04_orbital_floor_fixture.tscn")
const Stream := preload("res://shared/projectile_stream.gd")
var enabled := false
var rough := false
var collected_weapons := 0
var after_sweeps := 0
var first_volley := 0
var after_center := 0
var capture_done := false
var observed_warning := false

func _verify() -> void:
	root.size = Vector2i(720,960)
	var store := root.get_node("LocalProfile")
	store.save_path = "user://gf04-profile.save"
	store.profile = store.fresh_profile()
	store.profile.settings["Music"] = 0
	store.profile.settings["Effects"] = 0
	store.profile.settings["Reduced flash"] = true
	store.profile.settings["Reduced shake"] = true
	store.profile.settings["Gameplay Effects"] = "Low"
	store.profile.settings["High contrast"] = true
	store.profile.settings["Warning outlines"] = true
	store.profile.settings["UI scale"] = 175
	root.get_node("Access").apply()
	var profile: Dictionary = store.profile.duplicate(true)
	state_edges()
	var scene := Fixture.instantiate() as Sortie
	for player in scene.find_children("*","AudioStreamPlayer",true,false):
		player.stream = null
	change_scene_to_node(scene)
	await scene_changed
	_combat = scene
	_check(scene._waves.validation_errors.is_empty() and scene._floor_pilot_enabled(), "Internal authored pilot, no public route switch")
	var capture_only := "--capture-only" in OS.get_cmdline_user_args()
	for mouse in ([false] if capture_only else [false,true]):
		for mode in ([true] if capture_only else [false,true]):
			enabled = mode
			for damage in ([false] if capture_only else [false,true]):
				rough = damage
				collected_weapons = 0
				after_sweeps = 0
				first_volley = 0
				after_center = 0
				observed_warning = false
				scene.protected_floor_grants.clear()
				if enabled:
					scene.protected_floor_grants[&"bastion_lane"] = 2
				scene.retry()
				await process_frame
				var pickup := func(kind, _before, _after):
					if kind == RunState.Pickup.WEAPON: collected_weapons += 1
				scene.run.pickup_applied.connect(pickup)
				await _play_opening(mouse,false)
				scene.run.pickup_applied.disconnect(pickup)
				_check(scene._waves.wave_index == 7 and scene.run.lives == (1 if rough else 3), "Actual live route through Center Flanks")
				_check(collected_weapons == 1, "Same real missed opening pickup and collected Center Flanks offer")
				_check(observed_warning and after_sweeps == (2 if enabled else 1) and first_volley == after_sweeps, "Actual tier and projectile count")
				_check(after_center == (3 if enabled else 2), "Identical later pickup moves one rung")
				print("GF04 enabled=",enabled," rough=",rough," mouse=",mouse," lives=",scene.run.lives," losses=",scene.run.lives_lost," after sweeps=",after_sweeps," first volley=",first_volley," after pickup=",after_center," score=",scene.run.score)
				if not rough:
					# Separate above-floor challenge after a real later pickup.
					# The clean run can keep the extra rung; hit control loses it.
					scene._launch_terminal_bolt(scene._ship.position, Vector2.DOWN)
					await _tick()
					_check(scene.run.lives == 2 and scene.run.primary_tier == (2 if enabled else 1), "Actual hit above floor removes the earned extra rung")

	# Exercise the exact same-step ordering, including a fatal hit, through
	# real Sortie physics contacts without changing the existing wave order.
	scene.protected_floor_grants[&"bastion_lane"] = 2
	for fatal in [false,true]:
		scene.retry()
		scene.set_physics_process(false)
		scene._ship.set_physics_process(false)
		scene._waves.wave_index = 4
		scene._waves._begin_wave()
		for tick in 60:
			scene._physics_process(STEP)
		var bastion := _enemy(&"bastion")
		_check(bastion != null,"Actual Bastion arrived")
		bastion.health = 1
		bastion.core_open_until = scene.run.elapsed_time + 2.0
		scene.run.lives = 1 if fatal else 3
		var point: Vector2 = bastion.position
		scene._cannon.pulses.append(Stream.Shot.new(point + Vector2.DOWN * (bastion.radius + 2), Vector2.UP))
		# The existing wave-change policy removes unlinked bolts. Inject
		# an already committed linked contact, which survives the clear.
		scene._launch_linked(&"gf04_order_probe", scene._ship.position, scene.run.elapsed_time - STEP)
		scene._physics_process(STEP)
		_check(scene._waves.wave_index == 5 and scene.run.lives == (0 if fatal else 2), "Actual ordinary clear plus later hostile contact in the same step")
		_check(scene.run.protected_floor == (1 if fatal else 2) and scene.run.primary_tier == (1 if fatal else 2), "End-of-step floor only on surviving contact")
		_check(scene.run.score == RunState.ENEMY_KILL_POINTS + RunState.WAVE_CLEAR_POINTS, "No extra floor score")
	await shield_and_terminal(scene)
	scene.retry()
	_check(scene.run.primary_tier == 1 and scene.run.protected_floor == 1 and scene.run._floor_credits.is_empty(), "Fresh Retry resets floor and credits")
	_check(store.profile == profile, "Internal fixture never writes profile or ownership")
	# The normal public route still starts at Tier 1 with no floor pilot.
	for player in scene.find_children("*","AudioStreamPlayer",true,false): player.stop()
	await process_frame
	OS.delay_msec(75)
	await process_frame
	for player in scene.find_children("*","AudioStreamPlayer",true,false): player.stream = null
	var context := root.get_node("LaunchContext")
	context.launch("orbital_defense")
	await scene_changed
	var live := current_scene as Sortie
	_check(not live._floor_pilot_enabled() and live.run.primary_tier == 1 and live.run.protected_floor == 1 and "Protected tier" not in live._loadout_label.text, "New sector launch is normal, no public prototype exposure")
	for player in live.find_children("*","AudioStreamPlayer",true,false): player.stop()
	await process_frame
	OS.delay_msec(75)
	await process_frame
	for player in live.find_children("*","AudioStreamPlayer",true,false): player.stream = null
	live.queue_free()
	await process_frame
	await create_timer(.1).timeout
	for failure in _failures: printerr(failure)
	print("GF04 protected floor checks: ",_failures.size()," failures")
	quit(int(not _failures.is_empty()))

func _play_wraith_wave(mouse: bool) -> void:
	var start := _combat._waves._wave_started_at
	_check(_combat.run.protected_floor == (2 if enabled else 1) and _combat.run.primary_tier == (2 if enabled else 1), "Actual Bastion Lane floor settlement")
	for from_left in [true,false]:
		var origin := start + (2.0 if from_left else 7.0)
		await _steer_to((225.0 if from_left else 495.0) if rough else (575.0 if from_left else 145.0), mouse)
		await _until(origin + .15)
		var enemy := _enemy(&"left_sweep" if from_left else &"right_sweep")
		_check(enemy != null and _combat._threats.sweep_warning_active(enemy), "Actual Wraith warning remains")
		observed_warning = true
		if enabled:
			var label := _combat._loadout_label
			_check("Protected tier 2" in label.text and "tier 2 / 3" in label.text and Rect2(Vector2.ZERO,root.get_visible_rect().size).encloses(label.get_global_rect()), "175% HUD contains actual and protected tiers")
			if not capture_done and "--capture" in OS.get_cmdline_user_args():
				capture_done = true
				await RenderingServer.frame_post_draw
				_check(root.get_texture().get_image().save_png("user://gf04-protected-warning.png") == OK,"Capture protected tier alongside Wraith warning")
		await _until(origin + 2.5)
		_check(_combat.run.lives == (2 if from_left else 1) if rough else _combat.run.lives == 3, "Deliberate real sweep collision or clean dodge")
	await _steer_to(360.0,mouse)
	await _wait_for_wave(6)
	after_sweeps = _combat.run.primary_tier

func _play_mixed_waves(mouse: bool) -> void:
	var start: float = _combat._waves._wave_started_at
	await _steer_to(575.0,mouse)
	await _until(start + 5.4)
	await _steer_to(_aim_at(Vector2(438,335)),mouse)
	var fired := {}
	var counter := func():
		# Signal fires once per volley after all projectiles are appended.
		# No pre-existing projectiles after the no-fire Wraith phase.
		if fired.is_empty():
			fired[0] = _combat._cannon.pulses.size()
	_combat._cannon.fired.connect(counter)
	await _hold_fire(.80,mouse)
	_combat._cannon.fired.disconnect(counter)
	if not fired.is_empty():
		first_volley = int(fired.values()[0])
	await _steer_to(145.0,mouse)
	await _wait_for_wave(7)
	_check(_combat._range._pickups.any(func(p): return p.kind == RunState.Pickup.WEAPON), "Actual Center Flanks pickup offered")
	await _steer_to(230.0,mouse)
	await _until(_combat.run.elapsed_time + 1.4)
	after_center = _combat.run.primary_tier

func state_edges() -> void:
	for rank in [1,2,3]:
		var state := RunState.new()
		state.primary_tier = rank
		state.queue_protected_floor(4,2)
		state.settle_protected_floor()
		_check(state.protected_floor == 1,"Uncredited callback cannot grant")
		state.record_wave_clear(4)
		state.queue_protected_floor(4,2)
		_check(state.protected_floor == 1 and state.primary_tier == rank,"Grant remains queued until end of step")
		state.settle_protected_floor()
		_check(state.protected_floor == 2 and state.primary_tier == maxi(2,rank),"Below, at or above absolute floor")
		state.queue_protected_floor(4,3)
		state.settle_protected_floor()
		_check(state.protected_floor == 2,"Duplicate clear cannot mint power")
		state.try_take_hit()
		_check(state.primary_tier == 2 and state.lives == 2 and state.score == state.WAVE_CLEAR_POINTS,"Accepted hit removes only excess rank")
		_check(not state.try_take_hit() and state.primary_tier == 2,"Invulnerability ignored")
		state.collect_pickup(state.Pickup.WEAPON)
		_check(state.primary_tier == 3,"Clean pickup earns mastery headroom")
		state.collect_pickup(state.Pickup.WEAPON)
		_check(state.score == state.WAVE_CLEAR_POINTS + state.WEAPON_CAP_POINTS,"Capped pickup keeps score policy")
		state.advance(state.INVULNERABILITY_SECONDS)
		state.try_take_hit()
		_check(state.primary_tier == 2 and state.lives == 1,"Second accepted hit keeps floor")
		state.advance(state.INVULNERABILITY_SECONDS)
		state.try_take_hit()
		_check(state.lives == 0,"Third hit remains defeat")
		state.reset()
		_check(state.protected_floor == 1 and state.primary_tier == 1,"No durable power")
	# Damage then ordinary pickup then floor, not a free additive rank.
	var ordered := RunState.new()
	ordered.primary_tier = 2
	ordered.record_wave_clear(4)
	ordered.queue_protected_floor(4,2)
	ordered.try_take_hit()
	ordered.collect_pickup(ordered.Pickup.WEAPON)
	ordered.settle_protected_floor()
	_check(ordered.primary_tier == 2 and ordered.protected_floor == 2 and ordered.lives == 2,"Ordered hit and pickup precede absolute floor")

func shield_and_terminal(scene: Sortie) -> void:
	scene.retry()
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	scene.run.record_wave_clear(4)
	scene.run.queue_protected_floor(4,2)
	scene.run.settle_protected_floor()
	scene.run.collect_pickup(RunState.Pickup.WEAPON)
	Input.action_press("active_shield")
	scene._launch_terminal_bolt(scene._ship.position,Vector2.DOWN)
	scene._physics_process(STEP)
	_check(scene.run.primary_tier == 3 and scene.run.lives == 3 and not scene._reflected.is_empty(),"Actual shield reflection does not remove tier")
	for tick in 30:
		scene._physics_process(STEP)
	scene._launch_terminal_bolt(scene._ship.position,Vector2.DOWN)
	scene._physics_process(STEP)
	_check(scene.run.primary_tier == 3 and scene.run.lives == 3 and scene.run.shield_energy < scene.run.shield_capacity,"Actual absorption does not remove tier")
	Input.action_release("active_shield")
	# Existing terminal tie semantics remain independent of ungranted floor.
	scene.retry()
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	scene._waves.wave_index = 9
	scene._waves._begin_wave()
	for tick in 180:
		scene._physics_process(STEP)
		if scene._terminal != null: break
	var boss := scene._terminal
	_check(boss != null,"Actual Warden terminal")
	if boss == null: return
	boss.beat = Boss.Beat.OPEN
	boss.elapsed = 0.0
	boss.hp[Boss.Part.CORE] = 1
	# All parts use first-contact logic; remove blocking noncore targets while
	# keeping one salvage part alive away from the core-contact segment.
	boss.hp[Boss.Part.PLASMA] = 0
	boss.hp[Boss.Part.MISSILE] = 0
	scene.run.lives = 1
	scene.run.record_wave_clear(4)
	scene.run.queue_protected_floor(4,2)
	var core := boss.target_center(Boss.Part.CORE)
	scene._cannon.pulses.append(Stream.Shot.new(core + Vector2.DOWN * (boss.target_radius(Boss.Part.CORE) + 2),Vector2.UP))
	scene._launch_terminal_bolt(scene._ship.position,Vector2.DOWN)
	scene._physics_process(STEP)
	_check(scene.run.lives == 0 and boss.core_destroyed() and boss.outcome == boss.Outcome.OFFER and boss.survivors == [Boss.Part.SHIELD] and scene.run.protected_floor == 1, "Fatal core tie preserves terminal salvage outcome without floor grant")
	boss.confirm_salvage(Boss.Part.SHIELD)
	_check(scene._victory_saved and scene.run.protected_floor == 1, "Terminal confirmation does not mint power")
