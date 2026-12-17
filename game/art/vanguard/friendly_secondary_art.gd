extends RefCounted
## Pure presentation for the four current paid secondary streams.
## Runtime callers supply actual shot/route/charge state. Stock/path previews
## read existing profile rows but do not evaluate campaign or spend ammo.
const Ledger := preload("res://combat/secondary_specialization.gd")
const Burst := preload("res://shared/missile_burst_profile.gd")
const Sweep := preload("res://shared/sweep_disc_profile.gd")
const Rack := preload("res://shared/warden_rack_rank_profile.gd")
const Relay := preload("res://shared/relay_pod_rank_profile.gd")
const MODULES := ["missile_burst","sweep_disc","warden_missile_rack","relay_pod"]


static func preview(id: String, path: String, rank: int) -> Dictionary:
	var branch := Ledger.Path.A if path=="A" else (Ledger.Path.B if path=="B" else Ledger.Path.STOCK)
	var level := clampi(rank,1,Ledger.MAX_RANK)
	match id:
		"missile_burst": return {"kind":"fan","rows":Burst.volley(branch,level)}
		"sweep_disc":
			var fork: StringName = &"A" if branch==Ledger.Path.A else (&"B" if branch==Ledger.Path.B else &"stock")
			var frame := Sweep.snapshot(fork,level)
			return {"kind":"arc","route":Sweep.route(Vector2.ZERO,Vector2.UP,frame),"reach":frame.reach}
		"warden_missile_rack": return {"kind":"lock","firing":Rack.rank(branch,level)}
		"relay_pod": return {"kind":"pod","firing":Relay.rank(branch,level)}
	return {}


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
	canvas.draw_polyline(craft,ink,1.1,true)
	if not reduced:
		canvas.draw_line(tail,tail-direction*5.0,Color(edge,.45),1.2,true)
		if rack and not delay:
			canvas.draw_line(center-axis*width,center+axis*width,edge,1.4,true)
		elif rack:
			canvas.draw_line(center-axis*width,center,edge,1.1,true)


static func disc(canvas: CanvasItem, at: Vector2, heading: Vector2, returning: bool, reduced: bool, high: bool) -> void:
	var face := heading.angle()
	var ink := Color.WHITE if high else Color("a2efd4")
	var edge := Color.WHITE if high else Color("ddfff1")
	var radius := 5.2
	canvas.draw_arc(at,radius,face-2.20,face+2.20,18,ink,2.4,true)
	canvas.draw_line(at + Vector2.from_angle(face-2.20)*radius,at + Vector2.from_angle(face+2.20)*radius,edge,1.1,true)
	if not reduced:
		var tick := Vector2.from_angle(face)*(2.2 if returning else -2.2)
		canvas.draw_arc(at+tick,2.7,face-1.6,face+1.6,9,Color(edge,.54),.9,true)


static func pod(canvas: CanvasItem, at: Vector2, heading: Vector2, charge: float, reduced: bool, high: bool) -> void:
	var f := heading.normalized()
	var n := f.orthogonal()
	var ink := Color.WHITE if high else Color("d7f0ff")
	var edge := Color.WHITE if high else Color("9bd8f1")
	var shell := PackedVector2Array([at+f*7,at+f*2-n*6,at-f*6-n*5,
		at-f*6+n*5,at+f*2+n*6,at+f*7])
	canvas.draw_colored_polygon(shell.slice(0,5),Color("20394a"))
	canvas.draw_polyline(shell,ink,1.2,true)
	if not reduced:
		canvas.draw_arc(at,9,-PI/2,-PI/2+TAU*clampf(charge,0.0,1.0),24,edge,1.2,true)
