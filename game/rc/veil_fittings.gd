extends RefCounted
## Pure draw-on-hull aperture states at the authored collision centers.
## The base hull owns its machined wells; these close, light or fracture them.
const SHADOW := Color("201e2b")
const INSET := Color("423642")
const SEAM := Color("715864")
const METAL := Color("af8d7c")
const LIGHT_METAL := Color("d2ac91")

static func _face(canvas: Node2D, at: Vector2, r: float, points: PackedVector2Array, ink: Color) -> void:
	for i in points.size():
		points[i] = at + points[i] * r
	canvas.draw_colored_polygon(points, ink)


static func _seam(canvas: Node2D, at: Vector2, r: float, points: PackedVector2Array, ink: Color, width := 1.0) -> void:
	for i in points.size():
		points[i] = at + points[i] * r
	canvas.draw_polyline(points, ink, width, true)


static func draw_mount(canvas: Node2D, at: Vector2, r: float, core: bool, alive: bool, open: bool, ink: Color) -> void:
	if not alive:
		# Two shapes leave recognizably different unlit damage, not dead lamps.
		if core:
			_face(canvas, at, r, PackedVector2Array([Vector2(-.76,-.38),Vector2(-.34,-.67),Vector2(.42,-.57),Vector2(.70,-.34),Vector2(.52,.46),Vector2(.09,.64),Vector2(-.51,.56),Vector2(-.71,.19)]), SHADOW)
			_seam(canvas, at, r, PackedVector2Array([Vector2(-.76,-.05),Vector2(-.37,.11),Vector2(-.49,.31),Vector2(.11,.54)]), SEAM)
		else:
			_face(canvas, at, r, PackedVector2Array([Vector2(-.65,-.35),Vector2(-.16,-.58),Vector2(.51,-.47),Vector2(.63,-.12),Vector2(.38,.60),Vector2(-.50,.50)]), SHADOW)
			_seam(canvas, at, r, PackedVector2Array([Vector2(-.55,-.37),Vector2(-.16,-.13),Vector2(-.24,.11),Vector2(.41,.44)]), SEAM)
		return
	if core:
		# The core is a horizontal pressure shutter. Closed leaves meet in
		# the middle; open leaves retract into the sides of the same housing.
		var gap := .34 if open else .045
		for side in [-1.0,1.0]:
			_face(canvas, at, r, PackedVector2Array([Vector2(side*.69,-.39),Vector2(side*.44,-.66),Vector2(side*gap,-.43),Vector2(side*gap,.41),Vector2(side*.44,.65),Vector2(side*.69,.36)]), METAL)
			_seam(canvas, at, r, PackedVector2Array([Vector2(side*.68,-.40),Vector2(side*.44,-.63),Vector2(side*gap,-.42)]), LIGHT_METAL)
			_seam(canvas, at, r, PackedVector2Array([Vector2(side*.57,-.27),Vector2(side*.49,-.05),Vector2(side*.57,.21)]), SEAM, 1.2)
		if open:
			_face(canvas, at, r, PackedVector2Array([Vector2(-.15,-.43),Vector2(.15,-.43),Vector2(.28,-.20),Vector2(.24,.22),Vector2(.12,.45),Vector2(-.12,.45),Vector2(-.24,.22),Vector2(-.28,-.20)]), INSET)
			_seam(canvas, at, r, PackedVector2Array([Vector2(0,-.32),Vector2(0,.35)]), ink, 3.8)
		return
	# Emitter is an actual vertical throat, not a smaller copy of the core.
	# Its two collar arms remain seated in the already-painted nacelle.
	for side in [-1.0,1.0]:
		_face(canvas, at, r, PackedVector2Array([Vector2(side*.56,-.44),Vector2(side*.31,-.59),Vector2(side*.20,-.35),Vector2(side*.24,.34),Vector2(side*.38,.59),Vector2(side*.58,.40)]), METAL)
		_seam(canvas, at, r, PackedVector2Array([Vector2(side*.55,-.41),Vector2(side*.33,-.55),Vector2(side*.24,-.35)]), LIGHT_METAL)
	_face(canvas, at, r, PackedVector2Array([Vector2(-.17,-.37),Vector2(.17,-.37),Vector2(.29,.47),Vector2(-.29,.47)]), SHADOW)
	_seam(canvas, at, r, PackedVector2Array([Vector2(-.20,.34),Vector2(0,.48),Vector2(.20,.34)]), ink if open else SEAM, 2.4)
