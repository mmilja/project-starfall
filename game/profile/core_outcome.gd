extends RefCounted
## Internal immutable capture after real terminal arbitration.
const Terminal := preload("res://combat/terminal_encounter.gd")
const Compatibility := preload("res://combat/core_compatibility.gd")
const VERSION := 1
const RECENT_LIMIT := 8

static func capture(terminal: Terminal, context: Dictionary, goal: Dictionary, score: Dictionary = {}, authority:RefCounted=null) -> Dictionary:
	var gated:=terminal.has_demo_salvage_gate()
	if gated and (authority==null or authority.get_script()!=load("res://profile/normal_campaign_session.gd") or not authority.has_method("authorizes_terminal_demo_bank") or not authority.authorizes_terminal_demo_bank(terminal,context)):return {}
	if terminal.outcome != Terminal.Outcome.VICTORY or not terminal.run.is_alive() or not terminal.run.allows_terminal_victory(terminal.core_destroyed()):
		return {}
	var eligible:Array[int]=terminal._offered_salvage if gated else terminal.survivors
	if not eligible.is_empty():
		var selected := false
		for part in eligible:
			if part in terminal.survivors and terminal.salvage_ids().get(part) == terminal.confirmed_id and terminal.final_hp[part] > 0:
				selected = true
		if not selected or not terminal.run.pending_unlocks.has(terminal.confirmed_id):
			return {}
	elif gated and not terminal.confirmed_id.is_empty():return {}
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
