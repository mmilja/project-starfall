extends RefCounted

## N03 offline diagnostic contract. Source pricing and catalog assembly are
## evidence tiers, not permission to launch or select a production profile.
const Reference := preload("res://combat/pressure/authored_reference.gd")
const Binding := preload("res://combat/pressure/manifest_encounter.gd")
const Pricing := preload("res://combat/pressure/quarter_pricing.gd")
const Catalog := preload("res://combat/encounters/encounter_catalog.gd")
const Enemy := preload("res://combat/encounters/enemy_definition.gd")
const Field := preload("res://combat/combat_field.gd")
const ROUTES: Array[StringName] = [&"orbital_defense", &"dead_colony", &"crimson_nebula", &"the_hive", &"event_horizon", &"final_armada"]
const VERSION := 1


static func inspect(route_id: StringName, observation: Dictionary = {}) -> Dictionary:
	if route_id not in ROUTES:
		return _failed("Unknown Normal campaign route")
	if not observation.is_empty() and (observation.get("route") != String(route_id)
		or observation.get("scope") != "internal_measured_hold" or observation.get("evidence_file", "").is_empty()):
		return _failed("Observation route/scope/provenance mismatch")
	var ref := Reference.expected_reference(route_id)
	if not ref.ok: return _failed("Source reference unavailable: %s" % ref.get("reason", "unknown"))
	var spec: Array = Reference.ROUTES[route_id]
	var source := load("res://combat/encounters/%s.tres" % spec[0]) as CombatEncounter
	var catalog := Catalog.new(source, Field.CLASSIC)
	if not catalog.errors.is_empty(): return _failed("Source catalog invalid")
	var rows: Array[Dictionary] = []
	var roles := {}
	var spent := 0
	var intro_q := 0
	for wave in source.waves:
		if wave.terminal_encounter != null:
			rows.append({"id": String(wave.id), "kind": "terminal", "start_q": spent, "end_q": spent, "q": 0})
			break
		var facts := Reference.wave_facts(wave, catalog)
		var price := Pricing.price(facts.rows, facts.links)
		if not price.ok or not ref.waves.has(wave.id) or price.total != ref.waves[wave.id].total:
			return _failed("Source repricing mismatch: %s" % wave.id)
		var by_id := {}
		for channel in facts.rows: by_id[channel.id] = channel.q
		for spawn in wave.spawns:
			var enemy := catalog.enemies[spawn.enemy_id] as Enemy
			var role := String(Enemy.Behavior.keys()[enemy.behavior])
			var entry: Dictionary = roles.get(role, {"actors": 0, "solo_q": 0})
			entry.actors += 1
			entry.solo_q += int(by_id[spawn.id])
			roles[role] = entry
		var kind := "intro" if rows.is_empty() else ("gate" if wave.id in [ref.x_id, ref.y_id] else "packet")
		if rows.is_empty(): intro_q = price.total
		rows.append({"id": String(wave.id), "kind": kind, "start_q": spent, "end_q": spent + price.total,
			"q": price.total, "solo_q": price.solo, "pair_q": price.pair, "synergy_q": price.synergy,
			"triple_q": price.triple, "actors": wave.spawns.size(), "rail": wave.rails.size(),
			"curve": wave.curves.size(), "tether": wave.tethers.size()})
		spent += price.total
	if spent != ref.total or rows.is_empty() or rows[-1].id != String(ref.terminal):
		return _failed("Source terminal or total mismatch")
	var x_q: int = ref.waves[ref.x_id].total
	var y_q: int = ref.waves[ref.y_id].total
	var reserves := {"pre_x_q": ref.x, "intro_q": intro_q,
		"pre_x_free_after_intro_q": ref.x - intro_q, "x_q": x_q,
		"x_to_y_free_after_gate_q": ref.y - ref.x - x_q,
		"y_q": y_q, "y_to_boss_free_after_gate_q": ref.total - ref.y - y_q}
	if reserves.pre_x_free_after_intro_q < 0 or reserves.x_to_y_free_after_gate_q < 0 or reserves.y_to_boss_free_after_gate_q < 0:
		return _failed("Fixed gate or intro exceeds tranche reserve")
	# C21 generic assembler is an offline check only. Do not widen its live
	# Sortie guard; even valid renamed resources are not proof of role parity.
	var compiled := Binding.authored_control(source, ref)
	var assembly := {"ok": compiled.ok, "reason": compiled.get("reason", ""),
		"receipt_count": 0, "signature": "", "runtime_role_parity_proven": false}
	if compiled.ok:
		if compiled.total_q != ref.total or compiled.receipts.size() != rows.size():
			return _failed("Offline assembled receipt count/total mismatch")
		for i in rows.size():
			var receipt: Dictionary = compiled.receipts[i]
			if receipt.variant != rows[i].id or receipt.start_q != rows[i].start_q or receipt.end_q != rows[i].end_q or receipt.debit_q != rows[i].q:
				return _failed("Offline assembled receipt differs from source")
		assembly.receipt_count = compiled.receipts.size()
		assembly.signature = JSON.stringify(compiled.receipts).sha256_text()
	return _freeze({"ok": true, "version": VERSION, "route": String(route_id), "field": "Classic",
		"pricing_version": String(Pricing.VERSION), "source": String(spec[0]), "total_q": ref.total,
		"x_id": String(ref.x_id), "x": ref.x, "y_id": String(ref.y_id), "y": ref.y,
		"terminal": String(ref.terminal), "reserves": reserves, "packets": rows, "actor_roles": roles,
		"offline_assembly": assembly, "source_requires_terminal": source.requires_terminal,
		"global_timed_drops": source.timed_drops.size(), "generator_admission": "NO_COMPLETE_APPROVED_LIBRARY",
		"geometry_proven": false, "public_balance_selected": false,
		"entry_profile": {"entry_tier": null, "expected_finish_tier": null, "adaptive_drop_profile": null,
			"status": "UNSELECTED_MEASUREMENT_REQUIRED"},
		"observation_status": "UNMEASURED" if observation.is_empty() else "INTERNAL_MEASURED_HOLD",
		"observation": observation.duplicate(true), "public_ready": false})


static func _freeze(value: Dictionary) -> Dictionary:
	for item in value.values():
		if item is Dictionary:
			_freeze(item)
		elif item is Array:
			for element in item:
				if element is Dictionary: _freeze(element)
			item.make_read_only()
	value.make_read_only()
	return value


static func _failed(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason, "public_ready": false}
