extends SceneTree

const Planner := preload("res://combat/pressure/manifest_planner.gd")
const Reference := preload("res://combat/pressure/authored_reference.gd")
const Pricing := preload("res://combat/pressure/quarter_pricing.gd")

var failures := 0


func _initialize() -> void:
	go.call_deferred()


func expect(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr(message)


func envelope() -> Dictionary:
	return {"duration": 60, "envelopes_complete": true, "meaningful": [Vector2i(0, 60)],
		"hazards": [], "ingress": [&"center"], "witnesses": [{"ingress": &"center",
		"start_band": Vector2(286, 290), "end_band": Vector2(286, 290),
		"points": [Vector2(0, 288), Vector2(60, 288)]}]}


func variant(q: int, role: int, tags: Array = [], gate := false, entry := "safe", exit := "safe") -> Dictionary:
	# Synthetic one-channel arithmetic, not a measured content whitelist.
	return {"q": q, "role": role, "tags": tags, "family": "role_%d" % role, "gate": gate,
		"entry": entry, "exit": exit, "field": "classic", "revision": "c20_lab_v1",
		"weight": 100, "count": 1, "branches": [{"id": "base",
		"rows": [{"id": "channel", "q": q, "spans": [Vector2i(0, 60)]}], "safety": envelope()}]}


func configs() -> Dictionary:
	var anchor: Dictionary = Reference.expected_reference(&"dead_colony")
	expect(anchor.ok and anchor.x == 98 and anchor.y == 156 and anchor.total == 266,
		"Source-authored Dead Colony thresholds")
	var lib := {
		"lesson_a": variant(45, 0, ["recovery"]),
		"lesson_b": variant(45, 1, ["recovery"]),
		"aim_a": variant(53, 0),
		"aim_b": variant(53, 2),
		"split_left": variant(27, 1),
		"split_right": variant(26, 2),
		"too_late": variant(53, 1, [], false, "safe", "trapped"),
		"broken_conveyor": variant(42, 2, ["rail_teach"], true),
		"loading_a": variant(16, 0),
		"loading_b": variant(15, 1, [], false, "stagger"),
		"relay_gantry": variant(76, 1, ["carrier"], true),
		"furnace_a": variant(34, 0),
		"furnace_b": variant(34, 2),
		"furnace_c": variant(34, 1),
	}
	var p := {"version": Planner.VERSION, "pricing_version": Pricing.VERSION,
		"profile_version": 1, "id": "dead_colony_arithmetic_lab", "route": "dead_colony",
		"mode": "internal", "field": "classic", "library_revision": "c20_lab_v1",
		"total": anchor.total, "terminal": String(anchor.terminal), "initial": "safe",
		"terminal_entry": "boss", "bounds": Vector2(0, 576), "speed": 320.0, "hull": 9.0,
		"tranches": [
			{"end": anchor.x, "pool": ["too_late", "split_right", "split_left", "aim_b", "lesson_b", "aim_a", "lesson_a"],
				"required": ["recovery"], "soft": [50, 30, 20], "fallback": ["lesson_a", "aim_a"]},
			{"end": anchor.y, "pool": ["loading_b", "loading_a"], "required": ["rail_teach"],
				"soft": [50, 30, 20], "gate": "broken_conveyor", "fallback": ["broken_conveyor", "loading_a"]},
			{"end": anchor.total, "pool": ["furnace_b", "furnace_a", "furnace_c"], "required": ["carrier"],
				"soft": [50, 30, 20], "gate": "relay_gantry", "fallback": ["relay_gantry", "furnace_a"]},
		]}
	return {"p": p, "lib": lib, "edges": {"safe": {"safe": 0, "stagger": 1, "boss": 0}, "trapped": {}}}


func go() -> void:
	var cfg := configs()
	var p: Dictionary = cfg.p
	var variants: Dictionary = cfg.lib
	var edges: Dictionary = cfg.edges
	var unique := {}
	var budget_edge_seen := false
	for i in 1024:
		var seed := "%016x" % i
		var m := Planner.plan(p, variants, edges, seed)
		if not m.ok:
			expect(false, "Unexpected planning failure: " + m.reason)
			break
		var score := 0
		var tags: Array = []
		var ids := {}
		var shape: Array[String] = []
		for row in m.packets:
			expect(not ids.has(row.id) and row.start_q == score, "Unique IDs, no gap, no dummy units")
			ids[row.id] = true
			shape.append(row.variant)
			tags.append_array(row.get("tags", []))
			if row.kind == "gate":
				expect((row.variant == "broken_conveyor" and score == 98 and row.debit_q == 42)
					or (row.variant == "relay_gantry" and score == 156 and row.debit_q == 76), "Fixed gate/reserved cost")
			if row.kind != "terminal":
				expect(row.debit_q > 0 and row.base_q + row.edge_q == row.debit_q, "Positive exact debit")
				budget_edge_seen = budget_edge_seen or row.edge_q == 1
			score += row.debit_q
			expect(row.end_q == score, "Exact spent schedule")
		expect(score == 266 and m.packets[-1].kind == "terminal" and m.packets[-1].variant == p.terminal
			and shape.count("broken_conveyor") == 1 and shape.count("relay_gantry") == 1
			and shape.count(p.terminal) == 1 and "too_late" not in shape
			and tags == ["recovery", "rail_teach", "carrier"], "Fixed roles, terminal, and exact legal fill")
		expect(not m.used_fallback and m.is_read_only() and m.packets.is_read_only()
			and m.packets[0].is_read_only() and m.packets[0].tags.is_read_only(), "Immutable manifest")
		unique[JSON.stringify(shape)] = true
	expect(unique.size() >= 20 and budget_edge_seen, "Meaningfully distinct synthetic plans and real edge debit")
	var golden := Planner.plan(p, variants, edges, "ffffffffffffffff")
	expect(golden.ok and golden.signature == "e658a8bdc13217d385279398b14d1f294671ec42abc6450908548f42b50cfdca",
		"Versioned golden manifest changes only with an intentional version or fixture revision")
	var reordered := {}
	var ids: Array = variants.keys()
	ids.reverse()
	for id in ids:
		reordered[id] = variants[id]
	var reversed_p := p.duplicate(true)
	for t in reversed_p.tranches:
		t.pool.reverse()
	var repeat := Planner.plan(reversed_p, reordered, edges, "ffffffffffffffff")
	expect(golden.ok and repeat.ok and golden.signature == repeat.signature and golden.packets == repeat.packets,
		"Seed extreme repeats despite map/pool insertion order")
	var limit := Planner.plan(p, variants, edges, "0000000000000001", 1)
	expect(limit.ok and limit.used_fallback and limit.fallback_reason.contains("state limit")
		and limit.packets[0].variant == "lesson_a", "Bounded search revalidates exact fallback")
	var impossible := p.duplicate(true)
	impossible.tranches[0].pool = ["too_late", "lesson_a"]
	var curated := Planner.plan(impossible, variants, edges, "0000000000000002")
	expect(curated.ok and curated.used_fallback and curated.packets[1].variant == "aim_a",
		"Curated fallback selected before launch when randomized fill impossible")
	var invalid := impossible.duplicate(true)
	invalid.tranches[0].fallback = ["lesson_a", "too_late"]
	expect(not Planner.plan(invalid, variants, edges, "0000000000000002").ok, "Blocked fallback boundary fails closed")
	invalid = p.duplicate(true)
	invalid.tranches[0].fallback = ["lesson_a", "split_left"]
	expect(not Planner.plan(invalid, variants, edges, "0000000000000002").ok, "No artificial remainder fill")
	invalid = p.duplicate(true)
	invalid.tranches[0].fallback = ["lesson_a", "split_left", "split_right"]
	invalid.tranches[1].fallback = ["broken_conveyor", "split_left"]
	invalid.tranches[0].pool.erase("split_left")
	invalid.tranches[1].end = 167 # Both uses would fit, but the variant authorizes only one.
	expect(not Planner.plan(invalid, variants, edges, "0000000000000002").ok, "Finite per-variant counts bind across tranches")
	invalid = p.duplicate(true)
	invalid.version += 1
	expect(not Planner.plan(invalid, variants, edges, "0000000000000002").ok, "Unknown version rejected")
	expect(not Planner.plan(p, variants, edges, "no seed").ok, "Corrupt seed rejected")
	var unsafe := variants.duplicate(true)
	unsafe.aim_a.branches[0].safety.hazards = [
		{"id": &"a", "kind": &"rail", "span": Vector2i(20, 45), "cue": 0,
			"band": Vector2(10, 30), "closure": true},
		{"id": &"b", "kind": &"tether", "span": Vector2i(20, 45), "cue": 0,
			"band": Vector2(20, 45), "closure": true}]
	expect(not Planner.plan(p, unsafe, edges, "0000000000000002").ok, "Unsafe overlap veto")
	unsafe = variants.duplicate(true)
	unsafe.aim_a.q += 1
	expect(not Planner.plan(p, unsafe, edges, "0000000000000002").ok, "Inflated cost rejected against C19 proof")
	unsafe = variants.duplicate(true)
	unsafe.aim_a.field = "wide"
	expect(not Planner.plan(p, unsafe, edges, "0000000000000002").ok, "Ineligible field rejected")
	if failures == 0:
		print("C20 planner: 1024 seeds, %d distinct synthetic shapes; golden %s" % [unique.size(), golden.signature])
	quit(failures)
