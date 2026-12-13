extends RefCounted

enum Profile { FLAT, SHALLOW, DEEP }

const CENTER := Vector2(360.0, 864.0)
const HALF_WIDTH := 288.0
const FLANK_RISES := [0.0, 57.6, 115.2]

var half_length: float
var _slope_rate: float
var _center: Vector2
var _half_width: float


func _init(profile: Profile, center: Vector2 = CENTER, half_width: float = HALF_WIDTH) -> void:
	_center = center
	_half_width = half_width
	_slope_rate = 2.0 * FLANK_RISES[profile] / (_half_width * _half_width)
	half_length = _arc_length(_half_width)


func distance_at_x(x: float) -> float:
	return _arc_length(clampf(x - _center.x, -_half_width, _half_width))


func position_at_distance(distance: float) -> Vector2:
	var target := clampf(distance, -half_length, half_length)
	var offset := target * _half_width / half_length
	# Invert the arc-length integral using its derivative, ds/dx = sqrt(1 + slope²).
	for iteration in range(5):
		var slope := _slope_rate * offset
		offset -= (_arc_length(offset) - target) / sqrt(1.0 + slope * slope)
	return _center + Vector2(offset, -0.5 * _slope_rate * offset * offset)


func upward_normal_at_x(x: float) -> Vector2:
	var slope := -_slope_rate * (x - _center.x)
	return Vector2(slope, -1.0).normalized()


func _arc_length(offset: float) -> float:
	if _slope_rate == 0.0:
		return offset
	var slope := _slope_rate * offset
	return 0.5 * (offset * sqrt(1.0 + slope * slope) + asinh(slope) / _slope_rate)
