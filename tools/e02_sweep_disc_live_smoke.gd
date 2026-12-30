extends "e01_missile_specialization_smoke.gd"
const SweepFixture := preload("res://combat/e02_sweep_specialization_fixture.tscn")
const SweepProfiles := preload("res://shared/sweep_disc_profile.gd")
const Sortie := preload("res://combat/sortie.gd")
const SecondaryArt := preload("res://art/vanguard/friendly_secondary_art.gd")

class ExposedBoss extends Sortie.Terminal:
	var part_center := Vector2.ZERO
	func exposed(_part: int) -> bool:
		return true
	func target_center(part: int) -> Vector2:
		return part_center + Vector2.UP * (part * 40)
	func target_radius(_part: int) -> float:
		return 7.0

func verify() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	store.profile = store.fresh_profile()
	store.profile.owned_modules.append("sweep_disc")
	store.profile.equipment.secondary = "sweep_disc"
	var banked: Dictionary = store.profile.duplicate(true)
	var fixture := SweepFixture.instantiate() as Case
	for player in fixture.find_children("*", "AudioStreamPlayer", true, false):
		player.stream = null
	change_scene_to_node(fixture)
	await scene_changed
	scene = fixture
	fixed_capture()
	capture_every_rank()
	var traces := {}
	for path: Ledger.Path in [Ledger.Path.STOCK, Ledger.Path.A, Ledger.Path.B]:
		traces[path] = compare_live(path)
	check(traces[Ledger.Path.A].near_step >= 0 and traces[Ledger.Path.B].near_step >= 0
		and traces[Ledger.Path.A].near_step < traces[Ledger.Path.B].near_step, "A5 converts the same moving near-Needle opportunity sooner")
	check(traces[Ledger.Path.A].deep_hits == 0 and traces[Ledger.Path.B].deep_hits == 2, "B5 reaches both authored deep formation targets that A5 cannot")
	once_across_both_arcs()
	bounded_contacts()
	scene.fixture_results = false
	scene.retry()
	check(scene._ledger == null and scene.run.uses_core_rules(), "Disable internal qualification guard and retain stock Core")
	check(store.profile == banked, "Nothing saves or grants ownership in the fixture")
	print("E02 real launch/contacts: ", traces, ", failures=", failures)
	current_scene.queue_free()
	var until := Time.get_ticks_msec() + 350
	while Time.get_ticks_msec() < until:
		await process_frame
	quit(int(failures != 0))

func prepare_disc(path: Ledger.Path) -> void:
	command_action(false)
	scene.comparison_path = path
	scene.retry()
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	check(scene._ledger != null and scene._ledger.rank() == 1 and scene._ledger.path() == path and scene.run.missile_capacity == 1
		and scene.run.missile_charges == 1 and scene.run.primary_tier == 3, "Fixed comparison resets one ordinary charge and independent rank")

func fixed_capture() -> void:
	prepare_disc(Ledger.Path.A)
	var first_seed: String = scene.secondary_context().attempt.root
	command_action(true)
	check(scene.run.missile_charges == 0 and scene._discs.size() == 1, "Real press spends exactly one charge for one disc")
	if scene._discs.is_empty():
		return
	var initial := scene._discs[0]
	var route := initial.route.duplicate()
	check(initial.firing().is_read_only() and initial.firing().rank == 1 and initial.firing().seed_root == first_seed
		and initial.firing().payload == 3 and initial.firing().charge_cost == 1, "Live disc captures exact rank/path/attempt/charge and stock payload")
	command_action(true)
	scene.notification(Node.NOTIFICATION_PAUSED)
	command_action(true)
	command_action(false)
	proof(1, &"rook_lanes")
	scene.comparison_path = Ledger.Path.B
	check(scene._ledger.path() == Ledger.Path.A and scene.run.missile_charges == 0 and initial.firing().rank == 1
		and initial.route == route and initial.travel_speed() == 740.0, "Held gesture, real rank gain and pending path choice cannot refill or rewrite the disc")
	scene._waves.live_enemies.clear()
	var p := initial.position
	scene._advance_discs(STEP)
	check(is_equal_approx(p.distance_to(initial.position), 740.0 * STEP), "In-flight disc continues actual original speed")
	command_action(true)
	command_action(false)
	check(scene._discs.size() == 1, "Depleted fresh press cannot create another disc")
	var at := scene._ship.position
	scene._range._add_pickup(State.Pickup.MISSILE, at)
	scene._range.advance_pickups(STEP, scene.field_rect, at, at)
	check(scene.run.missile_charges == 1, "Only actual ordinary ammo pickup replenishes charge")
	command_action(true)
	command_action(false)
	check(scene._discs.size() == 2 and scene._discs.back().firing().rank == 2 and scene._discs.back().travel_speed() == 780.0
		and scene._discs.back().firing().path == &"A", "Next paid live launch gets settled rank without pending path")
	command_action(true)
	scene.retry()
	command_action(true)
	check(scene.run.missile_charges == 1 and scene._discs.is_empty() and scene._ledger.path() == Ledger.Path.B
		and scene.secondary_context().attempt.root != first_seed, "Fresh Retry changes seed/path and rejects held input")
	command_action(false)

func capture_every_rank() -> void:
	for path: Ledger.Path in [Ledger.Path.A, Ledger.Path.B]:
		prepare_disc(path)
		for rank in range(1, 6):
			match rank:
				2: proof(1, &"rook_lanes")
				3: proof(2, &"staggered_dives", &"cross_right")
				4: proof(6, &"center_flanks")
				5: proof(8, &"offset_passes", &"shield_rook")
			if rank > 1:
				check(scene.run.missile_charges == 0, "A rank cannot refill the last charge")
				var origin := scene._ship.position
				scene._range._add_pickup(State.Pickup.MISSILE, origin)
				scene._range.advance_pickups(STEP, scene.field_rect, origin, origin)
			var muzzle := scene.global_transform.affine_inverse() * scene._muzzle.global_transform
			var heading := -muzzle.y.normalized()
			command_action(true)
			command_action(false)
			var launched: Sortie.SweepDisc = scene._discs.back()
			var profile := SweepProfiles.snapshot(&"A" if path == Ledger.Path.A else &"B", rank)
			check(launched.firing().rank == rank and launched.travel_speed() == profile.speed and scene.run.missile_charges == 0
				and launched.route == SweepProfiles.route(muzzle.origin, heading, profile), "Every settled A/B rank captures its authored route on paid real launch")


func compare_live(path: Ledger.Path) -> Dictionary:
	prepare_disc(path)
	earn_all()
	var muzzle := scene.global_transform.affine_inverse() * scene._muzzle.global_transform
	var reference := SweepProfiles.route(muzzle.origin, Vector2.UP, SweepProfiles.snapshot(&"B", 5))
	var near := actor(muzzle.origin + Vector2(49, -205), 200)
	near.definition.behavior = EnemyDefinition.Behavior.NEEDLE
	near.radius = 24.0
	var formation_left := actor(reference[21], 201)
	var formation_right := actor(reference[15], 202)
	command_action(true)
	command_action(false)
	var disc := scene._discs[0]
	var near_step := -1
	var outbound_marker_seen := false
	var return_marker_seen := false
	for tick in 180:
		if scene._discs.is_empty():
			break
		var heading := disc.position.direction_to(disc.route[mini(disc.next,disc.route.size()-1)])
		if not heading.is_zero_approx():
			var returning := SecondaryArt.disc_returning(disc.next)
			var marker := SecondaryArt.disc_state_center(disc.position,heading,returning)
			check(absf((marker-disc.position).dot(heading)-(2.2 if returning else -2.2))<.001,
				"Actual live disc route leg determines the small steady marker, independent of decorative effects")
			if returning:return_marker_seen=true
			else:outbound_marker_seen=true
		near.previous_position = near.position
		near.position.x = muzzle.origin.x + 52.0 - 20.0 * minf(1.0, tick / 50.0)
		scene._advance_discs(STEP)
		if near.health < 100 and near_step == -1:
			near_step = tick
	check(outbound_marker_seen and return_marker_seen,"Actual paid Sweep Disc displays both real leg states")
	for target in [near, formation_left, formation_right]:
		check(target.health in [97, 100], "Actual outbound/return collision gives no second hit on one serial")
	check(scene._discs.is_empty() and disc.firing().rank == 5 and scene.run.missile_charges == 0
		and scene.run.primary_tier == 3 and scene.run.passive_shields == 0, "Fully earned live disc finishes bounded path without passive changes")
	return {"near_step": near_step, "deep_hits": int(formation_left.health < 100) + int(formation_right.health < 100)}

func once_across_both_arcs() -> void:
	prepare_disc(Ledger.Path.A)
	earn_all()
	command_action(true)
	command_action(false)
	var disc := scene._discs[0]
	var crossed := actor(disc.position, 601)
	for index in range(1, disc.route.size()):
		var end := disc.route[index]
		var start := disc.route[index - 1]
		var middle := (start + end) * 0.5
		crossed.previous_position = middle + Vector2.LEFT * 22
		crossed.position = middle + Vector2.RIGHT * 22
		scene._advance_discs(start.distance_to(end) / disc.travel_speed() + 0.000001)
		check(crossed.health == 97 and disc.damaged.has(crossed.serial), "Same swept moving serial cannot be damaged again on either leg")
	check(scene._discs.is_empty(), "Outward/return pair ends without a second projectile")


func bounded_contacts() -> void:
	prepare_disc(Ledger.Path.B)
	earn_all()
	scene._ship.position.x = 72.0
	command_action(true)
	command_action(false)
	var disc := scene._discs[0]
	var outside := actor(Vector2(-35, 450), 301)
	check(not scene._disc_contact(disc, Vector2(-60, 450), Vector2(-20, 450), 0.0, 1.0)
		and outside.health == 100 and not disc.damaged.has(outside.serial), "Off-field ranked swept segment cannot hit")
	var target := actor(Vector2(160, 485), 302)
	var boss := ExposedBoss.new()
	boss.hp = [10, 10]
	boss.part_center = Vector2(160, 540)
	scene._terminal = boss
	var stopped := scene._disc_contact(disc, Vector2(160, 600), Vector2(160, 460), 0.0, 1.0)
	check(stopped and boss.hp == [7, 10] and target.health == 100, "First exposed boss part stops the disc and protects the target behind it")
	scene._terminal = null
	boss.free()
