extends RefCounted
## Explicit private entry only. Ordinary F5 and ordinary exports stay Legacy.
const ENTRY := "res://rc/private_core_entry.tscn"
const FEATURE := "starfall_private_rc"
const NAME := "Project Starfall RC2"

static func editor_requested() -> bool:
	if not OS.has_feature("editor"):
		return false
	var absolute := ProjectSettings.globalize_path(ENTRY).replace("\\", "/")
	for arg in OS.get_cmdline_args():
		var path := String(arg).replace("\\", "/")
		if path == ENTRY or path == absolute or path == "rc/private_core_entry.tscn":
			return true
	return false

static func requested() -> bool:
	return OS.has_feature(FEATURE) or editor_requested()

static func valid() -> bool:
	if OS.has_feature(FEATURE):
		return ProjectSettings.get_setting("application/config/name") == NAME and OS.get_user_data_dir().replace("\\", "/").to_lower().ends_with("/project starfall rc2")
	return editor_requested()

static func settings_path() -> String:
	return "user://private_core_editor/settings.save" if editor_requested() and not OS.has_feature(FEATURE) else "user://private_core/settings.save"

static func campaign_path() -> String:
	return "user://c16-probe/rc2-editor/human-session.save" if editor_requested() and not OS.has_feature(FEATURE) else "user://c16-probe/rc2/human-session.save"

static func lab_store(store: Node) -> bool:
	return valid() and is_instance_valid(store) and not store.is_inside_tree() and bool(store.get_meta("starfall_lab", false)) and store.save_path == "user://c16-probe/rc2-lab/never-save.save"

static func campaign_store(store: Node) -> bool:
	return valid() and is_instance_valid(store) and not store.is_inside_tree() and bool(store.get_meta("starfall_private_rc", false)) and not bool(store.get_meta("starfall_lab", false)) and store.save_path == campaign_path()

# Explicit integrated private launcher, separate from historical RC1/R08 stores.
static func integrated_store(store:Node)->bool:
	return campaign_store(store) and bool(store.get_meta("starfall_rc2_integrated",false))

# A temporary failed atomic save must not revoke the already admitted
# in-process source witness. Initial launch still requires exact path.
static func integrated_identity(store:Node)->bool:
	return valid() and is_instance_valid(store) and not store.is_inside_tree() and bool(store.get_meta("starfall_private_rc",false)) and bool(store.get_meta("starfall_rc2_integrated",false)) and not bool(store.get_meta("starfall_lab",false)) and store.save_path.begins_with("user://c16-probe/")
