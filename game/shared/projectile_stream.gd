extends RefCounted


class Shot:
	var position: Vector2
	var direction: Vector2
	var split_remaining := -1.0
	var split_angle := 0.0

	func _init(origin: Vector2, heading: Vector2) -> void:
		position = origin
		direction = heading


static func advance(shots: Array[Shot], travel: float, bounds: Rect2, hit_test: Callable) -> void:
	for index in range(shots.size() - 1, -1, -1):
		var shot := shots[index]
		if shot.split_remaining >= 0 and travel >= shot.split_remaining:
			var fork := shot.position + shot.direction * shot.split_remaining
			shots.remove_at(index)
			if _stopped(shot.position, fork, bounds, hit_test):
				continue
			for angle: float in [-shot.split_angle, shot.split_angle]:
				var child := Shot.new(fork, shot.direction.rotated(angle))
				var end := fork + child.direction * (travel - shot.split_remaining)
				if end != fork and _stopped(fork, end, bounds, hit_test):
					continue
				child.position = end
				shots.append(child)
			continue
		if shot.split_remaining >= 0:
			shot.split_remaining -= travel
		var next_position := shot.position + shot.direction * travel
		if _stopped(shot.position, next_position, bounds, hit_test):
			shots.remove_at(index)
		else:
			shot.position = next_position


static func _stopped(start: Vector2, end: Vector2, bounds: Rect2, hit_test: Callable) -> bool:
	return (hit_test.is_valid() and hit_test.call(start, end)) or not bounds.has_point(end)
