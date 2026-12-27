extends RefCounted
## Explicit isolated engineering entry and ordinary production Core.
const ENTRY := "res://rc/private_core_entry.tscn"
const DEFAULT_ENTRY := "res://rc/core_entry.tscn"
const DEFAULT_SETTINGS := "user://core/settings.save"
const DEFAULT_CAMPAIGN := "user://core/campaign.save"
const FEATURE := "starfall_private_rc"
const NAME := "Project Starfall RC2"
const RC7_FEATURE := "starfall_rc7_l41"
const RC7_NAME := "Project Starfall RC7 L41"
const RC7_PRESSURE := 19
const CYCLIC_FEATURE := "starfall_rc7_l42_cyclic"
const CYCLIC_NAME := "Project Starfall RC7 L42 Cyclic"
const CYCLIC_PRESSURE := 20

# Only this exported playtest identity may opt a banking campaign into L41.
# Ordinary Core, historical private exports and editor fixtures remain unchanged.
static func rc7_requested()->bool:
	return OS.has_feature(FEATURE) and OS.has_feature(RC7_FEATURE)

static func rc7_active()->bool:
	return rc7_requested() and valid()

static func cyclic_requested()->bool:
	return OS.has_feature(FEATURE) and OS.has_feature(CYCLIC_FEATURE)

static func cyclic_active()->bool:
	return cyclic_requested() and valid()

static func campaign_pressure(store:Node)->int:
	if not integrated_identity(store):return 0
	return CYCLIC_PRESSURE if cyclic_active() else (RC7_PRESSURE if rc7_active() else 0)


static func editor_requested() -> bool:
	if not OS.has_feature("editor"):
		return false
	var absolute := ProjectSettings.globalize_path(ENTRY).replace("\\", "/")
	for arg in OS.get_cmdline_args():
		var path := String(arg).replace("\\", "/")
		if path == ENTRY or path == absolute or path == "rc/private_core_entry.tscn":
			return true
	return false

# Ordinary production Core has its own save. Scripted historical fixtures
# and explicitly selected other scenes must not accidentally use that save.
static func default_requested() -> bool:
	if OS.has_feature(FEATURE) or ProjectSettings.get_setting("application/config/name") != "Project Starfall":
		return false
	var absolute := ProjectSettings.globalize_path(DEFAULT_ENTRY).replace("\\", "/")
	var explicit := false
	for raw in OS.get_cmdline_args():
		var arg := String(raw).replace("\\", "/")
		if arg in ["--script", "-s", "--editor", "-e", "--import"]:
			return false
		if arg == DEFAULT_ENTRY or arg == absolute or arg == "rc/core_entry.tscn":
			explicit = true
		elif arg.ends_with(".tscn") or arg.ends_with(".scn"):
			return false
	return explicit or ProjectSettings.get_setting("application/run/main_scene") == DEFAULT_ENTRY


static func requested() -> bool:
	return OS.has_feature(FEATURE) or editor_requested() or default_requested()

static func valid() -> bool:
	if OS.has_feature(FEATURE):
		if rc7_requested() and cyclic_requested():return false
		var expected_name:=CYCLIC_NAME if cyclic_requested() else (RC7_NAME if rc7_requested() else NAME)
		return ProjectSettings.get_setting("application/config/name") == expected_name and OS.get_user_data_dir().replace("\\", "/").to_lower().ends_with("/"+expected_name.to_lower())
	return editor_requested() or default_requested()

static func settings_path() -> String:
	if default_requested(): return DEFAULT_SETTINGS
	return "user://private_core_editor/settings.save" if editor_requested() and not OS.has_feature(FEATURE) else "user://private_core/settings.save"

static func campaign_path() -> String:
	if default_requested(): return DEFAULT_CAMPAIGN
	return "user://c16-probe/rc2-editor/human-session.save" if editor_requested() and not OS.has_feature(FEATURE) else "user://c16-probe/rc2/human-session.save"

static func lab_store(store: Node) -> bool:
	return valid() and is_instance_valid(store) and not store.is_inside_tree() and bool(store.get_meta("starfall_lab", false)) and store.save_path == "user://c16-probe/rc2-lab/never-save.save"

static func default_store(store: Node) -> bool:
	return default_requested() and is_instance_valid(store) and not store.is_inside_tree() and bool(store.get_meta("starfall_core_default", false)) and not bool(store.get_meta("starfall_lab", false)) and store.save_path == DEFAULT_CAMPAIGN

static func campaign_store(store: Node) -> bool:
	if default_requested(): return default_store(store) and bool(store.get_meta("starfall_private_rc",false))
	return valid() and is_instance_valid(store) and not store.is_inside_tree() and bool(store.get_meta("starfall_private_rc", false)) and not bool(store.get_meta("starfall_lab", false)) and store.save_path == campaign_path()

# Explicit integrated private launcher, separate from historical RC1/R08 stores.
static func integrated_store(store:Node)->bool:
	return campaign_store(store) and bool(store.get_meta("starfall_rc2_integrated",false))

# A temporary failed atomic save must not revoke the already admitted
# in-process source witness. Initial launch still requires exact path.
static func integrated_identity(store:Node)->bool:
	return valid() and is_instance_valid(store) and not store.is_inside_tree() and bool(store.get_meta("starfall_private_rc",false)) and bool(store.get_meta("starfall_rc2_integrated",false)) and not bool(store.get_meta("starfall_lab",false)) and ((not default_requested() and store.save_path.begins_with("user://c16-probe/")) or (default_requested() and bool(store.get_meta("starfall_core_default",false)) and store.save_path.begins_with("user://core/")))
