extends RefCounted
## Separate recurring-source certificate. Initial finite packets still need
## their original admission; this verifier never replaces that gate.
const BASE:=5
const MAX:=8
const STAGE_TICKS:=900 # 15 s, fixed 60 Hz
const REACTION_TICKS:=15
const GRID_COUNT:=97 # x=72..648, 6 pixels/tick (< verified 400px/s)
const LOWER_BITS:=49
const LO_MASK:=(1<<49)-1
const HI_MASK:=(1<<48)-1
const MARGIN:=20.0

static func allowance(overdue_seconds:float)->int:
	return BASE+clampi(floori(maxf(0.0,overdue_seconds)*60.0/STAGE_TICKS),0,MAX-BASE)

static func _bad(reason:String,tick:=-1)->Dictionary:return {"ok":false,"reason":reason,"tick":tick}
static func _all()->PackedInt64Array:return PackedInt64Array([LO_MASK,HI_MASK])

static func _nonempty(a:PackedInt64Array)->bool:return a[0]!=0 or a[1]!=0
static func _intersect(a:PackedInt64Array,b:PackedInt64Array)->PackedInt64Array:
	return PackedInt64Array([a[0]&b[0],a[1]&b[1]])

# Both endpoints of an adjacent 6px step must be outside the conservative
# 20px-padded contact bands. Any blocked interval is wider than one step.
static func _step(a:PackedInt64Array,clear:PackedInt64Array,move:=true)->PackedInt64Array:
	var lo:int=a[0]&clear[0]
	var hi:int=a[1]&clear[1]
	if not move:return PackedInt64Array([lo,hi])
	return PackedInt64Array([(lo|(lo<<1)|(lo>>1)|((hi&1)<<48))&clear[0]&LO_MASK,
		(hi|(hi<<1)|(hi>>1)|((lo>>48)&1))&clear[1]&HI_MASK])

static func _mask(band:Vector2)->PackedInt64Array:
	var mask:=PackedInt64Array([0,0])
	for i in GRID_COUNT:
		var x:=72.0+6.0*i
		if x<band.x-MARGIN or x>band.y+MARGIN:continue
		if i<LOWER_BITS:mask[0]|=1<<i
		else:mask[1]|=1<<(i-LOWER_BITS)
	return mask

## Each repeated hazard's source is the actual actor controlling the
## circuit; source=&"" means genuinely one-shot world/group fixture.
## minima maps that actor to minimum physical period and the first actual
## first-completed tick (not the whole sector's age). All requested periods
## must divide the shared exact 60 Hz common period.
static func prove(hazards:Array,minima:Dictionary,periods:Dictionary,common:int)->Dictionary:
	if common<1 or minima.keys()!=periods.keys():return _bad("Unknown periodic source schedule")
	var first_end:=0
	var max_tail:=0
	var latest_unlock:=0
	for id in minima:
		var period:int=periods[id]
		var item:Dictionary=minima[id]
		if period<item.minimum or item.minimum<1 or common%period!=0 or item.first_completed<0:return _bad("Invalid physical circuit period")
		latest_unlock=maxi(latest_unlock,item.first_completed+3*STAGE_TICKS)
	var ids:={}
	for h in hazards:
		if not h is Dictionary or not h.has_all(["id","channel","span","band","cue","independent","closure","source"]):return _bad("Incomplete physical hazard")
		var span:Vector2i=h.span
		var band:Vector2=h.band
		if String(h.id).is_empty() or ids.has(h.id) or not band.is_finite() or band.y<band.x or h.cue<0 or span.x-h.cue<REACTION_TICKS or span.y<=span.x:return _bad("Invalid source geometry or warning")
		if not String(h.source).is_empty() and not minima.has(h.source):return _bad("Unadmitted recurring hazard source")
		if h.get("persistent_reserve",false) and (not String(h.source).is_empty() or h.closure):return _bad("Invalid conservative continuous reserve")
		ids[h.id]=true
		first_end=maxi(first_end,span.y)
		max_tail=maxi(max_tail,span.y-int(h.cue)+2)
	var transient:=ceili(float(maxi(first_end,latest_unlock+max_tail))/common)*common
	var horizon:=transient+common
	var events:Array[Dictionary]=[]
	var starts:={}
	var stops:={}
	for h in hazards:
		var span:Vector2i=h.span
		var period:int=periods.get(h.source,0)
		var mask:=_mask(h.band)
		var circuits:=1 if period==0 else 1+floori(float(horizon)/period)
		for cycle in circuits:
			var padding:=int(cycle>0)
			var offset:=cycle*period
			var start:=maxi(0,span.x+offset-padding)
			var stop:=horizon if h.get("persistent_reserve",false) else mini(horizon,span.y+offset+padding)
			if start>=stop:continue
			var level:=BASE
			if cycle>0:
				# Use earliest conservative cue, NOT future contact time.
				# If the actor was removed earlier, it cannot emit this
				# hazard. Its committed tail can still use the unlocked level.
				var overdue:=int(h.cue)+offset-padding-int(minima[h.source].first_completed)
				level=BASE+clampi(floori(float(overdue)/STAGE_TICKS),0,MAX-BASE)
			var channel:=String(h.channel)
			if h.channel==h.id:channel+="/%d"%cycle
			var index:=events.size()
			events.append({"channel":channel,"level":level,"independent":h.independent,"closure":h.closure,"mask":mask})
			if not starts.has(start):starts[start]=[]
			if not stops.has(stop):stops[stop]=[]
			starts[start].append(index);stops[stop].append(index)
	var active:={}
	var clear_masks:Array[PackedInt64Array]=[]
	var peak:=0
	var closures_peak:=0
	# The active source set and its allowance, closure and blocked masks are
	# constant between event boundaries. Recompute at the exact first tick
	# and every actual start/stop, in the original stops-before-starts order.
	# Every transient and sustainable per-tick steering step remains below.
	var clear:PackedInt64Array=PackedInt64Array()
	for tick in horizon:
		if tick==0 or starts.has(tick) or stops.has(tick):
			for index in stops.get(tick,[]):active.erase(index)
			for index in starts.get(tick,[]):active[index]=true
			var channels:={}
			var closures:=0
			var lo:=0;var hi:=0
			for i in active:
				var event:Dictionary=events[i]
				closures+=int(event.closure)
				lo|=int(event.mask[0]);hi|=int(event.mask[1])
				if event.independent:channels[event.channel]=mini(int(channels.get(event.channel,MAX)),int(event.level))
			peak=maxi(peak,channels.size());closures_peak=maxi(closures_peak,closures)
			if closures>1:return _bad("Overlapping strong closure envelopes",tick)
			for limit in range(BASE,MAX+1):
				var count:=0
				for level in channels.values():count+=int(level<=limit)
				if count>limit:return _bad("Conditional %d-channel allowance exceeded"%limit,tick)
			clear=PackedInt64Array([LO_MASK&~lo,HI_MASK&~hi])
		clear_masks.append(clear)
	# Greatest invariant set on the complete steady-state period: every
	# included position can return to the invariant set through one real
	# period and therefore has an infinite witness, not a sampled horizon.
	var sustainable:=_all()
	for iteration in range(GRID_COUNT+1):
		var reachable:=sustainable
		for tick in range(horizon-1,transient-1,-1):reachable=_step(reachable,clear_masks[tick])
		var next:=_intersect(reachable,sustainable)
		if next==sustainable:break
		sustainable=next
		if not _nonempty(sustainable):return _bad("No sustainable periodic corridor")
	var left:=PackedInt64Array([1,0])
	var right:=PackedInt64Array([0,1<<47])
	for tick in transient:
		left=_step(left,clear_masks[tick],tick>=REACTION_TICKS)
		right=_step(right,clear_masks[tick],tick>=REACTION_TICKS)
		if not _nonempty(left) or not _nonempty(right):return _bad("No reachable transient corridor",tick)
	if not _nonempty(_intersect(left,sustainable)) or not _nonempty(_intersect(right,sustainable)):return _bad("Ingress cannot enter sustainable corridor")
	var cells:=0
	for word in sustainable:
		var n:int=word
		while n>0:
			cells+=n&1;n>>=1
	return {"ok":true,"peak":peak,"closures":closures_peak,"common_period":common,"transient_ticks":transient,"sustainable_cells":cells}

## Source-derived search, not a health / enemy-count or lifetime cap.
## A complete authored circuit may be slowed slightly on its return leg to
## align real future contact envelopes with a finite, exactly proven phase.
static func choose(hazards:Array,minima:Dictionary)->Dictionary:
	if minima.is_empty():return _bad("No recurring actor")
	var largest:=0
	for item in minima.values():largest=maxi(largest,item.minimum)
	var first_end:=0
	for h in hazards:first_end=maxi(first_end,h.span.y)
	var lower:=ceili(float(largest)/30.0)*30
	var upper:=maxi(lower,ceili(float(first_end+largest)/30.0)*30)
	var choices:Array[Dictionary]=[]
	for common in range(lower,upper+1,30):
		var periods:={}
		var extra:=0
		for id in minima:
			for d in range(int(minima[id].minimum),common+1):
				if common%d==0:periods[id]=d;extra+=d-int(minima[id].minimum);break
		choices.append({"common":common,"periods":periods,"extra":extra})
	var uniform:={}
	var extra:=0
	for id in minima:uniform[id]=upper;extra+=upper-int(minima[id].minimum)
	choices.append({"common":upper,"periods":uniform,"extra":extra})
	choices.sort_custom(func(a,b):return a.extra<b.extra or a.extra==b.extra and a.common<b.common)
	for choice in choices:
		var result:=prove(hazards,minima,choice.periods,choice.common)
		if result.ok:
			result.periods=choice.periods
			result.total_extra_ticks=choice.extra
			return result
	return _bad("No qualified periodic phase schedule")
