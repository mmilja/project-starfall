extends "entry_opening_lane_probe.gd"
## Nonbanking isolated comparison of visible arcade hull placement.
## No forecast, no changes to the game or ordinary diagnostic arms.
var samples: Array[Dictionary] = []

func available_arms() -> Array:
	return ["crossline_cannon", "plasma_spreader", "relief_center", "relief_inner"]

func fitted_primary(arm: String) -> String:
	if arm in ["relief_center", "relief_inner"]:
		return "plasma_spreader"
	return super.fitted_primary(arm)

func configure_arm(arm: String, context: Dictionary) -> void:
	super.configure_arm(arm, context)
	samples.clear()
	if arm in ["relief_center", "relief_inner"]:
		diagnostic_opening_aim = visible_position

func visible_position(scene: Sortie, _tick: int, selected: int, fallback: float) -> Dictionary:
	for actor in scene._waves.live_enemies:
		if actor.spawn.id != focus_id or not diagnostic_targetable(scene, actor):
			continue
		var aim := actor.position.x
		if arm_kind == "relief_inner":
			# Test a fixed screen-relative placement, not a future position.
			aim += 100.0 if aim < 360.0 else -100.0
		return {"selected": actor.serial, "aim": clampf(aim, LEFT, RIGHT)}
	return {"selected": selected, "aim": fallback}

func observe_decision(scene: Sortie, tick: int, winner: int, selected: int, aim: float,
		override: String, requested: float, command: Dictionary, decisions: Array, trace: TraceRange) -> void:
	super.observe_decision(scene, tick, winner, selected, aim, override, requested, command, decisions, trace)
	for actor in scene._waves.live_enemies:
		if actor.spawn.id == focus_id:
			samples.append({
				"tick": tick, "serial": actor.serial, "position": point(actor.position),
				"targetable": diagnostic_targetable(scene, actor),
				"health": actor.health, "returning": actor.returning(),
				"selected": selected == actor.serial, "tier": scene.run.primary_tier,
			})

func extra_trace() -> Dictionary:
	var result := super.extra_trace()
	result["relief_samples"] = samples
	return result
