extends RefCounted
## Ceramic Patrol recovery hardware. The pickup kind changes the case shape,
## not just its accent. These coordinates are artwork, not collection bounds.
const State:=preload("res://combat/run_state.gd")
const RECESS:=Color("152330")
const EDGE:=Color("6f8998")
const PLATE:=Color("c9c6b6")
const BEVEL:=Color("858b86")
const HIGHLIGHT:=Color("e5dcc6")

static func _points(at:Vector2,local:PackedVector2Array)->PackedVector2Array:
	var world := PackedVector2Array()
	for point in local:
		world.append(at+point)
	return world

static func _case(canvas:Node2D,at:Vector2,profile:PackedVector2Array,high:bool)->void:
	var shell := _points(at,profile)
	canvas.draw_colored_polygon(shell,RECESS)
	shell.append(shell[0])
	canvas.draw_polyline(shell,Color.WHITE if high else EDGE,2.0 if high else 1.3,true)

static func _plate(canvas:Node2D,at:Vector2,profile:PackedVector2Array)->void:
	canvas.draw_colored_polygon(_points(at,profile),PLATE)

static func icon(canvas:Node2D,at:Vector2,kind:int,color:Color,high:=false)->void:
	var ink:=Color.WHITE if high else color
	match kind:
		State.Pickup.WEAPON:
			# Narrow ceramic cartridge, split fins, paired charge rails.
			_case(canvas,at,PackedVector2Array([Vector2(0,-12),Vector2(8,-7),Vector2(10,8),Vector2(5,12),Vector2(-5,12),Vector2(-10,8),Vector2(-8,-7)]),high)
			for side in [-1.0,1.0]:
				_plate(canvas,at,PackedVector2Array([Vector2(2*side,-8),Vector2(6*side,-5),Vector2(7*side,7),Vector2(4*side,9),Vector2(2*side,6)]))
				canvas.draw_line(at+Vector2(2*side,-4),at+Vector2(2*side,4),ink,1.6,true)
		State.Pickup.SHIELD:
			# The wide shield case reads as an armor plate before the light.
			_case(canvas,at,PackedVector2Array([Vector2(-8,-10),Vector2(8,-10),Vector2(13,-6),Vector2(10,5),Vector2(0,12),Vector2(-10,5),Vector2(-13,-6)]),high)
			_plate(canvas,at,PackedVector2Array([Vector2(-8,-7),Vector2(8,-7),Vector2(10,-5),Vector2(7,3),Vector2(0,8),Vector2(-7,3),Vector2(-10,-5)]))
			canvas.draw_circle(at+Vector2(0,-1),4.3,RECESS)
			canvas.draw_arc(at+Vector2(0,-1),4.3,0,TAU,20,ink,1.7,true)
		State.Pickup.MISSILE:
			# Wide magazine with a notched top and two visibly loaded tubes.
			_case(canvas,at,PackedVector2Array([Vector2(-9,-12),Vector2(-3,-12),Vector2(-3,-9),Vector2(3,-9),Vector2(3,-12),Vector2(9,-12),Vector2(12,-7),Vector2(12,8),Vector2(8,12),Vector2(-8,12),Vector2(-12,8),Vector2(-12,-7)]),high)
			for side in [-1.0,1.0]:
				var p:=at+Vector2(side*5.0,0)
				canvas.draw_rect(Rect2(p+Vector2(-3,-8),Vector2(6,16)),BEVEL)
				canvas.draw_line(p+Vector2(0,-4),p+Vector2(0,4),PLATE,3.8,true)
				canvas.draw_line(p+Vector2(-1.3,-4),p+Vector2(1.3,-4),ink,2.4,true)
		_:
			# Short square salvage ingot, with a bright four-way latch.
			_case(canvas,at,PackedVector2Array([Vector2(-7,-10),Vector2(7,-10),Vector2(11,-6),Vector2(11,6),Vector2(7,10),Vector2(-7,10),Vector2(-11,6),Vector2(-11,-6)]),high)
			_plate(canvas,at,PackedVector2Array([Vector2(-5,-7),Vector2(5,-7),Vector2(8,-4),Vector2(8,4),Vector2(5,7),Vector2(-5,7),Vector2(-8,4),Vector2(-8,-4)]))
			canvas.draw_rect(Rect2(at-Vector2(5,5),Vector2(10,10)),RECESS)
			canvas.draw_line(at-Vector2(3,0),at+Vector2(3,0),ink,1.8,true)
			canvas.draw_line(at-Vector2(0,3),at+Vector2(0,3),ink,1.8,true)

static func birth(canvas: Node2D, at: Vector2, age: float, ink: Color, reduced: bool) -> void:
	var progress := clampf(age/.7,0.0,1.0)
	var radius := 17.0 if reduced else 14.0+7.0*progress
	var dim := Color(ink,.85 if reduced else (.8 if ink==Color.WHITE else .65)-.4*progress)
	for side in [-1.0,1.0]:
		canvas.draw_line(at+Vector2(side*radius,-4),at+Vector2(side*radius,4),dim,1.5,true)
		canvas.draw_line(at+Vector2(side*radius,4),at+Vector2(side*(radius-4),8),dim,1.5,true)

static func capsule(canvas:Node2D,at:Vector2,ink:Color,phase:float,reduced:bool)->void:
	var high:=ink==Color.WHITE
	_case(canvas,at,PackedVector2Array([Vector2(-7,-13),Vector2(7,-13),Vector2(12,-9),Vector2(14,-3),Vector2(14,3),Vector2(12,9),Vector2(7,13),Vector2(-7,13),Vector2(-12,9),Vector2(-14,3),Vector2(-14,-3),Vector2(-12,-9)]),high)
	for side in [-1.0,1.0]:
		var y:float=side*8.0
		_plate(canvas,at,PackedVector2Array([Vector2(-7,y+side*2),Vector2(7,y+side*2),Vector2(10,y-side*2),Vector2(8,y-side*4),Vector2(-8,y-side*4),Vector2(-10,y-side*2)]))
		canvas.draw_line(at+Vector2(-6,y),at+Vector2(6,y),HIGHLIGHT,1.3,true)
	canvas.draw_rect(Rect2(at-Vector2(5,3),Vector2(10,6)),ink,false,1.5)
	var radius:=18.0 if reduced else 18.0+2.0*sin(phase*3)
	var dim:=ink if high or reduced else Color(ink,.62)
	canvas.draw_arc(at,radius,.25,2.9,18,dim,1.5,true)
	canvas.draw_arc(at,radius,3.35,6.0,18,dim,1.5,true)
