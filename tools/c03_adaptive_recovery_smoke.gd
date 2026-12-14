extends SceneTree

const Profile := preload("res://combat/recovery_profile.gd")
const Drop := preload("res://combat/adaptive_recovery.gd")

var failures := 0


func _initialize() -> void:
	verify.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr(message)


func token(id: StringName, progress: int) -> Dictionary:
	return {"id": id, "source": &"fixture_rook", "branch": &"authored", "progress_quarters": progress}


func verify() -> void:
	var anchors := [Vector2i(0, 300), Vector2i(98, 500), Vector2i(156, 650), Vector2i(266, 800)]
	var rows := [token(&"first", 98), token(&"second", 98)]
	var curve := Profile.create(Profile.VERSION, 10, anchors, rows) as Profile
	check(curve != null, "valid Dead Colony paper profile")
	if curve == null:
		quit(1)
		return
	check(curve.rank_cap() == 10 and curve.expected_rank_centi(49) == 400 and curve.expected_rank_centi(127) == 575 and curve.expected_rank_centi(266) == 800, "piecewise BP trajectory")
	check(curve.expected_rank_centi(-1) == -1 and curve.expected_rank_centi(267) == -1, "reject unplanned progress")
	anchors[1] = Vector2i(98, 300)
	rows[0].progress_quarters = 0
	check(curve.opportunity(&"first").expected_rank_centi == 500 and curve.opportunity(&"first").is_read_only(), "authored rows copied and immutable")
	check(Profile.create(0, 10, anchors, rows) == null, "stale version")
	check(Profile.create(1, 16, anchors, rows) == null, "invalid cap")
	check(Profile.create(1, 10, [Vector2i(1, 300), Vector2i(98, 500)], rows) == null, "must start at budget zero")
	check(Profile.create(1, 10, [Vector2i.ZERO, Vector2i(98, 500)], rows) == null, "invalid start tier")
	check(Profile.create(1, 10, [Vector2i(0, 500), Vector2i(98, 300)], rows) == null, "descending targets")
	check(Profile.create(1, 10, anchors, [token(&"dup", 0), token(&"dup", 1)]) == null, "duplicate opportunity")
	check(Profile.create(1, 10, anchors, [token(&"outside", 267)]) == null, "invalid progress")
	check(Profile.create(1, 10, anchors, [{"id": &"missing"}]) == null, "missing source or branch")

	var cases := {1: 8500, 4: 5625, 6: 2500, 8: 1111, 10: 494, 14: 100}
	for rank: int in cases:
		check(Drop.base_chance(600, rank, 15) == cases[rank], "E6 table rank %d" % rank)
	check(Drop.base_chance(600, 10, 10) == 0, "normal cap")
	check(Drop.base_chance(0, 1, 10) == 0 and Drop.base_chance(600, 0, 10) == 0, "invalid inputs fail closed")
	var last := Drop.SCALE
	for rank in range(1, 16):
		var chance := Drop.base_chance(600, rank, 15)
		check(chance <= last, "monotonic by rank %d" % rank)
		last = chance
	last = 0
	for expected in range(100, 1501):
		var chance := Drop.base_chance(expected, 6, 15)
		check(chance >= last, "monotonic by expected rank %d" % expected)
		last = chance

	verify_ledger()
	verify_samples(cases)
	verify_paper()
	if failures == 0:
		print("C03 adaptive recovery checks passed")
	quit(1 if failures else 0)


func verify_ledger() -> void:
	var rows := []
	for id in [&"a", &"b", &"c", &"pending", &"dead", &"cap", &"blocked", &"ahead"]:
		rows.append(token(id, 4))
	var profile := Profile.create(1, 10, [Vector2i(0, 300), Vector2i(4, 600)], rows) as Profile
	var seed := 0
	while seed < 1000 and (Drop.sample_uint32(seed, &"a") * Drop.SCALE < 5625 * Drop.UINT32_RANGE or Drop.sample_uint32(seed, &"b") * Drop.SCALE < 5625 * Drop.UINT32_RANGE):
		seed += 1
	check(seed < 1000, "seed for two missed below-target offers")
	var a := Drop.new(profile, seed)
	var b := Drop.new(profile, seed)
	check(a.evaluate(&"a", 0, 0).outcome == Drop.Outcome.INVALID, "invalid rank not consumed")
	check(a.evaluate(&"absent", 4, 0).outcome == Drop.Outcome.INVALID, "unknown token")
	var first := a.evaluate(&"a", 4, 0)
	check(first == b.evaluate(&"a", 4, 0) and first.outcome == Drop.Outcome.MISSED and first.dry_after == 1, "repeat exact attempt, first miss")
	check(a.evaluate(&"a", 4, 0).outcome == Drop.Outcome.DUPLICATE and a.dry_count() == 1, "resolved event cannot farm")
	check(a.evaluate(&"pending", 1, 1).outcome == Drop.Outcome.PENDING and a.dry_count() == 1, "pending doesn't roll or add miss")
	check(a.evaluate(&"blocked", 4, 0, true, false).outcome == Drop.Outcome.INELIGIBLE and a.dry_count() == 1, "blocked doesn't roll or add miss")
	check(a.evaluate(&"b", 4, 0).dry_after == 2, "second miss")
	var forced := a.evaluate(&"c", 1, 0)
	check(forced.outcome == Drop.Outcome.OFFERED and forced.forced and forced.chance == Drop.SCALE and a.dry_count() == 0, "pity at T1, resets on offer before collection")
	check(a.evaluate(&"dead", 1, 0, false).outcome == Drop.Outcome.DEAD, "dead never rescued")
	check(a.evaluate(&"cap", 10, 0).outcome == Drop.Outcome.CAPPED, "cap suppresses roll")
	b.evaluate(&"b", 4, 0)
	var ahead := b.evaluate(&"ahead", 7, 0)
	check(not ahead.forced and ahead.dry_before == 2 and ahead.dry_after == 0, "deficit gone resets pity without guarantee")
	var reverse := Drop.new(profile, seed)
	var second := reverse.evaluate(&"b", 4, 0)
	check(second.sample == Drop.sample_uint32(seed, &"b") and second.sample != first.sample, "order independent per-token sample")
	check(first.sample != Drop.sample_uint32(seed + 1, &"a"), "independent attempt seed")
	check(Drop.sample_uint32(0, &"fixture") == 0x55d64af6, "stable versioned digest vector")


func verify_samples(cases: Dictionary) -> void:
	const COUNT := 4096
	for rank: int in cases:
		var successes := 0
		for seed in range(COUNT):
			if Drop.sample_uint32(seed, &"sample") * Drop.SCALE < cases[rank] * Drop.UINT32_RANGE:
				successes += 1
		var realized := float(successes) / COUNT
		var theoretical := float(cases[rank]) / Drop.SCALE
		check(absf(realized - theoretical) < 0.025, "deterministic sampled chance at rank %d" % rank)
		print("E6 T%d: expected %.2f%%, sample %.2f%% (%d keys)" % [rank, theoretical * 100, realized * 100, COUNT])


func add_mass(states: Dictionary, state: Vector2i, mass: float) -> void:
	states[state] = states.get(state, 0.0) + mass


func paper(hits: Array, pickup_rate: float) -> Dictionary:
	var states := {Vector2i(3, 0): 1.0}
	var targets := [3, 3, 4, 4, 4, 5, 5, 5, 6, 6, 6, 7, 7, 7, 8, 8]
	for i in range(targets.size()):
		var next := {}
		for key: Vector2i in states:
			var mass: float = states[key]
			var rank := key.x - int(i in hits and key.x > 0)
			if rank <= 0:
				add_mass(next, Vector2i.ZERO, mass)
				continue
			var expected: int = targets[i] * 100
			var below := expected - rank * 100 >= Drop.PITY_DEFICIT
			var p := float(Drop.threshold(expected, rank, 10, key.y)) / Drop.SCALE
			add_mass(next, Vector2i(rank + 1, 0), mass * p * pickup_rate)
			add_mass(next, Vector2i(rank, 0), mass * p * (1.0 - pickup_rate))
			add_mass(next, Vector2i(rank, mini(key.y + 1, 2) if below else 0), mass * (1.0 - p))
		states = next
	var total := 0.0
	var dead := 0.0
	var tier_eight := 0.0
	var capped := 0.0
	for key: Vector2i in states:
		total += states[key]
		if key.x == 0:
			dead += states[key]
		elif key.x == 8:
			tier_eight += states[key]
		elif key.x == 10:
			capped += states[key]
	check(is_equal_approx(total, 1.0), "paper distribution conserves mass")
	print("Paper hits=%s collection=%.2f: fatal %.1f%% / T8 %.1f%% / T10 %.1f%%" % [hits, pickup_rate, dead * 100, tier_eight * 100, capped * 100])
	return {"dead": dead, "eight": tier_eight, "cap": capped}


func verify_paper() -> void:
	var clean := paper([], 1.0)
	var spaced := paper([5, 10], 1.0)
	var cluster := paper([0, 1, 2], 1.0)
	var missed := paper([0, 1, 2], 0.75)
	check(absf(clean.eight - 0.422) < 0.002 and absf(clean.cap - 0.038) < 0.002, "published paper clean case")
	check(absf(spaced.cap - 0.006) < 0.002 and absf(cluster.dead - 0.273) < 0.002, "published paper hit cases")
	check(missed.dead > cluster.dead and missed.cap < cluster.cap, "missed pickups reduce recovery")
