extends SceneTree
const Profiles := preload("res://shared/sweep_disc_profile.gd")
const Sortie := preload("res://combat/sortie.gd")
var failures := 0

func _initialize() -> void:
	verify.call_deferred()

func verify() -> void:
	var origin := Vector2(360, 800)
	var stock: Dictionary = Profiles.snapshot(&"stock", 1)
	for heading in [Vector2.UP, Vector2.UP.rotated(0.55), Vector2.LEFT]:
		var live := Sortie.SweepDisc.new(origin, heading)
		check(Profiles.route(origin, heading, stock) == live.route, "Exact stock parity with the real 34-point trajectory")
		check(Profiles.route(origin, heading, Profiles.snapshot(&"A", 1)) == live.route, "Rank 1 A is actual stock")
		check(Profiles.route(origin, heading, Profiles.snapshot(&"B", 1)) == live.route, "Rank 1 B is actual stock")
		check(Profiles.route(origin, heading, Profiles.snapshot(&"stock", 5)) == live.route, "Stock remains stock across earned ranks")
	var expected := {
		&"A": [[510,42,100,36,740], [510,42,100,36,780], [460,42,100,36,780], [460,42,100,28,820], [420,36,90,28,840]],
		&"B": [[510,42,100,36,740], [510,42,100,36,780], [540,52,100,36,780], [540,52,120,36,740], [570,62,132,36,740]],
	}
	for path in expected:
		var prior := []
		for rank in range(1, 6):
			var profile: Dictionary = Profiles.snapshot(path, rank)
			var signature := [int(profile.reach), int(profile.outward_bow), int(profile.return_bow), int(profile.return_offset), int(profile.speed)]
			check(profile.is_read_only() and signature == expected[path][rank - 1] and prior != signature, "Immutable explicit adjacent rank behavior")
			prior = signature
			var trajectory := Profiles.route(origin, Vector2.UP, profile)
			check(trajectory.size() == 34 and trajectory[0] == origin and trajectory[16].is_equal_approx(origin + Vector2.UP * profile.reach)
				and trajectory[-1].is_equal_approx(origin), "Bounded outbound and return route")
			check(is_equal_approx(trajectory[8].x - origin.x, profile.outward_bow)
				and is_equal_approx(origin.x - trajectory[25].x, profile.return_bow + profile.return_offset * 0.5), "Both authored arcs travel in the expected direction")
	var near := Profiles.snapshot(&"A", 5)
	var deep := Profiles.snapshot(&"B", 5)
	var close_time: float = length(Profiles.route(origin, Vector2.UP, near)) / near.speed
	var far_time: float = length(Profiles.route(origin, Vector2.UP, deep)) / deep.speed
	check(close_time < far_time and near.reach + 100.0 < deep.reach and near.return_bow < deep.return_bow, "Tighter A exchanges coverage for a shorter cycle")
	check(Profiles.snapshot(&"new", 1).is_empty() and Profiles.snapshot(&"A", 0).is_empty() and Profiles.snapshot(&"B", 6).is_empty(), "Reject invalid rank and path")
	var forged := deep.duplicate()
	forged.speed = 2000.0
	forged.make_read_only()
	check(Profiles.route(origin, Vector2.UP, forged).is_empty() and Profiles.route(origin, Vector2.ZERO, deep).is_empty(), "Reject altered capture or invalid aim")
	print("E02 candidate geometry: A5 seconds=", close_time, ", B5 seconds=", far_time, ", failures=", failures)
	quit(int(failures != 0))

func length(points: PackedVector2Array) -> float:
	var distance := 0.0
	for i in range(1, points.size()):
		distance += points[i - 1].distance_to(points[i])
	return distance

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr(message)
