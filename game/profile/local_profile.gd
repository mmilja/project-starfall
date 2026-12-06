extends Node

const PROFILE_PATH := "user://profile.save"
const VERSION := 1
const SECTOR := "orbital_defense"
const STARTERS := {
	"primary": "pulse_cannon", "secondary": "missile_burst", "utility": "standard_shield",
}
const RECOVERIES := [
	"plasma_spreader", "engine_accelerator", "reflection_lens",
	"warden_plasma_cannon", "warden_missile_rack", "warden_shield_core",
]

const SLOT_MODULES := {
	"primary": ["pulse_cannon", "plasma_spreader", "warden_plasma_cannon"],
	"secondary": ["missile_burst", "warden_missile_rack"],
	"utility": ["standard_shield", "engine_accelerator", "reflection_lens", "warden_shield_core"],
}


var profile: Dictionary
var save_path := PROFILE_PATH


func resolved_equipment(value: Dictionary) -> Dictionary:
	var gear := STARTERS.duplicate()
	for slot in gear:
		var id: Variant = value.equipment.get(slot)
		if id in SLOT_MODULES[slot] and id in value.owned_modules:
			gear[slot] = id
	return gear


func _ready() -> void:
	if load_profile() != OK:
		push_warning("Local profile unavailable. Using starter gear for this session.")


func fresh_profile() -> Dictionary:
	return {
		"version": VERSION,
		"equipment": STARTERS.duplicate(),
		"owned_modules": STARTERS.values(),
		"completed_sectors": [],
		"completed_run_best_score": 0,
		"settings": {},
	}


func load_profile() -> Error:
	for path in [save_path, save_path + ".bak"]:
		var saved := _read_valid(path)
		if not saved.is_empty():
			saved.equipment = resolved_equipment(saved)
			profile = saved
			return OK
	profile = fresh_profile()
	if FileAccess.file_exists(save_path) or FileAccess.file_exists(save_path + ".bak"):
		return ERR_FILE_CORRUPT
	return save_profile(profile)


func bank_victory(rewards: Dictionary[StringName, String], score: int) -> Error:
	var candidate := profile.duplicate(true)
	for id in rewards:
		if id not in RECOVERIES:
			return ERR_INVALID_DATA
		if String(id) not in candidate.owned_modules:
			candidate.owned_modules.append(String(id))
	if SECTOR not in candidate.completed_sectors:
		candidate.completed_sectors.append(SECTOR)
	candidate.completed_run_best_score = maxi(candidate.completed_run_best_score, score)
	return save_profile(candidate)


func save_profile(candidate: Dictionary) -> Error:
	if not _valid(candidate) or candidate.equipment != resolved_equipment(candidate):
		return ERR_INVALID_DATA
	var temporary := "%s.%d.tmp" % [save_path, OS.get_process_id()]
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_var(candidate)
	file.close()
	if _read_valid(temporary) != candidate:
		return ERR_FILE_CANT_WRITE

	# Rotate only a validated primary. A damaged primary never replaces the backup.
	if not _read_valid(save_path).is_empty():
		var rotated := DirAccess.rename_absolute(save_path, save_path + ".bak")
		if rotated != OK:
			return rotated
	var published := DirAccess.rename_absolute(temporary, save_path)
	if published == OK:
		profile = candidate.duplicate(true)
	return published


func _read_valid(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() < 4:
		return {}
	# store_var prefixes the encoded payload with its byte count.
	if file.get_32() != file.get_length() - 4:
		return {}
	file.seek(0)
	var value: Variant = file.get_var(false)
	if value is Dictionary and _valid(value):
		return value
	return {}


func _valid(value: Dictionary) -> bool:
	if value.size() != 6 or value.get("version") is not int or value.version != VERSION:
		return false
	if value.get("completed_run_best_score") is not int or value.completed_run_best_score < 0:
		return false
	if value.get("settings") is not Dictionary or value.get("equipment") is not Dictionary:
		return false
	var starters := STARTERS.values()
	if not _unique_ids(value.get("owned_modules"), starters + RECOVERIES):
		return false
	for id in starters:
		if id not in value.owned_modules:
			return false
	if value.equipment.size() != STARTERS.size():
		return false
	for slot in STARTERS:
		if value.equipment.get(slot) is not String:
			return false
	return _unique_ids(value.get("completed_sectors"), [SECTOR])


func _unique_ids(ids: Variant, allowed: Array) -> bool:
	if ids is not Array:
		return false
	var seen := {}
	for id in ids:
		if id not in allowed or seen.has(id):
			return false
		seen[id] = true
	return true
