extends Node

const SELECTOR := "res://ui/sector_select.tscn"
const TITLE := "res://ui/title.tscn"

var hangar_back := TITLE


# Historical settings and record parsers may still mention Wide; current
# launches never accept a non-Classic playfield.
func field_for(_id: String) -> String:
	return "Classic"


func choose_field(_id: String, field: String) -> bool:
	return field == "Classic"
