extends RefCounted

## Offline authoring model. Integer quarters at a fixed 60 Hz authoring grid.
## Half-open intervals [start, end) avoid overlaps at an exact handoff.
const VERSION := &"quarter_pressure_v0"
const TICK_RATE := 60
const MAX_TICK := 21600
const MAX_Q := 4096
const CLUSTER_GAP := 15
const LINK_Q := {&"protection": 2, &"repair": 2, &"competing_crossing": 2,
	&"jammed_intent": 1, &"firing_order": 1, &"owned_attack": 1}


static func union(spans: Array[Vector2i]) -> Array[Vector2i]:
	var ordered := spans.duplicate()
	ordered.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return a.x < b.x or (a.x == b.x and a.y < b.y))
	var result: Array[Vector2i] = []
	for span in ordered:
		if result.is_empty() or span.x > result.back().y:
			result.append(span)
		else:
			result[-1].y = maxi(result[-1].y, span.y)
	return result


static func span_length(spans: Array[Vector2i]) -> int:
	var total := 0
	for span in spans:
		total += span.y - span.x
	return total


static func intersection(a: Array[Vector2i], b: Array[Vector2i]) -> int:
	var total := 0
	var left := 0
	var right := 0
	while left < a.size() and right < b.size():
		total += maxi(0, mini(a[left].y, b[right].y) - maxi(a[left].x, b[right].x))
		if a[left].y <= b[right].y:
			left += 1
		else:
			right += 1
	return total


## Exact ceil(sqrt(a*b) * overlap / (2 * duration)) without float rounding.
## Inputs originate from validated, bounded channels in price().
static func pair_q(a: int, b: int, overlap: int, duration: int) -> int:
	if overlap == 0:
		return 0
	var left := 1
	var right := maxi(a, b)
	var rhs := a * b * overlap * overlap
	while left < right:
		var mid := (left + right) >> 1
		var scaled := 2 * mid * duration
		if scaled * scaled >= rhs:
			right = mid
		else:
			left = mid + 1
	return left


static func _clusters(channels: Array[Dictionary]) -> int:
	var change := {}
	for channel in channels:
		if not channel.independent:
			continue
		for span: Vector2i in channel.spans:
			change[span.x] = change.get(span.x, 0) + 1
			change[span.y] = change.get(span.y, 0) - 1
	var ticks := change.keys()
	ticks.sort()
	var count := 0
	var clusters := 0
	var last_end := -MAX_TICK
	for tick: int in ticks:
		var before := count
		count += change[tick]
		if before < 3 and count >= 3 and tick - last_end > CLUSTER_GAP:
			clusters += 1
		elif before >= 3 and count < 3:
			last_end = tick
	return mini(3, clusters)


## Row schema: {id, q, spans, independent?(true)}; id is stable per
## pressure channel, never per projectile. An owned distinct hazard may
## have its own id, but an identical channel cannot be charged twice.
static func price(rows: Array, links: Array = []) -> Dictionary:
	var channels: Array[Dictionary] = []
	var index := {}
	var solo := 0
	for entry in rows:
		if not entry is Dictionary:
			return {"ok": false, "reason": "Malformed pressure row"}
		var row: Dictionary = entry
		if not row.get("q") is int or not row.get("spans") is Array:
			return {"ok": false, "reason": "Malformed pressure price or intervals"}
		var id := StringName(row.get("id", &""))
		var q: int = row.get("q", 0)
		var spans: Array[Vector2i] = []
		for interval in row.spans:
			if not interval is Vector2i:
				return {"ok": false, "reason": "Pressure endpoints must be integer ticks"}
			var span: Vector2i = interval
			if span.x < 0 or span.y <= span.x or span.y > MAX_TICK:
				return {"ok": false, "reason": "Invalid pressure interval: %s" % id}
			spans.append(span)
		if id.is_empty() or index.has(id) or q <= 0 or q > MAX_Q or spans.is_empty():
			return {"ok": false, "reason": "Unknown, duplicate or unpriced channel: %s" % id}
		var merged := union(spans)
		var channel := {"id": id, "q": q, "spans": merged, "duration": span_length(merged), "independent": row.get("independent", true)}
		channels.append(channel)
		index[id] = channel
		solo += q
	channels.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a.id) < String(b.id))
	var pair := 0
	for i in channels.size():
		var a := channels[i]
		for j in range(i + 1, channels.size()):
			var b := channels[j]
			pair += pair_q(a.q, b.q, intersection(a.spans, b.spans), mini(a.duration, b.duration))
	var seen := {}
	var synergy := 0
	for link in links:
		if not link is Dictionary:
			return {"ok": false, "reason": "Malformed interaction"}
		var a := StringName(link.get("a", &""))
		var b := StringName(link.get("b", &""))
		var kind := StringName(link.get("kind", &""))
		if a == b or not index.has(a) or not index.has(b) or not LINK_Q.has(kind):
			return {"ok": false, "reason": "Unknown interaction: %s" % [link]}
		var key := [a, b, kind] if String(a) < String(b) else [b, a, kind]
		if seen.has(key):
			continue
		seen[key] = true
		if intersection(index[a].spans, index[b].spans) > 0:
			synergy += int(LINK_Q[kind])
	var triple := _clusters(channels)
	return {"ok": true, "version": VERSION, "solo": solo, "pair": pair, "synergy": synergy,
		"triple": triple, "total": solo + pair + synergy + triple}


static func reserve_max(branches: Array[Dictionary]) -> Dictionary:
	var maximum := -1
	var selected := &""
	var seen := {}
	for branch in branches:
		var id := StringName(branch.get("id", &""))
		if id.is_empty() or seen.has(id):
			return {"ok": false, "reason": "Unknown or duplicate branch"}
		seen[id] = true
		if not branch.get("rows") is Array or not branch.get("links", []) is Array:
			return {"ok": false, "reason": "Malformed branch channels or interactions"}
		var priced := price(branch.rows, branch.get("links", []))
		if not priced.ok:
			return priced
		if priced.total > maximum or (priced.total == maximum and String(id) < String(selected)):
			maximum = priced.total
			selected = id
	return {"ok": maximum >= 0, "total": maximum, "branch": selected}


## The caller places the next packet and prior packet on one common timeline
## and namespaces IDs. Only incremental overlap goes to the next packet.
static func transition_q(before: Array[Dictionary], after: Array[Dictionary],
		before_links: Array[Dictionary] = [], after_links: Array[Dictionary] = [], cross_links: Array[Dictionary] = []) -> Dictionary:
	var b := price(before, before_links)
	var a := price(after, after_links)
	if not b.ok or not a.ok:
		return {"ok": false, "reason": "Invalid packet"}
	var before_ids := {}
	var after_ids := {}
	for row in before:
		before_ids[StringName(row.id)] = true
	for row in after:
		after_ids[StringName(row.id)] = true
	for link in cross_links:
		var left := StringName(link.get("a", &""))
		var right := StringName(link.get("b", &""))
		if not ((before_ids.has(left) and after_ids.has(right)) or (before_ids.has(right) and after_ids.has(left))):
			return {"ok": false, "reason": "Boundary interaction must join two different packets"}
	var combined := price(before + after, before_links + after_links + cross_links)
	if not combined.ok:
		return {"ok": false, "reason": "Invalid packet boundary"}
	return {"ok": true, "q": combined.pair - b.pair - a.pair + combined.synergy - b.synergy - a.synergy
		+ maxi(0, combined.triple - b.triple - a.triple)}
