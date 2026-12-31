extends "e01_missile_specialization_smoke.gd"
const RailFixture := preload("res://combat/e05_rail_specialization_fixture.tscn")
const RailCase := preload("res://combat/e05_rail_specialization_fixture.gd")
const RailProfiles := preload("res://shared/rail_capacitor_profile.gd")
const Sortie := preload("res://combat/sortie.gd")
var rail: RailCase

class ExposedBoss extends Sortie.Terminal:
	var at := Vector2.ZERO
	func exposed(_part: int) -> bool:
		return true
	func target_center(part: int) -> Vector2:
		return at + Vector2.UP * (part * 60)
	func target_radius(_part: int) -> float:
		return 8.0

func verify() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	store.profile = store.fresh_profile()
	store.profile.owned_modules.append("rail_capacitor")
	store.profile.equipment.secondary = "rail_capacitor"
	var banked: Dictionary = store.profile.duplicate(true)
	rail = RailFixture.instantiate() as RailCase
	for player in rail.find_children("*", "AudioStreamPlayer", true, false):
		player.stream = null
	change_scene_to_node(rail)
	await scene_changed
	scene = rail
	tables_and_paid_launches()
	delayed_launch()
	contact_cases()
	current_moved_carrier_contact()
	var early_a := timing_case(Ledger.Path.A, 500.0 / 960.0)
	var early_b := timing_case(Ledger.Path.B, 500.0 / 960.0)
	var late_a := timing_case(Ledger.Path.A, 0.12 + 500.0 / 1080.0)
	var late_b := timing_case(Ledger.Path.B, 0.12 + 500.0 / 1080.0)
	check(early_a and not early_b and not late_a and late_b, "Early response and preplanned late alignment are distinct real collision cases")
	rail.fixture_results = false
	rail.retry()
	check(rail._ledger == null and rail._pending_rail == null and store.profile == banked, "Opt-out preserves Legacy and profile state")
	print("E05 live rail: early A/B=", [early_a, early_b], " later A/B=", [late_a, late_b], " failures=", failures)
	current_scene.queue_free()
	var cutoff := Time.get_ticks_msec() + 350
	while Time.get_ticks_msec() < cutoff:
		await process_frame
	quit(int(failures != 0))

func prepare_rail(path: Ledger.Path) -> void:
	command_action(false)
	rail.comparison_path = path
	rail.retry()
	rail.set_physics_process(false)
	rail._ship.set_physics_process(false)
	check(rail._ledger != null and rail._ledger.rank() == 1 and rail._ledger.path() == path
		and rail.run.missile_capacity == 1 and rail.run.missile_charges == 1 and rail.run.primary_tier == 3,
		"Guarded actual one-charge Rail starts independently at rank 1")

func tables_and_paid_launches() -> void:
	for path: Ledger.Path in [Ledger.Path.STOCK, Ledger.Path.A, Ledger.Path.B]:
		prepare_rail(path)
		for rank in range(1, 6):
			match rank:
				2: proof(1, &"rook_lanes")
				3: proof(2, &"staggered_dives", &"cross_right")
				4: proof(6, &"center_flanks")
				5: proof(8, &"offset_passes", &"shield_rook")
			if rank > 1:
				check(rail.run.missile_charges == 0, "Paid launch and rank gain do not refill ammo")
				var at := rail._ship.position
				rail._range._add_pickup(State.Pickup.MISSILE, at)
				rail._range.advance_pickups(STEP, rail.field_rect, at, at)
			var key: StringName = RailCase.RAIL_PATHS[path]
			var expected := RailProfiles.profile(key, rank)
			command_action(true)
			command_action(false)
			var shot: Sortie.RailShot = rail._pending_rail if expected.lead > 0 else rail._missiles.back()
			var capture := shot.firing()
			check(capture.is_read_only() and capture.path == key and capture.rank == rank and capture.speed == expected.speed
				and capture.lead == expected.lead and capture.payload == 3 and capture.charge_cost == 1
				and capture.seed_root == rail.secondary_context().attempt.root and rail.run.missile_charges == 0
				and (rail._pending_rail != null) == (expected.lead > 0), "All exact authored ranks capture real paid launch parameters")
			for _tick in 13:
				rail_step()

func delayed_launch() -> void:
	prepare_rail(Ledger.Path.B)
	earn_all()
	var prior_seed: String = rail.secondary_context().attempt.root
	command_action(true)
	var shot := rail._pending_rail
	var line := rail.pending_line()
	check(shot != null and line.size() == 2 and rail._missiles.is_empty() and rail.run.missile_charges == 0,
		"Paid delayed shot shows projected line before firing")
	if shot == null:
		return
	var initial := shot.firing()
	rail._ship.position.x += 120.0
	rail.comparison_path = Ledger.Path.A
	for _tick in 7:
		rail_step()
	check(rail._pending_rail == shot and rail.pending_line() == line and rail._missiles.is_empty(), "Movement and path selector do not move the paid projected line or advance the lead")
	rail_step()
	check(rail._pending_rail == null and rail._missiles.has(shot) and shot.position.x == initial.origin.x
		and shot.position.y < initial.origin.y and shot.position.y > initial.origin.y - initial.speed * STEP,
		"Delay releases exactly once from captured origin with fractional first step")
	rail.notification(Node.NOTIFICATION_PAUSED)
	rail.retry()
	command_action(true)
	check(rail.run.missile_charges == 1 and rail._pending_rail == null and rail._missiles.is_empty()
		and rail.secondary_context().attempt.root != prior_seed, "Retry cancels queued/old shots, rerolls seed and ignores held press")
	command_action(false)

	prepare_rail(Ledger.Path.B)
	earn_all()
	command_action(true)
	check(rail._pending_rail != null, "A rank-five lead is genuinely pending before Retry")
	rail.retry()
	command_action(true)
	check(rail.run.missile_charges == 1 and rail._pending_rail == null and rail._missiles.is_empty(), "Retry discards a still-pending paid launch without firing or leaking held input")
	command_action(false)

	prepare_rail(Ledger.Path.B)
	earn_all()
	command_action(true)
	command_action(false)
	rail.run.primary_tier = 1
	rail._launch_heavy(rail._ship.position)
	rail._physics_process(STEP)
	check(not rail.run.is_alive() and rail._pending_rail == null and rail._missiles.is_empty() and rail.run.missile_charges == 0,
		"Fatal ground truth before lead release cancels pending shot without refund")

func contact_cases() -> void:
	var start := armed_position()
	var one := actor(start + Vector2.UP * 65, 701)
	var two := actor(start + Vector2.UP * 116, 702)
	var three := actor(start + Vector2.UP * 185, 703)
	for tick in 17:
		one.previous_position = one.position
		one.position.x = start.x + sin(tick * 0.6) * 5.0
		rail_step()
	check(one.health == 97 and two.health == 97 and three.health == 100 and rail._missiles.is_empty(), "Moving ordinary target hit once, second stops, third never hit")

	start = armed_position()
	var plate := actor(start + Vector2.UP * 65, 704)
	plate.plate_normal = Vector2.DOWN
	var behind := actor(start + Vector2.UP * 105, 705)
	run_frames(13)
	check(plate.health == 100 and behind.health == 100 and rail._missiles.is_empty(), "At actual armor boundary plate stops before either body")

	start = armed_position()
	var carrier := actor(start + Vector2.UP * 70, 706)
	carrier.required = true
	behind = actor(start + Vector2.UP * 110, 707)
	run_frames(13)
	check(carrier.health == 97 and behind.health == 100 and rail._missiles.is_empty(), "Carrier takes one stock hit but cannot be pierced")

	start = armed_position()
	var protected_target := actor(start + Vector2.UP * 70, 708)
	protected_target.definition.behavior = EnemyDefinition.Behavior.BASTION
	behind = actor(start + Vector2.UP * 110, 709)
	run_frames(13)
	check(protected_target.health == 100 and behind.health == 100 and rail._missiles.is_empty(), "Closed core stops without penetrating")

	for mode in ["ordinary","rail","miss","unshielded"]:
		start=armed_position()
		var field_target:=actor(start+Vector2(35.0 if mode=="miss" else 0.0,-70.0),717)
		field_target.spawn.field_shield_seconds=0.0 if mode=="unshielded" else 2.0
		field_target.started_at=rail._waves._time
		var after_target:=actor(start+Vector2.UP*110,718)
		check(not is_finite(field_target.field_shield_hit_at),"No phantom field shield impact before contact")
		if mode=="ordinary":
			rail._range.hit_target(start,start+Vector2.UP*100,3)
		else:run_frames(13)
		if mode in ["ordinary","rail"]:
			check(is_finite(field_target.field_shield_hit_at) and field_target.field_shield_hit_at==rail._waves._time and field_target.health==100 and after_target.health==100,"Actual "+mode+" shield impact timestamp; blocks without damage")
			if mode=="rail":check(rail._missiles.is_empty(),"Paid ranked Rail consumed at shield")
		elif mode=="miss":
			check(not is_finite(field_target.field_shield_hit_at) and field_target.health==100 and after_target.health==97,"Actual miss does not report phantom impact, later body hit")
		else:
			check(not is_finite(field_target.field_shield_hit_at) and field_target.health==97 and after_target.health==97,"Unshielded contact preserves ordinary ranked pierce")
		print("E05 FIELD SHIELD ",mode," stamp=",field_target.field_shield_hit_at," time=",rail._waves._time," hp=",field_target.health," behind=",after_target.health)

	start = armed_position()
	var mine := Director.Mine.new()
	mine.origin = start + Vector2.UP * 65
	rail._waves.mines.append(mine)
	behind = actor(start + Vector2.UP * 105, 710)
	run_frames(13)
	check(rail._waves.mines.is_empty() and behind.health == 100 and rail._missiles.is_empty(), "Arming mine defuses and blocks the rail")

	for kind in ["active", "pulse"]:
		start = armed_position()
		var hazard := Director.Mine.new()
		hazard.origin = start + Vector2.UP * 65
		hazard.active = true
		if kind == "pulse":hazard.field_pulse_index = 0
		rail._waves.mines.append(hazard)
		behind = actor(start + Vector2.UP * 105, 713)
		var second := actor(start + Vector2.UP * 150, 714)
		run_frames(13)
		check(rail._waves.mines.has(hazard) and behind.health == 97 and second.health == 97 and rail._missiles.is_empty(), "Non-shootable %s effect remains; real ranked rail hits two ordinary bodies" % kind)

	for flank in [false, true]:
		start = armed_position()
		var ally := actor(start + Vector2(-14.0 * 0.85 if flank else 0.0, -105.0), 715)
		ally.radius = 14.0
		var guard := actor(ally.position + Vector2(-42.0, 30.0), 716)
		guard.radius = 22.0
		guard.definition.behavior = EnemyDefinition.Behavior.BULWARK
		guard.definition.model_id = &"bulwark"
		guard.spawn.protected_spawn_ids = [ally.spawn.id]
		guard.started_at = rail._waves._time
		guard.spawn.protection_starts_at_seconds = 0.0
		guard.spawn.protection_seconds = 2.0
		check(rail._waves.bulwark_ally(guard) == ally and rail._waves.can_damage(ally), "Real V05 geometry screen active without global immunity")
		run_frames(13)
		check(guard.health == 100 and ally.health == (97 if flank else 100), "Ranked rail center blocked by actual Bulwark plate; exposed right flank remains hittable")

	start = armed_position()
	var boss := ExposedBoss.new()
	boss.at = start + Vector2.UP * 70
	boss.hp = [10, 10]
	rail._terminal = boss
	behind = actor(start + Vector2.UP * 110, 711)
	run_frames(13)
	check(boss.hp == [7, 10] and behind.health == 100 and rail._missiles.is_empty(), "First exposed boss part stops without far target penetration")
	rail._terminal = null
	boss.free()

	start = armed_position()
	var outside := actor(Vector2(start.x, -27), 712)
	run_frames(72)
	check(outside.health == 100 and rail._missiles.is_empty(), "Exits at the unchanged Classic arena edge without hitting off-field")

func timing_case(path: Ledger.Path, crossing: float) -> bool:
	prepare_rail(path)
	earn_all()
	var muzzle := rail.global_transform.affine_inverse() * rail._muzzle.global_transform
	var center := muzzle.origin + Vector2.UP * 500.0
	var moving := actor(center + Vector2.LEFT * (crossing * 420.0), 720)
	moving.radius = 6.0
	command_action(true)
	command_action(false)
	for tick in range(1, 52):
		moving.previous_position = moving.position
		moving.position.x = center.x + 420.0 * (tick * STEP - crossing)
		rail_step()
	return moving.health == 97

# Controlled collision positions, but the actor, clear, recovery entitlement
# and paid ranked shot all come from real exact current sources.
func current_moved_carrier_contact()->void:
	var scope:=preload("res://rc/private_scope.gd")
	if not scope.cyclic_active():return
	var dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
	var recipe:=preload("res://combat/strategy/campaign_strategy_recipe.gd")
	var seed:=preload("res://rc/rc7_cyclic_seed_bank.gd").choose("crimson_nebula",preload("res://combat/core_attempt_seed.gd").NORMAL,[])
	var base:Dictionary=dynamic.compile("crimson_nebula","%016x"%seed.enemy,dynamic.NormalRecipes["crimson_nebula"],false,false,20)
	var campaign:Dictionary=recipe.compile(base,seed)
	check(campaign.get("ok",false) and recipe.verify(campaign,base,seed),"Actual verified current Crimson source")
	if not campaign.get("ok",false):return
	var wave_index:=-1
	for i in campaign.encounter.waves.size():
		if campaign.encounter.waves[i].id==&"split_signal":wave_index=i;break
	check(wave_index>=0,"Actual authored Threadbeam recovery wave")
	if wave_index<0:return
	var wave:WaveDefinition=campaign.encounter.waves[wave_index]
	var moved:=preload("res://combat/core_sector_rewards.gd")
	var resolver:=preload("res://combat/ranked_rail_contact.gd")
	for owned in [[],["threadbeam"]]:
		var d:=Director.new(campaign.encounter);d.reset();d.wave_index=wave_index;d._time=10.0
		var bound:Dictionary=moved.bind("crimson_nebula",campaign.encounter,owned)
		check(bound.ok,"Actual moved recovery binding")
		if not bound.ok:continue
		d.core_sector_rewards=bound.rows
		var source:SpawnEvent=wave.spawns.filter(func(a):return a.id==&"signal_rook")[0]
		var follower:SpawnEvent=wave.spawns.filter(func(a):return a.id!=source.id and a.id==&"signal_wing")[0]
		var is_required:bool=d._catalog.clears[wave.clear_id].required_carriers.has(source.id)
		check(not is_required and source.reward_id.is_empty() and (d.sector_recovery(source.id).get("id")==&"threadbeam" if owned.is_empty() else d.sector_recovery(source.id).is_empty()),"Actual migrated source is nonrequired and current carrier depends on ownership")
		if is_required or not source.reward_id.is_empty():continue
		var start:=armed_position()
		var one:=Director.LiveEnemy.new(901,source,d._catalog.enemies[source.enemy_id],d._catalog.routes[source.route_id],false,0.0)
		var two:=Director.LiveEnemy.new(902,follower,d._catalog.enemies[follower.enemy_id],d._catalog.routes[follower.route_id],false,0.0)
		one.position=start+Vector2.UP*70;one.previous_position=one.position;one.visibility=1.0
		two.position=start+Vector2.UP*120;two.previous_position=two.position;two.visibility=1.0
		d.live_enemies.append(one);d.live_enemies.append(two)
		var before_one:int=one.health;var before_two:int=two.health
		check(d.can_damage(one) and d.can_damage(two) and before_one>3 and before_two>3,"Actual source actors damage eligible and nonlethal witness")
		var shot=rail._missiles[0]
		var consumed:=false
		for tick in 20:
			consumed=resolver.advance(shot,STEP,rail.field_rect,d,null)
			if consumed:break
		print("E05 MOVED CARRIER owned=",owned," first=",before_one,"->",one.health," follower=",before_two,"->",two.health," consumed=",consumed)
		check(consumed and one.health==before_one-3 and two.health==before_two-(0 if owned.is_empty() else 3),"Actual ranked Rail stops at unowned moved carrier, owned ordinary hull may pierce")

func armed_position() -> Vector2:
	prepare_rail(Ledger.Path.A)
	earn_all()
	command_action(true)
	command_action(false)
	return rail._missiles[0].position

func run_frames(count: int) -> void:
	for _index in count:
		rail_step()

func rail_step() -> void:
	rail.run.advance(STEP)
	rail._advance_contact_shots(rail.MISSILE_SPEED * STEP, rail.field_rect)
