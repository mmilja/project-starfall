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
	# Validate all input envelopes in the original order. Duplicate contact
	# identity is an interval intersection, not a per-tick dictionary test.
	var spans_by_id:Dictionary={}
	var boundaries:Array[int]=[]
	for envelope in envelopes:
		var id := StringName(envelope.get("id", &""))
		var span: Vector2i = envelope.get("span", Vector2i(-1, -1))
		var band: Vector2 = envelope.get("band", Vector2.INF)
		var cue: int = envelope.get("cue", -1)
		if id.is_empty() or envelope.get("kind") not in RowKinds or not band.is_finite() or band.y < band.x:
			return _bad("Unknown contact geometry: %s" % id)
		if cue < 0 or span.x - cue < REACTION_TICKS or span.y <= span.x or span.y > duration:
			return _bad("No readable reaction window: %s" % id)
		if not spans_by_id.has(id):spans_by_id[id]=[]
		for prior:Vector2i in spans_by_id[id]:
			if maxi(span.x,prior.x)<mini(span.y,prior.y):return _bad("Duplicate overlapping contact identity: %s" % id)
		spans_by_id[id].append(span)
		if span.x not in boundaries:boundaries.append(span.x)
		if span.y not in boundaries:boundaries.append(span.y)
	boundaries.sort()
	var limit := 2 if not introduced.is_empty() else 3
	var ordered_envelopes:Array=[]
	var unsafe:Array[Vector2i]=[]
	# Between adjacent boundaries the ordered active envelope set is exactly
	# constant. Independently validate each distinct interval, then share its
	# ordered list across the constituent ticks for witness checks.
	for index in range(boundaries.size()-1):
		var first:int=boundaries[index];var finish:int=boundaries[index+1]
		var active:Array=[];var channels:Dictionary={};var strong:=0
		for envelope in envelopes:
			var span:Vector2i=envelope.span
			if span.x>first or span.y<=first:continue
			active.append(envelope)
			if bool(envelope.get("independent",true)):channels[envelope.get("channel",envelope.id)]=true
			strong+=int(bool(envelope.get("closure",false)))
		if active.is_empty():continue
		if channels.size()>limit or strong>1:unsafe.append(Vector2i(first,finish))
		ordered_envelopes.append({"start":first,"finish":finish,"active":active})
	# Previously ticks were inserted in author envelope order, not necessarily
	# chronologically. Preserve the exact first reported unsafe tick.
	if not unsafe.is_empty():
		for envelope in envelopes:
			var span:Vector2i=envelope.span
			for bad:Vector2i in unsafe:
				if maxi(span.x,bad.x)<mini(span.y,bad.y):return _bad("Unsafe concurrent pressure at tick %d" % maxi(span.x,bad.x))
	var witnesses: Array = packet.get("witnesses", [])
	var ingress: Array = packet.get("ingress", [])
	if witnesses.is_empty() or ingress.is_empty():
		return _bad("No authored ingress and escape witness")
	var proven := {}
	for witness in witnesses:
		var name := StringName(witness.get("ingress", &""))
		var accepted := _witness(witness, field, speed, hull_radius, duration, ordered_envelopes)
		if not accepted.ok:
			return accepted
		proven[name] = true
	for expected: StringName in ingress:
		if expected.is_empty() or not proven.has(expected):
			return _bad("Advertised ingress has no safe witness: %s" % expected)
	return {"ok": true, "version": Price.VERSION, "meaning": "Static conservative witness only"}


static func _witness(witness: Dictionary, field: Vector2, speed: float, radius: float, duration: int, occupied: Array) -> Dictionary:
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
		for interval in occupied:
			var begin:int=maxi(int(from.x),interval.start)
			var finish:int=mini(int(to.x),interval.finish)
			if finish<=begin:continue
			# Stationary witness coordinates and active hazards are invariant
			# across this exact interval. The first tick is still the first
			# possible failure. Moving segments retain every original sample.
			if from.y==to.y:finish=begin+1
			for tick in range(begin,finish):
				var x0 := lerpf(from.y, to.y, (tick - from.x) / count)
				var x1 := lerpf(from.y, to.y, (tick + 1 - from.x) / count)
				var low:=minf(x0,x1);var high:=maxf(x0,x1)
				for envelope in interval.active:
					var band: Vector2 = envelope.band
					if high >= band.x - margin and low <= band.y + margin:
						return _bad("Unreachable safe corridor at %s on tick %d" % [envelope.id, tick])
	return {"ok": true}

## Find a conservative moving witness when a later physical source sweeps
## the static destination. This is only a witness generator: the caller
## must pass the result back through validate(), including every envelope,
## reaction tick, independent source cap, hull margin and speed check.
# Source comparisons repeatedly reconstruct identical finite geometry.
# Memoize only the pure search, never the independent validator or source
# identity. Exact serialized inputs prevent a different envelope from
# using the same result; callers receive a detached copy.
const MAX_WITNESS_CACHE:=256
static var _witness_cache:Dictionary={}
static func find_witness(hazards:Array,duration:int,field:Vector2,speed:float,radius:float,ingress:float,preferred:float,force_end:=false)->Dictionary:
	var key:=var_to_str([hazards,duration,field,speed,radius,ingress,preferred,force_end])
	if _witness_cache.has(key):return _witness_cache[key].duplicate(true)
	var result:=_find_witness_uncached(hazards,duration,field,speed,radius,ingress,preferred,force_end)
	if _witness_cache.size()>=MAX_WITNESS_CACHE:_witness_cache.erase(_witness_cache.keys()[0])
	_witness_cache[key]=result.duplicate(true)
	return result

static func _find_witness_uncached(hazards:Array,duration:int,field:Vector2,speed:float,radius:float,ingress:float,preferred:float,force_end:bool)->Dictionary:
	var grid:Array[float]=[]
	var step:=floorf(speed/Price.TICK_RATE)
	if step<=0 or duration<REACTION_TICKS:return {}
	var point:=field.x
	while point<field.y:
		grid.append(point);point+=step
	grid.append(field.y)
	if ingress not in grid:grid.append(ingress)
	if preferred not in grid:grid.append(preferred)
	grid.sort()
	var size:=grid.size()
	var initial:=grid.find(ingress)
	var wanted:=grid.find(preferred)
	# Precompute exactly the previous ordered neighbor candidates and
	# floating-point bounds. Do not change distance/threshold comparisons.
	var neighbors:Array=[]
	for a in size:
		var row:Array=[]
		for b in range(maxi(0,a-2),mini(size,a+3)):
			if absf(grid[a]-grid[b])>speed/Price.TICK_RATE+.000001:continue
			row.append([b,minf(grid[a],grid[b]),maxf(grid[a],grid[b])])
		neighbors.append(row)
	var active:Array=[]
	active.resize(duration)
	for i in duration:active[i]=[]
	for hazard in hazards:
		for tick in range(maxi(0,hazard.span.x),mini(duration,hazard.span.y)):active[tick].append(hazard.band)
	var reachable:=PackedByteArray();reachable.resize(size);reachable[initial]=1
	var history:Array[PackedInt32Array]=[]
	var margin:=radius+CELL_PADDING
	for tick in duration:
		var parent:=PackedInt32Array();parent.resize(size);parent.fill(-1)
		var next:=PackedByteArray();next.resize(size)
		for a in size:
			if reachable[a]==0:continue
			for neighbor in neighbors[a]:
				var b:int=neighbor[0]
				if next[b]!=0 or (tick<REACTION_TICKS and a!=b):continue
				var clear:=true
				for band:Vector2 in active[tick]:
					if neighbor[2]>=band.x-margin and neighbor[1]<=band.y+margin:clear=false;break
				if clear:next[b]=1;parent[b]=a
		if next.count(1)==0:return {}
		history.append(parent);reachable=next
	var chosen:=wanted
	if reachable[chosen]==0:
		if force_end:return {}
		var distance:=INF
		for i in size:
			if reachable[i]!=0 and absf(grid[i]-preferred)<distance:distance=absf(grid[i]-preferred);chosen=i
	var end_x:=grid[chosen]
	var reverse:Array[Vector2]=[Vector2(duration,end_x)]
	for tick in range(duration-1,-1,-1):
		chosen=history[tick][chosen]
		if chosen<0:return {}
		reverse.append(Vector2(tick,grid[chosen]))
	reverse.reverse()
	var points:Array[Vector2]=[reverse[0]]
	for i in range(1,reverse.size()-1):
		if not is_equal_approx(reverse[i].y-reverse[i-1].y,reverse[i+1].y-reverse[i].y):points.append(reverse[i])
	points.append(reverse[-1])
	return {"ingress":&"left" if ingress==field.x else &"right","start_band":Vector2(ingress,ingress),"end_band":Vector2(end_x,end_x),"points":points}
