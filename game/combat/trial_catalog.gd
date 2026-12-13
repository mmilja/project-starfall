extends RefCounted

# Stable trial identity is distinct from campaign sector identity and gear ownership.
const HOLD := "hold_the_line"
const THREAD := "thread_the_gap"
const RETURN := "return_fire"
const COMPARISON := "shield_comparison"
const LOANER := "Loaner"
const OWNED := "Owned"
const CURRENT := "Current"
const ONE_HIT := "One hit"
const NONE := "None"
const SHIELD_RULES := [CURRENT, ONE_HIT, NONE]
const TRIALS := {
	HOLD: {"name": "Hold the Line", "goal": "Clear the Mender and staggered formation.", "loaner": {"primary": "threadbeam", "secondary": "missile_burst", "utility": "standard_shield"}},
	THREAD: {"name": "Thread the Gap", "goal": "Clear the mine and side volley without losing a life.", "loaner": {"primary": "pulse_cannon", "secondary": "interceptor_pod", "utility": "engine_accelerator"}},
	RETURN: {"name": "Return Fire", "goal": "Return the marked curve into the exposed Guard.", "loaner": {"primary": "pulse_cannon", "secondary": "missile_burst", "utility": "vector_lens"}},
	COMPARISON: {"name": "Shield comparison (internal)", "goal": "Survive the same 60-second fixed pattern.", "loaner": {"primary": "pulse_cannon", "secondary": "missile_burst", "utility": "standard_shield"}},
}
const PUBLIC_IDS := [HOLD, THREAD, RETURN]
const Encounters := preload("res://combat/trial_encounters.gd")


static func snapshot(store: Node, id: String, category: String, field: String, rule: String) -> Dictionary:
	if not TRIALS.has(id) or category not in [LOANER, OWNED] or field not in ["Classic", "Wide"]:
		return {}
	# Internal comparison always uses exactly one fixed loaner and classic
	# until the later authored layout is separately verified.
	if id == COMPARISON:
		if category != LOANER or field != "Classic" or rule not in SHIELD_RULES:
			return {}
	elif rule != CURRENT:
		return {}
	var gear: Dictionary = TRIALS[id].loaner.duplicate(true) if category == LOANER else store.resolved_equipment(store.profile).duplicate(true)
	var style: String = store.profile.equipped_style
	return {"id": id, "category": category, "field": field, "rule": rule, "gear": gear,
		"style": style, "choices": store.available_appearance(store.profile, style, store.profile.appearance_choices).duplicate(true)}


static func rule_available(rule: String) -> bool:
	return rule in SHIELD_RULES


static func encounter_for(id: String) -> CombatEncounter:
	return Encounters.build(id)
