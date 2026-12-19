extends "n04_normal_campaign_smoke.gd"

const Fit := preload("res://profile/core_fit_contract.gd")
const Utility := preload("res://combat/utility_progression.gd")
const Ledger := preload("res://combat/secondary_specialization.gd")
const Director := preload("res://combat/wave_director.gd")
const Hardware := preload("res://art/vanguard/fittings.gd")
const PATH := "user://c16-probe/e17r-selected.save"
const BANK := "user://c16-probe/e17r-bank.save"
const STEP := 1.0 / 60.0
const MUZZLE := Transform2D(0.0, Vector2(360, 800))
const BOUNDS := Rect2(0, 0, 720, 960)
const PLANS := [
	["pulse_cannon", "missile_burst", "standard_shield"],
	["plasma_spreader", "sweep_disc", "engine_accelerator"],
	["warden_plasma_cannon", "warden_missile_rack", "reflection_lens"],
	["flare_cannon", "relay_pod", "vector_lens"],
	["threadbeam", "rail_capacitor", "flux_regulator"],
	["crossline_cannon", "interceptor_pod", "warden_shield_core"],
	["pulse_cannon", "signal_dart", "quick_charge_cell"],
	["plasma_spreader", "anchor_shot", "standard_shield"]]
var primary_count := 0
var secondary_count := 0
var induction_count := 0
var pair_count := 0


func draft(store: Node, primary: String, secondary: String, utility: String, sp: String, up: String) -> Dictionary:
	var value := Fit.current_draft(store)
	value.gear = {"primary": primary, "secondary": secondary, "utility": utility}
	value.secondary_path = sp
	value.utility_path = up
	return value


func mount(store: Node, value: Dictionary) -> Sortie:
	var selected := Fit.inspect(store, Fit.ROUTE, value)
	check(selected.ok, "Explicit fit available: " + str(value.gear) + " / " + str(selected.get("reason")))
	if not selected.ok: return null
	var session: Session = Session.from_title(store, Fit.ROUTE, false, true)
	var scene := Fit.scene_for(selected.fit).instantiate() as Sortie
	scene.sector_id = Fit.ROUTE
	scene.encounter = store.catalog.sectors[Fit.ROUTE].encounter
	check(scene.configure_core_campaign_sortie(store, "", {}, session, selected.fit), "Actual selected fixture dispatcher matches owned stable secondary")
	for audio in scene.find_children("*", "AudioStreamPlayer", true, false): audio.stream = null
	root.add_child(scene)
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	check(scene.selected_core_fit() == selected.fit and scene.selected_core_fit().is_read_only() and scene.normal_campaign_attempt().entry.is_read_only() and scene._ledger != null and scene._ledger.path() == Fit.secondary_enum(value.secondary_path), "Same N04 immutable selected origin entry, real secondary path")
	check(scene.run.primary_tier_cap == 10 and scene.run.primary_tier == 3 and scene.run.passive_shield_cap == 3 and scene.run.passive_shields == 0 and not "shield_energy" in scene.run and scene.run.missile_charges == scene.run.missile_capacity and scene._cannon.module_id == value.gear.primary, "Actual rank cap 10, stock charge, zero shield and selected primary")
	check(not scene.run.has_method("enable_internal_shield_reserve"),"Obsolete fourth slot method absent")
	check(scene.run.passive_shield_cap == 3, "Selected fits cannot enable internal fourth slot even through the reserve helper")
	return scene


func dispose(scene: Sortie) -> void:
	for audio in scene.find_children("*", "AudioStreamPlayer", true, false):
		audio.stop()
		audio.stream = null
	scene.queue_free()
	await process_frame


func earn(scene: Sortie) -> void:
	# Actual authored wave/priority events from E01/E09, equivalent setup
	# kills for comparison only (not a player-skill claim or new rank source).
	var adaptive := scene._adaptive_pickup
	scene._adaptive_pickup = null
	var seconds := 0.0
	var stock: int = scene.run.missile_charges
	var tier: int = scene.run.primary_tier
	var utility_only := false
	var secondary_only := false
	for i in 4500:
		seconds += 0.05
		scene._waves.advance(seconds)
		scene._threats.advance(scene._waves.live_enemies, seconds, scene._ship.position, scene._ship.position)
		scene._bolts.clear()
		for enemy in scene._waves.live_enemies.duplicate():
			scene._waves.damage(enemy, enemy.health)
		var prior_utility: int = scene._utility.rank
		var prior_secondary: int = scene._ledger.rank()
		scene._waves.resolve_clear()
		scene._settle_tier_progression()
		scene._ledger.settle(scene.run.is_alive())
		utility_only = utility_only or (scene._utility.rank > prior_utility and scene._ledger.rank() == prior_secondary)
		secondary_only = secondary_only or (scene._ledger.rank() > prior_secondary and scene._utility.rank == prior_utility)
		if scene._waves.wave_index >= 9: break
	var fit := scene.selected_core_fit()
	check(scene._waves.wave_index == 9 and scene._ledger.rank() == 5 and scene._utility.rank == (1 if fit.utility_path == "Stock" else 5), "Independent actual authored milestone proof reaches each existing ledger")
	check(scene.run.missile_charges == stock and scene.run.primary_tier == tier and scene.run.passive_shields == 0 and scene.run.passive_shield_cap == 3, "No proof credits free primary rank, ammo, shield, or cap")
	check(secondary_only and (fit.utility_path == "Stock" or utility_only), "Actual distinct authorship proof independently raises each fitted ledger")
	scene._waves._time = scene.run.elapsed_time
	scene._waves.wave_index = 0
	scene._waves._begin_wave()
	scene._range.reset()
	scene._adaptive_pickup = adaptive
	scene._bolts.clear()


func pickup(scene: Sortie, kind: int, dx := 0.0) -> bool:
	var at := scene._ship.position
	var before: Dictionary = scene.run.pickup_values()
	scene._range._add_pickup(kind, at + Vector2(dx, 0))
	scene._range.advance_pickups(STEP, scene.field_rect, at, at)
	return before != scene.run.pickup_values()


func primary_probe(scene: Sortie, tier: int) -> void:
	scene.run.primary_tier = tier
	var primary := scene.control_action(&"primary_fire")
	Input.action_release(primary)
	scene._cannon.reset()
	scene._cannon.advance(STEP, MUZZLE, BOUNDS, Callable(), tier, Callable())
	Input.action_press(primary)
	if scene._cannon.module_id == "threadbeam":
		var definition := EnemyDefinition.new()
		definition.health = 1000
		definition.radius = 10.0
		var spawn := SpawnEvent.new()
		spawn.id = &"selected-fitting-ray-control"
		var course := FlightRoute.new()
		course.points = PackedVector2Array([MUZZLE.origin + Vector2.UP * 130])
		var target := Director.LiveEnemy.new(999, spawn, definition, course, false, 0.0)
		scene._waves.live_enemies.clear()
		scene._waves.live_enemies.append(target)
		scene._reset_beam()
		for i in 60: scene._advance_beam(STEP, MUZZLE, BOUNDS)
		check(scene._threadbeam_profile_enabled and scene._beam_enemy == target and target.health < 1000 and scene._beam_profile_rank == (tier if tier >= 4 else 0), "Actual bounded Threadbeam contact at T%d" % tier)
		scene._waves.live_enemies.clear()
	else:
		var fired := [0]
		var record := func(): fired[0] += 1
		scene._cannon.fired.connect(record)
		for i in 12: scene._cannon.advance(STEP, MUZZLE, BOUNDS, Callable(), tier, Callable())
		check(fired[0] > 0 and not scene._cannon.pulses.is_empty(), "Actual selected %s volley at T%d" % [scene._cannon.module_id, tier])
		scene._cannon.fired.disconnect(record)
	Input.action_release(primary)
	scene._cannon.reset()
	scene._reset_beam()
	primary_count += 1


func paid(scene: Sortie, mouse: bool) -> void:
	var before := scene.run.missile_charges
	var fit := scene.selected_core_fit()
	var score := scene.run.score
	var tier := scene.run.primary_tier
	if scene._secondary == "interceptor_pod":
		var at := scene._ship.position
		scene._launch_terminal_bolt(at + Vector2(0, -70), Vector2.DOWN)
		scene._launch_heavy(at + Vector2(10, -100))
	secondary_input(scene, mouse)
	if scene._secondary == "interceptor_pod":
		scene._physics_process(STEP)
		check(scene._bolts.any(func(bolt): return not bolt.shieldable), "Paid interceptor cannot clear the unshieldable bolt")
	elif scene._secondary == "sweep_disc":
		check(scene._discs.size() == 1, "Actual selected sweep launch")
	elif scene._secondary == "anchor_shot":
		check(scene._anchors.size() == 1, "Actual selected anchor placement")
	elif scene._secondary == "relay_pod":
		check(scene._pods.size() == 1, "Actual selected delayed pod")
	elif scene._secondary == "rail_capacitor" and fit.secondary_path == "B":
		check(scene._pending_rail != null or not scene._missiles.is_empty(), "Actual selected rail warning or shot")
	else:
		check(not scene._missiles.is_empty(), "Actual selected projectile family: " + scene._secondary)
	check(scene.run.missile_charges == before - 1 and scene.run.score == score and scene.run.primary_tier == tier, "One actual paid input, no free score/rank/capacity")


func utility_witness(scene: Sortie) -> void:
	var fit := scene.selected_core_fit()
	var u: String = fit.gear.utility
	var path: String = fit.utility_path
	check(scene._utility.snapshot().id == u and scene._utility.snapshot().path == path and scene._utility.rank == 5, "Actual selected utility path and earned rank")
	match u:
		Utility.RIG:
			check(scene._utility.reach_bonus(Run.Pickup.WEAPON) == (8.0 if path == "A" else 2.0), "Selected Rig retrieval tradeoff")
		Utility.ENGINE:
			check(scene._ship.straight_movement_modifier.is_valid() and is_equal_approx(scene._ship.straight_movement_modifier.call(), scene._utility.steering(false)), "Actual selected steering modifier")
		Utility.Focus.ID:
			check(scene._cannon.own_pattern_width.is_valid() and scene._cannon.own_pattern_width.call() == Utility.Focus.width(5, path), "Exact selected projectile width")
		Utility.Vector.ID:
			scene._ship.reset_to_center()
			Input.action_release(&"steer_right")
			scene._ship._physics_process(STEP)
			Input.action_press(&"steer_right")
			scene._ship._physics_process(STEP)
			Input.action_release(&"steer_right")
			check(scene._ship.straight_lateral_ratio > 0.9 and scene._cannon.own_motion_heading.is_valid() and is_equal_approx(scene._cannon.own_motion_heading.call(), Utility.Vector.bias(5, path, scene._ship.straight_lateral_ratio)), "Exact selected signed motion heading from actual right steering")
		Utility.SHIELD:
			check(scene._utility.reach_bonus(Run.Pickup.SHIELD) == 8.0 and scene.run.passive_shield_cap == 3, "Selected retrieval B only, cap three")
		Utility.FLUX:
			var weapon := scene._range._pickup_at(Run.Pickup.WEAPON, scene._ship.position)
			check(weapon.fall_speed == scene._utility.fall_speed(Run.Pickup.WEAPON, 180.0), "Actual selected Flux item travel snapshot")
		Utility.SUPPLY:
			var ammo := scene._range._pickup_at(Run.Pickup.MISSILE, scene._ship.position)
			check(ammo.fall_speed == scene._utility.fall_speed(Run.Pickup.MISSILE, 180.0) and ammo.reach_at_spawn == scene._utility.reach_bonus(Run.Pickup.MISSILE), "Actual selected ammo fall/reach captured at spawn")
			var score := scene.run.score
			scene.run.missile_charges = 0
			for i in scene.run.missile_capacity + 1: pickup(scene, Run.Pickup.MISSILE)
			check(scene.run.missile_charges == scene.run.missile_capacity and scene.run.score == score, "Physical Supply ammo remains finite; no at-cap score or extra capacity")


func verify() -> void:
	var live := root.get_node("LocalProfile")
	var untouched: Dictionary = live.profile.duplicate(true)
	var store := fresh(PATH)
	var owned: Dictionary = store.profile.duplicate(true)
	# Explicit isolated catalog-ownership control, not new real user awards.
	owned.owned_modules.append_array(Fit.Modules.RECOVERIES)
	owned.preset_slots[0] = {"name": "Reach and retrieval", "gear": {"primary": "plasma_spreader", "secondary": "interceptor_pod", "utility": "warden_shield_core"}, "style": "orbital_standard", "choices": {}}
	owned.preset_slots[1] = {"name": "Old unavailable", "gear": {"primary": "missing_primary", "secondary": "missile_burst", "utility": "standard_shield"}, "style": "orbital_standard", "choices": {}}
	check(store.save_profile(owned) == OK and store.load_profile() == OK, "Isolated owned and stale preset fixture, including existing style recovery")
	var original: Dictionary = store.profile.duplicate(true)
	var admits := 0
	var rejects := 0
	for p in Fit.Modules.SLOT_MODULES.primary:
		for s in Fit.Modules.SLOT_MODULES.secondary:
			for u in Fit.Modules.SLOT_MODULES.utility:
				for sp in Fit.PATHS:
					for up in Fit.PATHS:
						var r := Fit.inspect(store, Fit.ROUTE, draft(store, p, s, u, sp, up))
						if r.ok: admits += 1
						else: rejects += 1
	check(admits == 2112 and rejects == 1344, "Exact sparse 6×8×8×3×3 internal eligibility matrix, not pair dominance proof")
	var shallow: Dictionary = Fit.inspect(store, Fit.ROUTE, Fit.current_draft(store)).fit.duplicate(true)
	shallow.make_read_only()
	check(not Fit.verify(store, Fit.ROUTE, shallow), "Shallow frozen copy with mutable nested gear is not an immutable fit")
	check(not Fit.inspect(store, Session.CHAIN[1], Fit.current_draft(store)).ok and not Fit.inspect(live, Fit.ROUTE, Fit.current_draft(live)).ok and Session.from_title(store, Fit.ROUTE, true, true) == null, "Unqualified sector, live store and selected-fit campaign origin denied")
	check(not Fit.inspect(store, Fit.ROUTE, draft(store, "threadbeam", "missile_burst", "reflection_lens", "Stock", "A")).ok and not Fit.inspect(store, Fit.ROUTE, draft(store, "threadbeam", "missile_burst", "vector_lens", "Stock", "A")).ok, "Both ray-incompatible roles denied")
	check(not Fit.inspect(store, Fit.ROUTE, draft(store, "pulse_cannon", "missile_burst", "induction_coil", "A", "B")).ok and not Fit.inspect(store, Fit.ROUTE, draft(store, "pulse_cannon", "sweep_disc", "induction_coil", "Stock", "B")).ok, "Ranked or non-stock-travel Induction denied")
	# Actual guarded UI, raw stale preset remains visible and disabled rather
	# than being silently converted to a starter. Explicit valid preset/paths.
	Route.open_normal_title(self, store)
	await scene_changed
	current_scene.options.get_node("OrbitalEquipmentQualification").pressed.emit()
	await scene_changed
	var briefing := current_scene
	var source: OptionButton = briefing.options.get_node("FitSource")
	source.select(2)
	source.item_selected.emit(2)
	await process_frame
	await process_frame
	check(briefing._fit_launch.disabled and briefing._fit_status.text.contains("missing_primary") and briefing._fit_draft.gear.primary == "missing_primary", "Actual stale preset displayed; automatic fallback prohibited")
	briefing._fit_launch.pressed.emit()
	check(current_scene == briefing, "Unavailable fit callback refuses launch")
	source = briefing.options.get_node("FitSource")
	source.select(1)
	source.item_selected.emit(1)
	await process_frame
	await process_frame
	var sp: OptionButton = briefing.options.get_node("FitSecondaryPath")
	var up: OptionButton = briefing.options.get_node("FitUtilityPath")
	sp.select(1); sp.item_selected.emit(1)
	up.select(1); up.item_selected.emit(1)
	check(briefing._fit_launch.disabled and briefing._fit_status.text.contains("fourth slot"), "Actual cap-four path rejected in picker")
	up.select(2); up.item_selected.emit(2)
	check(not briefing._fit_launch.disabled, "Actual owned retrieval B + interceptor A explicitly admitted")
	briefing._fit_launch.pressed.emit()
	await scene_changed
	var actual := current_scene as Sortie
	await quiet(actual)
	var selected := actual.selected_core_fit()
	var live_primary := actual._fittings.get_node("Primary") as Sprite2D
	var live_secondary := actual._fittings.get_node("Secondary") as Sprite2D
	var live_utility := actual._fittings.get_node("Utility") as Sprite2D
	check(live_primary.texture==Hardware.core_hardware_texture("%s_t3"%selected.gear.primary) and
		live_secondary.texture==Hardware.core_hardware_texture(selected.gear.secondary) and
		live_utility.texture==Hardware.core_hardware_texture(selected.gear.utility),
		"Actual selected launch displays the same exposed hardware as the Core Hangar")
	check(live_primary.position==Vector2(0,-16) and live_secondary.position==Vector2(13,12) and
		live_utility.position==Vector2(0,13) and actual._muzzle.position==Vector2(0,-23),
		"Actual combat fittings and gameplay muzzle anchors are unchanged")
	check(selected.gear == owned.preset_slots[0].gear and selected.secondary_path == "A" and selected.utility_path == "B" and actual.normal_campaign_attempt().origin.kind == "standalone" and actual._ledger.path() == Ledger.Path.A, "Actual selected snapshot preserves owned preset without equipping it")
	earn(actual)
	paid(actual, true)
	var attempt := actual.normal_campaign_attempt()
	actual.set("comparison_path", Ledger.Path.B)
	var held := actual.control_action(&"secondary_fire")
	Input.action_press(held)
	actual.retry()
	await quiet(actual)
	check(actual.selected_core_fit() == selected and actual._ledger.path() == Ledger.Path.A and actual._ledger.rank() == 1 and actual._utility.rank == 1 and actual.normal_campaign_attempt().receipt != attempt.receipt and actual.normal_campaign_attempt().origin == attempt.origin and actual.run.missile_charges == 1 and actual.run.passive_shields == 0 and actual.run.primary_tier == 3, "Actual selected Retry freezes both branches and owned fit, rotates seed, resets independent ranks/resources")
	var event := InputEventAction.new()
	event.action = held
	event.pressed = true
	actual._unhandled_input(event)
	actual._physics_process(STEP)
	check(actual.run.missile_charges == 1, "Held actual bound secondary across Retry cannot spend new stock")
	Input.action_release(held)
	event.pressed = false
	actual._unhandled_input(event)
	secondary_input(actual, false)
	actual._physics_process(STEP)
	check(actual.run.missile_charges == 0, "Fresh released then keyboard press spends exactly one")
	check(store.profile == original, "Selected fit and Retry never rewrite equipment/preset or award ownership")
	await dispose(actual)
	var cold := Store.new()
	cold.save_path = PATH
	check(cold.load_profile() == OK and cold.profile == original and Fit.preset_draft(cold, 1).gear.primary == "missing_primary", "Cold owned and stale presets preserved exactly")
	cold.free()
	# Six primary shapes at low, target and high tiers with actual dispatch.
	for p in Fit.Modules.SLOT_MODULES.primary:
		var scene := mount(store, draft(store, p, "missile_burst", "standard_shield", "Stock", "Stock"))
		if scene == null: quit(1); return
		for tier in [1, 8, 10]: primary_probe(scene, tier)
		await dispose(scene)
	# Each of eight paid secondary solvers, both A/B branches, exercised with
	# representative coherent utilities (Shield Carrier only B).
	for plan in PLANS:
		for path in ["A", "B"]:
			var u: String = plan[2]
			var utility_path: String = "B" if u == Utility.SHIELD else path
			var scene := mount(store, draft(store, plan[0], plan[1], u, path, utility_path))
			if scene == null: quit(1); return
			earn(scene)
			utility_witness(scene)
			paid(scene, path == "B")
			check(scene.run.passive_shield_cap == 3, "Ranked pair never exceeds cap three")
			secondary_count += 1
			await dispose(scene)
	# Induction must interoperate with exactly the four actual stock marker
	# streams; all ranked pair variants were rejected by admission.
	for s in Utility.Induction.COMPATIBLE:
		for path in ["A", "B"]:
			var scene := mount(store, draft(store, "pulse_cannon", s, Utility.Induction.ID, "Stock", path))
			if scene == null: quit(1); return
			earn(scene)
			paid(scene, path == "B")
			var expected := Utility.Induction.snapshot(s, 5, path)
			check(scene._missiles.all(func(shot): return shot.induction_profiled and shot.profile_speed == expected.speed and shot.profile_range == expected.range), "Actual stock marked finite Induction travel: " + s)
			induction_count += 1
			await dispose(scene)
	# Both distinct paid Interceptor geometries with the cap-three retrieval
	# role on all six primaries and three controlled tier buffer conditions.
	for p in Fit.Modules.SLOT_MODULES.primary:
		for tier in [1, 8, 10]:
			for path in ["A", "B"]:
				var scene := mount(store, draft(store, p, "interceptor_pod", Utility.SHIELD, path, "B"))
				if scene == null: quit(1); return
				earn(scene)
				scene.run.primary_tier = tier
				var at := scene._ship.position
				for offset in [Vector2(0, -195), Vector2(30, -185), Vector2(-113, -55), Vector2(113, -55), Vector2(-16, -70)]:
					scene._launch_terminal_bolt(at + offset, Vector2.DOWN)
				scene._launch_heavy(at + Vector2(12, -102))
				var far := [scene._bolts[0].serial, scene._bolts[1].serial]
				var wings := [scene._bolts[2].serial, scene._bolts[3].serial]
				secondary_input(scene, path == "B")
				scene._physics_process(STEP)
				check(scene.run.missile_charges == 0 and scene._bolts.size() == 3 and scene._bolts.filter(func(bolt): return bolt.serial in far).size() == (0 if path == "A" else 2) and scene._bolts.filter(func(bolt): return bolt.serial in wings).size() == (2 if path == "A" else 0) and scene._bolts.any(func(bolt): return not bolt.shieldable), "Actual paid reach vs wing cone across selected primary, unsafe heavy remains")
				scene._bolts.clear()
				pickup(scene, Run.Pickup.SHIELD, 33.0)
				check(scene.run.passive_shields == 1, "Actual finite distant pickup reached")
				for i in 3: pickup(scene, Run.Pickup.SHIELD, 20.0)
				check(scene.run.passive_shields == 3 and scene.run.passive_shield_cap == 3, "Fourth physical offer cannot open a slot")
				scene._range.reset()
				for i in 4:
					scene.run.advance(1.0)
					scene._launch_heavy(scene._ship.position)
					scene._physics_process(STEP)
				check(scene.run.passive_shields == 0 and scene.run.is_alive() == (tier > 1) and scene.run.primary_tier == maxi(1, tier - 1) and not "lives" in scene.run, "Three paid physical shields then real Tier loss or fatal T1")
				pair_count += 1
				await dispose(scene)
	check(store.profile == original and live.profile == untouched, "Actual isolated fits never mutate saved gear, presets or live profile")
	# A genuine selected-fit terminal bank remains an isolated standalone
	# result. Even historical S2 access cannot route an Orbital-only fitting
	# into a sector without its authored rank-proof library.
	var bank := fresh(BANK)
	var historical: Dictionary = original.duplicate(true)
	historical.sector_records[Session.CHAIN[0]] = {"best_score": 100}
	check(bank.save_profile(historical) == OK and Session.unlocked(bank, Session.CHAIN[1]), "Historical S2 access exists separately")
	var fitted := mount(bank, draft(bank, "pulse_cannon", "interceptor_pod", Utility.SHIELD, "B", "B"))
	if fitted == null: quit(1); return
	var stable: Dictionary = bank.profile.duplicate(true)
	var boss := actual_terminal(fitted)
	check(boss.outcome == Terminal.Outcome.VICTORY and fitted._victory_saved and bank.profile.core_records.routes.has(Fit.ROUTE) and bank.profile.core_mode_records.modes.normal.standalone.has(Fit.ROUTE) and bank.profile.core_mode_records.modes.normal.standalone[Fit.ROUTE].entry_profile == Fit.ROUTE + ":normal_fit_candidate_v1" and not bank.profile.has(Session.PROGRESS_KEY) and not fitted.get_node("%NextSector").visible and fitted._normal_campaign.next_route(bank).is_empty(), "Actual selected-fit bank stays standalone, with no silent unsupported next route or new entitlement")
	check(bank.profile.equipment == stable.equipment and bank.profile.preset_slots == stable.preset_slots and live.profile == untouched, "Real selected recovery bank does not re-equip or alter presets/live profile")
	await dispose(fitted)
	bank.free()
	store.free()
	check(primary_count == 18 and secondary_count == 16 and induction_count == 8 and pair_count == 36, "Complete selected-fit focused comparison matrix")
	print("E17r selected-fit matrix primary=", primary_count, " secondary=", secondary_count, " induction=", induction_count, " pairs=", pair_count, " admitted=", admits, " rejected=", rejects, " failures=", failures)
	quit(int(failures > 0))
