extends RefCounted

## Conservative proof for author-supplied horizontal space/time envelopes
## and explicit witnesses, not a simulator or approval for live templates.
## A shape without a verified envelope cannot enter this proof.
const Price := preload("res://combat/pressure/quarter_pricing.gd")
const RowKinds := [&"rail", &"tether", &"dive", &"mine", &"curve", &"projectile"]
const REACTION_TICKS := 15
const MAX_QUIET_TICKS := 180
const CELL_PADDING := 8.0


static func _bad(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason}


## Caller supplies both field-specific steering bounds and the slower verified
## speed for supported inputs. A blocked band is already conservative for the
## full active interval, before the extra hull/quantization padding here.
static func validate(packet: Dictionary, field: Vector2, speed: float, hull_radius: float) -> Dictionary:
	var duration: int = packet.get("duration", -1)
	if duration < 1 or duration > Price.MAX_TICK or not field.is_finite() or field.y <= field.x:
		return _bad("Invalid field or packet duration")
	if not is_finite(speed) or not is_finite(hull_radius) or speed <= 0.0 or hull_radius <= 0.0:
		return _bad("Missing verified baseline motion or hull geometry")
	if not bool(packet.get("envelopes_complete", false)):
		return _bad("Missing verified contact envelopes")
	var introduced: Array = packet.get("introduces", [])
	if introduced.size() > 1 or (not introduced.is_empty() and packet.get("jammed", false)):
		return _bad("Teaching cannot stack new mechanics or hide their cue")
	if int(packet.get("carriers", 0)) > 1 or int(packet.get("groups", 0)) > 1:
		return _bad("Multiple carrier or protection groups")
	var mandatory := StringName(packet.get("required_gate", &""))
	if not mandatory.is_empty() and mandatory not in packet.get("prior_gates", []):
		return _bad("A required authored gate has not resolved")
	if int(packet.get("branch_count", 1)) < 1 or int(packet.get("branch_count", 1)) > 8:
		return _bad("Unknown or excessive branch reservation")
	var beats: Array[Vector2i] = []
	for beat: Vector2i in packet.get("meaningful", []):
		if beat.x < 0 or beat.y <= beat.x or beat.y > duration:
			return _bad("Invalid meaningful pressure interval")
		beats.append(beat)
	var last := 0
	for beat in Price.union(beats):
		if beat.x - last > MAX_QUIET_TICKS:
			return _bad("Unexplained quiet interval over three seconds")
		last = beat.y
	if duration - last > MAX_QUIET_TICKS:
		return _bad("Unexplained quiet interval over three seconds")
	var envelopes: Array = packet.get("hazards", [])
	var occupancy := {}
	for envelope in envelopes:
		var id := StringName(envelope.get("id", &""))
		var span: Vector2i = envelope.get("span", Vector2i(-1, -1))
		var band: Vector2 = envelope.get("band", Vector2.INF)
		var cue: int = envelope.get("cue", -1)
		if id.is_empty() or envelope.get("kind") not in RowKinds or not band.is_finite() or band.y < band.x:
			return _bad("Unknown contact geometry: %s" % id)
		if cue < 0 or span.x - cue < REACTION_TICKS or span.y <= span.x or span.y > duration:
			return _bad("No readable reaction window: %s" % id)
		for tick in range(span.x, span.y):
			if not occupancy.has(tick):
				occupancy[tick] = {}
			if occupancy[tick].has(id):
				return _bad("Duplicate overlapping contact identity: %s" % id)
			occupancy[tick][id] = envelope
	var limit := 2 if not introduced.is_empty() else 3
	for tick: int in occupancy:
		var channels:Dictionary={}
		var strong := 0
		for envelope in occupancy[tick].values():
			if bool(envelope.get("independent",true)):channels[envelope.get("channel",envelope.id)]=true
			strong += int(bool(envelope.get("closure", false)))
		var independent:=channels.size()
		if independent > limit or strong > 1:
			return _bad("Unsafe concurrent pressure at tick %d" % tick)
	var witnesses: Array = packet.get("witnesses", [])
	var ingress: Array = packet.get("ingress", [])
	if witnesses.is_empty() or ingress.is_empty():
		return _bad("No authored ingress and escape witness")
	var proven := {}
	for witness in witnesses:
		var name := StringName(witness.get("ingress", &""))
		var accepted := _witness(witness, field, speed, hull_radius, duration, occupancy)
		if not accepted.ok:
			return accepted
		proven[name] = true
	for expected: StringName in ingress:
		if expected.is_empty() or not proven.has(expected):
			return _bad("Advertised ingress has no safe witness: %s" % expected)
	return {"ok": true, "version": Price.VERSION, "meaning": "Static conservative witness only"}


static func _witness(witness: Dictionary, field: Vector2, speed: float, radius: float, duration: int, occupied: Dictionary) -> Dictionary:
	var points: Array = witness.get("points", [])
	var start_band: Vector2 = witness.get("start_band", Vector2.INF)
	var end_band: Vector2 = witness.get("end_band", Vector2.INF)
	if points.size() < 2 or not start_band.is_finite() or not end_band.is_finite() or points[0].x != 0.0 or points[-1].x != duration:
		return _bad("Incomplete ingress-to-egress witness")
	if points[0].y < start_band.x or points[0].y > start_band.y or points[-1].y < end_band.x or points[-1].y > end_band.y:
		return _bad("Witness does not honor its announced ingress/egress")
	var motion_after: int = witness.get("motion_after", REACTION_TICKS)
	var margin := radius + CELL_PADDING
	for i in range(1, points.size()):
		var from: Vector2 = points[i - 1]
		var to: Vector2 = points[i]
		var count := to.x - from.x
		if not from.is_finite() or not to.is_finite() or count < 1.0 or floor(from.x) != from.x or floor(to.x) != to.x:
			return _bad("Nonintegral or unordered witness ticks")
		if minf(from.y, to.y) < field.x or maxf(from.y, to.y) > field.y:
			return _bad("Witness leaves steering corridor")
		if absf(to.y - from.y) > speed * count / Price.TICK_RATE + 0.000001:
			return _bad("Witness exceeds verified steering speed")
		if from.y != to.y and from.x < motion_after:
			return _bad("Witness moves before allowed reaction time")
		for tick in range(int(from.x), int(to.x)):
			if not occupied.has(tick):
				continue
			var x0 := lerpf(from.y, to.y, (tick - from.x) / count)
			var x1 := lerpf(from.y, to.y, (tick + 1 - from.x) / count)
			for envelope in occupied[tick].values():
				var band: Vector2 = envelope.band
				if maxf(x0, x1) >= band.x - margin and minf(x0, x1) <= band.y + margin:
					return _bad("Unreachable safe corridor at %s on tick %d" % [envelope.id, tick])
	return {"ok": true}
