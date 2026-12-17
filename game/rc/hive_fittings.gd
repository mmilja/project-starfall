extends RefCounted
## Grown-looking plates bonded to actual Hive target positions.
static func draw_mount(canvas: Node2D, at: Vector2, radius: float, role: StringName, alive: bool, active: bool, ink: Color) -> void:
	var r := radius
	var carapace := PackedVector2Array([at+Vector2(0,-.8)*r,at+Vector2(.56,-.63)*r,at+Vector2(.83,-.09)*r,at+Vector2(.62,.54)*r,at+Vector2(0,.84)*r,at+Vector2(-.62,.54)*r,at+Vector2(-.83,-.09)*r,at+Vector2(-.56,-.63)*r])
	var shade := Color("58494f") if alive else Color("332e35")
	canvas.draw_colored_polygon(carapace,shade)
	carapace.append(carapace[0])
	canvas.draw_polyline(carapace,Color("947581") if alive else Color("554851"),2,true)
	for side in [-1.0,1.0]:
		canvas.draw_polyline(PackedVector2Array([at+Vector2(side*.30,-.47)*r,at+Vector2(side*.54,-.04)*r,at+Vector2(side*.44,.34)*r,at+Vector2(side*.23,.47)*r]),Color("352e37"),3,true)
	if not alive:
		canvas.draw_polyline(PackedVector2Array([at+Vector2(-.49,-.15)*r,at+Vector2(.02,.10)*r,at+Vector2(-.14,.28)*r,at+Vector2(.38,.47)*r]),Color("766373"),1.8,true)
		return
	var light := ink if active else Color("8c7181")
	match role:
		&"core":
			canvas.draw_arc(at,r*.34,-PI/2,-PI/2+TAU,24,light,2.4,true)
			canvas.draw_line(at-Vector2(0,r*.17),at+Vector2(0,r*.18),light,3,true)
		&"assembly":
			for i in range(-1,2):
				canvas.draw_line(at+Vector2(float(i)*.27,-.28)*r,at+Vector2(float(i)*.21,.36)*r,light,3,true)
		_:
			for i in range(3):
				var eye := at+Vector2(0.0,float(i-1)*.27)*r
				canvas.draw_circle(eye,2.7,light)
