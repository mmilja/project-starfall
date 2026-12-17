extends RefCounted
## Lens fittings only; physical projectile launch belongs to the boss.
static func draw_mount(canvas: Node2D, at: Vector2, radius: float, role: StringName, alive: bool, active: bool, energy: Color) -> void:
	var r := radius
	var body := PackedVector2Array([at+Vector2(-.55,-.77)*r,at+Vector2(.55,-.77)*r,at+Vector2(.85,-.37)*r,at+Vector2(.77,.45)*r,at+Vector2(.43,.75)*r,at+Vector2(-.43,.75)*r,at+Vector2(-.77,.45)*r,at+Vector2(-.85,-.37)*r])
	canvas.draw_colored_polygon(body,Color("3e3a58") if alive else Color("262633"))
	body.append(body[0])
	canvas.draw_polyline(body,Color("8b8ba9") if alive else Color("535464"),2,true)
	var ink := energy if active else Color("777b98")
	if not alive:
		canvas.draw_polyline(PackedVector2Array([at+Vector2(-.48,.33)*r,at+Vector2(.04,-.05)*r,at+Vector2(-.13,-.23)*r,at+Vector2(.47,-.39)*r]),ink,1.8,true)
		return
	match role:
		&"lens":
			canvas.draw_circle(at,r*.43,Color("242740"))
			canvas.draw_arc(at,r*.39,0.12,TAU-.12,22,ink,2.1,true)
			canvas.draw_line(at-Vector2(0,r*.31),at+Vector2(0,r*.31),ink,2,true)
		&"regulator":
			for i in range(-1,2):
				var x := float(i)*r*.23
				canvas.draw_line(at+Vector2(x,-r*.4),at+Vector2(x,r*.38),ink,2.1,true)
		_:
			canvas.draw_colored_polygon(PackedVector2Array([at+Vector2(0,-.55)*r,at+Vector2(.39,0)*r,at+Vector2(0,.55)*r,at+Vector2(-.39,0)*r]),Color("242740"))
			canvas.draw_arc(at,r*.27,0.08,TAU-.08,20,ink,2.1,true)
