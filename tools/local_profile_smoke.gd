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
	ok = first.owned_modules.size() == 3 and first.version == 3 and first.sector_records.is_empty() and first.owned_styles == ["orbital_standard"] and first.equipped_style == "orbital_standard" and ok
	var saved := first.duplicate(true)
	saved.owned_modules.append_array(Store.RECOVERIES)
	saved.equipment.primary = "warden_plasma_cannon"
	saved.sector_records["orbital_defense"] = {"best_score": 12500}
	saved.settings = {"Reduced flash": true, "Reduced shake": true, "Music": 32, "Effects": 68,
			"secondary_fire": {"key": KEY_X, "mouse": MOUSE_BUTTON_RIGHT}}
	ok = store.save_profile(saved) == OK and ok
	saved.owned_styles.append_array([Store.CERAMIC, "eclipse_wing"])
	var reopened := Store.new()
	reopened.save_path = store.save_path
	ok = reopened.load_profile() == OK and reopened.profile == saved and ok
	var previous_schema := saved.duplicate(true)
	previous_schema.erase("completed_objectives")
	_write(store.save_path, previous_schema)
	ok = reopened.load_profile() == OK and reopened.profile == saved and ok
	for selection in ["unknown", Store.FOUNDRY, ""]:
		var stale := saved.duplicate(true)
		if selection.is_empty():
			stale.version = 2
			for field in ["completed_objectives", "equipped_style", "appearance_choices", "preset_slots", "remix_records"]:
				stale.erase(field)
		else:
			stale.equipped_style = selection
		_write(store.save_path, stale)
		ok = reopened.load_profile() == OK and reopened.profile == saved and ok
	var legacy := {
		"version": 1, "completed_sectors": [], "completed_run_best_score": 0,
		"equipment": Store.STARTERS.duplicate(), "owned_modules": Store.STARTERS.values(), "settings": {},
	}
	_write(store.save_path, legacy)
	ok = reopened.load_profile() == OK and reopened.profile == first and ok
	ok = reopened._read_valid(store.save_path) == legacy and ok
	legacy.completed_sectors.append("orbital_defense")
	legacy.completed_run_best_score = 12500
	legacy.owned_modules = saved.owned_modules
	legacy.settings = saved.settings
	legacy.equipment = saved.equipment.duplicate()
	legacy.equipment.secondary = "unknown_secondary"
	_write(store.save_path, legacy)
	ok = reopened.load_profile() == OK and reopened.profile == saved and ok
	var autoload := root.get_node("LocalProfile")
	var previous: Dictionary = autoload.profile
	autoload.profile = reopened.profile
	ok = autoload.route_best("orbital_defense") == 12500 and not root.get_node("LaunchContext").has_method("launch") and ok
	autoload.profile = previous
	ok = reopened.save_profile(reopened.profile) == OK and ok
	ok = reopened._read_valid(store.save_path + ".bak") == legacy and ok
	_write(store.save_path, {"damaged": true})
	ok = reopened.load_profile() == OK and reopened.profile == saved and ok
	ok = reopened.save_profile(reopened.profile) == OK and reopened._read_valid(store.save_path + ".bak") == legacy and ok
	ok = reopened.load_profile() == OK and reopened.profile == saved and ok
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
	# A directory at the destination forces publication to fail after staging.
	ok = DirAccess.remove_absolute(store.save_path) == OK and ok
	ok = DirAccess.make_dir_absolute(store.save_path) == OK and ok
	_write(store.save_path + "/occupied", {})
	ok = reopened.save_profile(first) != OK and ok
	ok = reopened._read_valid(store.save_path + ".bak") == saved and ok
	ok = DirAccess.remove_absolute(store.save_path + "/occupied") == OK and ok
	ok = DirAccess.remove_absolute(store.save_path) == OK and ok
	ok = reopened.load_profile() == OK and reopened.profile == saved and ok
	ok = reopened.save_profile(first) == OK and ok
	ok = _check_sector_records(reopened) and ok
	for suffix in ["", ".bak", temporary_suffix]:
		if FileAccess.file_exists(store.save_path + suffix):
			DirAccess.remove_absolute(store.save_path + suffix)
	store.free()
	reopened.free()
	if not ok:
		printerr("Local profile round-trip or recovery failed")
	quit(0 if ok else 1)


func _write(path: String, value: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_var(value)
	file.close()


func _check_sector_records(store: Store) -> bool:
	var orbital := Store.Catalog.ORBITAL
	var fixture := orbital.duplicate()
	fixture.id = "test_sector"
	fixture.prerequisites = [orbital.id]
	var ok := store.catalog.sectors.keys() == [orbital.id, Store.Catalog.DEAD_COLONY.id, Store.Catalog.CRIMSON.id, Store.Catalog.HIVE.id, Store.Catalog.HORIZON.id, Store.Catalog.ARMADA.id]
	store.catalog = Store.Catalog.new([orbital, fixture])
	var rewards: Dictionary[StringName, String] = {}
	# A serialized historical ledger remains readable without invoking the
	# obsolete writer. Current real bank semantics have their own C16 gate.
	var saved := store.profile.duplicate(true)
	saved.sector_records = {"orbital_defense": {"best_score": 9000}, "test_sector": {"best_score": 3000}}
	if Store.CERAMIC not in saved.owned_styles:saved.owned_styles.append(Store.CERAMIC)
	ok = store.save_profile(saved) == OK and store.load_profile() == OK and store.profile == saved and ok
	ok = store.bank_victory(orbital.id, rewards, 9000) == ERR_INVALID_DATA and store.bank_victory(fixture.id, rewards, 3000) == ERR_INVALID_DATA and store.bank_victory("missing", rewards, 10) == ERR_INVALID_DATA and store.profile==saved and ok
	for old_id in ["orbital_defense_remix", "derelict_belt"]:
		ok = not store.catalog.sectors.has(old_id) and store.catalog.is_historical_route(old_id) and store.bank_victory(old_id, rewards, 8000) == ERR_INVALID_DATA and ok
	var historical := saved.duplicate(true)
	historical.sector_records["derelict_belt"] = {"wide_best_score": 1000}
	historical.remix_records["orbital_defense_remix"] = {"best_score": 2000}
	ok = store.save_profile(historical) == OK and store.load_profile() == OK and store.profile == historical and ok
	ok = store.save_profile(saved) == OK and ok
	rewards[&"missing"] = "Unknown"
	ok = store.bank_victory(orbital.id, rewards, 10) == ERR_INVALID_DATA and ok
	for field in ["sector_records", "owned_styles", "equipped_style", "owned_modules"]:
		var invalid := saved.duplicate(true)
		match field:
			"sector_records": invalid.sector_records["unknown"] = {"best_score": 1}
			"equipped_style": invalid.equipped_style = "unknown"
			_: invalid[field].append("unknown")
		ok = store.save_profile(invalid) == ERR_INVALID_DATA and ok
	ok = store.profile == saved and store.load_profile() == OK and store.profile == saved and ok
	ok = not Store.Catalog.new([orbital, orbital]).errors.is_empty() and ok
	for prereqs in [["test_sector"], ["missing"]]:
		fixture.prerequisites = prereqs
		ok = not Store.Catalog.new([orbital, fixture]).errors.is_empty() and ok
	fixture.prerequisites = []
	fixture.encounter = null
	return not Store.Catalog.new([orbital, fixture]).errors.is_empty() and ok
