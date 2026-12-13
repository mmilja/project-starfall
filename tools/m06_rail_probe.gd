extends RefCounted

const Pilot := preload("dead_colony_smoke.gd")
const Ship := preload("res://prototype/vanguard.gd")


# Measure actual fixed-step starter steering, both to the authored escape
# from the farthest field edge and from the far edge of the threatened lane.
# A player already outside the rail need not cross to the marked gap.
static func verify(scene: Node, mouse: bool) -> bool:
	var pilot := Pilot.new()
	var rect: Rect2 = scene.field_rect
	var ship: Node2D = scene._ship
	var valid := true
	for wave in scene.encounter.waves:
		for rail in wave.rails:
			var to_right: bool = rail.escape_x > rect.get_center().x
			var flank := rect.position.x + 72.0 if to_right else rect.end.x - 72.0
			var boundary := clampf(rail.left - Ship.CONTACT_RADIUS if to_right else rail.right + Ship.CONTACT_RADIUS,
				rect.position.x + 72.0, rect.end.x - 72.0)
			var full := travel(pilot, ship, flank, rail.escape_x, mouse)
			var threatened := travel(pilot, ship, boundary, rail.escape_x, mouse)
			valid = valid and full >= 0 and full < rail.warning_seconds and threatened >= 0 and threatened < rail.warning_seconds
			print("M06 rail ", scene.sector_id, " ", scene.field_name(), " ", wave.id, " mouse=", mouse,
				" full-field travel=", full, " full-field margin=", rail.warning_seconds - full,
				" threatened-entry travel=", threatened, " threatened-entry margin=", rail.warning_seconds - threatened)
	pilot.free()
	Input.action_release("steer_left")
	Input.action_release("steer_right")
	return valid


static func travel(pilot: SceneTree, ship: Node2D, start: float, target: float, mouse: bool) -> float:
	for i in 100:
		pilot.steer(ship, start, mouse)
	if absf(ship.position.x - start) > 5:
		return -1
	var ticks := 0
	while absf(ship.position.x - target) > 5 and ticks < 150:
		pilot.steer(ship, target, mouse)
		ticks += 1
	return ticks / 60.0 if absf(ship.position.x - target) <= 5 else -1
