extends RefCounted

enum Profile { FLAT, SHALLOW, DEEP }

const CENTER := Vector2(360.0, 864.0)
const HALF_WIDTH := 288.0
const FLANK_RISES := [0.0, 57.6, 115.2]

var half_length: float
var _slope_rate: float


func _init(profile: Profile) -> void:
	_slope_rate = 2.0 * FLANK_RISES[profile] / (HALF_WIDTH * HALF_WIDTH)
	half_length = _arc_length(HALF_WIDTH)


func distance_at_x(x: float) -> float:
	return _arc_length(clampf(x - CENTER.x, -HALF_WIDTH, HALF_WIDTH))


func position_at_distance(distance: float) -> Vector2:
	var target := clampf(distance, -half_length, half_length)
	var offset := target * HALF_WIDTH / half_length
	# Invert the arc-length integral using its derivative, ds/dx = sqrt(1 + slope²).
	for iteration in range(5):
		var slope := _slope_rate * offset
		offset -= (_arc_length(offset) - target) / sqrt(1.0 + slope * slope)
	return CENTER + Vector2(offset, -0.5 * _slope_rate * offset * offset)


func upward_normal_at_x(x: float) -> Vector2:
	var slope := -_slope_rate * (x - CENTER.x)
	return Vector2(slope, -1.0).normalized()


func _arc_length(offset: float) -> float:
	if _slope_rate == 0.0:
		return offset
	var slope := _slope_rate * offset
	return 0.5 * (offset * sqrt(1.0 + slope * slope) + asinh(slope) / _slope_rate)
