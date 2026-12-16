extends Node

const Catalog := preload("res://profile/sector_catalog.gd")
const SELECTOR := "res://ui/sector_select.tscn"
const TITLE := "res://ui/title.tscn"

var sector_id := Catalog.DEFAULT_ID
var hangar_back := TITLE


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


func launch(id: String) -> void:
	if not available(id):
		return
	sector_id = id
	var sortie := (load("res://combat/sortie.tscn") as PackedScene).instantiate()
	sortie.sector_id = id
	var store := get_node("/root/LocalProfile")
	sortie.encounter = store.catalog.sectors[id].encounter
	sortie.capture_launch(store)
	get_tree().change_scene_to_node(sortie)


func open_hangar(origin: String) -> void:
	hangar_back = origin
	if origin != SELECTOR:
		sector_id = Catalog.DEFAULT_ID
	get_tree().change_scene_to_file("res://profile/hangar.tscn")
