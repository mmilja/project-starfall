extends SceneTree
const Store := preload("res://profile/local_profile.gd")
func _initialize() -> void:
	if not FileAccess.file_exists("user://r40c-package-synthetic"):
		quit(2)
		return
	if "--verify-migrated" in OS.get_cmdline_user_args():
		var store := Store.new()
		store.save_path = Store.CORE_DEFAULT_CAMPAIGN
		var valid: bool = store.load_core_default(false)==OK and store.profile.owned_modules.has("warden_missile_rack") and store.profile.sector_records.get("orbital_defense",{}).get("best_score")==87001 and not store.profile.has("core_records")
		store.free()
		if valid: print("R40c extracted migrated owned gear and historical score retained")
		quit(int(not valid))
		return
	var prior := {"version":1,"completed_sectors":["orbital_defense"],"completed_run_best_score":87001,
		"owned_modules":["pulse_cannon","missile_burst","standard_shield","warden_missile_rack"],
		"equipment":{"primary":"pulse_cannon","secondary":"missile_burst","utility":"standard_shield"},
		"settings":{"Playfield":"Wide","Music":37,"active_shield":{"key":KEY_Q},"secondary_fire":{"mouse":MOUSE_BUTTON_MIDDLE}}}
	var f := FileAccess.open("user://profile.save",FileAccess.WRITE)
	if f==null:
		quit(1)
		return
	var stored:=f.store_var(prior)
	f.close()
	quit(int(not stored))
