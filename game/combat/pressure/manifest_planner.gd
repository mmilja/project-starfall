extends RefCounted

## Offline C20 planner. A class-to-class edge exists only when its whole
## carryover/ingress has independent authored approval; missing means unsafe.
const VERSION := 1
const Price := preload("res://combat/pressure/quarter_pricing.gd")
const Legality := preload("res://combat/pressure/static_legality.gd")
const STATE_LIMIT := 10000
const MAX_PACKETS := 12
const MAX_VARIANTS := 64
const MAX_TRANCHES := 8
const MAX_TAGS := 16
const MAX_QUARTERS := 4096
const WEIGHT_LIMIT := 400


static func plan(p: Dictionary, library: Dictionary, proof_edges: Dictionary, seed: String, state_limit := STATE_LIMIT) -> Dictionary:
	var planner := new()
	if not planner._setup(p, library, proof_edges, seed, state_limit):
		return _failed(planner._error)
	var s := {"tranche": 0, "q": 0, "tags": 0, "used": 0, "boundary": p.initial,
		"previous": "", "counts": {}}
	var exact := planner._fallback(s)
	if not exact.ok:
		return _failed(exact.reason)
	var rows: Array[Dictionary] = []
	var fallback := not planner._can_finish(s) or planner._bounded
	if fallback:
		rows = exact.rows
		s = exact.state
	else:
		var category_spend := [0, 0, 0]
		var recent: Array[String] = []
		while s.tranche < planner._tranches.size():
			if planner._complete(s):
				s = planner._next_tranche(s)
				category_spend = [0, 0, 0]
				continue
			var options: Array[String] = []
			var weights: Array[int] = []
			var tranche: Dictionary = planner._tranches[s.tranche]
			for id: String in planner._choices(s):
				var next := planner._step(s, id)
				if next.is_empty() or not planner._can_finish(next):
					continue
				var variant: Dictionary = planner._variants[id]
				var role: int = variant.role
				var gap: int = tranche.soft[role] * tranche.capacity - 100 * category_spend[role]
				var weight: int = int(variant.weight) * (150 if gap > 0 else (60 if gap < 0 else 100))
				if variant.family in recent:
					@warning_ignore("integer_division")
					weight = weight / 4
				options.append(id)
				weights.append(clampi(weight, 2500, 40000))
			if options.is_empty():
				return _failed("Internal inconsistency: no proven continuation")
			var chosen := planner._pick(options, weights, rows.size())
			var next := planner._step(s, chosen)
			rows.append(planner._row(s, next, chosen))
			category_spend[planner._variants[chosen].role] += next.q - s.q
			recent.append(planner._variants[chosen].family)
			if recent.size() > 2:
				recent.pop_front()
			s = next

	if s.tranche != planner._tranches.size() or planner._edge(s.boundary, p.terminal_entry) != 0:
		return _failed("Unsafe or nonzero terminal edge")
	var scope := planner._scope()
	rows.append({"id": "%s/%02d/%s" % [scope, rows.size(), p.terminal], "variant": p.terminal,
		"kind": "terminal", "start_q": p.total, "end_q": p.total, "debit_q": 0})
	var signature := JSON.stringify([scope, seed, fallback, rows]).sha256_text()
	return _freeze({"ok": true, "version": VERSION, "pricing_version": Price.VERSION,
		"profile": p.id, "profile_version": p.profile_version, "library_revision": p.library_revision,
		"route": p.route, "field": p.field, "mode": p.mode, "seed": seed, "total_q": p.total,
		"used_fallback": fallback, "fallback_reason": planner._exhausted_reason if fallback else "",
		"packets": rows, "signature": signature})


var _profile: Dictionary
var _variants: Dictionary = {}
var _edges: Dictionary
var _tranches: Array[Dictionary] = []
var _memo: Dictionary = {}
var _states: Dictionary = {}
var _error := ""
var _seed := ""
var _limit := STATE_LIMIT
var _bounded := false
var _exhausted_reason := "No exact legal continuation"


static func _failed(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason, "offer_authored": true}


static func _freeze(value: Dictionary) -> Dictionary:
	for item in value.values():
		if item is Dictionary:
			_freeze(item)
		elif item is Array:
			for element in item:
				if element is Dictionary:
					_freeze(element)
			item.make_read_only()
	value.make_read_only()
	return value


static func _identifier(value: Variant) -> bool:
	if not value is String or value.is_empty() or value.length() > 80:
		return false
	for i in value.length():
		if not value[i] in "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-":
			return false
	return true


static func _tokens(value: Variant, max_items: int) -> bool:
	if not value is Array or value.size() > max_items:
		return false
	var seen := {}
	for item in value:
		if not _identifier(item) or seen.has(item):
			return false
		seen[item] = true
	return true


func _reject(reason: String) -> bool:
	_error = reason
	return false


func _setup(p: Dictionary, library: Dictionary, edges: Dictionary, seed: String, limit: int) -> bool:
	if p.get("version") != VERSION or p.get("pricing_version") != Price.VERSION:
		return _reject("Unsupported planner or pricing version")
	for key in ["id", "route", "field", "mode", "library_revision", "terminal", "initial", "terminal_entry"]:
		if not _identifier(p.get(key)):
			return _reject("Invalid profile identity: %s" % key)
	if not p.get("profile_version") is int or p.profile_version < 1:
		return _reject("Invalid profile revision")
	if seed.length() != 16:
		return _reject("Seed must be sixteen lowercase hexadecimal digits")
	for i in seed.length():
		if not seed[i] in "0123456789abcdef":
			return _reject("Seed must be sixteen lowercase hexadecimal digits")
	if not p.get("total") is int or p.total < 1 or p.total > MAX_QUARTERS:
		return _reject("Invalid route total")
	if not p.get("tranches") is Array or p.tranches.is_empty() or p.tranches.size() > MAX_TRANCHES:
		return _reject("Invalid tranche list")
	if library.is_empty() or library.size() > MAX_VARIANTS or edges.size() > MAX_VARIANTS + 2:
		return _reject("Invalid catalog size")
	for source in edges:
		if not _identifier(source) or not edges[source] is Dictionary or edges[source].size() > MAX_VARIANTS + 2:
			return _reject("Invalid authored edge class")
		for target in edges[source]:
			var edge = edges[source][target]
			if not _identifier(target) or not edge is int or edge < 0 or edge > MAX_QUARTERS:
				return _reject("Invalid authored edge debit")
	var field: Variant = p.get("bounds")
	var speed: Variant = p.get("speed")
	var hull: Variant = p.get("hull")
	if not field is Vector2 or not (speed is float or speed is int) or not (hull is float or hull is int):
		return _reject("Invalid authoring field geometry")
	for id in library:
		var v = library[id]
		if not _identifier(id) or id == p.terminal or not v is Dictionary:
			return _reject("Invalid variant identity")
		if not _identifier(v.get("family")) or not _identifier(v.get("entry")) or not _identifier(v.get("exit")):
			return _reject("Missing family or boundary class for %s" % id)
		if v.get("field") != p.field or v.get("revision") != p.library_revision:
			return _reject("Variant outside selected field/library: %s" % id)
		if not _tokens(v.get("tags"), MAX_TAGS) or not v.get("gate") is bool:
			return _reject("Invalid variant tags or gate flag: %s" % id)
		if not v.get("role") is int or v.role < 0 or v.role > 2 or not v.get("weight") is int or v.weight < 1 or v.weight > WEIGHT_LIMIT:
			return _reject("Invalid variant allocation metadata: %s" % id)
		if not v.get("count") is int or v.count < 1 or v.count > MAX_PACKETS:
			return _reject("Invalid variant count limit: %s" % id)
		if not v.get("q") is int or v.q < 1 or v.q > MAX_QUARTERS:
			return _reject("Invalid price: %s" % id)
		if not v.get("branches") is Array or v.branches.is_empty() or v.branches.size() > 8:
			return _reject("Missing or excessive C19 branch proofs: %s" % id)
		var branches: Array[Dictionary] = []
		for branch in v.branches:
			if not branch is Dictionary or not _identifier(branch.get("id")) or not branch.get("safety") is Dictionary:
				return _reject("Invalid C19 branch proof: %s" % id)
			# Safety is checked on every reserved branch. An unsafe enabled or
			# curated variant fails authoring, not just its seeded selection.
			var safety := Legality.validate(branch.safety, field, speed, hull)
			if not safety.ok:
				return _reject("Unsafe variant %s/%s: %s" % [id, branch.id, safety.reason])
			branches.append(branch)
		var priced := Price.reserve_max(branches)
		if not priced.ok or priced.total != v.q:
			return _reject("Variant debit disagrees with C19 branch pricing: %s" % id)
		_variants[id] = v

	var start := 0
	var owned_tags := {}
	var gates := {}
	for raw in p.tranches:
		if not raw is Dictionary or not raw.get("end") is int or raw.end <= start or raw.end > p.total:
			return _reject("Invalid tranche threshold")
		if not _tokens(raw.get("pool"), MAX_VARIANTS) or not _tokens(raw.get("required"), MAX_TAGS):
			return _reject("Invalid tranche pool or required IDs")
		if not raw.get("fallback") is Array or raw.fallback.size() > MAX_PACKETS:
			return _reject("Invalid fallback sequence")
		for id in raw.fallback:
			if not _identifier(id):
				return _reject("Invalid fallback identity")
		if not raw.get("soft") is Array or raw.soft.size() != 3:
			return _reject("Invalid soft allocation")
		var sum := 0
		for percent in raw.soft:
			if not percent is int or percent < 0 or percent > 100:
				return _reject("Invalid soft allocation")
			sum += percent
		if sum != 100:
			return _reject("Soft allocations must sum to 100")
		var gate: Variant = raw.get("gate", "")
		if not gate is String or (not gate.is_empty() and (not _variants.has(gate) or not _variants[gate].gate or gates.has(gate))):
			return _reject("Unknown or repeated fixed gate")
		if not gate.is_empty():
			gates[gate] = true
		var bits := {}
		for tag in raw.required:
			if owned_tags.has(tag):
				return _reject("Required recovery/teaching ID scheduled twice: %s" % tag)
			owned_tags[tag] = true
			bits[tag] = 1 << bits.size()
		var pool: Array = raw.pool.duplicate()
		pool.sort()
		var allowed: Array = pool.duplicate()
		for id in raw.fallback:
			if id not in allowed and id != gate:
				allowed.append(id)
		if not gate.is_empty():
			allowed.append(gate)
		var masks := {}
		for id in allowed:
			if not _variants.has(id) or _variants[id].gate != (id == gate):
				return _reject("Unknown or misplaced gate/variant: %s" % id)
			var mask := 0
			for tag in _variants[id].tags:
				if not bits.has(tag):
					return _reject("Variant carries an unreserved role: %s / %s" % [id, tag])
				mask |= bits[tag]
			masks[id] = mask
		_tranches.append({"start": start, "capacity": raw.end - start, "gate": gate,
			"pool": pool, "fallback": raw.fallback, "soft": raw.soft, "masks": masks,
			"required": (1 << bits.size()) - 1})
		start = raw.end
	if start != p.total:
		return _reject("Tranche thresholds do not settle the exact route total")
	_profile = p
	_edges = edges
	_seed = seed
	_limit = clampi(limit, 1, STATE_LIMIT)
	return true


func _scope() -> String:
	return "%s/%s/%s/%s/%d/%s/v%d" % [_profile.route, _profile.field, _profile.mode,
		_profile.id, _profile.profile_version, _profile.library_revision, VERSION]


func _edge(from: String, to: String) -> int:
	return _edges.get(from, {}).get(to, -1)


func _choices(s: Dictionary) -> Array:
	var t: Dictionary = _tranches[s.tranche]
	return [t.gate] if s.q == 0 and not t.gate.is_empty() else t.pool


func _step(s: Dictionary, id: String, curated := false) -> Dictionary:
	if s.tranche >= _tranches.size() or s.used >= MAX_PACKETS:
		return {}
	var t: Dictionary = _tranches[s.tranche]
	var eligible: Array = _choices(s)
	if curated and not (s.q == 0 and not t.gate.is_empty()):
		eligible = t.fallback
	if id not in eligible or (id == t.gate and s.q != 0) or id == s.previous:
		return {}
	var v: Dictionary = _variants[id]
	var edge := _edge(s.boundary, v.entry)
	var mask: int = t.masks[id]
	var cnt: int = s.counts.get(id, 0)
	if edge < 0 or s.q + v.q + edge > t.capacity or (s.tags & mask) != 0 or cnt >= v.count:
		return {}
	var counts: Dictionary = s.counts.duplicate()
	counts[id] = cnt + 1
	return {"tranche": s.tranche, "q": s.q + v.q + edge, "tags": s.tags | mask,
		"used": s.used + 1, "boundary": v.exit, "previous": id, "counts": counts}


func _fallback(initial: Dictionary) -> Dictionary:
	var s := initial
	var rows: Array[Dictionary] = []
	for i in _tranches.size():
		var t: Dictionary = _tranches[i]
		for id: String in t.fallback:
			var next := _step(s, id, true)
			if next.is_empty():
				return {"ok": false, "reason": "Invalid exact fallback at tranche %d / %s" % [i, id]}
			rows.append(_row(s, next, id))
			s = next
		if not _complete(s):
			return {"ok": false, "reason": "Fallback does not finish tranche %d" % i}
		s = _next_tranche(s)
	if _edge(s.boundary, _profile.terminal_entry) != 0:
		return {"ok": false, "reason": "Unsafe or nonzero curated terminal edge"}
	return {"ok": true, "rows": rows, "state": s}


func _complete(s: Dictionary) -> bool:
	var t: Dictionary = _tranches[s.tranche]
	return s.q == t.capacity and s.tags == t.required


func _next_tranche(s: Dictionary) -> Dictionary:
	var next := s.duplicate()
	next.tranche += 1
	next.q = 0
	next.tags = 0
	return next


func _key(s: Dictionary) -> String:
	var keys: Array = s.counts.keys()
	keys.sort()
	var counts: Array = []
	for id in keys:
		counts.append([id, s.counts[id]])
	return JSON.stringify([s.tranche, s.q, s.tags, s.used, s.boundary, s.previous, counts])


func _can_finish(s: Dictionary) -> bool:
	if s.tranche >= _tranches.size():
		return _edge(s.boundary, _profile.terminal_entry) == 0
	var key := _key(s)
	if _memo.has(key):
		return _memo[key]
	var used: int = _states.get(s.tranche, 0)
	if used >= _limit:
		_bounded = true
		_exhausted_reason = "Bounded feasibility state limit reached"
		return false
	_states[s.tranche] = used + 1
	var possible := false
	if _complete(s):
		possible = _can_finish(_next_tranche(s))
	elif s.q < _tranches[s.tranche].capacity:
		for id: String in _choices(s):
			var next := _step(s, id)
			if not next.is_empty() and _can_finish(next):
				possible = true
				# Explore every reachable continuation now, in canonical order.
				# The PRNG never changes which states get consumed by the cap.
	_memo[key] = possible
	return possible


func _pick(options: Array[String], weights: Array[int], slot: int) -> String:
	var total := 0
	for weight in weights:
		total += weight
	# SHA-256 keyed integer draw independent of Godot's global RNG. First
	# 48 bits keep integer arithmetic safe; modulo bias is below 1e-8 here.
	var bytes := JSON.stringify([_scope(), _seed, slot]).sha256_buffer()
	var sample := 0
	for i in 6:
		sample = (sample << 8) | bytes[i]
	var needle := sample % total
	for i in options.size():
		if needle < weights[i]:
			return options[i]
		needle -= weights[i]
	return options.back()


func _row(s: Dictionary, next: Dictionary, id: String) -> Dictionary:
	var variant: Dictionary = _variants[id]
	var t: Dictionary = _tranches[s.tranche]
	var tags: Array = variant.tags.duplicate()
	tags.sort()
	return {"id": "%s/%02d/%s" % [_scope(), s.used, id], "variant": id, "family": variant.family,
		"kind": "gate" if variant.gate else "packet", "tranche": s.tranche, "role": variant.role,
		"start_q": t.start + s.q, "end_q": t.start + next.q, "base_q": variant.q,
		"edge_q": _edge(s.boundary, variant.entry), "debit_q": next.q - s.q, "tags": tags}
