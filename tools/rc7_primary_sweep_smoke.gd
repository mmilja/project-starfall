extends SceneTree
## Independent endpoint, order and invalidation cases. Exercise both paths of
## the production range against the same immutable inputs in a fresh director.
const Director := preload("res://combat/wave_director.gd")
const RangeAPI := preload("res://combat/weapon_range.gd")
const Run := preload("res://combat/run_state.gd")
const Stream := preload("res://shared/projectile_stream.gd")
const Source := preload("res://combat/encounters/opening_waves.tres")
var checks := 0
var failures := 0

class TerminalStub:
	var received := 0
	func first_moving_contact(_a, _b, _t0, _t1) -> Vector2:
		return Vector2(0, 0.0)
	func damage_part(_part, amount) -> void:
		received += amount

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("SWEEP FAILURE ", label)

func actor(serial: int, point: Vector2) -> Director.LiveEnemy:
	var event := SpawnEvent.new()
	event.id = StringName("test_%d" % serial)
	var definition := EnemyDefinition.new()
	definition.radius = 10.0
	definition.health = 3
	var route := FlightRoute.new()
	route.points = PackedVector2Array([point, point])
	return Director.LiveEnemy.new(serial, event, definition, route, false, 0.0)

func exercise(kind: String, bounded: bool) -> Array:
	var director := Director.new(Source)
	var active := RangeAPI.new(Run.new(), director)
	var one := actor(1, Vector2(320, 300))
	var two := actor(2, Vector2(320, 250))
	director.live_enemies.assign([one, two])
	var start := Vector2(320, 350)
	var end := Vector2(320, 200)
	var shot := Stream.Shot.new(start, Vector2.UP)
	var boss: TerminalStub
	match kind:
		"miss": start.x = 340; end.x = 340
		"tangent": start.x = 330; end.x = 330
		"outside": start.x = 330.01; end.x = 330.01
		"touch": end = Vector2(320, 310)
		"stationary": start = Vector2(330, 300); end = start
		"moving", "slice":
			one.previous_position.x = 220
			one.position.x = 420
			start = Vector2(320, 300)
			end = start
			if kind == "slice": shot.contact_t1 = 0.25
		"tied":
			two.position = one.position
			two.previous_position = one.position
			director.live_enemies.reverse()
		"hidden": one.visibility = 0.5
		"pierced": shot.pierced_serials.append(1)
		"pierce":
			shot.profile_pierces = 1
			one.health = 1
		"plate":
			one.plate_normal = Vector2.DOWN
			start.x = 333; end.x = 333
		"bulwark":
			one.definition.behavior = EnemyDefinition.Behavior.BULWARK
			one.radius = 22
			one.spawn.protected_spawn_ids = [two.spawn.id]
			one.spawn.protection_seconds = 2
			two.radius = 14
			two.position = one.position + Vector2(42, -30)
			two.previous_position = two.position
			start = two.position + Vector2(0, 200)
			end = two.position - Vector2(0, 30)
			check(director.bulwark_ally(one) == two, "actual guard active")
		"mine":
			var mine := Director.Mine.new()
			mine.origin = Vector2(320, 335)
			director.mines.append(mine)
		"terminal":
			boss = TerminalStub.new()
			start = one.position
		"mutate":
			# A synchronous damage callback moves a later target. The next
			# query in this volley must read its new pose, even after removal.
			one.health = 1
			director.enemy_defeated.connect(func(_serial):
				two.position = Vector2(450, 250)
				two.previous_position = two.position)
	if bounded:
		active.begin_primary_bounds()
		check(active._primary_bounds, kind + " enabled")
		check((one.primary_sweep.size.x == 0.0) == (kind in ["plate", "bulwark"]), kind + " eligibility")
	var hit := active.hit_profiled(shot, start, end, boss)
	if bounded and hit:
		check(not active._primary_bounds, kind + " invalidation")
	if kind == "mutate":
		check(active.hit_profiled(shot, Vector2(450, 300), Vector2(450, 200)), "next live target")
	active.end_primary_bounds()
	check(not active._primary_bounds and director.validation_errors.is_empty(), kind + " teardown")
	return [hit, one.health, two.health, shot.pierced_serials, director.live_enemies.size(),
			director.mines.size(), boss.received if boss != null else 0]

func _initialize() -> void:
	var expected := {
		"direct": [true, 2, 3], "miss": [false, 3, 3], "tangent": [true, 2, 3],
		"outside": [false, 3, 3], "touch": [true, 2, 3], "stationary": [true, 2, 3],
		"moving": [true, 2, 3], "slice": [false, 3, 3], "tied": [true, 3, 2],
		"hidden": [true, 3, 2], "pierced": [true, 3, 2], "pierce": [true, 0, 2],
		"plate": [true, 3, 3], "bulwark": [true, 3, 3], "mine": [true, 3, 3],
		"terminal": [true, 3, 3], "mutate": [true, 0, 2],
	}
	for kind in expected:
		var baseline := exercise(kind, false)
		var candidate := exercise(kind, true)
		check(baseline == candidate, kind + " exact outcomes")
		check(candidate.slice(0, 3) == expected[kind], "%s outcome %s" % [kind, candidate])
		if kind == "mine": check(candidate[5] == 0, "mine defused")
		if kind == "terminal": check(candidate[6] == 1, "terminal tie")
		if kind == "pierce": check(candidate[3] == [1] and candidate[4] == 1, "pierce order and removal")
	print("PRIMARY SWEEP cases=%d checks=%d failures=%d" % [expected.size(), checks, failures])
	quit(int(failures > 0))
