extends RefCounted
## Pure presentation. All centres, radii, charge and exposure states are
## supplied by the existing encounter. Nothing here emits or moves a threat.

const RECESS := Color("#121f2c")
const SEAM := Color("#25384f")
const STEEL := Color("#526780")
const IVORY := Color("#cac9bf")
const LIP := Color("#e8ddca")
const COLD := Color("#479ca8")
const AMBER := Color("#f3af59")

static func cannon(canvas: Node2D, at: Vector2, r: float, alive: bool, open: bool, charging: bool, high: bool) -> void:
	var seat := Rect2(at+Vector2(-.76,-1.04)*r,Vector2(1.52,2.0)*r)
	canvas.draw_rect(seat,RECESS)
	for side in [-1.0,1.0]:
		canvas.draw_line(at+Vector2(.72*side,-.99)*r,at+Vector2(.72*side,.61)*r,STEEL,2,true)
	if not alive:
		_wreck(canvas,at,r)
		return
	var shaft := Rect2(at+Vector2(-.47,-1.03)*r,Vector2(.94,1.51)*r)
	canvas.draw_rect(shaft,STEEL)
	canvas.draw_rect(Rect2(shaft.position+Vector2(r*.12,0),Vector2(r*.54,shaft.size.y)),IVORY)
	for collar in [-.78,-.31,.10]:
		canvas.draw_line(at+Vector2(-.54,collar)*r,at+Vector2(.54,collar)*r,SEAM,4,true)
		canvas.draw_line(at+Vector2(-.47,collar-.06)*r,at+Vector2(.39,collar-.06)*r,STEEL,1.5,true)
	canvas.draw_circle(at,r*.43,SEAM)
	canvas.draw_arc(at,r*.42,0,TAU,32,LIP,2.4,true)
	canvas.draw_circle(at,r*.29,Color.WHITE if high and (open or charging) else (AMBER if charging else (COLD if open else RECESS)))
	canvas.draw_circle(at,r*.12,Color("#fff0c1") if charging else RECESS)

static func rack(canvas: Node2D, at: Vector2, r: float, alive: bool, open: bool, charging: bool, high: bool) -> void:
	var well := Rect2(at-Vector2.ONE*r*.76,Vector2.ONE*r*1.52)
	canvas.draw_rect(well,RECESS)
	canvas.draw_rect(well,STEEL,false,2)
	canvas.draw_line(well.position,well.position+Vector2(well.size.x,0),IVORY,2,true)
	if not alive:
		_wreck(canvas,at,r)
		return
	var lit := Color.WHITE if high and (open or charging) else (AMBER if open or charging else Color("#646a69"))
	for row in [-1,0,1]:
		for col in [-1,0,1]:
			var tube := at+Vector2(col,row)*r*.43
			canvas.draw_circle(tube,r*.18,STEEL)
			canvas.draw_circle(tube,r*.135,RECESS)
			canvas.draw_circle(tube,r*.09,lit)

static func coil(canvas: Node2D, at: Vector2, r: float, alive: bool, shielding: bool, high: bool) -> void:
	canvas.draw_circle(at,r*.99,RECESS)
	canvas.draw_arc(at,r*.89,0,TAU,36,STEEL,2,true)
	if not alive:
		_wreck(canvas,at,r)
		return
	var ink := Color.WHITE if high and shielding else (Color("#7de5ed") if shielding else COLD)
	for i in 8:
		canvas.draw_arc(at,r*.69,float(i)*TAU/8+.12,float(i+1)*TAU/8-.12,6,ink,2.5,true)
	canvas.draw_circle(at,r*.39,IVORY)
	canvas.draw_arc(at,r*.40,PI,TAU,16,LIP,1.5,true)

static func reactor(canvas: Node2D, at: Vector2, r: float, alive: bool, open: bool, high: bool) -> void:
	canvas.draw_circle(at,r*.94,RECESS)
	canvas.draw_arc(at,r*.91,0,TAU,42,STEEL,3,true)
	if not alive:
		_wreck(canvas,at,r)
		return
	for angle in [0.0,PI/2,PI,3*PI/2]:
		var aim := Vector2.from_angle(angle)
		canvas.draw_line(at+aim*r*.66,at+aim*r*.96,IVORY,4,true)
	if open:
		canvas.draw_circle(at,r*.58,Color("#9a5d34"))
		canvas.draw_arc(at,r*.48,0,TAU,32,Color.WHITE if high else AMBER,3,true)
		canvas.draw_circle(at,r*.28,Color("#ffe1a0"))
	else:
		for side in [-1.0,1.0]:
			var a := at+Vector2(side*.07,-.49)*r
			var b := at+Vector2(side*.52,-.30)*r
			var c := at+Vector2(side*.57,.34)*r
			var d := at+Vector2(side*.08,.55)*r
			canvas.draw_colored_polygon(PackedVector2Array([a,b,c,d]),SEAM)
			canvas.draw_polyline(PackedVector2Array([b,a,d]),STEEL,1.8,true)

static func _wreck(canvas: Node2D, at: Vector2, r: float) -> void:
	canvas.draw_polyline(PackedVector2Array([at+Vector2(-.55,-.39)*r,at+Vector2(-.18,-.13)*r,at+Vector2(.03,-.31)*r,at+Vector2(.41,.36)*r]),Color("#3d4650"),2,true)
	canvas.draw_line(at+Vector2(-.4,.45)*r,at+Vector2(-.04,.38)*r,Color("#2a3943"),2,true)
