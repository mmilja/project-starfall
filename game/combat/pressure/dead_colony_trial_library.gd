extends RefCounted

## C22 finite, internal qualification matrix. Seeds index named authored
## variants for repeatable comparison, not a second production planner.
## C20 admission still requires complete C19 safety envelopes and authorized
## transitions for every template and branch. These matched traces are not it.
const Binding := preload("res://combat/pressure/manifest_encounter.gd")
const Reference := preload("res://combat/pressure/authored_reference.gd")
const Field := preload("res://combat/combat_field.gd")
const REVISION := "c22_dead_colony_trial_v1"
const VARIANTS := [
	{"id": &"salvage_line", "options": ["original", "mirror"]},
	{"id": &"loading_bay", "options": ["original", "eastbound_pass"]},
	{"id": &"furnace_approach", "options": ["original", "mirror", "rook_east"]},
]


static func select(seed: String) -> Array[String]:
	var result: Array[String] = []
	if seed.length() != 16:
		return result
	for i in seed.length():
		if not seed[i] in "0123456789abcdef":
			return result
	for spec in VARIANTS:
		var hash := JSON.stringify([REVISION, seed, String(spec.id)]).sha256_buffer()
		result.append(spec.options[((hash[0] << 8) | hash[1]) % spec.options.size()])
	return result


static func compile(seed: String, early_furnace := false, early_tail := false) -> Dictionary:
	var choices := select(seed)
	if choices.size() != VARIANTS.size():
		return _error("Invalid C22 qualification seed")
	var source: CombatEncounter = Binding.COLONY
	var catalog := source.duplicate(false) as CombatEncounter
	catalog.waves = source.waves.duplicate()
	catalog.routes = source.routes.duplicate()
	var reference := Reference.expected_reference(&"dead_colony")
	if not reference.ok:
		return reference
	for i in choices.size():
		if choices[i] == "original":
			continue
		var base_id: StringName = VARIANTS[i].id
		var index := _wave_index(catalog, base_id)
		if index < 0:
			return _error("Qualification source variant disappeared")
		var base := catalog.waves[index]
		if not base.tethers.is_empty() or not base.curves.is_empty() or not base.ambushes.is_empty() or not base.escort_releases.is_empty() or not base.groups.is_empty():
			return _error("Qualification transform does not cover this source behavior")
		var variant := _author_variant(catalog, base, choices[i])
		if variant == null:
			return _error("Qualification transform failed")
		catalog.waves[index] = variant
		# C21 reprices the modified real resource; mapping the old claim is
		# necessary but insufficient to pass if a mirror changes a cost input.
		reference.waves[variant.id] = reference.waves[base_id]
	if early_tail:
		# C26r matched, earliest theoretical zero-overlap-preserving tail
		# arrival according to existing C19 half-open source spans (through
		# 20s). Actual repricing is mandatory, slow actors may still overlap.
		var slot := _wave_index(catalog, &"salvage_line" if choices[0] == "original" else &"salvage_line_mirror")
		if slot < 0: return _error("C26 Salvage Line source absent")
		var baseline := catalog.waves[slot]
		var candidate := _early_tail(baseline)
		if candidate == null: return _error("C26 tail source changed")
		catalog.waves[slot] = candidate
		reference.waves[candidate.id] = reference.waves[baseline.id]
	if early_furnace:
		# N02 private comparison: translate only the paired Furnace hazard
		# and Wraith pass. Keep relative lead, lane, tail and source price.
		var slot := _wave_index(catalog, &"furnace_approach" if choices[2] == "original" else StringName("furnace_approach_%s" % choices[2]))
		if slot < 0:
			return _error("N02 Furnace source absent")
		var baseline := catalog.waves[slot]
		var candidate := _early_furnace(baseline)
		if candidate == null:
			return _error("N02 Furnace source changed")
		catalog.waves[slot] = candidate
		# Repricing by Binding is required; any changed packet cost is rejected.
		reference.waves[candidate.id] = reference.waves[baseline.id]
	var compiled := Binding.authored_control(catalog, reference)
	if compiled.ok:
		choices.make_read_only()
		compiled["trial_variants"] = choices
		compiled["qualification_seed"] = seed
	return compiled


## Fixed comparison offset only, no arbitrary public timing input.
static func _early_tail(base: WaveDefinition) -> WaveDefinition:
	var variant := base.duplicate(false) as WaveDefinition
	variant.id = StringName("%s_c26_tail" % base.id)
	variant.spawns = base.spawns.duplicate()
	var changed := 0
	for i in variant.spawns.size():
		var old := variant.spawns[i]
		if old.id == &"tail_escort" and old.at_seconds == 22.0:
			var spawn := old.duplicate(false) as SpawnEvent
			spawn.at_seconds = 20.0
			variant.spawns[i] = spawn
			changed += 1
	return variant if changed == 1 else null


static func _early_furnace(base: WaveDefinition) -> WaveDefinition:
	if base.rails.size() != 1 or not is_equal_approx(base.rails[0].warning_at, 17.5):
		return null
	var variant := base.duplicate(false) as WaveDefinition
	variant.id = StringName("%s_n02_early" % base.id)
	variant.spawns = base.spawns.duplicate()
	variant.rails = base.rails.duplicate()
	var changed := 0
	for i in variant.spawns.size():
		var old := variant.spawns[i]
		if old.id == &"furnace_pass" and is_equal_approx(old.at_seconds, 20.0):
			var spawn := old.duplicate(false) as SpawnEvent
			spawn.at_seconds = 8.0
			variant.spawns[i] = spawn
			changed += 1
	if changed != 1:
		return null
	var rail = base.rails[0].duplicate(false)
	rail.warning_at = 5.5
	variant.rails[0] = rail
	return variant


static func _author_variant(catalog: CombatEncounter, base: WaveDefinition, option: String) -> WaveDefinition:
	var variant := base.duplicate(false) as WaveDefinition
	variant.id = StringName("%s_%s" % [base.id, option])
	variant.spawns = []
	variant.rails = []
	variant.drops = []
	var changed := 0
	var remapped := {}
	for old in base.spawns:
		var spawn := old.duplicate(false) as SpawnEvent
		var selected := option == "mirror" or (option == "eastbound_pass" and old.id == &"loading_pass") or (option == "rook_east" and old.id == &"furnace_rook")
		if selected:
			if not remapped.has(old.route_id):
				var found := false
				for path in catalog.routes:
					if path.id == old.route_id:
						var reflected: Resource = path.duplicate(false)
						reflected.id = StringName("%s_%s" % [variant.id, old.route_id])
						var points := PackedVector2Array()
						for point in path.points:
							points.append(_mirror(point))
						reflected.points = points
						catalog.routes.append(reflected)
						remapped[old.route_id] = reflected.id
						found = true
						break
				if not found:
					return null
			spawn.route_id = remapped[old.route_id]
			changed += 1
		variant.spawns.append(spawn)
	for old in base.rails:
		var rail = old.duplicate(false)
		if option == "mirror":
			rail.left = Field.CLASSIC.end.x - old.right
			rail.right = Field.CLASSIC.end.x - old.left
			rail.escape_x = Field.CLASSIC.end.x - old.escape_x
		variant.rails.append(rail)
	for old in base.drops:
		var drop = old.duplicate(false)
		if option == "mirror":
			drop.position = _mirror(old.position)
		variant.drops.append(drop)
	if option == "mirror" and not variant.clear_reward_id.is_empty():
		variant.clear_reward_position = _mirror(variant.clear_reward_position)
	return variant if changed > 0 else null


static func _wave_index(source: CombatEncounter, id: StringName) -> int:
	for i in source.waves.size():
		if source.waves[i].id == id:
			return i
	return -1


static func _mirror(point: Vector2) -> Vector2:
	return Vector2(Field.CLASSIC.end.x - point.x, point.y)


static func _error(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason, "offer_authored": true}


## Explicit C26 guarded live route candidate; old C21/C22/N02 callers and
## their proof receipts retain their original contract.
static func compile_live(seed: String, pace: String) -> Dictionary:
	if pace not in ["baseline", "early_furnace", "tail_only", "combined"]:
		return _error("Unknown C26 measured pacing candidate")
	var candidate := compile(seed, pace in ["early_furnace", "combined"], pace in ["tail_only", "combined"])
	if not candidate.get("ok", false): return candidate
	candidate["live_version"] = 1
	candidate["pace"] = pace
	candidate["resource_signature"] = JSON.stringify(_resource_facts(candidate.encounter), "", true).sha256_text()
	candidate.make_read_only()
	return candidate


static func compile_paced(seed:String)->Dictionary:
	return preload("res://combat/pressure/hardening_pacing.gd").apply(compile_live(seed,"combined"),"dead_colony")


static func verify_live(candidate: Dictionary) -> bool:
	if candidate.has("pacing_version"):
		if candidate.get("qualification_seed") is not String:return false
		return preload("res://combat/pressure/hardening_pacing.gd").verify(candidate,compile_paced(candidate.qualification_seed))
	if candidate.get("total_q") is not int or candidate.get("trial_variants") is not Array or candidate.get("resource_signature") is not String:return false
	if not candidate.is_read_only() or not candidate.get("ok", false) or candidate.get("live_version") != 1 or candidate.get("qualification_seed") is not String or candidate.get("pace") is not String or candidate.get("encounter") is not CombatEncounter or candidate.get("receipts") is not Array or not candidate.receipts.is_read_only():
		return false
	for receipt in candidate.receipts:
		if receipt is not Dictionary or not receipt.is_read_only(): return false
	var expected := compile_live(candidate.qualification_seed, candidate.pace)
	return expected.get("ok", false) and expected.total_q == candidate.total_q and expected.trial_variants == candidate.trial_variants and expected.receipts == candidate.receipts and expected.resource_signature == candidate.resource_signature and JSON.stringify(_resource_facts(candidate.encounter), "", true).sha256_text() == candidate.resource_signature


static func _resource_facts(value: Variant) -> Variant:
	if value is Resource:
		if value.get_script() == null:
			return {"resource_path": value.resource_path, "class": value.get_class()}
		var facts := {"script": value.get_script().resource_path}
		for property in value.get_property_list():
			if (int(property.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE) != 0:
				if property.name == "jammer_source_id" and String(value.get(property.name)).is_empty(): continue
				facts[property.name] = _resource_facts(value.get(property.name))
		return facts
	if value is Array:
		var result := []
		for element in value: result.append(_resource_facts(element))
		return result
	if value is Dictionary:
		var result := {}
		for key in value: result[key] = _resource_facts(value[key])
		return result
	return value
