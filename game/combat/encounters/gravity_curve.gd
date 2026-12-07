extends RefCounted

# A quadratic bend crosses center and reaches the shallow flight lane at x=504.
const DURATION := 1.5
const ORIGIN := Vector2(216, 220)
const CONTROL := Vector2(500, 534.8)
const LANDING := Vector2(504, 849.6)
const FIELD_WIDTH := 720.0

var mirrored: bool


func _init(reverse: bool) -> void:
	mirrored = reverse


func position_at(seconds: float) -> Vector2:
	var t := clampf(seconds / DURATION, 0.0, 1.0)
	var point := ORIGIN.lerp(CONTROL, t).lerp(CONTROL.lerp(LANDING, t), t)
	if mirrored:
		point.x = FIELD_WIDTH - point.x
	return point


func direction_at(seconds: float) -> Vector2:
	var t := clampf(seconds / DURATION, 0.0, 1.0)
	var direction := (CONTROL - ORIGIN).lerp(LANDING - CONTROL, t).normalized()
	if mirrored:
		direction.x = -direction.x
	return direction


func preview() -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(91):
		points.append(position_at(DURATION * i / 90.0))
	return points
