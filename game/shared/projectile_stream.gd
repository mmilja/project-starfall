extends RefCounted


class Shot:
	var position: Vector2
	var direction: Vector2
	var split_remaining := -1.0
	var split_angle := 0.0
	# Optional immutable-at-launch game profile. Legacy streams still use
	# advance() and their original fixed travel/callback.
	var profile_speed := 0.0
	var induction_profiled := false
	var profile_payload := 1
	var profile_range := 0.0
	var profile_pierces := 0
	var pierced_serials: Array[int] = []
	var launch_tier := 0
	# Physical callback interval for this step only; not a launch profile.
	var contact_t0:=0.0
	var contact_t1:=1.0
	# Visual-only fact: identify an actual fork child without interpreting
	# a negative split distance (which also describes original single shots).
	var drawn_as_fork_child := false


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
				child.drawn_as_fork_child = true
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

## Internal variable-speed stream: range, payload and pierce budget travel
## with each shot. A split inherits its parent's remaining range and
## contact history, but does not split again.
static func advance_profiled(shots: Array[Shot], delta: float, bounds: Rect2, hit_test: Callable) -> void:
	for index in range(shots.size()-1,-1,-1):
		var shot := shots[index]
		shot.contact_t0=0.0;shot.contact_t1=1.0
		var travel := minf(shot.profile_speed * delta, shot.profile_range)
		if travel <= 0.0:
			shots.remove_at(index)
			continue
		if shot.split_remaining >= 0.0 and travel >= shot.split_remaining:
			var fork := shot.position + shot.direction * shot.split_remaining
			shots.remove_at(index)
			shot.contact_t1=clampf(shot.split_remaining/(shot.profile_speed*delta),0.0,1.0)
			if _profile_stopped(shot, shot.position, fork, bounds, hit_test):
				continue
			var residual := travel - shot.split_remaining
			var range_left := shot.profile_range - shot.split_remaining
			for angle: float in [-shot.split_angle,shot.split_angle]:
				var child := Shot.new(fork,shot.direction.rotated(angle))
				child.drawn_as_fork_child = true
				child.profile_speed = shot.profile_speed
				child.profile_payload = shot.profile_payload
				child.profile_range = range_left - residual
				child.profile_pierces = shot.profile_pierces
				child.pierced_serials.assign(shot.pierced_serials)
				child.launch_tier = shot.launch_tier
				child.contact_t0=shot.contact_t1
				child.contact_t1=clampf(travel/(shot.profile_speed*delta),0.0,1.0)
				var end := fork + child.direction * residual
				if (end != fork and _profile_stopped(child,fork,end,bounds,hit_test)) or child.profile_range <= 0.0:
					continue
				child.position = end
				shots.append(child)
			continue
		if shot.split_remaining >= 0.0:
			shot.split_remaining -= travel
		var end := shot.position + shot.direction * travel
		if _profile_stopped(shot,shot.position,end,bounds,hit_test):
			shots.remove_at(index)
		else:
			shot.position = end
			shot.profile_range -= travel
			if shot.profile_range <= 0.0:
				shots.remove_at(index)


static func _profile_stopped(shot: Shot, start: Vector2, end: Vector2, bounds: Rect2, hit_test: Callable) -> bool:
	return (hit_test.is_valid() and hit_test.call(shot,start,end)) or not bounds.has_point(end)
