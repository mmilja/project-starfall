extends RefCounted


class Shot:
	var position: Vector2
	var direction: Vector2

	func _init(origin: Vector2, heading: Vector2) -> void:
		position = origin
		direction = heading


static func advance(shots: Array[Shot], travel: float, bounds: Rect2, hit_test: Callable) -> void:
	for index in range(shots.size() - 1, -1, -1):
		var shot := shots[index]
		var next_position := shot.position + shot.direction * travel
		if (hit_test.is_valid() and hit_test.call(shot.position, next_position)) or not bounds.has_point(next_position):
			shots.remove_at(index)
		else:
			shot.position = next_position
