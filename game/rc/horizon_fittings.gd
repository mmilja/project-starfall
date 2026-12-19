extends RefCounted
## Eclipse Wing fittings are paint only; the encounter owns release,
## contact, exposure and source geometry.

const NORMAL_BODY := "res://rc/art/flagships/horizon/custodian.svg"
const EXPERT_BODY := "res://rc/art/flagships/horizon/warden.svg"
const WELL := Color("#121829")
const CAVITY := Color("#202239")
const RAIL := Color("#464764")
const LIP := Color("#8d859e")
const PORCELAIN := Color("#b9aeb6")
const SEAL := Color("#514d69")
const IDLE := Color("#7d7994")
static var _hulls: Dictionary = {}

static func draw_chassis(canvas: Node2D, at: Vector2, expert: bool) -> void:
	var path := EXPERT_BODY if expert else NORMAL_BODY
	if not _hulls.has(path):
		_hulls[path] = load(path) as Texture2D
	var frame := Rect2(at + Vector2(-90, -65), Vector2(180, 115)) if expert else Rect2(at + Vector2(-78, -104), Vector2(226, 169))
	canvas.draw_texture_rect(_hulls[path], frame, false)

# A telescoping armored sleeve, not another lane/path cue.
static func draw_boom(canvas: Node2D, core: Vector2, support: Vector2, alive: bool) -> void:
	var direction := (support - core).normalized()
	var normal := direction.orthogonal()
	var begin := core + direction * 34.0
	var end := support - direction * 12.0
	if direction.dot(end - begin) <= 0.0:
		return
	var edge := LIP if alive else Color("#5b576c")
	canvas.draw_line(begin, end, WELL, 17.0, true)
	canvas.draw_line(begin, end, RAIL if alive else CAVITY, 12.0, true)
	canvas.draw_line(begin + normal * 4.0, end + normal * 4.0, edge, 1.2, true)
	canvas.draw_line(begin.lerp(end, .40), end, CAVITY, 4.0, true)
	for fraction in [.18, .38, .72, .89]:
		var station := begin.lerp(end, fraction)
		canvas.draw_line(station - normal * 5.0, station + normal * 5.0, SEAL, 3.0, true)

static func draw_mount(canvas: Node2D, at: Vector2, radius: float, role: StringName, alive: bool, active: bool, energy: Color, open := true) -> void:
	match role:
		&"lens":
			_draw_lens(canvas, at, radius, alive, active, energy, open)
		&"regulator":
			_draw_regulator(canvas, at, radius, alive, active, energy)
		_:
			_draw_core(canvas, at, radius, alive, active, energy)

static func _draw_lens(canvas: Node2D, at: Vector2, r: float, alive: bool, active: bool, energy: Color, open: bool) -> void:
	canvas.draw_circle(at, r * .95, WELL)
	canvas.draw_arc(at, r * .87, .04, TAU + .04, 42, RAIL, 2.8, true)
	for side in [-1.0, 1.0]:
		var sleeve := at + Vector2(side * .72, -.05) * r
		canvas.draw_line(sleeve - Vector2(0, .39 * r), sleeve + Vector2(0, .26 * r), SEAL, 4.4, true)
		canvas.draw_line(sleeve - Vector2(0, .32 * r), sleeve + Vector2(0, .16 * r), LIP if alive else RAIL, 1.35, true)
	if not alive:
		_fracture(canvas, at, r)
		return
	if not open:
		for side in [-1.0, 1.0]:
			var c := at + Vector2(side * .22, 0) * r
			canvas.draw_rect(Rect2(c + Vector2(-.18, -.35) * r, Vector2(.36, .70) * r), SEAL)
			canvas.draw_line(c + Vector2(side * .11, -.30) * r, c + Vector2(side * .11, .30) * r, LIP, 1.0, true)
		return
	canvas.draw_circle(at, r * .59, CAVITY)
	canvas.draw_circle(at, r * .45, Color("#574863") if not active else Color("#73546a"))
	canvas.draw_arc(at, r * .51, .16, TAU - .16, 34, energy if active else IDLE, 2.7 if active else 1.8, true)
	canvas.draw_arc(at, r * .28, .20, TAU - .30, 26, energy if active else LIP, 1.4, true)
	canvas.draw_circle(at, r * .12, energy if active else CAVITY)
	canvas.draw_line(at + Vector2(-.27, -.23) * r, at + Vector2(-.09, -.34) * r, PORCELAIN, 1.2, true)

static func _draw_regulator(canvas: Node2D, at: Vector2, r: float, alive: bool, active: bool, energy: Color) -> void:
	var lug := Rect2(at + Vector2(-.8, -.49) * r, Vector2(1.6, .98) * r)
	canvas.draw_rect(lug, WELL)
	canvas.draw_rect(lug, RAIL, false, 1.8)
	for side in [-1.0, 1.0]:
		var x: float = side * .56
		canvas.draw_line(at + Vector2(x, -.50) * r, at + Vector2(x, .50) * r, SEAL, 3.6, true)
		canvas.draw_line(at + Vector2(-.64, side * .49) * r, at + Vector2(.64, side * .49) * r, LIP if alive else RAIL, 1.2, true)
	if not alive:
		_fracture(canvas, at, r * .77)
		return
	if active:
		for i in [-1.0, 0.0, 1.0]:
			canvas.draw_circle(at + Vector2(i * .30, 0) * r, r * .14, energy)
	else:
		for i in [-1.0, 0.0, 1.0]:
			var bar := at + Vector2(0, i * .24) * r
			canvas.draw_line(bar + Vector2(-.34, -.08) * r, bar + Vector2(.34, .08) * r, LIP, 2.1, true)

static func _draw_core(canvas: Node2D, at: Vector2, r: float, alive: bool, active: bool, energy: Color) -> void:
	canvas.draw_circle(at, r * 1.02, WELL)
	canvas.draw_arc(at, r * .94, 0, TAU, 42, RAIL, 3.0, true)
	for turn in [PI / 4.0, 3.0 * PI / 4.0, 5.0 * PI / 4.0, 7.0 * PI / 4.0]:
		var outward := Vector2.from_angle(turn)
		canvas.draw_line(at + outward * r * .77, at + outward * r, SEAL, 4.0, true)
	if not alive:
		_fracture(canvas, at, r)
		return
	if active:
		canvas.draw_circle(at, r * .64, Color("#5b4761"))
		canvas.draw_arc(at, r * .53, 0, TAU, 38, energy, 2.7, true)
		var heart := PackedVector2Array([at + Vector2(0,-.37)*r, at + Vector2(.30,0)*r, at + Vector2(0,.37)*r, at + Vector2(-.30,0)*r])
		canvas.draw_colored_polygon(heart, energy)
	else:
		for side in [-1.0, 1.0]:
			var a := at + Vector2(side * .04, -.49) * r
			var b := at + Vector2(side * .57, -.31) * r
			var c := at + Vector2(side * .57, .31) * r
			var d := at + Vector2(side * .04, .49) * r
			canvas.draw_colored_polygon(PackedVector2Array([a, b, c, d]), SEAL)
			canvas.draw_polyline(PackedVector2Array([b, a, d]), LIP, 1.25, true)

static func _fracture(canvas: Node2D, at: Vector2, r: float) -> void:
	canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(-.57,-.44)*r, at + Vector2(.20,-.52)*r, at + Vector2(.52,-.13)*r, at + Vector2(.26,.55)*r, at + Vector2(-.48,.24)*r]), CAVITY)
	canvas.draw_polyline(PackedVector2Array([at + Vector2(-.48,.33)*r, at + Vector2(.04,-.05)*r, at + Vector2(-.13,-.23)*r, at + Vector2(.47,-.39)*r]), RAIL, 1.8, true)
