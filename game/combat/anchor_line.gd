extends RefCounted

# A stationary, authored arcade-game trap. The drawn segment and collision
# capsule share the same endpoints. It never deals damage at launch/arming.
const Art := preload("res://art/vanguard/friendly_secondary_art.gd")
const DISTANCE := 510.0
const HALF_LENGTH := 76.0
const ARM_SECONDS := 0.30
const ACTIVE_SECONDS := 2.10
const DAMAGE := 4
const STROKE_RADIUS := 2.0

var a: Vector2
var b: Vector2
var arms_at: float
var expires_at: float
var _firing: Dictionary


func _init(origin: Vector2, forward: Vector2, time: float, captured: Dictionary = {}, endpoints := PackedVector2Array()) -> void:
	_firing = captured.duplicate()
	_firing.make_read_only()
	if endpoints.size() == 2:
		a = endpoints[0]
		b = endpoints[1]
		arms_at = time + float(_firing.arm)
		expires_at = arms_at + float(_firing.active)
		return
	var center := origin + forward * DISTANCE
	var side := forward.orthogonal() * HALF_LENGTH
	a = center - side
	b = center + side
	arms_at = time + ARM_SECONDS
	expires_at = arms_at + ACTIVE_SECONDS


func firing() -> Dictionary:
	return _firing


func _local(point: Vector2) -> Vector2:
	var axis := a.direction_to(b)
	var offset := point - a
	return Vector2(offset.dot(axis), offset.dot(axis.orthogonal()))


# Earliest entrance into the capsule in the active portion of this step.
# A body already in contact at arming has to leave and cross again.
func entry_fraction(previous: Vector2, current: Vector2, radius: float, earlier: float, now: float) -> float:
	if now < arms_at or earlier >= expires_at or now <= earlier:
		return -1.0
	var lo := clampf((arms_at - earlier) / (now - earlier), 0.0, 1.0)
	var hi := clampf((expires_at - earlier) / (now - earlier), 0.0, 1.0)
	if hi <= lo:
		return -1.0
	var p := _local(previous.lerp(current, lo))
	var q := _local(previous.lerp(current, hi))
	var length := a.distance_to(b)
	var extent := radius + STROKE_RADIUS
	if p.distance_to(Vector2(clampf(p.x, 0.0, length), 0)) <= extent:
		return -1.0
	if p.is_equal_approx(q):
		return -1.0
	var result := INF
	# Clip the movement segment to the central rectangle, then both round ends.
	var t0 := 0.0
	var t1 := 1.0
	var d := q - p
	for axis in 2:
		var low := 0.0 if axis == 0 else -extent
		var high := length if axis == 0 else extent
		if is_zero_approx(d[axis]):
			if p[axis] < low or p[axis] > high:
				t0 = INF
				break
		else:
			var first := (low - p[axis]) / d[axis]
			var last := (high - p[axis]) / d[axis]
			t0 = maxf(t0, minf(first, last))
			t1 = minf(t1, maxf(first, last))
	if t0 <= t1:
		result = t0
	for end in [Vector2.ZERO, Vector2(length, 0)]:
		var fraction := Geometry2D.segment_intersects_circle(p, q, end, extent)
		if fraction >= 0.0:
			result = minf(result, fraction)
	if result >= INF:
		return -1.0
	var fraction := lerpf(lo, hi, result)
	if _firing.get("bounded", false) and not _firing.field.has_point(previous.lerp(current, fraction)):
		return -1.0
	return fraction


func draw(canvas: CanvasItem, time: float, visual: Dictionary) -> void:
	if visual.get("Core threat sources", false):
		Art.anchor_link(canvas,a,b,time>=arms_at,visual.get("High contrast",false),visual.get("Warning outlines",false),
			visual.get("Reduced flash",false) or visual.get("Gameplay Effects","Standard")=="Low")
		return
	var ink := Color.WHITE if visual.get("High contrast", false) else Color("94e8dc")
	var width := 5.0 if visual.get("Warning outlines", false) else 4.0
	if time < arms_at:
		canvas.draw_dashed_line(a, b, ink, width, 9.0)
	else:
		canvas.draw_line(a, b, ink, width, true)
	for end in [a, b]:
		canvas.draw_rect(Rect2(end - Vector2.ONE * 5, Vector2.ONE * 10), ink, false, 2.0)
	canvas.draw_string(ThemeDB.fallback_font, (a + b) / 2 + Vector2(-60, -12),
		"ANCHOR ARMING" if time < arms_at else "ANCHOR READY", HORIZONTAL_ALIGNMENT_CENTER, 120, 14, ink)
