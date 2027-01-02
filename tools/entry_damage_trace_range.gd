extends "res://combat/weapon_range.gd"
## Optional Lab observer. Collision and damage are resolved by the base range.
var launches: Array[Dictionary] = []
var contacts: Array[Dictionary] = []
var segment_ends := {}
var shot_ids := {}
var applied: Dictionary
var active_shot := -1
var through_range := false
var muzzle := Vector2.ZERO

func _init(run: RunState, director: WaveDirector) -> void:
	super(run, director)

func point(p: Vector2) -> Array:
	return [p.x, p.y]

func observe_shot(shot: ProjectileStream.Shot, origin: Vector2) -> int:
	if shot_ids.has(shot):
		return shot_ids[shot]
	var index := launches.size()
	shot_ids[shot] = index
	launches.append({
		"shot": index, "step": _run._core_step, "decision_tick": applied.get("decision_tick", -1),
		"selected": applied.get("selected", -1), "override": applied.get("override", ""),
		"position": point(origin), "direction": point(shot.direction), "muzzle": point(muzzle) if not shot.drawn_as_fork_child else null,
		"angle_deg": rad_to_deg(Vector2.UP.angle_to(shot.direction)),
		"offset": origin.x - muzzle.x if not shot.drawn_as_fork_child else null,
		"tier": shot.launch_tier, "payload": shot.profile_payload, "speed": shot.profile_speed,
		"fork_child": shot.drawn_as_fork_child,
	})
	return index

func hit_target(from: Vector2, to: Vector2, damage: int, terminal = null, primary := false, dart := false,
		shot: ProjectileStream.Shot = null, duration := MARK_SECONDS, t0 := 0.0, t1 := 1.0) -> bool:
	var previous := active_shot
	var was_in_range := through_range
	through_range = true
	if primary and shot != null:
		active_shot = observe_shot(shot, from)
	var contact_start := contacts.size()
	var mine_count := _director.mines.size()
	var stopped := super.hit_target(from, to, damage, terminal, primary, dart, shot, duration, t0, t1)
	if primary and shot != null:
		if stopped and contacts.size() == contact_start:
			contacts.append({
				"step": _run._core_step, "shot": active_shot,
				"source": "primary", "kind": "mine" if _director.mines.size() < mine_count else "unattributed_blocker",
				"from": point(from), "to": point(to),
			})
		if previous < 0:
			var reason := "in_flight"
			if stopped: reason = "contact"
			elif not _director._field.grow(PICKUP_RADIUS).has_point(to): reason = "field_exit"
			elif shot.split_remaining >= 0.0 and from.distance_to(to) + 0.01 >= shot.split_remaining: reason = "fork"
			elif shot.profile_range <= shot.profile_speed / 60.0: reason = "range_end"
			segment_ends[active_shot] = {"step": _run._core_step, "reason": reason, "to": point(to)}
	active_shot = previous
	through_range = was_in_range
	return stopped

func resolve_contact(target: Object, part: int, damage: int, primary: bool, dart: bool, duration := MARK_SECONDS) -> void:
	var actor := target as WaveDirector.LiveEnemy
	var before := actor.health if actor != null else -1
	super.resolve_contact(target, part, damage, primary, dart, duration)
	if actor == null:
		return
	var source := "secondary"
	if primary:
		source = "primary" if through_range else "beam"
	contacts.append({
		"step": _run._core_step, "shot": active_shot, "source": source, "kind": "actor",
		"serial": actor.serial, "id": String(actor.spawn.id), "before": before, "after": actor.health,
	})
