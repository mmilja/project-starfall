extends Node

const Catalog := preload("res://profile/sector_catalog.gd")
const SELECTOR := "res://ui/sector_select.tscn"
const TITLE := "res://ui/title.tscn"
const DRILL := "res://prototype/arena.tscn"

var sector_id := Catalog.DEFAULT_ID
var _selection := {}
var hangar_back := TITLE


func available(id: String) -> bool:
	var store := get_node("/root/LocalProfile")
	if not store.catalog.sectors.has(id):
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
	sortie.encounter = get_node("/root/LocalProfile").catalog.sectors[id].encounter
	if not objective.is_empty() and not sortie.select_objective(objective):
		sortie.free()
		return
	get_tree().change_scene_to_node(sortie)


func open_hangar(origin: String) -> void:
	hangar_back = origin
	if origin != SELECTOR:
		sector_id = Catalog.DEFAULT_ID
	get_tree().change_scene_to_file("res://profile/hangar.tscn")
