extends Node

const Trials := preload("res://combat/trial_catalog.gd")
const Catalog := preload("res://profile/sector_catalog.gd")
const SELECTOR := "res://ui/sector_select.tscn"
const TRIAL_SELECTOR := "res://ui/trial_select.tscn"
const TITLE := "res://ui/title.tscn"
const DRILL := "res://prototype/arena.tscn"

var sector_id := Catalog.DEFAULT_ID
var _selection := {}
var hangar_back := TITLE
var _trial_comparison := {}
var trial_id := Trials.HOLD


# Historical settings and record parsers may still mention Wide; current
# launches never accept a non-Classic playfield.
func field_for(_id: String) -> String:
	return "Classic"


func choose_field(_id: String, field: String) -> bool:
	return field == "Classic"


func available(id: String) -> bool:
	var store := get_node("/root/LocalProfile")
	if not store.catalog.sectors.has(id) or store.catalog.sectors[id].get("internal_only", false):
		return false
	for prerequisite in store.catalog.sectors[id].prerequisites:
		if not store.profile.sector_records.has(prerequisite):
			return false
	return true


func select_objective(route: String, id: String) -> bool:
	_selection.clear()
	var catalog = get_node("/root/LocalProfile").catalog
	if not available(route) or not catalog.is_remix(route):
		return false
	var rule := preload("res://combat/objective_rules.gd").select(catalog.sectors[route].encounter, id)
	if rule.is_empty():
		return false
	_selection[route] = id
	return true


func launch_remix(id: String) -> void:
	if get_node("/root/LocalProfile").catalog.is_remix(id):
		launch(id)


func launch(id: String) -> void:
	if not available(id):
		return
	sector_id = id
	var objective: String = _selection.get(id, "")
	_selection.clear()
	var sortie := (load("res://combat/sortie.tscn") as PackedScene).instantiate()
	sortie.sector_id = id
	var store := get_node("/root/LocalProfile")
	sortie.encounter = store.catalog.sectors[id].encounter
	sortie.capture_launch(store)
	if not objective.is_empty() and not sortie.select_objective(objective):
		sortie.free()
		return
	get_tree().change_scene_to_node(sortie)


func trial_field(_id: String) -> String:
	return "Classic"


func choose_trial_field(id: String, field: String) -> bool:
	return id in Trials.PUBLIC_IDS and field == "Classic"


func launch_trial(id: String, category: String, field: String, rule := Trials.CURRENT) -> bool:
	var store := get_node("/root/LocalProfile")
	if field != "Classic": return false
	var snapshot := Trials.snapshot(store, id, category, field, rule)
	var launched := _launch_trial_snapshot(snapshot)
	if launched and id in Trials.PUBLIC_IDS:
		trial_id = id
	return launched


func switch_trial_rule(previous: Dictionary, rule: String) -> bool:
	if previous.get("id") != Trials.COMPARISON or previous.get("category") != Trials.LOANER or previous.get("field") != "Classic" or previous.get("gear") != Trials.TRIALS[Trials.COMPARISON].loaner:
		return false
	var snapshot := previous.duplicate(true)
	snapshot.rule = rule
	return _launch_trial_snapshot(snapshot)


func _launch_trial_snapshot(snapshot: Dictionary) -> bool:
	if snapshot.is_empty() or not Trials.rule_available(snapshot.rule):
		return false
	var trial := Trials.encounter_for(snapshot.id)
	if trial == null:
		return false
	var sortie := (load("res://combat/sortie.tscn") as PackedScene).instantiate()
	if not sortie.capture_trial(snapshot, trial):
		sortie.free()
		return false
	_selection.clear()
	get_tree().change_scene_to_node(sortie)
	return true


func open_trial_hangar(id: String) -> void:
	_trial_comparison = {
		Trials.HOLD: {"slot": "primary", "id": "threadbeam"},
		Trials.THREAD: {"slot": "secondary", "id": "interceptor_pod"},
		Trials.RETURN: {"slot": "utility", "id": "vector_lens"}
	}.get(id, {})
	trial_id = id
	open_hangar(TRIAL_SELECTOR)


func take_trial_comparison() -> Dictionary:
	var selected := _trial_comparison.duplicate(true)
	_trial_comparison.clear()
	return selected


func open_hangar(origin: String) -> void:
	hangar_back = origin
	if origin not in [SELECTOR, TRIAL_SELECTOR]:
		sector_id = Catalog.DEFAULT_ID
	get_tree().change_scene_to_file("res://profile/hangar.tscn")
