extends RefCounted
## Mechanical winches, relay engines and core recesses on actual mounts.
static func draw_mount(canvas: Node2D, at: Vector2, radius: float, role: StringName, alive: bool, active: bool, signal_ink: Color) -> void:
	var r := radius
	var outline := PackedVector2Array([at+Vector2(-.64,-.8)*r,at+Vector2(.64,-.8)*r,at+Vector2(.88,-.41)*r,at+Vector2(.84,.5)*r,at+Vector2(.46,.79)*r,at+Vector2(-.46,.79)*r,at+Vector2(-.84,.5)*r,at+Vector2(-.88,-.41)*r])
	canvas.draw_colored_polygon(outline,Color("3c5067") if alive else Color("27323d"))
	outline.append(outline[0])
	canvas.draw_polyline(outline,Color("9fb1bf") if alive else Color("555f6a"),2,true)
	var ink := signal_ink if active and alive else Color("6c899d")
	if not alive:
		canvas.draw_polyline(PackedVector2Array([at+Vector2(-.54,-.22)*r,at+Vector2(-.04,-.03)*r,at+Vector2(.06,.3)*r,at+Vector2(.50,.45)*r]),Color("737d85"),1.8,true)
		return
	match role:
		&"core", &"curve":
			canvas.draw_circle(at,r*.43,Color("203043"))
			canvas.draw_arc(at,r*.36,-PI/2,-PI/2+TAU,24,ink,2.4,true)
			if role==&"curve":
				canvas.draw_arc(at,r*.18,PI*.13,PI*1.63,16,ink,1.8,true)
		&"relay":
			for i in range(-1,2):
				var center := at+Vector2(float(i)*.27,0.0)*r
				canvas.draw_line(center-Vector2(0,r*.39),center+Vector2(0,r*.37),ink,2.7,true)
		_:
			for side in [-1.0,1.0]:
				canvas.draw_polyline(PackedVector2Array([at+Vector2(side*.42,-.45)*r,at+Vector2(side*.23,-.25)*r,at+Vector2(side*.23,.47)*r]),ink,3.8,true)
