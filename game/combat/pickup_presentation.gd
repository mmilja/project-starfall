extends RefCounted
## Original shape vocabulary, not letter-only pickups or imported art.
const State:=preload("res://combat/run_state.gd")

static func icon(canvas:Node2D,at:Vector2,kind:int,color:Color,high:=false)->void:
	var ink:=Color.WHITE if high else color
	var body:=Color("172935")
	var shell := PackedVector2Array([at+Vector2(-9,-12),at+Vector2(9,-12),at+Vector2(13,-6),at+Vector2(13,6),at+Vector2(9,12),at+Vector2(-9,12),at+Vector2(-13,6),at+Vector2(-13,-6)])
	canvas.draw_colored_polygon(shell,body)
	shell.append(shell[0])
	canvas.draw_polyline(shell,ink,1.8,true)
	for side in [-1.0,1.0]:
		canvas.draw_line(at+Vector2(10*side,-4),at+Vector2(10*side,4),Color(ink,.55),1,true)
	match kind:
		State.Pickup.WEAPON:
			for side in [-1,1]:
				var c:=at+Vector2(side*3.5,0)
				canvas.draw_colored_polygon(PackedVector2Array([c+Vector2(0,-8),c+Vector2(3,0),c+Vector2(1.7,0),c+Vector2(1.7,7),c+Vector2(-1.7,7),c+Vector2(-1.7,0),c+Vector2(-3,0)]),ink)
		State.Pickup.SHIELD:
			var shape:=PackedVector2Array([at+Vector2(0,-9),at+Vector2(8,-5),at+Vector2(7,4),at+Vector2(0,9),at+Vector2(-7,4),at+Vector2(-8,-5),at+Vector2(0,-9)])
			canvas.draw_polyline(shape,ink,2.4,true)
			canvas.draw_line(at-Vector2(3,0),at+Vector2(3,0),ink,2,true)
		State.Pickup.MISSILE:
			canvas.draw_colored_polygon(PackedVector2Array([at+Vector2(0,-10),at+Vector2(4,-3),at+Vector2(4,4),at+Vector2(7,8),at+Vector2(0,5),at+Vector2(-7,8),at+Vector2(-4,4),at+Vector2(-4,-3)]),ink)
		_:
			canvas.draw_polyline(PackedVector2Array([at+Vector2(0,-9),at+Vector2(8,0),at+Vector2(0,9),at+Vector2(-8,0),at+Vector2(0,-9)]),ink,2.2,true)
			canvas.draw_circle(at,3,ink,true,-1,true)

static func birth(canvas: Node2D, at: Vector2, age: float, ink: Color, reduced: bool) -> void:
	var radius := 17.0 if reduced else 14.0+7.0*clampf(age/.7,0.0,1.0)
	var dim := Color(ink,.85 if reduced else .8-.4*clampf(age/.7,0.0,1.0))
	for side in [-1.0,1.0]:
		canvas.draw_line(at+Vector2(side*radius,-4),at+Vector2(side*radius,4),dim,1.5,true)
		canvas.draw_line(at+Vector2(side*radius,4),at+Vector2(side*(radius-4),8),dim,1.5,true)

static func capsule(canvas:Node2D,at:Vector2,ink:Color,phase:float,reduced:bool)->void:
	var body:=PackedVector2Array([at+Vector2(-10,-13),at+Vector2(10,-13),at+Vector2(14,-7),at+Vector2(14,7),at+Vector2(10,13),at+Vector2(-10,13),at+Vector2(-14,7),at+Vector2(-14,-7),at+Vector2(-10,-13)])
	canvas.draw_colored_polygon(body.slice(0,8),Color("22303c"))
	canvas.draw_polyline(body,ink,2.0,true)
	for x in [-5.0,5.0]:
		canvas.draw_line(at+Vector2(x,-7),at+Vector2(x,7),ink,2.5,true)
	canvas.draw_rect(Rect2(at-Vector2(6,3),Vector2(12,6)),ink,false,1.5)
	var radius:=18.0 if reduced else 18.0+2.0*sin(phase*3)
	canvas.draw_arc(at,radius,.25,2.9,18,ink,1.5,true)
	canvas.draw_arc(at,radius,3.35,6.0,18,ink,1.5,true)
