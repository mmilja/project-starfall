extends "n02_belt_route_smoke.gd"

const Rig := preload("res://combat/breaker_rig.gd")
const Terminal := preload("res://combat/terminal_encounter.gd")
const Stream := preload("res://shared/projectile_stream.gd")


func verify() -> void:
	root.size = Vector2i(720, 960)
	for field in [Fields.CLASSIC, Fields.WIDE]:
		for mouse in [false, true]:
			for preserve in [true, false]:
				await open_route(field, false, "pulse_cannon", true)
				await fly(mouse)
				await fight_rig(mouse, preserve)
		for core_first in [true, false]:
			await open_boss(field)
			await same_step(core_first)
		await open_boss(field)
		await committed_contact()
	if current_scene:
		current_scene.queue_free()
	await process_frame
	print("N03 Breaker Rig failures=", failures)
	quit(int(failures > 0))


func fight_rig(mouse: bool, preserve: bool) -> void:
	var start: float = scene.run.elapsed_time
	var saw_warning := false
	var saw_sweep := false
	var saw_open := false
	var captured := {}
	for tick in 4800:
		if scene.run.lives == 0 or scene._victory_saved:
			break
		var rig := scene._terminal as Rig
		if rig != null and rig.outcome == Terminal.Outcome.OFFER:
			check(preserve and rig.survivors == [Rig.Part.WINCH], "Intact winch yields actual salvage offer")
			rig.confirm_salvage(Rig.Part.WINCH)
			break
		var aim := 484.0 if not preserve else 180.0
		var fire := not preserve
		if rig != null:
			match rig.phase:
				Rig.Phase.WARNING:
					if rig.hp[Rig.Part.WINCH] > 0:
						saw_warning = true
						if preserve:
							aim = rig.sweep.escape_x
							fire = false
						if preserve and not mouse and rig.elapsed > 0.4 and not captured.has("warning"):
							captured.warning = true
							await rig_capture("warning")
				Rig.Phase.SWEEP:
					saw_sweep = true
					aim = rig.sweep.escape_x
					fire = false
					if preserve and not mouse and not captured.has("sweep") and rig.elapsed > 2.65:
						captured.sweep = true
						await rig_capture("sweep")
				Rig.Phase.OPEN:
					saw_open = true
					aim = 360 if preserve or rig.hp[Rig.Part.WINCH] == 0 else 484
					fire = true
					if preserve and not mouse and not captured.has("open") and rig.elapsed > 0.5:
						captured.open = true
						await rig_capture("open")
		control(aim, fire, mouse)
	for action in ["primary_fire", "steer_left", "steer_right"]:
		Input.action_release(action)
	var boss := scene._terminal as Rig
	check(boss != null and boss.outcome == Terminal.Outcome.VICTORY and scene._victory_saved and scene.run.lives == 3, "Full starter route and boss clear without life loss")
	check(saw_open and (saw_warning and saw_sweep if preserve else boss.hp[Rig.Part.WINCH] == 0), "Actual alternating pattern or interrupted winch")
	check((boss.final_hp[Rig.Part.WINCH] > 0) == preserve and scene.run.pending_unlocks.has(&"anchor_shot") == preserve, "Frozen salvage matches actual winch")
	check(&"anchor_shot" not in root.get_node("LocalProfile").profile.owned_modules, "Internal fixture never banks public progress")
	print("N03 ", scene.field_name(), " mouse=", mouse, " preserve=", preserve, " boss_s=", scene.run.elapsed_time-start, " lives=", scene.run.lives, " final_hp=", boss.final_hp)


func open_boss(field: Rect2) -> void:
	var store := root.get_node("LocalProfile")
	store.profile = store.fresh_profile()
	store.profile.settings = {"Music": 0, "Effects": 0, "Warning Signals": 0, "High contrast": true, "Reduced flash": true, "Reduced shake": true}
	root.get_node("Access").apply()
	var copy := Belt.duplicate_deep(Resource.DEEP_DUPLICATE_ALL) as CombatEncounter
	copy.waves = [copy.waves[4]]
	var next := (load("res://combat/derelict_belt_fixture.tscn") as PackedScene).instantiate()
	for child in next.get_children():
		if child is AudioStreamPlayer:
			child.stream = null
	next.encounter = copy
	next.field_rect = field
	change_scene_to_node(next)
	await scene_changed
	scene = current_scene
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	check(scene._waves.validation_errors.is_empty(), "Isolated actual boss fixture validates")
	for tick in 180:
		control(180, false, false)
		if scene._terminal != null:
			break
	check(scene._terminal is Rig, "Actual terminal spawned from authored resource")


func same_step(core_first: bool) -> void:
	var rig := scene._terminal as Rig
	# Actual damage contacts through two ordinary projectile stream shots in
	# a single Sortie physics step; reverse insertion order for both outcomes.
	rig.phase = Rig.Phase.OPEN
	rig.elapsed = 0
	rig.hp = [3, 3]
	var core_shot := Stream.Shot.new(Rig.CORE_CENTER + Vector2.DOWN*29, Vector2.UP)
	var winch_shot := Stream.Shot.new(Rig.WINCH_CENTER + Vector2.DOWN*24, Vector2.UP)
	if core_first:
		scene._missiles.append(winch_shot)
		scene._missiles.append(core_shot)
	else:
		scene._missiles.append(core_shot)
		scene._missiles.append(winch_shot)
	control(180, false, false)
	check(rig.outcome == Terminal.Outcome.VICTORY and rig.final_hp == [0, 0] and rig.survivors.is_empty() and not scene.run.pending_unlocks.has(&"anchor_shot"), "Both actual missiles resolve before frozen salvage, core_first=%s" % core_first)
	check(scene._missiles.is_empty(), "Both projectiles consumed")


func committed_contact() -> void:
	var rig := scene._terminal as Rig
	# Approach the right endpoint, stay inside the committed sweep.
	for tick in 300:
		control(475, false, true)
		if rig.phase == Rig.Phase.SWEEP:
			break
	check(rig.phase == Rig.Phase.SWEEP, "Real timed commitment")
	rig.damage_part(Rig.Part.WINCH, 6)
	var prior: int = scene.run.lives
	for tick in 80:
		control(475, false, true)
		if rig.phase == Rig.Phase.OPEN:
			break
	check(rig.contacted and rig.contacts == 1 and scene.run.lives == prior - 1 and rig.phase == Rig.Phase.OPEN, "Committed sweep remains dangerous after winch loss, hits once")
	for tick in 250:
		control(475, false, true)
		check(rig.phase != Rig.Phase.SWEEP, "Destroyed winch cannot commit another sweep")


func rig_capture(cue: String) -> void:
	if "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		scene.queue_redraw()
		scene._terminal.queue_redraw()
		await RenderingServer.frame_post_draw
		var name := "n03-%s-%s.png" % [cue, scene.field_name().to_lower()]
		check(root.get_texture().get_image().save_png("user://" + name) == OK, "Exact boss capture " + name)
