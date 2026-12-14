extends RefCounted
## Internal immutable capture after real terminal arbitration.
const Terminal := preload("res://combat/terminal_encounter.gd")
const Compatibility := preload("res://combat/core_compatibility.gd")
const VERSION := 1
const RECENT_LIMIT := 8

static func capture(terminal: Terminal, context: Dictionary, goal: Dictionary, score: Dictionary = {}) -> Dictionary:
	if terminal.outcome != Terminal.Outcome.VICTORY or not terminal.run.uses_core_rules() or not terminal.run.is_alive() or not terminal.run.allows_terminal_victory(terminal.core_destroyed()):
		return {}
	if not terminal.survivors.is_empty():
		var selected := false
		for part in terminal.survivors:
			if terminal.salvage_ids().get(part) == terminal.confirmed_id and terminal.final_hp[part] > 0:
				selected = true
		if not selected or not terminal.run.pending_unlocks.has(terminal.confirmed_id):
			return {}
	var gear: Dictionary = context.gear.duplicate()
	gear.make_read_only()
	var rewards: Array[String] = []
	for id in terminal.run.pending_unlocks:
		rewards.append(String(id))
	rewards.sort()
	rewards.make_read_only()
	var actual_saffron := Compatibility.saffron(terminal, context.route)
	# Saffron cannot be injected by a caller or inferred from legacy lives_lost.
	if goal.get("id") == Compatibility.SAFFRON and actual_saffron.is_empty():
		return {}
	var frozen_goal := actual_saffron if not actual_saffron.is_empty() else goal.duplicate()
	frozen_goal.make_read_only()
	var frozen := {"version": VERSION, "receipt": context.receipt, "revision": context.revision,
		"route": context.route, "field": context.field, "gear": gear, "rewards": rewards,
		"salvage": String(terminal.confirmed_id), "goal": frozen_goal,
		"score": score.get("score") if score.is_read_only() and score.get("clear") == true and score.get("evaluated") == true else null}
	frozen.make_read_only()
	return frozen
