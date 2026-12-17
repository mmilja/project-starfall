extends RefCounted
## Pure beam appearance. The caller passes the actual ray endpoints and
## measured lock ramp; cosmetic filaments cannot create additional rays.
const ROWS := [
	[1.2,2.1,2.1,0], [1.2,2.2,2.2,0], [1.3,2.2,2.2,1], [1.3,2.3,2.3,1], [1.4,2.4,2.4,2],
	[1.4,2.5,2.4,1], [1.5,2.5,2.5,2], [1.5,2.6,2.6,1], [1.6,2.6,2.6,2], [1.6,2.7,2.7,3],
	[1.7,2.7,2.7,1], [1.7,2.8,2.8,2], [1.8,2.8,2.8,3], [1.8,2.9,2.9,2], [1.9,2.9,2.9,3],
	[1.9,3.0,3.0,1], [2.0,3.0,3.0,2], [2.0,3.1,3.1,3], [2.1,3.1,3.1,2], [2.1,3.2,3.2,3],
	[2.2,3.2,3.2,1], [2.2,3.3,3.3,2], [2.3,3.3,3.3,3], [2.3,3.4,3.4,2], [2.4,3.4,3.4,3],
	[2.4,3.5,3.5,1], [2.5,3.5,3.5,2], [2.5,3.6,3.6,3], [2.6,3.6,3.6,2], [2.6,3.7,3.7,3],
]

static func row(rank: int) -> Array:
	return ROWS[clampi(rank,1,30)-1]

static func draw_ray(canvas: CanvasItem, origin: Vector2, end: Vector2, rank: int, ramp: float, locked: bool, grace_gap: bool, reduced: bool, high: bool) -> void:
	if origin.distance_squared_to(end)<1.0: return
	var shape := row(rank)
	var strength := clampf(ramp,0.0,1.0) if locked and not grace_gap else 0.0
	var f := origin.direction_to(end)
	var n := f.orthogonal()
	var core := Color.WHITE if high else Color("e4fcff")
	var edge := Color.WHITE if high else Color("78d0ef")
	var thickness := float(shape[0]) + strength*1.1
	if grace_gap:
		# Explicitly shown as a broken, dim tracking guide, not a held ray.
		canvas.draw_dashed_line(origin,end,Color(edge,.50 if high else .39),thickness,14,true,true)
		return
	canvas.draw_line(origin,end,Color(core,.98 if locked else .74),thickness,true)
	if reduced:
		if locked:canvas.draw_circle(end,1.3+strength,core)
		return
	var radius: float = float(shape[2]) * (.46 + strength*.54)
	if locked:
		canvas.draw_arc(end,radius,0,TAU,16,Color(edge,.80),.75,true)
		canvas.draw_circle(end,1.3+strength,core)
	if strength > .05:
		var breadth: float = float(shape[1]) * (.4 + strength*.6)
		var count: int = shape[3]
		for index in count:
			var segment_start := float(index)/float(count+1)
			var segment_end := (float(index)+1.4)/float(count+1)
			for side: int in [-1,1]:
				var shoulder: Vector2 = origin.lerp(end,(segment_start+segment_end)*.5) + n * breadth * side
				canvas.draw_polyline(PackedVector2Array([origin.lerp(end,segment_start),shoulder,origin.lerp(end,segment_end)]),Color(edge,.2+strength*.38),.8,true)
