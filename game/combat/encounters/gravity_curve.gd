extends RefCounted

# A quadratic bend crosses center and reaches the shallow flight lane at x=504.
const DURATION := 1.5
const ORIGIN := Vector2(216, 220)
const CONTROL := Vector2(500, 534.8)
const LANDING := Vector2(504, 849.6)
const FIELD_WIDTH := 720.0

var controller_id: StringName
var attack_id: StringName
var emitter_id: StringName
var bolt_index := 0
var launched_at := -1.0
var origin := ORIGIN
var mirrored: bool


func _init(reverse: bool) -> void:
	mirrored = reverse


func position_at(seconds: float) -> Vector2:
	var t := clampf(seconds / DURATION, 0.0, 1.0)
	var point := origin.lerp(CONTROL, t).lerp(CONTROL.lerp(LANDING, t), t)
	if mirrored:
		point.x = FIELD_WIDTH - point.x
	return point


func direction_at(seconds: float) -> Vector2:
	var t := clampf(seconds / DURATION, 0.0, 1.0)
	var direction := (CONTROL - origin).lerp(LANDING - CONTROL, t).normalized()
	if mirrored:
		direction.x = -direction.x
	return direction


func preview() -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(91):
		points.append(position_at(DURATION * i / 90.0))
	return points


func draw_warning(canvas: Node2D, visual: Dictionary = {}) -> void:
	var cue := Color.WHITE if visual.get("High contrast", false) else Color("#ffe3a0")
	var extra := 2.0 if visual.get("Warning outlines", false) else 0.0
	var points := preview()
	canvas.draw_polyline(points, cue, 2.0 + extra, true)
	var lane := points[-1]
	canvas.draw_line(lane + Vector2(-16, -10), lane, cue, 4.0 + extra, true)
	canvas.draw_line(lane, lane + Vector2(16, -10), cue, 4.0 + extra, true)
	canvas.draw_line(lane + Vector2(-16, 5), lane + Vector2(16, 5), cue, 4.0 + extra, true)
