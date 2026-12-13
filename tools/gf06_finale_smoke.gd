extends SceneTree

const STEP := 1.0/60
const Fixture := preload("res://combat/gf06_finale_fixture.tscn")
const FixedFixture := preload("res://combat/gf06_fixed_bastion_fixture.tscn")
const Progress := preload("res://combat/finale_progression.gd")
const Pilot := preload("dead_colony_smoke.gd")
const Sortie := preload("res://combat/sortie.gd")
const State := preload("res://combat/run_state.gd")
const Boss := preload("res://combat/command_bastion.gd")
var failures := 0
var scene: Sortie
var pilot: SceneTree
var last_first_ten := -1.0

func _initialize() -> void:
	verify.call_deferred()

func check(ok: bool,msg: String) -> void:
	if not ok:
		failures += 1
		printerr(msg)

func release() -> void:
	for action in ["steer_left","steer_right","primary_fire","secondary_fire","active_shield"]:
		Input.action_release(action)

func restart(fixed: int, floors: bool) -> void:
	release()
	scene.finale_fixed_tier = fixed
	scene.finale_floor_enabled = floors
	scene.retry()
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	check(scene.run.primary_tier == (fixed if fixed > 0 else 1) and scene.run.protected_floor == 1 and scene.run.primary_tier_cap == 10 and scene.run.missile_charges == 2 and scene.run.shield_energy == 100.0 and scene._finale.events.is_empty(),"Fresh exact fixture tier, charge, shield and ledger")
	check(scene._waves.wave_index == (3 if fixed > 0 else 0),"Fixed or natural entry selects correct encounter")

func steer_fire(target: float,fire: bool,mouse: bool) -> void:
	pilot.steer(scene._ship,target,mouse)
	if fire and absf(scene._ship.position.x-target)<6:
		Input.action_press("primary_fire")
	else:
		Input.action_release("primary_fire")
	scene._physics_process(STEP)

func verify() -> void:
	root.size = Vector2i(720,960)
	pilot = Pilot.new()
	var store := root.get_node("LocalProfile")
	store.profile = store.fresh_profile()
	store.profile.settings["Music"] = 0
	store.profile.settings["Effects"] = 0
	store.profile.settings["Reduced flash"] = true
	store.profile.settings["Reduced shake"] = true
	store.profile.settings["Gameplay Effects"] = "Low"
	store.profile.settings["High contrast"] = true
	store.profile.settings["Warning outlines"] = true
	store.profile.settings["UI scale"] = 175
	store.profile.owned_modules.append("plasma_spreader")
	root.get_node("Access").apply()
	var baseline_profile: Dictionary = store.profile.duplicate(true)
	state_edges()
	scene = Fixture.instantiate() as Sortie
	for player in scene.find_children("*","AudioStreamPlayer",true,false):player.stream = null
	change_scene_to_node(scene)
	await scene_changed
	check(scene._waves.validation_errors.is_empty() and scene._finale_fixture_enabled(),"Internal Final Armada fixture validates")
	var capture := "--capture" in OS.get_cmdline_user_args()
	var capture_only := "--capture-only" in OS.get_cmdline_user_args()
	for gear in (["pulse_cannon"] if capture_only else ["pulse_cannon","plasma_spreader"]):
		store.profile.equipment.primary = gear
		for mouse in ([false] if capture_only else [false,true]):
			for scenario in ([0,2,3] if capture_only else range(5)):
				# 0 clean all, 1 Relay miss, 2 Relay miss plus two hits,
				# 3 all miss plus two hits with floors, 4 without floors.
				restart(0,scenario != 4)
				var result := await natural(scenario,mouse,capture)
				var expected: Array = [[4,7,10],[4,6,9],[4,5,7],[3,4,6],[3,4,5]][scenario]
				check(result == expected,"Actual three clear ranks scenario "+gear+" "+str(scenario)+" "+str(result))
				if scene._waves.wave_index == 3 and scene.run.lives > 0:
					await fight_boss(mouse,gear+"-natural-"+str(scenario),capture)
	# Check the actual fast Picket branch and early formation interruption
	# without collecting optional offers. They may not gate clear.
	store.profile.equipment.primary = "pulse_cannon"
	await fast_entry()
	if not capture_only:
		clear_contact_edges()
	for player in scene.find_children("*","AudioStreamPlayer",true,false):player.stop()
	await process_frame
	OS.delay_msec(75)
	await process_frame
	for player in scene.find_children("*","AudioStreamPlayer",true,false):player.stream = null
	scene = FixedFixture.instantiate() as Sortie
	for player in scene.find_children("*","AudioStreamPlayer",true,false):player.stream = null
	change_scene_to_node(scene)
	await scene_changed
	check(scene.run.primary_tier == 8 and scene._waves.wave_index == 3,"Separate fixed boss fixture opens at tier eight")
	# Fixed comparison is isolated; each entry starts centered, full
	# charge/shield and three lives. No previous wave credit is present.
	for gear in ["pulse_cannon","plasma_spreader"]:
		store.profile.equipment.primary = gear
		for mouse in ([false] if capture_only else [false,true]):
			for tier in ([6,10] if capture_only else [6,7,8,10]):
				restart(tier,true)
				await fight_boss(mouse,gear+"-fixed-"+str(tier),capture)
				check(scene._finale.events.is_empty(),"Fixed entry does not earn natural credits")
	store.profile.equipment.primary = baseline_profile.equipment.primary
	restart(0,true)
	check(store.profile == baseline_profile,"Internal victories never publish profile or route progression")
	for player in scene.find_children("*","AudioStreamPlayer",true,false):player.stop()
	await process_frame
	OS.delay_msec(75)
	await process_frame
	for player in scene.find_children("*","AudioStreamPlayer",true,false):player.stream = null
	var context := root.get_node("LaunchContext")
	store.profile.sector_records["event_horizon"] = {"best_score":100}
	context.launch("final_armada")
	await scene_changed
	var live := current_scene as Sortie
	check(live.sector_id == &"final_armada" and not live._finale_fixture_enabled() and live.run.primary_tier == 1 and live.run.primary_tier_cap == 3 and live.run.protected_floor == 1,"Regular Final Armada launch unchanged")
	for player in live.find_children("*","AudioStreamPlayer",true,false):player.stop()
	await process_frame
	OS.delay_msec(75)
	await process_frame
	for player in live.find_children("*","AudioStreamPlayer",true,false):player.stream = null
	live.queue_free()
	await process_frame
	await create_timer(.1).timeout
	pilot.free()
	print("GF06 checks: ",failures," failures")
	quit(int(failures > 0))

func natural(scenario: int, mouse: bool, capture: bool) -> Array:
	var rough := scenario >= 2
	var miss_all := scenario >= 3
	var miss_relay := scenario >= 1
	var clears := []
	var lost := []
	var captured := {}
	var first_ten := -1.0
	var hit_signal := func(cause,lives):lost.append([scene._waves.wave_index,cause,lives,scene.run.elapsed_time,scene.run.primary_tier])
	scene.run.life_lost.connect(hit_signal)
	# Actual launched secondary and ordinary Relay Wall refill are retained.
	var launch := InputEventAction.new()
	launch.action = &"secondary_fire"
	launch.pressed = true
	scene._unhandled_input(launch)
	check(scene.run.missile_charges == 1,"Actual starter charge spent")
	for tick in 4200:
		var wave: int = scene._waves.wave_index
		if wave == 3 or scene.run.lives == 0: break
		var age: float = scene.run.elapsed_time-scene._waves._wave_started_at
		var target := 360.0
		var fire := false
		match wave:
			0:
				target = 280.0 if miss_all else 430.0
			1:
				target = 155.0 if miss_relay else 570.0
				if rough and scene.run.lives == 3 and age < 4.5:
					target = 272.0
				if age >= 4.5:
					for id: StringName in [&"beacon_bastion",&"outer_signal",&"outer_first",&"outer_second"]:
						var enemy = scene._waves._member(id,scene.run.elapsed_time)
						if enemy != null:
							target = enemy.position.x
							fire = true
							break
			2:
				target = 360.0
				if not miss_all and age >= 4.4 and age < (7.85 if rough else 5.25):
					target = 504.0
				if age >= 7.85 and age < 9.0:
					target = 216.0
					fire = true
				if rough and miss_all and age >= 9.0 and scene.run.lives == 2:
					target = 216.0
		steer_fire(target,fire,mouse)
		if scene.run.primary_tier == 10 and first_ten < 0:
			first_ten = scene.run.elapsed_time
		if scene._finale.active_offer >= 0 and not captured.has(wave):
			captured[wave] = true
			if capture and not mouse and scenario == 3:
				scene.queue_redraw()
				await RenderingServer.frame_post_draw
				check(root.get_texture().get_image().save_png("user://gf06-offer-%d.png" % wave) == OK,"Actual visible optional pickup")
		if scene._waves.wave_index != wave:
			clears.append(scene.run.primary_tier)
			print("GF06 clear gear=",scene._cannon.module_id," scenario=",scenario," mouse=",mouse," wave=",wave," tier=",scene.run.primary_tier," floor=",scene.run.protected_floor," lives=",scene.run.lives," age=",age+STEP)
	scene.run.life_lost.disconnect(hit_signal)
	last_first_ten = first_ten
	release()
	print("GF06 natural gear=",scene._cannon.module_id," scenario=",scenario," mouse=",mouse," ranks=",clears," losses=",lost," first_ten=",first_ten," entry=",scene.run.primary_tier," lives=",scene.run.lives," ammo=",scene.run.missile_charges," events=",scene._finale.events)
	check(scene._waves.wave_index == 3 and scene.run.lives == (1 if rough else 3),"Natural flight reaches real boss with expected lives")
	check(Rect2(Vector2.ZERO,root.get_visible_rect().size).encloses(scene._loadout_label.get_global_rect()) and "tier %d / 10" % scene.run.primary_tier in scene._loadout_label.text,"Actual max-scale tier HUD inside viewport")
	check(scene.run.missile_charges == 2,"Original Relay Wall refill preserved")
	check(scene._finale.offered.size() == 3 and scene._finale.collected.size() == (0 if miss_all else (2 if miss_relay else 3)) and scene._finale.beat.size() == 3 and scene._finale.cleared.size() == 3 and scene._finale.active_offer == -1,"Three real offers, correct collects, beats and clears, no carried pickup")
	check(not scene._finale.events.any(func(e):return e.kind == "unoffered"),"No valid route lacks offer")
	if scenario == 0:
		check(first_ten >= 0 and is_equal_approx(first_ten,scene.run.elapsed_time),"Ten first reached at final clear")
	else:
		check(first_ten < 0,"No unexpected Tier 10")
	if rough:
		check(lost.size()==2 and lost[0][0] == 1 and lost[1][0] == 2,"Real authored hits occur in Relay and Fleet")
	return clears

func fight_boss(mouse: bool, label: String, capture: bool) -> void:
	release()
	# Standardise entry position in the fixed comparison; natural entry
	# retains its real state and simply steers to the safe center route.
	var entry_tier := scene.run.primary_tier
	var entry_lives := scene.run.lives
	var entry_charge := scene.run.missile_charges
	var entry_shield := scene.run.shield_energy
	for tick in 180:
		if scene._terminal != null: break
		steer_fire(360,false,mouse)
	var boss := scene._terminal as Boss
	var boss_entry_ten := scene.run.elapsed_time-last_first_ten if "natural" in label and last_first_ten >= 0 else -1.0
	check(scene.run.primary_tier == entry_tier and scene.run.lives == entry_lives,"Actual spawn retains entry tier and lives")
	check(boss != null,"Real Command Bastion spawn")
	if boss == null:return
	var bolts := [0]
	var curves := [0]
	var on_bolt := func(_a,_b):bolts[0]+=1
	var on_curve := func(_a):curves[0]+=1
	boss.bolt_launched.connect(on_bolt)
	boss.curve_launched.connect(on_curve)
	var openings := 0
	var was_open := false
	var start := scene.run.elapsed_time
	var warning_captured := false
	var open_captured := false
	for tick in 3600:
		var open := boss.exposed(0)
		if open and not was_open: openings += 1
		was_open = open
		if capture and not mouse and not warning_captured and boss.elapsed > .5 and boss.elapsed < Boss.LEAD:
			warning_captured = true
			scene.queue_redraw()
			await RenderingServer.frame_post_draw
			check(root.get_texture().get_image().save_png("user://gf06-%s-warning.png" % label) == OK,"Boss warning capture")
		if capture and not mouse and open and not open_captured:
			open_captured = true
			scene.queue_redraw()
			await RenderingServer.frame_post_draw
			check(root.get_texture().get_image().save_png("user://gf06-%s-open.png" % label) == OK,"Boss opening capture")
		steer_fire(360,open,mouse)
		if boss.core_destroyed() or scene.run.lives == 0:break
	release()
	print("GF06 boss label=",label," mouse=",mouse," entry=",entry_tier," lives=",entry_lives," charges=",entry_charge," shield=",entry_shield," time_at_ten_before_boss=",boss_entry_ten," openings=",openings," bolts=",bolts[0]," curves=",curves[0]," seconds=",scene.run.elapsed_time-start," final_lives=",scene.run.lives," hp=",boss.hp)
	check(boss.core_destroyed() and scene.run.lives == entry_lives and openings > 0 and bolts[0]+curves[0]>0,"Readable boss route survives and sees actual attack")
	boss.bolt_launched.disconnect(on_bolt)
	boss.curve_launched.disconnect(on_curve)

func state_edges() -> void:
	var run := State.new()
	run.primary_tier_cap = 10
	run.record_wave_clear(0)
	check(run.queue_tier_credit(&"beat") and not run.queue_tier_credit(&"beat"),"No duplicate beat")
	run.queue_tier_credit(&"optional",true)
	run.queue_tier_credit(&"clear")
	run.queue_protected_floor(0,2)
	run.try_take_hit()
	var result := run.settle_protected_floor()
	check(run.primary_tier == 4 and run.protected_floor == 2 and run.lives == 2 and result.credits.size() == 3,"Damage precedes settled credits and floor")
	run.primary_tier = 10
	var score := run.score
	run.queue_tier_credit(&"autoCap")
	run.queue_tier_credit(&"optionalCap",true)
	run.settle_protected_floor()
	check(run.primary_tier == 10 and run.score == score+State.WEAPON_CAP_POINTS,"Auto cap grants no score, optional uses old cap policy")
	run.advance(State.INVULNERABILITY_SECONDS)
	run.lives = 1
	run.record_wave_clear(1)
	run.queue_tier_credit(&"fatalCredit")
	run.queue_protected_floor(1,4)
	run.try_take_hit()
	result = run.settle_protected_floor()
	check(run.lives == 0 and run.protected_floor == 2 and result.discarded and run.primary_tier == 9,"Fatal step discards credits and floor")
	run.reset()
	check(run.primary_tier == 1 and run.protected_floor == 1 and run._tier_credits.is_empty(),"Fresh reset clears all authored credit IDs")
	var progression := Progress.new()
	progression.reset(true)
	progression.offered[0] = true
	progression.active_offer = 0
	run.record_wave_clear(0)
	progression.on_clear(run,0)
	progression.on_clear(run,0)
	result = run.settle_protected_floor()
	check(result.credits.size() == 2 and run.primary_tier == 3 and progression.active_offer == -1 and progression.beat.size() == 1,"Skipped beat and missed offer settle once on actual clear boundary")

func fast_entry() -> void:
	restart(0,true)
	for tick in 2400:
		var wave: int = scene._waves.wave_index
		if wave >= 2 or scene.run.lives == 0:break
		var aim := 280.0 if wave == 0 else 155.0
		var fire := false
		var choices := [&"signal_wing",&"signal_rook"] if wave == 0 else [&"outer_signal",&"beacon_bastion",&"outer_first",&"outer_second"]
		for id in choices:
			var enemy = scene._waves._member(id,scene.run.elapsed_time)
			if enemy == null or enemy.visibility < 1.0:continue
			aim = enemy.position.x
			# Avoid the optional lane while deliberately taking the
			# target-first path; no artificial delay or spawn edits.
			if wave == 1 and id == &"beacon_bastion" and not scene._waves.core_is_open(enemy):
				aim = 420.0
				fire = false
			else:
				fire = true
			break
		steer_fire(aim,fire,true)
	release()
	check(scene._waves.wave_index == 2 and scene.run.lives > 0 and scene._finale.offered.size() == 2 and scene._finale.cleared.size() == 2 and scene._finale.active_offer == -1,"Actual early target-first branch offers and expires both pickups")
	var beat_times := []
	for e in scene._finale.events:
		if e.kind == "beat":beat_times.append(e.time)
	print("GF06 fast alternate entry=",scene.run.primary_tier," beat_times=",beat_times," lives=",scene.run.lives," events=",scene._finale.events)

func clear_contact_edges() -> void:
	for fatal in [false,true]:
		restart(0,true)
		scene._waves.wave_index = 2
		scene._waves._begin_wave()
		scene.run.primary_tier = 5
		scene.run.protected_floor = 4
		for i in range(645):
			var age: float = scene.run.elapsed_time
			if age + STEP >= 10.75 - .000001:
				if fatal:
					scene.run.lives = 1
				# Controlled extra already-committed hostile contact. This
				# is an ordering fixture, not a natural-route observation.
				scene._launch_linked(&"gf06_order_probe",scene._ship.position,scene.run.elapsed_time-STEP)
				steer_fire(360,false,true)
				break
			var target := 216.0 if age >= 7.85 and age < 9.0 else 360.0
			steer_fire(target,age >= 7.85 and age < 9.0,true)
		check(scene._waves.wave_index == 3 and scene.run.lives == (0 if fatal else 2),"Real Fleet Gate clear and controlled committed contact in same step")
		check(scene.run.primary_tier == (5 if fatal else 6) and scene.run.protected_floor == (4 if fatal else 6),"Same-step damage before credit, fatal discards grant")
		var summary: Dictionary = scene._finale.events.back()
		check(summary.kind == "settled" and summary.discarded == fatal,"End-of-step actual settlement logged")
