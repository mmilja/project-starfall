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
const HISTORICAL_IDS := [HOLD, THREAD, RETURN]
const PUBLIC_IDS := HISTORICAL_IDS # read-only compatibility alias
const THREAD_LOANER := {"primary": "pulse_cannon", "secondary": "interceptor_pod", "utility": "engine_accelerator"}
const Encounters := preload("res://combat/trial_encounters.gd")


static func snapshot(store: Node, id: String, category: String, field: String, rule: String) -> Dictionary:
	if id != THREAD or category != LOANER or field != "Classic" or rule != CURRENT:
		return {}
	var gear: Dictionary = THREAD_LOANER.duplicate(true)
	var style: String = store.profile.equipped_style
	return {"id": id, "category": category, "field": field, "rule": rule, "gear": gear,
		"style": style, "choices": store.available_appearance(store.profile, style, store.profile.appearance_choices).duplicate(true)}


static func encounter_for(id: String) -> CombatEncounter:
	return Encounters.build(id)
