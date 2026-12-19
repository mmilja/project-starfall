extends RefCounted
## Pigmented shell collars sit inside the hull's existing recessed organs.
## Slots follow encounter coordinates; never supply an origin or attack state.

const RECESS := Color("#241d2a")
const RIB := Color("#71544c")
const LIP := Color("#a28268")
const LOW := Color("#785d57")

static func draw_mount(canvas: Node2D, at: Vector2, radius: float, role: StringName, alive: bool, active: bool, ink: Color) -> void:
	var r := radius
	var light := ink if active else LOW
	if not alive:
		canvas.draw_polyline(PackedVector2Array([at+Vector2(-.60,-.36)*r,at+Vector2(-.16,-.19)*r,at+Vector2(.05,.20)*r,at+Vector2(.53,.30)*r]),RIB,2,true)
		canvas.draw_line(at+Vector2(-.18,-.19)*r,at+Vector2(.07,-.44)*r,LIP,1.3,true)
		return
	match role:
		&"core":
			canvas.draw_circle(at,r*.78,RECESS)
			for i in 6:
				canvas.draw_arc(at,r*.73,i*TAU/6+.08,(i+1)*TAU/6-.08,12,LIP,2.4,true)
			if active:
				canvas.draw_circle(at,r*.50,Color("#4c655d"))
				canvas.draw_arc(at,r*.43,0,TAU,36,light,2.7,true)
				canvas.draw_circle(at,r*.21,light)
			else:
				for side in [-1,1]:
					canvas.draw_colored_polygon(PackedVector2Array([at+Vector2(.05*side,-.58)*r,at+Vector2(.54*side,-.24)*r,at+Vector2(.50*side,.36)*r,at+Vector2(.05*side,.58)*r]),RIB)
					canvas.draw_line(at+Vector2(.12*side,-.43)*r,at+Vector2(.12*side,.37)*r,LIP,1.5,true)
		&"assembly":
			canvas.draw_circle(at,r*.68,RECESS)
			for side in [-1,1]:
				canvas.draw_polyline(PackedVector2Array([at+Vector2(.20*side,-.66)*r,at+Vector2(.59*side,-.23)*r,at+Vector2(.54*side,.35)*r,at+Vector2(.30*side,.70)*r]),RIB,4,true)
			for row in [-1,0,1]:
				var y := float(row)*.30
				canvas.draw_line(at+Vector2(-.31,y-.08)*r,at+Vector2(.31,y+.08)*r,light,2.8,true)
		_:
			for side in [-1,1]:
				var at_tip := at+Vector2(.43*side,.41)*r
				canvas.draw_polyline(PackedVector2Array([at+Vector2(.15*side,-.58)*r,at+Vector2(.58*side,-.31)*r,at_tip]),RIB,5,true)
				canvas.draw_arc(at_tip,r*.17,0,TAU,16,LIP,1.6,true)
				canvas.draw_circle(at_tip,r*.13,light)
			canvas.draw_line(at+Vector2(0,-.52)*r,at+Vector2(0,.15)*r,LOW,3,true)
