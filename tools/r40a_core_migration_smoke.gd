extends SceneTree

const Store := preload("res://profile/local_profile.gd")
const Normal := preload("res://profile/normal_campaign_session.gd")
const Modes := preload("res://profile/core_mode_records.gd")
var failures := 0

func _initialize() -> void:
	verify.call_deferred()

func check(value: bool, context: String) -> void:
	if not value:
		failures += 1
		printerr(context)

func bytes(path: String) -> String:
	return FileAccess.get_sha256(path)

func write(path: String, value: Variant) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	check(f != null, "Synthetic file writable " + path)
	if f != null:
		f.store_var(value)
		f.close()

func clear_targets() -> void:
	for p in [Store.CORE_DEFAULT_SETTINGS, Store.CORE_DEFAULT_CAMPAIGN]:
		for suffix in ["", ".bak"]:
			if FileAccess.file_exists(p+suffix):
				check(DirAccess.remove_absolute(p+suffix)==OK,"Synthetic target removed")

func verify() -> void:
	# CI or the local test harness must prepare this marker in an isolated
	# APPDATA/XDG directory. Never run against an ordinary installed save.
	if not FileAccess.file_exists("user://r40a-migration-synthetic"):
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute("user://core")
	var source := Store.new()
	for version in [1,2,3]:
		clear_targets()
		var old := source.fresh_profile()
		old.owned_modules.append("warden_missile_rack")
		old.equipment.secondary = "warden_missile_rack"
		old.sector_records = {"orbital_defense":{"best_score":87001}}
		old.settings = {"Playfield":"Wide","active_shield":{"key":KEY_Q},"secondary_fire":{"key":KEY_J,"mouse":MOUSE_BUTTON_MIDDLE},"Music":37,"Reduced shake":true}
		old.version=version
		if version<3:
			for key in ["appearance_choices","preset_slots","remix_records","completed_objectives"]:old.erase(key)
		if version==1:
			old.completed_sectors=["orbital_defense"]
			old.completed_run_best_score=87001
			for key in ["sector_records","equipped_style","owned_styles"]:old.erase(key)
		# Corrupt primary plus valid backup for v2 exercises cold recovery.
		write(Store.PROFILE_PATH+".bak",old)
		write(Store.PROFILE_PATH,"interrupted" if version==2 else old)
		var old_primary:=bytes(Store.PROFILE_PATH)
		var old_backup:=bytes(Store.PROFILE_PATH+".bak")
		var settings:=Store.new()
		settings.save_path=Store.CORE_DEFAULT_SETTINGS
		check(settings.load_core_default(true)==OK,"Settings migrated")
		check(settings.profile.settings.get("Music")==37 and settings.profile.settings.get("Reduced shake")==true,"Meaningful settings copied")
		check(settings.profile.settings.get("secondary_fire",{})=={"key":KEY_J} and not settings.profile.settings.has("active_shield") and not settings.profile.settings.has("Playfield"),"Obsolete settings removed")
		check(settings.profile.owned_modules==source.fresh_profile().owned_modules,"Settings store has no inherited equipment")
		var campaign:=Store.new()
		campaign.save_path=Store.CORE_DEFAULT_CAMPAIGN
		check(campaign.load_core_default(false)==OK,"Campaign migrated")
		check(campaign.profile.owned_modules.has("warden_missile_rack") and campaign.profile.equipment.secondary=="warden_missile_rack","Ownership and equipment kept")
		check(campaign.profile.sector_records.get("orbital_defense",{}).get("best_score")==87001,"Historical record kept")
		check(not campaign.profile.has("core_records") and not campaign.profile.has(Normal.PROGRESS_KEY) and not Modes.live_candidate_completed(campaign.profile),"No forged Core record")
		check(bytes(Store.PROFILE_PATH)==old_primary and bytes(Store.PROFILE_PATH+".bak")==old_backup,"Original save and backup byte-identical")
		var cold:=Store.new()
		cold.save_path=Store.CORE_DEFAULT_CAMPAIGN
		check(cold.load_core_default(false)==OK and cold.profile==campaign.profile,"Cold default migration reopens")
		write(Store.CORE_DEFAULT_CAMPAIGN,"broken")
		check(cold.load_core_default(false)==ERR_FILE_CORRUPT,"New corrupted store must not remigrate")
		check(bytes(Store.PROFILE_PATH)==old_primary and bytes(Store.PROFILE_PATH+".bak")==old_backup,"Original untouched after new corruption")
		settings.free();campaign.free();cold.free()
	clear_targets()
	write(Store.PROFILE_PATH,"broken")
	write(Store.PROFILE_PATH+".bak","broken")
	var rejected:=Store.new()
	rejected.save_path=Store.CORE_DEFAULT_CAMPAIGN
	check(rejected.load_core_default(false)==ERR_FILE_CORRUPT and not FileAccess.file_exists(Store.CORE_DEFAULT_CAMPAIGN),"Broken old save not silently reset")
	rejected.free();source.free()
	print("R40a legacy migration v1/v2/v3, backup, cold reopen, corruption and original byte preservation failures=%d"%failures)
	quit(int(failures>0))
