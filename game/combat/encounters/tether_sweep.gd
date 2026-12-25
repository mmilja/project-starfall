class_name TetherSweep
extends Resource

# A visible short, vertical tether sweeps between two authored endpoints.
# Geometry and timings are the same in both logical fields.
@export var id: StringName
@export var owner_id: StringName
@export var anchor_id: StringName
@export var warning_at := 1.0
@export var warning_seconds := 2.0
@export var active_seconds := 0.8
@export var from_x := 260.0
@export var to_x := 460.0
@export var top := 740.0
@export var bottom := 916.0
@export var width := 18.0
@export var escape_x := 180.0


func active_at() -> float:
	return warning_at + warning_seconds


func ends_at() -> float:
	return active_at() + active_seconds


func x_at(age: float) -> float:
	return lerpf(from_x, to_x, clampf((age - active_at()) / active_seconds, 0.0, 1.0))


func warning_rect() -> Rect2:
	return Rect2(minf(from_x, to_x) - width * 0.5, top, absf(to_x - from_x) + width, bottom - top)


func live_rect(age: float) -> Rect2:
	return Rect2(x_at(age) - width * 0.5, top, width, bottom - top)


# Continuous relative motion through the same rectangle which is rendered.
# Clip the simulation step to the active interval before testing contact.
func contact(from: Vector2, to: Vector2, earlier: float, now: float, radius: float) -> bool:
	if now < active_at() or earlier >= ends_at() or now < earlier:
		return false
	var start := maxf(earlier, active_at())
	var finish := minf(now, ends_at())
	var length := now - earlier
	var a := from.lerp(to, (start - earlier) / length) if length > 0 else to
	var b := from.lerp(to, (finish - earlier) / length) if length > 0 else to
	a.x -= x_at(start)
	b.x -= x_at(finish)
	var box := Rect2(-width * 0.5, top, width, bottom - top)
	# Exact swept disk against the visible rectangle (rounded corner margin).
	var horizontal := Rect2(box.position - Vector2(radius, 0), box.size + Vector2(radius * 2, 0))
	var vertical := Rect2(box.position - Vector2(0, radius), box.size + Vector2(0, radius * 2))
	if _segment_hits_rect(a, b, horizontal) or _segment_hits_rect(a, b, vertical):
		return true
	for corner: Vector2 in [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]:
		if a.distance_squared_to(corner) <= radius * radius or b.distance_squared_to(corner) <= radius * radius:
			return true
		if Geometry2D.segment_intersects_circle(a, b, corner, radius) >= 0:
			return true
	return false


func _segment_hits_rect(a: Vector2, b: Vector2, rect: Rect2) -> bool:
	if rect.has_point(a) or rect.has_point(b):
		return true
	var corners := [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	for i in corners.size():
		if Geometry2D.segment_intersects_segment(a, b, corners[i], corners[(i + 1) % corners.size()]) != null:
			return true
	return false


func draw(canvas: CanvasItem, age: float, committed: bool, visual: Dictionary) -> void:
	var ink := Color.WHITE if visual.get("High contrast", false) else Color("f6c56e")
	var outline := 5.0 if visual.get("Warning outlines", false) else 3.0
	if not committed:
		var area := warning_rect()
		canvas.draw_rect(area, Color(ink, 0.12))
		canvas.draw_rect(area.grow(-outline * 0.5), ink, false, outline)
		for y in range(int(top) + 10, int(bottom), 24):
			canvas.draw_dashed_line(Vector2(area.position.x + 5, y), Vector2(area.end.x - 5, y), ink, 2, 8)
		for x in [from_x, to_x]:
			canvas.draw_circle(Vector2(x, top), 9, ink, false, outline)
		var arrow := Vector2(escape_x, (top + bottom) * 0.5)
		var direction := 12.0 if escape_x < (from_x + to_x) * 0.5 else -12.0
		canvas.draw_polyline(PackedVector2Array([arrow + Vector2(direction,-10), arrow, arrow + Vector2(direction,10)]), ink, outline)
	else:
		var lane := live_rect(age)
		canvas.draw_rect(lane, ink)
		canvas.draw_rect(lane.grow(-outline * 0.5), Color.WHITE, false, outline)

## One additional source-linked sweep with unchanged endpoints and tell.
@export var cadence_parent_id:StringName
