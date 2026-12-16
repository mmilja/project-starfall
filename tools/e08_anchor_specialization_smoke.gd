extends "e01_missile_specialization_smoke.gd"
const AnchorFixture := preload("res://combat/e08_anchor_specialization_fixture.tscn")
const AnchorCase := preload("res://combat/e08_anchor_specialization_fixture.gd")
const AnchorProfile := preload("res://shared/anchor_shot_profile.gd")
const Anchor := preload("res://combat/anchor_line.gd")
const Sortie := preload("res://combat/sortie.gd")
var pilot: AnchorCase

class MovingBoss extends Sortie.Terminal:
	var at := Vector2.ZERO
	func exposed(part: int) -> bool:
		return part == 0
	func target_center(part: int) -> Vector2:
		return at + Vector2.UP * (part * 60)
	func target_radius(_part: int) -> float:
		return 8.0

func verify() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	store.profile = store.fresh_profile()
	store.profile.owned_modules.append("anchor_shot")
	store.profile.equipment.secondary = "anchor_shot"
	var banked: Dictionary = store.profile.duplicate(true)
	pilot = AnchorFixture.instantiate() as AnchorCase
	for player in pilot.find_children("*", "AudioStreamPlayer", true, false):
		player.stream = null
	change_scene_to_node(pilot)
	await scene_changed
	scene = pilot
	paid_profiles()
	pending_and_scope()
	crossing_and_expiry()
	var a_near := compare(Ledger.Path.A, 340.0, 0.26)
	var b_near := compare(Ledger.Path.B, 340.0, 0.26)
	var a_far := compare(Ledger.Path.A, 620.0, 2.2)
	var b_far := compare(Ledger.Path.B, 620.0, 2.2)
	check(a_near and not b_near and not a_far and b_far, "A converts an early near crossing; B holds for a later deep crossing")
	pilot.fixture_results = false
	pilot.retry()
	check(pilot._ledger == null and pilot.run.uses_core_rules() and store.profile == banked, "Opt-out preserves stock Core and profile state")
	print("E08 live Anchor near A/B=", [a_near, b_near], " late deep A/B=", [a_far, b_far], " failures=", failures)
	current_scene.queue_free()
	var cutoff := Time.get_ticks_msec() + 350
	while Time.get_ticks_msec() < cutoff:
		await process_frame
	quit(int(failures != 0))

func prepare_anchor(path: Ledger.Path) -> void:
	command_action(false)
	pilot.comparison_path = path
	pilot.retry()
	pilot.set_physics_process(false)
	pilot._ship.set_physics_process(false)
	check(pilot._ledger != null and pilot._ledger.rank() == 1 and pilot._ledger.path() == path
		and pilot.run.missile_capacity == 2 and pilot.run.missile_charges == 2 and pilot.run.primary_tier == 3,
		"Guarded actual two-charge Anchor starts at independent rank one")

func paid_profiles() -> void:
	var a := [[510.0,76.0,.30,2.10], [510.0,76.0,.27,2.10], [440.0,64.0,.22,1.90], [390.0,60.0,.20,1.75], [340.0,54.0,.16,1.60]]
	var b := [[510.0,76.0,.30,2.10], [510.0,76.0,.27,2.10], [560.0,88.0,.35,2.20], [590.0,94.0,.40,2.35], [620.0,100.0,.45,2.50]]
	for path: Ledger.Path in [Ledger.Path.STOCK, Ledger.Path.A, Ledger.Path.B]:
		prepare_anchor(path)
		for rank in range(1, 6):
			match rank:
				2: proof(1, &"rook_lanes")
				3: proof(2, &"staggered_dives", &"cross_right")
				4: proof(6, &"center_flanks")
				5: proof(8, &"offset_passes", &"shield_rook")
			if rank > 2:
				check(pilot.run.missile_charges == 0, "Integration does not auto-refill after earned rank")
				var at := pilot._ship.position
				pilot._range._add_pickup(State.Pickup.MISSILE, at)
				pilot._range.advance_pickups(STEP, pilot.field_rect, at, at)
			var before := pilot.run.missile_charges
			command_action(true)
			command_action(false)
			var line: Anchor = pilot._anchors.back()
			var capture := line.firing()
			var key: StringName = AnchorCase.ANCHOR_PATHS[path]
			var row := AnchorProfile.profile(key, rank)
			var expected: Array = (a[rank - 1] if path == Ledger.Path.A else b[rank - 1]) if path != Ledger.Path.STOCK else a[0]
			check([row.distance, row.half_length, row.arm, row.active] == expected, "Exact independently asserted authored tuple")
			var endpoints := AnchorProfile.placement(capture.origin, capture.heading, row, pilot.field_rect, Anchor.STROKE_RADIUS)
			check(capture.is_read_only() and capture.path == key and capture.rank == rank and capture.payload == 4 and capture.charge_cost == 1
				and capture.seed_root == pilot.secondary_context().attempt.root and pilot.run.missile_charges == before - 1
				and line.a == endpoints[0] and line.b == endpoints[1] and line.a == capture.endpoint_a and line.b == capture.endpoint_b
				and is_equal_approx(line.arms_at, capture.accepted_at + row.arm)
				and is_equal_approx(line.expires_at - line.arms_at, row.active), "Actual paid line captures each authored row and exact drawing endpoints")
			if path == Ledger.Path.STOCK or rank == 1:
				var legacy := Anchor.new(capture.origin, capture.heading, capture.accepted_at)
				check(legacy.a == line.a and legacy.b == line.b and legacy.arms_at == line.arms_at and legacy.expires_at == line.expires_at,
					"Stock and rank one exact Legacy geometry and lifetime")

func pending_and_scope() -> void:
	prepare_anchor(Ledger.Path.B)
	var before_seed: String = pilot.secondary_context().attempt.root
	command_action(true)
	var first: Anchor = pilot._anchors[0]
	var ends := PackedVector2Array([first.a, first.b])
	var expiry := first.expires_at
	command_action(true)
	pilot.notification(Node.NOTIFICATION_PAUSED)
	command_action(true)
	check(pilot.run.missile_charges == 1 and pilot._anchors.size() == 1, "Held input and pause cannot pay twice")
	command_action(false)
	proof(1, &"rook_lanes")
	pilot._ship.position.x += 120.0
	pilot.comparison_path = Ledger.Path.A
	command_action(true)
	command_action(false)
	check(pilot._anchors.size() == 2 and pilot._anchors.back().firing().rank == 2 and pilot._anchors.back().firing().path == &"B"
		and first.firing().rank == 1 and first.expires_at == expiry and PackedVector2Array([first.a, first.b]) == ends,
		"Actual new rank and movement never rewrite a deployed line or latched path")
	command_action(true)
	check(pilot._anchors.size() == 2 and pilot.run.missile_charges == 0, "No zero-charge line")
	pilot.retry()
	command_action(true)
	check(pilot._anchors.is_empty() and pilot.run.missile_charges == 2 and pilot.secondary_context().attempt.root != before_seed, "Retry resets transient lines and fresh seed but rejects held input")
	command_action(false)
	prepare_anchor(Ledger.Path.B)
	earn_all()
	pilot._ship.position.x = -1000.0
	command_action(true)
	command_action(false)
	check(pilot._anchors.is_empty() and pilot.run.missile_charges == 2, "Implausible off-field placement is refused before spending")
	pilot._ship.position.x = 72.0
	command_action(true)
	command_action(false)
	var clipped: Anchor = pilot._anchors.back()
	check(pilot.field_rect.has_point(clipped.a) and pilot.field_rect.has_point(clipped.b)
		and clipped.a.distance_to(clipped.b) >= 100.0 and clipped.a.distance_to(clipped.b) < 200.0, "Near edge clips exact draw/contact endpoints without widening line")
	var score := pilot.run.score
	var low_x := minf(clipped.a.x, clipped.b.x)
	var outside := actor(Vector2(low_x - 8.0, clipped.a.y - 28.0), 801)
	while pilot.run.elapsed_time < clipped.arms_at:
		anchor_step()
	outside.position.y += 56.0
	anchor_step()
	check(outside.health == 100 and not pilot._anchors.is_empty() and pilot.run.score == score, "Off-field body cannot be hit by round-end reach")

func crossing_and_expiry() -> void:
	var line := place(Ledger.Path.A)
	var center := (line.a + line.b) / 2.0
	var body := actor(center, 802)
	var guard := actor(center + Vector2(30, -40), 803)
	guard.definition.behavior = EnemyDefinition.Behavior.SCREEN_GUARD
	guard.plate_normal = Vector2.DOWN
	var mine := Director.Mine.new()
	mine.active = true
	mine.origin = center
	pilot._waves.mines.append(mine)
	while pilot.run.elapsed_time < line.arms_at + 0.02:
		anchor_step()
	check(body.health == 100 and pilot._anchors.size() == 1, "No overlap damage at launch or arming")
	body.position.y += 35.0
	anchor_step()
	body.previous_position = body.position
	guard.position.y += 80.0
	anchor_step()
	check(guard.health == 100 and pilot._anchors.size() == 1 and pilot._waves.mines.has(mine), "Guard armor and mine do not get bypassed or consumed")
	guard.previous_position = guard.position
	body.position.y -= 70.0
	anchor_step()
	check(body.health == 96 and pilot._anchors.is_empty() and pilot.run.missile_charges == 1, "Re-entry after arming applies one stock four-damage hit then spends line")

	line = place(Ledger.Path.B)
	while pilot.run.elapsed_time <= line.expires_at:
		anchor_step()
	check(pilot._anchors.is_empty() and pilot.run.missile_charges == 1, "Unused line expires exactly and receives no refund")

	line = place(Ledger.Path.B)
	center = (line.a + line.b) / 2.0
	var boss := MovingBoss.new()
	boss.hp = [10, 10]
	boss.at = center + Vector2.UP * 30
	pilot._terminal = boss
	while pilot.run.elapsed_time < line.arms_at:
		anchor_step([boss.at, boss.at + Vector2.UP * 60])
	var prior := boss.at
	boss.at = center + Vector2.DOWN * 30
	anchor_step([prior, prior + Vector2.UP * 60])
	check(boss.hp == [6, 10] and pilot._anchors.is_empty(), "Only a real first moving exposed boss part spends line")
	pilot._terminal = null
	boss.free()

func compare(path: Ledger.Path, distance: float, when: float) -> bool:
	var line := place(path)
	var origin: Vector2 = line.firing().origin
	var body := actor(origin + Vector2.UP * (distance + 30.0), 816)
	var start_time := pilot.run.elapsed_time
	while pilot.run.elapsed_time - start_time < when:
		anchor_step()
	body.position.y += 60.0
	anchor_step()
	return body.health == 96

func place(path: Ledger.Path) -> Anchor:
	prepare_anchor(path)
	earn_all()
	command_action(true)
	command_action(false)
	return pilot._anchors[0]

func anchor_step(parts: Array[Vector2] = []) -> void:
	pilot.run.advance(STEP)
	pilot._advance_anchors(STEP, parts)
