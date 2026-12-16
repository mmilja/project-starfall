extends SceneTree

const Pricing := preload("res://combat/pressure/quarter_pricing.gd")
const Reference := preload("res://combat/pressure/authored_reference.gd")
const Legality := preload("res://combat/pressure/static_legality.gd")
const Vanguard := preload("res://prototype/vanguard.gd")
const Field := preload("res://combat/combat_field.gd")
const DeadColony := preload("res://combat/encounters/dead_colony.tres")

var failures := 0


func check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		printerr(label)


func channel(id: StringName, from: int, to: int, q := 4) -> Dictionary:
	return {"id": id, "q": q, "spans": [Vector2i(from, to)]}


func pricing() -> void:
	var a := channel(&"a", 0, 60)
	var together := channel(&"b", 0, 60)
	check(Pricing.price([a, channel(&"b", 60, 120)]).total == 8, "Sequential 1 BP pair costs 2 BP")
	check(Pricing.price([a, together]).total == 10, "Simultaneous 1 BP pair costs 2.5 BP")
	check(Pricing.price([a, channel(&"b", 30, 90)]).total == 9, "Half overlap costs 2.25 BP")
	check(Pricing.price([a, channel(&"b", 0, 60, 8)]).total == 15, "Unequal pair rounds up to 3.75 BP")
	check(Pricing.price([a, together, channel(&"c", 0, 60)]).total == 19, "All three overlap with once-only cluster surcharge")
	var cluster := channel(&"c", 0, 60)
	cluster.spans = [Vector2i(0, 10), Vector2i(20, 40), Vector2i(57, 60)]
	check(Pricing.price([a, together, cluster]).triple == 2, "Triple spans merge through <=15 ticks, not through a longer gap")
	var overlapping := a.duplicate()
	overlapping.spans = [Vector2i(0, 40), Vector2i(20, 60), Vector2i(0, 30)]
	check(Pricing.price([overlapping, together]) == Pricing.price([together, a]), "Union and ordering do not change output")
	var link := {"a": &"a", "b": &"b", "kind": &"protection"}
	var reverse := {"a": &"b", "b": &"a", "kind": &"protection"}
	check(Pricing.price([a, together], [link, reverse]).synergy == 2, "Symmetric link is charged once")
	check(Pricing.price([a, channel(&"b", 60, 120)], [link]).synergy == 0, "A named interaction without overlap costs zero")
	check(not Pricing.price([a, a]).ok, "Duplicate owned hazard identity is rejected")
	check(not Pricing.price([channel(&"bad", 10, 10)]).ok, "No zero-duration pressure channel")
	check(not Pricing.price([a, together], [{"a": &"a", "b": &"b", "kind": &"unknown"}]).ok, "Unknown interaction is rejected")
	var branch := Pricing.reserve_max([{"id": &"only_a", "rows": [a]}, {"id": &"both", "rows": [a, together]}])
	check(branch.ok and branch.total == 10 and branch.branch == &"both", "Reserved maximum is not optimistic interrupt outcome")
	check(Pricing.transition_q([a], [channel(&"carry", 45, 80)]).q == 1, "Carryover adds only incremental overlap once")


func source_references() -> void:
	var expected := {
		&"orbital_defense": [358, 102, 170],
		&"dead_colony": [266, 98, 156],
		&"crimson_nebula": [106, 51, 90],
		&"the_hive": [235, 89, 170],
		&"event_horizon": [106, 39, 89],
		&"final_armada": [93, 19, 62],
	}
	for route_id in expected:
		var result := Reference.expected_reference(route_id)
		check(result.ok and [result.total, result.x, result.y] == expected[route_id]
			and not result.geometry_proven and not result.production_balance,
			"Authoring reference changed or claims calibration: %s / %s" % [route_id, result])
	check(not Reference.expected_reference(&"derelict_belt").ok, "Retired Belt is not a current pressure reference")
	var colony := Reference.expected_reference(&"dead_colony")
	var expected_waves := [45, 53, 42, 16, 76, 34]
	var i := 0
	for wave in colony.waves:
		check(colony.waves[wave].total == expected_waves[i], "Dead Colony reference wave %s" % wave)
		i += 1
	check(colony.x == 98 and colony.y - colony.x - colony.waves[colony.x_id].total == 16
		and colony.total - colony.y - colony.waves[colony.y_id].total == 34, "Gate costs reserved in following tranche")


func legality() -> void:
	var wave: WaveDefinition
	for authored in DeadColony.waves:
		if authored.id == &"broken_conveyor":
			wave = authored
	var rail := wave.rails[0]
	var span := Reference.seconds(rail.active_at(), rail.ends_at())
	var finish := span.y + 90
	# This validates the authored rail slice only; not the entire wave.
	var escape := rail.escape_x
	var blocked := clampf((rail.left + rail.right) * 0.5, 72.0, 648.0)
	var field := Vector2(Field.CLASSIC.position.x + Field.EDGE_INSET, Field.CLASSIC.end.x - Field.EDGE_INSET)
	var speed := (field.y - field.x) * 0.5 / Vanguard.CENTER_TO_FLANK_SECONDS
	var packet := {
		"duration": finish, "envelopes_complete": true, "ingress": [&"advertised_escape"],
		"meaningful": [Vector2i(0, span.y)],
		"hazards": [{"id": &"broken_conveyor_rail", "kind": &"rail", "band": Vector2(rail.left, rail.right),
			"span": span, "cue": floori(rail.warning_at * Pricing.TICK_RATE), "closure": true}],
		"witnesses": [{"ingress": &"advertised_escape", "start_band": Vector2(escape, escape),
			"end_band": Vector2(escape, escape), "points": [Vector2(0, escape), Vector2(finish, escape)]}],
	}
	check(Legality.validate(packet, field, speed, Vanguard.CONTACT_RADIUS).ok, "Actual Broken Conveyor rail accepts authored safe escape witness")
	var unsafe := packet.duplicate(true)
	unsafe.witnesses[0].start_band = Vector2(blocked, blocked)
	unsafe.witnesses[0].end_band = Vector2(blocked, blocked)
	unsafe.witnesses[0].points = [Vector2(0, blocked), Vector2(finish, blocked)]
	var rejected := Legality.validate(unsafe, field, speed, Vanguard.CONTACT_RADIUS)
	check(not rejected.ok and "broken_conveyor_rail" in rejected.reason, "Named illegal Broken Conveyor overlap is rejected independent of BP")
	unsafe = packet.duplicate(true)
	unsafe.hazards.append({"id": &"extra_closure", "kind": &"tether", "band": Vector2(escape - 10.0, escape + 10.0),
		"span": span, "cue": 0, "closure": true})
	check(not Legality.validate(unsafe, field, speed, Vanguard.CONTACT_RADIUS).ok, "Second simultaneous strong closure rejected even if price fits")
	unsafe = packet.duplicate(true)
	unsafe.witnesses[0].points = [Vector2(0, escape), Vector2(span.x, escape), Vector2(span.x + 1, blocked), Vector2(finish, escape)]
	check("steering speed" in Legality.validate(unsafe, field, speed, Vanguard.CONTACT_RADIUS).reason, "No teleport witness")
	unsafe = packet.duplicate(true)
	unsafe.hazards[0].cue = span.x - 1
	check("reaction window" in Legality.validate(unsafe, field, speed, Vanguard.CONTACT_RADIUS).reason, "No invisible or late reaction window")
	unsafe = packet.duplicate(true)
	unsafe.ingress.append(&"other_flank")
	check("other_flank" in Legality.validate(unsafe, field, speed, Vanguard.CONTACT_RADIUS).reason, "Both advertised sides need individual proof")
	unsafe = packet.duplicate(true)
	unsafe.required_gate = &"required_recovery"
	check("gate" in Legality.validate(unsafe, field, speed, Vanguard.CONTACT_RADIUS).reason, "Cannot skip required authored gate")
	unsafe = packet.duplicate(true)
	unsafe.duration += 181
	check("quiet" in Legality.validate(unsafe, field, speed, Vanguard.CONTACT_RADIUS).reason, "Reject artificial quiet padding")


func _initialize() -> void:
	pricing()
	source_references()
	legality()
	if failures == 0:
		print("C19 static pressure verified: exact pricing, six current authored references, and Broken Conveyor rail witness")
	quit(0 if failures == 0 else 1)
