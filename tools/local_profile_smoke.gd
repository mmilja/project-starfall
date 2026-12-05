extends SceneTree

const Store := preload("res://profile/local_profile.gd")


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var store := Store.new()
	store.save_path = "user://profile-test-%s.save" % OS.get_process_id()
	var temporary_suffix := ".%d.tmp" % OS.get_process_id()
	var first := store.fresh_profile()
	var ok := store.load_profile() == OK and store.profile == first
	ok = first.equipment == {"primary": "pulse_cannon", "secondary": "missile_burst", "utility": "standard_shield"} and ok
	ok = first.owned_modules.size() == 3 and first.completed_sectors.is_empty() and ok
	var saved := first.duplicate(true)
	saved.owned_modules.append_array(Store.RECOVERIES)
	saved.equipment.primary = "warden_plasma_cannon"
	saved.completed_sectors.append("orbital_defense")
	saved.completed_run_best_score = 12500
	saved.settings = {"reduced_flash": true}
	ok = store.save_profile(saved) == OK and ok
	var reopened := Store.new()
	reopened.save_path = store.save_path
	ok = reopened.load_profile() == OK and reopened.profile == saved and ok
	# An existing version-one save can contain a stale selection in one slot.
	var stale := saved.duplicate(true)
	stale.equipment.secondary = "unknown_secondary"
	var prior := FileAccess.open(store.save_path, FileAccess.WRITE)
	prior.store_var(stale)
	prior.close()
	ok = reopened.load_profile() == OK and reopened.profile == saved and ok
	ok = reopened.save_profile(stale) == ERR_INVALID_DATA and ok
	ok = reopened.save_profile(saved) == OK and ok
	var invalid := saved.duplicate(true)
	invalid["secondary_charges"] = 3
	ok = reopened.save_profile(invalid) == ERR_INVALID_DATA and ok
	# Interrupt before rotation, then after rotation but before publication.
	var partial := FileAccess.open(store.save_path + temporary_suffix, FileAccess.WRITE)
	partial.store_8(42)
	partial.close()
	ok = reopened.load_profile() == OK and reopened.profile == saved and ok
	ok = DirAccess.rename_absolute(store.save_path, store.save_path + ".bak") == OK and ok
	ok = reopened.load_profile() == OK and reopened.profile == saved and ok
	partial = FileAccess.open(store.save_path, FileAccess.WRITE)
	partial.store_8(42)
	partial.close()
	ok = reopened.load_profile() == OK and reopened.profile == saved and ok
	ok = reopened.save_profile(first) == OK and reopened._read_valid(store.save_path + ".bak") == saved and ok
	for suffix in ["", ".bak", temporary_suffix]:
		if FileAccess.file_exists(store.save_path + suffix):
			DirAccess.remove_absolute(store.save_path + suffix)
	store.free()
	reopened.free()
	if not ok:
		printerr("Local profile round-trip or recovery failed")
	quit(0 if ok else 1)
