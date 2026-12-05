class_name FlightRoute
extends Resource

@export var id: StringName
@export var points: PackedVector2Array
@export_range(0.0, 120.0, 0.05, "or_greater") var travel_seconds := 0.0
@export var exits_on_completion := false


func position_at(seconds: float) -> Vector2:
	if points.size() == 1:
		return points[0]
	var progress := clampf(seconds / travel_seconds, 0.0, 1.0) * (points.size() - 1)
	var segment := mini(floori(progress), points.size() - 2)
	return points[segment].lerp(points[segment + 1], progress - segment)
