extends RefCounted
## Scoped hit resolver for ranked Rail Capacitor, not the Legacy path.
const Rail := preload("res://shared/rail_capacitor_profile.gd")
const Director := preload("res://combat/wave_director.gd")

static func advance(shot, delta: float, field: Rect2, director: Director, terminal) -> bool:
	var start: Vector2 = shot.position
	if not field.has_point(start):
		return true
	var requested: float = shot.firing().speed * delta * shot.first_step_fraction
	var t0: float = 1.0 - shot.first_step_fraction
	shot.first_step_fraction = 1.0
	var distance := minf(requested, Rail.edge_distance(start, shot.direction, field))
	if distance <= 0.000001:
		return requested > 0.0
	var t1 := t0 + (1.0 - t0) * distance / requested
	var end: Vector2 = start + shot.direction * distance
	var boss := terminal.first_moving_contact(start, end,t0,t1) as Vector2 if terminal != null else Vector2(-1, INF)
	var contacts: Array[Dictionary] = []
	for mine: Director.Mine in director.mines:
		var fraction := mine.contact_fraction(start, end)
		if fraction >= 0.0 and fraction < boss.y:
			contacts.append({"fraction": fraction, "order": 0, "serial": 0, "mine": mine})
	for enemy: Director.LiveEnemy in director.live_enemies:
		if enemy.serial == shot.pierced_serial or enemy.visibility < 1.0:
			continue
		var from := start - enemy.previous_position.lerp(enemy.position, t0)
		var to := end - enemy.previous_position.lerp(enemy.position, t1)
		var body := _circle_fraction(from, to, enemy.radius)
		var plate := INF
		if not enemy.plate_normal.is_zero_approx():
			var center := enemy.plate_normal * (enemy.radius + 6.0)
			var edge := enemy.plate_normal.orthogonal() * (enemy.radius + 4.0)
			var point: Variant = Geometry2D.segment_intersects_segment(from, to, center - edge, center + edge)
			if point != null:
				plate = from.distance_to(point) / from.distance_to(to)
		elif enemy.definition.behavior==EnemyDefinition.Behavior.BULWARK and director.bulwark_ally(enemy)!=null:
			var endpoints:=preload("res://combat/strategy/bulwark_pattern.gd").relative_endpoints(enemy.radius)
			var point:Variant=Geometry2D.segment_intersects_segment(from,to,endpoints[0],endpoints[1])
			if point!=null and from.distance_to(to)>0.000001:plate=from.distance_to(point)/from.distance_to(to)
		if plate < boss.y and (body < 0.0 or plate <= body):
			contacts.append({"fraction": plate, "order": 1, "serial": enemy.serial})
		elif body >= 0.0 and body < boss.y:
			var actor_at := enemy.previous_position.lerp(enemy.position, lerpf(t0, t1, body))
			if field.has_point(actor_at):
				contacts.append({"fraction": body, "order": 2, "serial": enemy.serial, "enemy": enemy})
	contacts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.fraction != b.fraction:
			return a.fraction < b.fraction
		if a.order != b.order:
			return a.order < b.order
		return a.serial < b.serial)
	for contact in contacts:
		if contact.order == 0:
			director.remove_defused_mine(contact.mine)
			return true
		if contact.order == 1:
			return true
		var enemy: Director.LiveEnemy = contact.enemy
		if not director.can_damage(enemy):
			# Reuse ordinary rejected-contact feedback (field shield flash).
			# WaveDirector still owns rejection and cannot admit damage here.
			director.damage(enemy, shot.firing().payload)
			return true
		director.damage(enemy, shot.firing().payload)
		var reward = director._catalog.rewards.get(enemy.spawn.reward_id)
		# Current moved recoveries intentionally have an empty authored reward_id.
		var carrier: bool = enemy.required or (reward != null and not reward.unlock_id.is_empty()) or not director.sector_recovery(enemy.spawn.id).is_empty()
		if carrier or shot.pierced_serial >= 0:
			return true
		shot.pierced_serial = enemy.serial
	if boss.x >= 0:
		terminal.damage_part(int(boss.x), shot.firing().payload)
		return true
	shot.position = end
	return distance < requested or not field.has_point(end)

static func _circle_fraction(start: Vector2, end: Vector2, radius: float) -> float:
	if start.length_squared() <= radius * radius:
		return 0.0
	return Geometry2D.segment_intersects_circle(start, end, Vector2.ZERO, radius)
