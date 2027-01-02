extends "entry_damage_continuity_probe.gd"
## Optional, bounded Normal Test Lab comparison. All commands still use the
## inherited 18-tick FIFO, steering, safety, pickup and paid-secondary code.
const Director := preload("res://combat/wave_director.gd")
const COMMIT_TICKS := 24
const QUEUE_TICKS := 18
const FAN_NEAR := 320.0
const FOCUS_ACTORS := {
	"orbital_defense": &"r18_entry_patrol_lead",
	"dead_colony": &"r19_salvage_dive_relief",
}

var arm_kind := ""
var focus_id: StringName
var logged_requests: Array[float] = []
var windows: Array[Dictionary] = []
var committed_actor := -1
var committed_side := 0
var commit_until := 0

func available_arms() -> Array:
	return ["crossline_cannon", "committed_lane", "plasma_spreader", "fan_placement"]

func fitted_primary(arm: String) -> String:
	if arm == "committed_lane":
		return "crossline_cannon"
	if arm == "fan_placement":
		return "plasma_spreader"
	return super.fitted_primary(arm)

func configure_arm(arm: String, context: Dictionary) -> void:
	super.configure_arm(arm, context)
	arm_kind = arm
	focus_id = FOCUS_ACTORS[context.route]
	logged_requests.clear()
	windows.clear()
	commit_until = 0
	committed_actor = -1
	committed_side = 0
	diagnostic_opening_aim = opening_aim if arm in ["committed_lane", "fan_placement"] else Callable()

func extra_trace() -> Dictionary:
	return {"opening_windows": windows, "designated_actor": String(focus_id)}

func observe_decision(scene: Sortie, tick: int, winner: int, selected: int, aim: float,
		override: String, requested: float, command: Dictionary, decisions: Array, trace: TraceRange) -> void:
	super.observe_decision(scene, tick, winner, selected, aim, override, requested, command, decisions, trace)
	logged_requests.append(requested)

func projected_center(scene: Sortie, actor, elapsed: float) -> Vector2:
	if actor.cyclic:
		return scene._waves.cyclic_position_at(actor, elapsed)
	var age: float = elapsed - actor.started_at
	if actor.ambush != null:
		age -= actor.ambush.reveal_start
	return actor.route.position_at(age)

func placement(scene: Sortie, actor, launch_s: float, angle: float, offset: float,
		speed: float, range_limit: float, muzzle_y: float) -> Dictionary:
	var forward := cos(angle)
	var travel := maxf(0.0, muzzle_y - actor.position.y) / (speed * forward)
	var center := Vector2.ZERO
	for iteration in 4:
		center = projected_center(scene, actor, scene.run.elapsed_time + launch_s + travel)
		travel = maxf(0.0, muzzle_y - center.y) / (speed * forward)
	var dy := muzzle_y - center.y
	return {
		"x": center.x - offset - dy * tan(angle), "radius_x": actor.radius / forward,
		"valid": dy > 0.0 and travel * speed <= range_limit and scene.field_rect.has_point(center),
		"impact_center": point(center), "travel": travel,
	}

func crossline_launch(scene: Sortie, side: int) -> Dictionary:
	var cannon := scene._cannon
	var tier := scene.run.primary_tier
	var cooldown := cannon._cooldown
	var next_side := cannon.next_side
	var index := cannon._profile_index
	var interval := .125 if tier <= 3 else float(cannon.DeepProfiles.Crossline.INTERVALS.get(tier, .125))
	# Forecast a held shot near the end of the commitment, allowing one
	# extra alternating pair. Use the real launch witnesses for outcomes.
	for step in QUEUE_TICKS + COMMIT_TICKS + 20:
		if cooldown <= 0.0:
			index += 1
			if step >= QUEUE_TICKS + COMMIT_TICKS - 8 and next_side == side:
				var angle := side * deg_to_rad(6.0 + 3.0 * clampi(tier, 1, 3))
				if tier > 3 and cannon.DeepProfiles.Crossline.INTERVALS.has(tier):
					angle = cannon.DeepProfiles.Crossline.volley(tier, index, false, side)[0].angle
				return {"step": step, "angle": angle}
			next_side *= -1
			cooldown += interval
		cooldown -= STEP
	return {}

func opening_aim(scene: Sortie, tick: int, selected: int, fallback: float) -> Dictionary:
	var actor: Director.LiveEnemy
	for enemy in scene._waves.live_enemies:
		var wanted: bool = enemy.spawn.id == focus_id if arm_kind == "fan_placement" else enemy.serial == selected
		if wanted and diagnostic_targetable(scene, enemy):
			actor = enemy
			break
	if actor == null:
		committed_actor = -1
		return {"selected": selected, "aim": fallback}
	var muzzle: Vector2 = (scene.global_transform.affine_inverse() * scene._muzzle.global_transform).origin
	var ship_x := scene._ship.position.x
	var muzzle_offset := muzzle.x - ship_x
	var max_step: float = scene._ship._speed * scene._utility.steering(true) * STEP
	var queued_x := ship_x
	for queued_tick in range(maxi(0, tick - QUEUE_TICKS), tick):
		queued_x = move_toward(queued_x, logged_requests[queued_tick], max_step)
	var tier := scene.run.primary_tier
	var candidates: Array[Dictionary] = []
	var near := muzzle.y - actor.position.y <= FAN_NEAR
	var has_center := tier > 3 or tier % 2 != 0
	var sides: Array = [-1, 1] if arm_kind == "committed_lane" or near or not has_center else [0]
	for side: int in sides:
		var forecast: Dictionary = crossline_launch(scene, side) if arm_kind == "committed_lane" else {}
		if arm_kind == "committed_lane" and forecast.is_empty():
			continue
		var angle: float = forecast.get("angle", 0.0)
		var offset := 6.0 * side
		var speed := 800.0
		var limit := 1800.0
		var launch_tick: int = forecast.get("step", QUEUE_TICKS + COMMIT_TICKS)
		if arm_kind == "fan_placement":
			var degrees := 12.0 if tier < 6 else 7.0
			var lane := side * (1.0 if has_center else .5)
			angle = deg_to_rad(degrees * lane)
			offset = 10.0 * lane
			speed = 480.0
			limit = 1800.0 if tier <= 3 else 900.0
		var solved := placement(scene, actor, launch_tick * STEP, angle, offset, speed, limit, muzzle.y)
		solved.x -= muzzle_offset
		solved.side = side
		solved.angle_deg = rad_to_deg(angle)
		solved.launch_tick = launch_tick
		var travel_x := (launch_tick - QUEUE_TICKS + 1) * max_step
		solved.reach = [maxf(LEFT, queued_x - travel_x), minf(RIGHT, queued_x + travel_x)]
		solved.reachable = solved.valid and solved.x + solved.radius_x >= solved.reach[0] and solved.x - solved.radius_x <= solved.reach[1]
		solved.cost = absf(queued_x - solved.x)
		candidates.append(solved)
	candidates.sort_custom(func(a, b): return a.cost < b.cost)
	var choice: Dictionary = {}
	var still_committed := committed_actor == actor.serial and tick < commit_until
	for candidate in candidates:
		if candidate.reachable and (not still_committed or candidate.side == committed_side):
			choice = candidate
			break
	var reachable := candidates.any(func(candidate): return candidate.reachable)
	if not choice.is_empty() and not still_committed:
		committed_actor = actor.serial
		committed_side = choice.side
		commit_until = tick + COMMIT_TICKS
	windows.append({
		"tick": tick, "serial": actor.serial, "id": String(actor.spawn.id), "tier": tier,
		"zone": "near" if near else "far",
		"queue_end_x": queued_x, "candidates": candidates,
		"reachable": reachable, "chosen_side": choice.get("side"),
		"held_side": committed_side if still_committed else null, "until": commit_until,
	})
	if choice.is_empty():
		# Preserve the current approach if the committed side is temporarily
		# unreachable. Do not start chasing its opposite during the commitment.
		var continue_x := fallback if not still_committed else queued_x
		return {"selected": selected, "aim": continue_x}
	return {"selected": actor.serial, "aim": clampf(choice.x, choice.reach[0], choice.reach[1])}
