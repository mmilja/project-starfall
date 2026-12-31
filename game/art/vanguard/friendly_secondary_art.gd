extends RefCounted
## Pure presentation for the four current paid secondary streams.
## Runtime callers supply actual shot/route/charge state. Stock/path previews
## read existing profile rows but do not evaluate campaign or spend ammo.
const Ledger := preload("res://combat/secondary_specialization.gd")
const Burst := preload("res://shared/missile_burst_profile.gd")
const Sweep := preload("res://shared/sweep_disc_profile.gd")
const Rack := preload("res://shared/warden_rack_rank_profile.gd")
const Relay := preload("res://shared/relay_pod_rank_profile.gd")
const Rail := preload("res://shared/rail_capacitor_profile.gd")
const Interceptor := preload("res://shared/interceptor_rank_profile.gd")
const SignalDart := preload("res://shared/signal_dart_rank_profile.gd")
const Anchor := preload("res://shared/anchor_shot_profile.gd")
const MODULES := ["missile_burst","sweep_disc","warden_missile_rack","relay_pod","rail_capacitor","interceptor_pod","signal_dart","anchor_shot"]


static func preview(id: String, path: String, rank: int) -> Dictionary:
	var branch := Ledger.Path.A if path=="A" else (Ledger.Path.B if path=="B" else Ledger.Path.STOCK)
	var level := clampi(rank,1,Ledger.MAX_RANK)
	match id:
		"missile_burst": return {"kind":"fan","rows":Burst.volley(branch,level)}
		"sweep_disc":
			var fork: StringName = &"A" if branch==Ledger.Path.A else (&"B" if branch==Ledger.Path.B else &"stock")
			var frame := Sweep.snapshot(fork,level)
			return {"kind":"arc","route":Sweep.route(Vector2.ZERO,Vector2.UP,frame),"reach":frame.reach,"speed":frame.speed}
		"warden_missile_rack": return {"kind":"lock","firing":Rack.rank(branch,level)}
		"relay_pod": return {"kind":"pod","firing":Relay.rank(branch,level)}
		"rail_capacitor":
			return {"kind":"rail","firing":Rail.profile(_path_key(branch),level)}
		"interceptor_pod":
			return {"kind":"interceptor","firing":Interceptor.rank(branch,level)}
		"signal_dart":
			return {"kind":"signal","firing":SignalDart.rank(branch,level)}
		"anchor_shot":
			return {"kind":"anchor","firing":Anchor.profile(_path_key(branch),level)}
	return {}


# These are compact physical state markers, not decorative trails. Their
# geometry follows only the already resolved live guidance, route or fuse.
static func rack_waiting(shot: Rack.ProfileShot) -> bool:
	return shot.guidance_elapsed < float(shot.firing().guidance_delay)


static func rack_guidance_segment(at: Vector2, heading: Vector2, delay: bool) -> PackedVector2Array:
	var direction := heading.normalized()
	var axis := direction.orthogonal()
	var center := at-direction*3.0
	return PackedVector2Array([center-axis*2.8, center if delay else center+axis*2.8])


static func disc_returning(next_index: int) -> bool:
	return next_index >= Sweep.POINTS_PER_LEG


static func disc_state_center(at: Vector2, heading: Vector2, returning: bool) -> Vector2:
	return at + Vector2.from_angle(heading.angle())*(2.2 if returning else -2.2)


static func pod_charge_end(charge: float) -> float:
	return -PI/2+TAU*clampf(charge,0.0,1.0)


static func missile(canvas: CanvasItem, at: Vector2, heading: Vector2, rack: bool, delay: bool, reduced: bool, high: bool) -> void:
	var direction := heading.normalized()
	var axis := direction.orthogonal()
	var ink := Color.WHITE if high else Color("f5edcb")
	var edge := Color.WHITE if high else Color("a6cfe0")
	var length := 12.0 if rack else 8.0
	var width := 2.8 if rack else 2.0
	var center := at-direction*3.0
	var tail := at-direction*length
	var craft := PackedVector2Array([at,center-axis*width,tail-axis*width*.7,
		tail+axis*width*.7,center+axis*width,at])
	canvas.draw_colored_polygon(craft.slice(0,5),Color("#20364a"))
	canvas.draw_polyline(craft,ink,1.1,true)
	canvas.draw_line(tail,center,edge,1.05,true)
	# The half/full bar says whether the real guidance delay has elapsed.
	# Keep it in Low/Reduced Flash; remove the decorative exhaust only.
	if rack:
		var guidance := rack_guidance_segment(at,heading,delay)
		canvas.draw_line(guidance[0],guidance[1],edge,1.1 if delay else 1.4,true)
	if not reduced:
		canvas.draw_line(tail,tail-direction*5.0,Color(edge,.45),1.2,true)


static func disc(canvas: CanvasItem, at: Vector2, heading: Vector2, returning: bool, _reduced: bool, high: bool) -> void:
	var face := heading.angle()
	var ink := Color.WHITE if high else Color("a2efd4")
	var edge := Color.WHITE if high else Color("ddfff1")
	var radius := 5.2
	canvas.draw_arc(at,radius,face-2.20,face+2.20,18,ink,2.4,true)
	canvas.draw_line(at + Vector2.from_angle(face-2.20)*radius,at + Vector2.from_angle(face+2.20)*radius,edge,1.1,true)
	# The small inner arc identifies the actual outbound/return leg,
	# with steady ink even when optional effects are reduced.
	canvas.draw_arc(disc_state_center(at,heading,returning),2.7,face-1.6,face+1.6,9,Color(edge,.54),.9,true)


static func pod(canvas: CanvasItem, at: Vector2, heading: Vector2, charge: float, _reduced: bool, high: bool) -> void:
	var f := heading.normalized()
	var n := f.orthogonal()
	var ink := Color.WHITE if high else Color("d7f0ff")
	var edge := Color.WHITE if high else Color("9bd8f1")
	var shell := PackedVector2Array([at+f*7,at+f*2-n*6,at-f*6-n*5,
		at-f*6+n*5,at+f*2+n*6,at+f*7])
	canvas.draw_colored_polygon(shell.slice(0,5),Color("20394a"))
	canvas.draw_polyline(shell,ink,1.2,true)
	# Readable real fuse progress is not a decorative flash. Use the
	# same steady arc color and actual fraction in every effects setting.
	if charge > 0.0:
		canvas.draw_arc(at,9,-PI/2,pod_charge_end(charge),24,edge,1.2,true)


static func _path_key(branch: int) -> StringName:
	return &"A" if branch==Ledger.Path.A else (&"B" if branch==Ledger.Path.B else &"stock")


static func lance(canvas: CanvasItem, at: Vector2, heading: Vector2, reduced: bool, high: bool) -> void:
	var direction := heading.normalized()
	var n := direction.orthogonal()
	var tip := at
	var end := at-direction*14.0
	var shoulder := at-direction*4.5
	var ink := Color.WHITE if high else Color("def4ff")
	canvas.draw_polyline(PackedVector2Array([tip,shoulder-n*2.7,end,shoulder+n*2.7,tip]),ink,1.15,true)
	canvas.draw_line(tip,end,ink,1.0,true)
	if not reduced:
		canvas.draw_line(end,end-direction*5.5,Color(ink,.43),.9,true)


static func dart(canvas: CanvasItem, at: Vector2, heading: Vector2, reduced: bool, high: bool) -> void:
	var f := heading.normalized()
	var n := f.orthogonal()
	var tail := at-f*8.0
	var ink := Color.WHITE if high else Color("aceedc")
	canvas.draw_polyline(PackedVector2Array([tail-n*3.4,at,tail+n*3.4]),ink,1.4,true)
	if not reduced:
		canvas.draw_arc(tail-f*1.4,2.25,0,TAU,11,ink,.8,true)


static func intercept_pulse(canvas: CanvasItem, origin: Vector2, axis: float, reach: float, half: float, reduced: bool, high: bool) -> void:
	var left := axis-half
	var right := axis+half
	var ink := Color.WHITE if high else Color("a6f1e0")
	canvas.draw_arc(origin,reach,left,right,32,ink,1.75,true)
	for angle: float in [left,right]:
		var f := Vector2.from_angle(angle)
		canvas.draw_line(origin+f*(reach-9.0),origin+f*reach,ink,1.75,true)
	if not reduced:
		canvas.draw_arc(origin,reach-5.0,left+.04,right-.04,26,Color(ink,.35),1.0,true)


static func anchor_link(canvas: CanvasItem, a: Vector2, b: Vector2, armed: bool, high: bool, outlined: bool, reduced: bool) -> void:
	var ink := Color.WHITE if high else Color("96efda")
	var edge := Color.WHITE if high else Color("536f86")
	var width := 5.0 if outlined else 4.0
	if armed:
		canvas.draw_line(a,b,ink,width,true)
		if not reduced:canvas.draw_line(a,b,Color.WHITE,1.0,true)
	else:
		canvas.draw_dashed_line(a,b,ink,width,9.0,true,true)
	var direction := a.direction_to(b)
	var side := direction.orthogonal()
	for end: Vector2 in [a,b]:
		var shell := PackedVector2Array([end+direction*4,end+side*5,end-direction*4,end-side*5,end+direction*4])
		canvas.draw_colored_polygon(shell.slice(0,4),edge)
		canvas.draw_polyline(shell,ink,1.1,true)
