extends SceneTree
const Proof := preload("res://combat/strategy/cyclic_pressure_proof.gd")
const Cycle := preload("res://combat/strategy/cyclic_flight.gd")
# Frozen pre-optimization verifier for exact regression of success and the
# first failed tick/reason. Test-only independent per-tick implementation.
class OriginalProof:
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
		for tick in horizon:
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
			clear_masks.append(PackedInt64Array([LO_MASK&~lo,HI_MASK&~hi]))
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


var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func actor(id: StringName) -> SpawnEvent:
	var value:=SpawnEvent.new()
	value.id=id
	return value

func staged_pressure_proof()->void:
	for row in [[0.0,5],[14.999,5],[15.0,6],[29.999,6],[30.0,7],[44.999,7],[45.0,8],[100.0,8]]:
		check(Proof.allowance(row[0])==row[1],"Time-dependent allowance")
	var hazards:=[]
	var minima:={}
	var periods:={}
	var source_periods:=[360,720,150,144,200,180,120,600]
	var contact:=[38,398,128,110,78,38,38,278]
	for i in 8:
		var id:=StringName("source%d"%i)
		var p:int=source_periods[i]
		var f:int=contact[i]
		minima[id]={"minimum":p,"first_completed":mini(p,f+20)}
		periods[id]=p
		hazards.append({"id":id,"channel":id,"span":Vector2i(f,f+3),"cue":f-15,"band":Vector2(350,355),"independent":true,"closure":false,"source":id})
	var proof:=matched_proof(hazards,minima,periods,3600,"staged eight")
	check(proof.ok and proof.peak==8 and proof.sustainable_cells>0,"All-phase staged proof permits all eight only after witnessed survival")
	var early:=minima.duplicate(true)
	for id in early:early[id].first_completed=7200
	var invalid:=matched_proof(hazards,early,periods,3600,"conditional threshold")
	check(not invalid.ok and String(invalid.reason).begins_with("Conditional"),"Do not assume higher allowance just because time has elapsed")
	var blocked:=hazards.duplicate(true)
	blocked[0].band=Vector2(0,720)
	check(not matched_proof(blocked,minima,periods,3600,"blocked corridor").ok,"Even one unavoidable channel fails corridor proof")
	var short:=hazards.duplicate(true)
	short[0].cue=short[0].span.x-1
	check(not matched_proof(short,minima,periods,3600,"short warning").ok,"No shortened warning")
	# A once-only death at an arbitrary later phase is covered by a
	# conservative permanent reserve. It must not vanish at the original
	# finite tail boundary, nor be mistaken for an emitting live actor.
	var one:={"a":{"minimum":360,"first_completed":120}}
	var one_period:={"a":360}
	var death_hazard:={"id":&"death","channel":&"death","span":Vector2i(250,260),"cue":100,"band":Vector2(72,360),"independent":true,"closure":false,"source":&"","persistent_reserve":true}
	var late:={"id":&"late","channel":&"a","span":Vector2i(340,350),"cue":300,"band":Vector2(360,648),"independent":true,"closure":false,"source":&"a"}
	check(not matched_proof([death_hazard,late],one,one_period,360,"persistent blocked").ok,"Persistent death reserve cannot vanish before a later repeat")
	death_hazard.band=Vector2(72,180)
	check(matched_proof([death_hazard,late],one,one_period,360,"persistent clear").ok,"Real conservative death reserve leaves a sustainable escape corridor")
	print("CYCLIC PHASE proof=",proof," early=",invalid)

func matched_proof(hazards:Array,minima:Dictionary,periods:Dictionary,common:int,label:String)->Dictionary:
	var old:=OriginalProof.prove(hazards,minima,periods,common)
	var actual:=Proof.prove(hazards,minima,periods,common)
	check(old==actual,"Exact previous proof result and first failure tick: "+label)
	return actual

func event_boundaries()->void:
	var none:Dictionary={}
	var first:Dictionary={"id":&"first","channel":&"first","span":Vector2i(30,60),"cue":0,"band":Vector2(350,355),"independent":true,"closure":true,"source":&""}
	var second:Dictionary={"id":&"second","channel":&"second","span":Vector2i(60,90),"cue":0,"band":Vector2(360,365),"independent":true,"closure":true,"source":&""}
	check(matched_proof([first,second],none,none,120,"same-tick closure stop/start").ok,"Same-tick stops before starts")
	second.span=Vector2i(59,90)
	var overlap:=matched_proof([first,second],none,none,120,"one tick overlap")
	check(not overlap.ok and overlap.tick==59 and overlap.reason=="Overlapping strong closure envelopes","First overlapping closure tick unchanged")
	var shifted:=first.duplicate(true);shifted.span=Vector2i(15,18);shifted.band=Vector2(0,720)
	var blocked:=matched_proof([shifted],none,none,60,"first reachable transient closure")
	check(not blocked.ok and blocked.tick==15,"Exact first failed steering tick")
	var bad:=first.duplicate(true);bad.source=&"unknown"
	check(not matched_proof([bad],none,none,120,"unadmitted source").ok,"Unknown sources still rejected")
	check(matched_proof([],none,none,30,"all-clear empty event phase").ok,"No-start interval clear mask")
	print("CYCLIC EVENT BOUNDARY exact oracle cases=11")

func _initialize() -> void:
	var wave := WaveDefinition.new()
	var lone := actor(&"rook")
	var leader := actor(&"leader")
	var escort := actor(&"escort")
	var panel := actor(&"panel")
	panel.demo_rail_panel_for=&"rail"
	wave.spawns=[lone,leader,escort,panel]
	var group := WaveDefinition.Group.new()
	group.coordinator=leader.id
	group.escorts=[escort.id]
	wave.groups=[group]
	check(Cycle.completion(wave,lone,false)==Cycle.Completion.REPEAT,"Standalone same-model actor repeats")
	check(Cycle.completion(wave,leader,false)==Cycle.Completion.FORMATION_RETREAT,"Actual coordinator relationship")
	check(Cycle.completion(wave,escort,false)==Cycle.Completion.FORMATION_RETREAT,"Actual escort relationship")
	check(Cycle.completion(wave,escort,true)==Cycle.Completion.REPEAT,"Required escort never leaves")
	escort.reward_id=&"reward"
	check(Cycle.completion(wave,escort,false)==Cycle.Completion.REPEAT,"Reward escort never leaves")
	check(Cycle.completion(wave,panel,false)==Cycle.Completion.DEMONSTRATION_PANEL,"Explicit panel only")
	var routes := [
		PackedVector2Array([Vector2(540,-45), Vector2(540,230), Vector2(550,250), Vector2(620,880), Vector2(760,1010)]),
		PackedVector2Array([Vector2(184,-50),Vector2(184,250),Vector2(254,320),Vector2(184,-50)]),
		PackedVector2Array([Vector2(-45,340),Vector2(360,340),Vector2(765,340)]),
		PackedVector2Array([Vector2(275,340)]),
		PackedVector2Array([Vector2(200,100),Vector2(210,300)])
	]
	for points: PackedVector2Array in routes:
		var route:=FlightRoute.new()
		route.points=points
		route.travel_seconds=5.6
		var path:=Cycle.return_path(route,18.0)
		var seconds:=Cycle.return_seconds(path)
		check(path[0].is_equal_approx(points[-1]),"No jump at end of outbound path")
		check(path[-1].is_equal_approx(points[0]),"Same original entry before next cycle")
		check(Cycle.return_position(path,0.0).is_equal_approx(points[-1]),"First return sample")
		check(Cycle.return_position(path,seconds).is_equal_approx(points[0]),"Last return sample")
		check(seconds>=Cycle.MIN_RECOVERY_SECONDS,"Recovery interval")
		var previous:=path[0]
		for tick in range(1,roundi(seconds*60.0)+1):
			var at:=Cycle.return_position(path,tick/60.0)
			check(previous.distance_to(at)<=Cycle.RETURN_SPEED/60.0+.01,"Continuous bounded-speed return")
			previous=at
		if not points[0].is_equal_approx(points[-1]):
			check(Array(path).any(func(p):return p.y<0),"Return travels above combat field")
	var low:=FlightRoute.new()
	low.points=PackedVector2Array([Vector2(-35,850),Vector2(-35,850),Vector2(130,850),Vector2(225,850),Vector2(-35,850)])
	low.travel_seconds=5.0;low.exits_on_completion=true
	var sweeper:=EnemyDefinition.new();sweeper.behavior=EnemyDefinition.Behavior.WRAITH;sweeper.radius=15.0
	var recovery:=Cycle.actor_return_path(low,sweeper)
	check(recovery[0]==low.points[-1] and recovery[-1]==low.points[0],"Low closed path preserves exact endpoints")
	check(Array(recovery).any(func(p):return p.y<0),"Low closed sweep actually returns to the top")
	check(Array(recovery).any(func(p):return p.x>=72 and p.x<=648 and p.y>=0 and p.y<500),"Same hull provides visible upper recovery opportunity")
	staged_pressure_proof()
	event_boundaries()
	print("CYCLIC FLIGHT CONTRACT: failures=",failures)
	quit(0 if failures==0 else 1)
