extends RefCounted

## C21 offline assembly. The only launched route is a fixed authored control.
const Reference := preload("res://combat/pressure/authored_reference.gd")
const Catalog := preload("res://combat/encounters/encounter_catalog.gd")
const Field := preload("res://combat/combat_field.gd")
const Pricing := preload("res://combat/pressure/quarter_pricing.gd")
const Planner := preload("res://combat/pressure/manifest_planner.gd")
const COLONY := preload("res://combat/encounters/dead_colony.tres")


static func authored_colony() -> Dictionary:
	return authored_control(COLONY, Reference.expected_reference(&"dead_colony"))


## Source-correct fixed control, not seeded variety or a safety whitelist.
static func authored_control(source: CombatEncounter, reference: Dictionary) -> Dictionary:
	if not reference.get("ok", false):
		return _error("Authored reference unavailable")
	var index := 0
	var spent := 0
	var rows: Array[Dictionary] = []
	for wave in source.waves:
		var variant := String(wave.id)
		var is_terminal := wave.terminal_encounter != null
		var gate: bool = wave.id in [reference.x_id, reference.y_id]
		var price: Dictionary = reference.waves.get(wave.id, {})
		var q: int = 0 if is_terminal else price.get("total", -1)
		var tags: Array[String] = []
		if gate:
			tags.append(String(wave.id))
		rows.append({"id": "control/%02d/%s" % [index, variant], "variant": variant,
			"kind": "terminal" if is_terminal else ("gate" if gate else "packet"), "start_q": spent,
			"end_q": spent + q, "base_q": q, "edge_q": 0, "debit_q": q, "tags": tags})
		index += 1
		spent += q
	var manifest := {"ok": true, "version": Planner.VERSION, "pricing_version": Pricing.VERSION,
		"field": "classic", "mode": "internal", "total_q": reference.total, "packets": rows}
	return assemble(source, manifest, {String(reference.x_id): reference.x,
		String(reference.y_id): reference.y}, String(reference.terminal))


## Trusted inputs are the selected local source catalog, priced packet IDs
## and an external exact gate/terminal contract. C21 only crosses zero tails;
## paid overlapping transitions need C22 evidence first.
static func assemble(source: CombatEncounter, manifest: Dictionary, gates: Dictionary, terminal: String) -> Dictionary:
	if source == null or not source.requires_terminal or not source.timed_drops.is_empty():
		return _error("Source needs terminal and packet-local reward timing")
	if not manifest.get("ok", false) or manifest.get("version") != Planner.VERSION or manifest.get("pricing_version") != Pricing.VERSION or manifest.get("field") != "classic" or manifest.get("mode") != "internal":
		return _error("Unexpected internal manifest contract")
	if not manifest.get("total_q") is int or manifest.total_q < 1 or manifest.total_q > Planner.MAX_QUARTERS or not manifest.get("packets") is Array:
		return _error("Invalid budget manifest")
	var packets: Array = manifest.packets
	if packets.size() < 2 or packets.size() > Planner.MAX_PACKETS + 1:
		return _error("Invalid finite packet count")
	var old := Catalog.new(source, Field.CLASSIC)
	if not old.errors.is_empty():
		return _error("Source encounter failed catalog validation")
	var waves := {}
	for wave in source.waves:
		waves[String(wave.id)] = wave
	var encounter := source.duplicate(false) as CombatEncounter
	encounter.id = &"c21_internal_manifest"
	encounter.waves = []
	encounter.rewards = []
	encounter.clear_conditions = []
	var receipts: Array[Dictionary] = []
	var seen_ids := {}
	var seen_gates := {}
	var spent := 0
	for i in packets.size():
		var packet = packets[i]
		if not packet is Dictionary or not packet.get("variant") is String or not packet.get("id") is String or packet.id.is_empty() or seen_ids.has(packet.id):
			return _error("Invalid or repeated packet identity")
		var wave: WaveDefinition = waves.get(packet.variant)
		if wave == null or packet.get("start_q") != spent or packet.get("edge_q", 0) != 0:
			return _error("Unknown source packet, nonzero carryover, or invalid boundary")
		var is_terminal := wave.terminal_encounter != null
		if is_terminal != (i == packets.size() - 1):
			return _error("Terminal must occur once, last")
		var is_gate := gates.has(packet.variant)
		if is_terminal:
			if packet.variant != terminal or packet.get("kind") != "terminal" or packet.get("debit_q") != 0 or packet.get("end_q") != spent:
				return _error("Wrong terminal or terminal debit")
		else:
			if is_gate:
				if seen_gates.has(packet.variant) or gates[packet.variant] != spent or packet.get("kind") != "gate":
					return _error("Fixed gate identity/threshold mismatch")
				seen_gates[packet.variant] = true
			elif packet.get("kind") != "packet":
				return _error("Unknown or misplaced gate")
			var facts := Reference.wave_facts(wave, old)
			var price := Pricing.price(facts.rows, facts.links)
			if not price.ok or price.total < 1 or packet.get("base_q") != price.total or packet.get("debit_q") != price.total or packet.get("end_q") != spent + price.total:
				return _error("Packet debit does not match the priced source")
		var clone := _copy_packet(wave, "p%02d_" % i, old, encounter)
		encounter.waves.append(clone)
		seen_ids[packet.id] = true
		if not packet.get("tags", []) is Array:
			return _error("Invalid tags")
		var tags: Array = packet.get("tags", []).duplicate()
		for tag in tags:
			if not tag is String or tag.is_empty():
				return _error("Invalid role identity")
		tags.make_read_only()
		var receipt := {"id": packet.id, "variant": packet.variant, "wave": clone.id,
			"kind": packet.kind, "start_q": spent, "end_q": packet.end_q,
			"debit_q": packet.debit_q, "tags": tags}
		receipt.make_read_only()
		receipts.append(receipt)
		spent = packet.end_q
	if spent != manifest.total_q or seen_gates.size() != gates.size():
		return _error("Incomplete gate or budget schedule")
	var assembled := Catalog.new(encounter, Field.CLASSIC)
	if not assembled.errors.is_empty():
		return _error("Renamed packet failed validation: %s" % "; ".join(assembled.errors))
	receipts.make_read_only()
	return {"ok": true, "encounter": encounter, "receipts": receipts, "total_q": spent}


static func _copy_packet(source: WaveDefinition, prefix: String, catalog: Catalog, encounter: CombatEncounter) -> WaveDefinition:
	var wave := source.duplicate(false) as WaveDefinition
	wave.id = _id(prefix, source.id)
	for field in ["spawns", "curves", "rails", "tethers", "groups", "ambushes", "drops", "escort_releases"]:
		var members: Array = source.get(field).duplicate()
		for i in members.size():
			members[i] = members[i].duplicate(false)
		wave.set(field, members)
	var rewards := {}
	for spawn in wave.spawns:
		spawn.id = _id(prefix, spawn.id)
		spawn.controlled_attack_id = _id(prefix, spawn.controlled_attack_id)
		spawn.escort_id = _id(prefix, spawn.escort_id)
		spawn.protected_spawn_ids = _ids(prefix, spawn.protected_spawn_ids)
		if not spawn.jammer_source_id.is_empty(): spawn.jammer_source_id = _id(prefix, spawn.jammer_source_id)
		spawn.reinforcement_ids = _ids(prefix, spawn.reinforcement_ids)
		spawn.reward_id = _reward(spawn.reward_id, prefix, rewards, catalog, encounter)
	for rail in wave.rails:
		rail.attack_id = _id(prefix, rail.attack_id)
	for curve in wave.curves:
		curve.attack_id = _id(prefix, curve.attack_id)
		curve.emitter = _id(prefix, curve.emitter)
	for tether in wave.tethers:
		tether.id = _id(prefix, tether.id)
		tether.owner_id = _id(prefix, tether.owner_id)
		tether.anchor_id = _id(prefix, tether.anchor_id)
	for group in wave.groups:
		group.coordinator = _id(prefix, group.coordinator)
		group.escorts = _ids(prefix, group.escorts)
		group.withdraw_on_coordinator_loss = _ids(prefix, group.withdraw_on_coordinator_loss)
	for event in wave.ambushes:
		event.spawn_id = _id(prefix, event.spawn_id)
	for release in wave.escort_releases:
		release.id = _id(prefix, release.id)
		release.owner_id = _id(prefix, release.owner_id)
		release.escort_id = _id(prefix, release.escort_id)
	for drop in wave.drops:
		drop.reward_id = _reward(drop.reward_id, prefix, rewards, catalog, encounter)
	wave.clear_reward_id = _reward(wave.clear_reward_id, prefix, rewards, catalog, encounter)
	if not source.clear_id.is_empty():
		var clear: Resource = catalog.clears[source.clear_id].duplicate(false)
		clear.id = _id(prefix, clear.id)
		clear.required_carriers = _ids(prefix, clear.required_carriers)
		wave.clear_id = clear.id
		encounter.clear_conditions.append(clear)
	return wave


static func _reward(source_id: StringName, prefix: String, used: Dictionary, catalog: Catalog, encounter: CombatEncounter) -> StringName:
	if source_id.is_empty():
		return &""
	if not used.has(source_id):
		var reward: Resource = catalog.rewards[source_id].duplicate(false)
		reward.id = _id(prefix, reward.id)
		used[source_id] = reward.id
		encounter.rewards.append(reward)
	return used[source_id]


static func _id(prefix: String, old: StringName) -> StringName:
	return &"" if old.is_empty() else StringName(prefix + String(old))


static func _ids(prefix: String, old: Array[StringName]) -> Array[StringName]:
	var result: Array[StringName] = []
	for id in old:
		result.append(_id(prefix, id))
	return result


static func _error(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason, "offer_authored": true}
