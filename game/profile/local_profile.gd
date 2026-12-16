extends Node

const PROFILE_PATH := "user://profile.save"
const Objectives := preload("res://combat/objective_rules.gd")
const Preferences := preload("res://ui/preference_rules.gd")
const VERSION := 3
const CoreOutcome := preload("res://profile/core_outcome.gd")
const NormalCampaign := preload("res://profile/normal_campaign_session.gd")
const ModeRecords := preload("res://profile/core_mode_records.gd")
const ExpertFoundation := preload("res://profile/expert_foundation_session.gd")
const ExpertRecords := preload("res://profile/expert_foundation_records.gd")
const BulletRecords := preload("res://profile/bullet_hell_records.gd")
const FullBulletRecords := preload("res://profile/full_bullet_records.gd")
const ExpandedExpertRecords := preload("res://profile/expert_campaign_records.gd")
const CoreCompatibility := preload("res://combat/core_compatibility.gd")
const Catalog := preload("res://profile/sector_catalog.gd")
const STANDARD_STYLE := "orbital_standard"
const Fittings := preload("res://art/vanguard/fittings.gd")
const STYLES := Fittings.STYLES
const Trials := preload("res://combat/trial_catalog.gd")
const TRIAL_LIVERIES := {"trial_first": 1, "trial_triad": 3}
const BELT_LIVERY := "belt_salvager"
const MASTERY_LIVERIES := {"mastery_triad": 3, "mastery_sixfold": 6}
const CERAMIC := "ceramic_patrol"
const FOUNDRY := "foundry_fleet"
const STARTERS := {
	"primary": "pulse_cannon", "secondary": "missile_burst", "utility": "standard_shield",
}
const Modules := preload("res://profile/module_catalog.gd")
const RECOVERIES := Modules.RECOVERIES
const SLOT_MODULES := Modules.SLOT_MODULES


var catalog := Catalog.new()
var profile: Dictionary
var save_path := PROFILE_PATH
var recovery_required := false


func resolved_equipment(value: Dictionary) -> Dictionary:
	var gear := STARTERS.duplicate()
	for slot in gear:
		var id: Variant = value.equipment.get(slot)
		if id in SLOT_MODULES[slot] and id in value.owned_modules:
			gear[slot] = id
	return gear


# The validated ledger is published atomically with the victory. Using it
# directly also recognizes qualifying saves made before liveries were added.
func has_livery(value: Dictionary, id: String) -> bool:
	if id in TRIAL_LIVERIES:
		return value.get("trial_records", {}).size() >= TRIAL_LIVERIES[id]
	if id == BELT_LIVERY:
		return Catalog.BELT.id in value.get("sector_records", {})
	return value.get("completed_objectives", []).size() >= MASTERY_LIVERIES.get(id, 0)


func available_appearance(value: Dictionary, style: String, requested: Dictionary) -> Dictionary:
	var choices := Fittings.resolve_choices(style, requested)
	if not has_livery(value, choices.get("livery", "")):
		choices.erase("livery")
	return choices


func pending_liveries(route: String, objective: String) -> Array[String]:
	var earned: Array[String] = []
	if route == Catalog.BELT.id and not has_livery(profile, BELT_LIVERY):
		earned.append(BELT_LIVERY)
	if objective.is_empty() or Objectives.BY_ROUTE.get(route, {}).get("id") != objective or objective in profile.completed_objectives:
		return earned
	var next_count: int = profile.completed_objectives.size() + 1
	for id: String in MASTERY_LIVERIES:
		if MASTERY_LIVERIES[id] == next_count:
			earned.append(id)
	return earned


func _ready() -> void:
	var scope := preload("res://rc/private_scope.gd")
	if scope.requested():
		if not scope.valid():
			profile = fresh_profile()
			recovery_required = true
			return
		save_path = scope.settings_path()
		DirAccess.make_dir_recursive_absolute(save_path.get_base_dir())
	if scope.default_requested():
		if load_core_default(true) != OK:
			push_warning("Core settings migration failed; original profile preserved.")
		return
	if load_profile() != OK:
		push_warning("Local profile unavailable. Using starter gear for this session.")


func fresh_profile() -> Dictionary:
	return {
		"version": VERSION,
		"equipment": STARTERS.duplicate(),
		"owned_modules": STARTERS.values(),
		"sector_records": {},
		"remix_records": {},
		"completed_objectives": [],
		"appearance_choices": {},
		"preset_slots": [null, null, null],
		"owned_styles": [STANDARD_STYLE],
		"equipped_style": STANDARD_STYLE,
		"settings": {},
	}


func load_profile() -> Error:
	if bool(get_meta("starfall_lab", false)): return ERR_UNAUTHORIZED
	recovery_required = false
	for path in [save_path, save_path + ".bak"]:
		var saved := _read_valid(path)
		if not saved.is_empty():
			if saved.version == 1:
				var records := {}
				if Catalog.DEFAULT_ID in saved.completed_sectors:
					records[Catalog.DEFAULT_ID] = {"best_score": saved.completed_run_best_score}
				saved.erase("completed_sectors")
				saved.erase("completed_run_best_score")
				saved.merge({"version": 2, "sector_records": records,
						"owned_styles": [STANDARD_STYLE], "equipped_style": STANDARD_STYLE}, true)
			if saved.version == 2:
				saved.merge({"version": VERSION, "remix_records": {},
						"appearance_choices": {}, "preset_slots": [null, null, null]}, true)
			if not saved.has("completed_objectives"):
				saved.completed_objectives = []
			if saved.equipped_style not in saved.owned_styles:
				saved.equipped_style = STANDARD_STYLE
			if Catalog.DEFAULT_ID in saved.sector_records and CERAMIC not in saved.owned_styles:
				saved.owned_styles.append(CERAMIC)
			if Catalog.HIVE.id in saved.sector_records and "heatbloom_titanium" not in saved.owned_styles:
				saved.owned_styles.append("heatbloom_titanium")
			if has_warden_set(saved.owned_modules) and "eclipse_wing" not in saved.owned_styles:
				saved.owned_styles.append("eclipse_wing")
			saved.equipment = resolved_equipment(saved)
			saved.settings = Preferences.sanitized(saved.settings)
			profile = saved
			return OK
	profile = fresh_profile()
	if FileAccess.file_exists(save_path) or FileAccess.file_exists(save_path + ".bak"):
		recovery_required = true
		return ERR_FILE_CORRUPT
	return save_profile(profile)


# Core default migration is a one-time copy into the versioned new profile.
# The original validated v1/v2/v3 save and backup are never written or rotated.
const CORE_DEFAULT_SETTINGS := "user://core/settings.save"
const CORE_DEFAULT_CAMPAIGN := "user://core/campaign.save"


func load_core_default(settings_only: bool) -> Error:
	var destination := CORE_DEFAULT_SETTINGS if settings_only else CORE_DEFAULT_CAMPAIGN
	if save_path != destination or bool(get_meta("starfall_lab", false)):
		return ERR_UNAUTHORIZED
	# Never remigrate when the new profile or backup already exists.
	if FileAccess.file_exists(destination) or FileAccess.file_exists(destination + ".bak"):
		return load_profile()
	if not FileAccess.file_exists(PROFILE_PATH) and not FileAccess.file_exists(PROFILE_PATH + ".bak"):
		return load_profile()
	var old: Node = get_script().new()
	old.save_path = PROFILE_PATH
	var error: Error = old.load_profile()
	if error != OK:
		old.free()
		profile = fresh_profile()
		recovery_required = true
		return error
	var candidate := fresh_profile()
	if not settings_only:
		# Copy only the original profile schema. Core origin receipts and mode
		# certificates never become authentic through legacy profile migration.
		for key: String in candidate.keys():
			candidate[key] = old.profile[key]
		if old.profile.has("trial_records"):
			candidate.trial_records = old.profile.trial_records
	candidate.settings = Preferences.sanitized(old.profile.settings)
	candidate.settings.erase("Playfield")
	candidate.settings.erase("active_shield")
	if candidate.settings.get("secondary_fire", {}).get("mouse", 0) == MOUSE_BUTTON_MIDDLE:
		candidate.settings.secondary_fire.erase("mouse")
		if candidate.settings.secondary_fire.is_empty():
			candidate.settings.erase("secondary_fire")
	old.free()
	# save_profile validates and atomically publishes the new file; the old
	# path was read only and never used as a save destination.
	return save_profile(candidate)


func campaign_complete() -> bool:
	return Catalog.ARMADA.id in profile.sector_records


func has_warden_set(owned: Array) -> bool:
	return "warden_plasma_cannon" in owned and "warden_missile_rack" in owned and "warden_shield_core" in owned


func victory_styles(sector_id: String, launch_gear: Dictionary, reflected := false, rewards: Array = [], lives_lost := -1) -> Array:
	var earned := []
	if has_warden_set(profile.owned_modules + rewards) and "eclipse_wing" not in profile.owned_styles:
		earned.append("eclipse_wing")
	if sector_id == Catalog.DEFAULT_ID and reflected and launch_gear.get("utility") == "reflection_lens" and "prism_veil" not in profile.owned_styles:
		earned.append("prism_veil")
	if sector_id == Catalog.DEFAULT_ID:
		if lives_lost == 0 and "saffron_guard" not in profile.owned_styles:
			earned.append("saffron_guard")
		if launch_gear.get("primary") == "warden_plasma_cannon" and launch_gear.get("secondary") == "warden_missile_rack" and "crimson_comet" not in profile.owned_styles:
			earned.append("crimson_comet")
		if CERAMIC not in profile.owned_styles:
			earned.append(CERAMIC)
		for id in launch_gear.values():
			if id in RECOVERIES and FOUNDRY not in profile.owned_styles:
				earned.append(FOUNDRY)
				break
	if sector_id == Catalog.CRIMSON.id and "carbon_circuit" not in profile.owned_styles:
		earned.append("carbon_circuit")
	if sector_id == Catalog.HIVE.id and "heatbloom_titanium" not in profile.owned_styles:
		earned.append("heatbloom_titanium")
	if sector_id == Catalog.ARMADA.id and "glacier_stencil" not in profile.owned_styles:
		earned.append("glacier_stencil")
	return earned


func earns_quick_charge(sector_id: String) -> bool:
	if not catalog.is_remix(sector_id):
		return false
	var records: Dictionary = profile.remix_records.duplicate()
	records[sector_id] = {}
	return _quick_charge_available(records, profile.owned_modules)


func _quick_charge_available(records: Dictionary, owned: Array) -> bool:
	return "quick_charge_cell" not in owned and records.has(catalog.CRIMSON_REMIX.id) and records.has(catalog.HIVE_REMIX.id)


# A Wide-only clear unlocks progression without manufacturing a Classic best.
func route_best(sector_id: String, field := "Classic") -> int:
	var records: Dictionary = profile.remix_records if catalog.is_remix(sector_id) else profile.sector_records
	return records.get(sector_id, {}).get("wide_best_score" if field == "Wide" else "best_score", -1)


func trial_best(id: String, field: String, category: String) -> int:
	return profile.get("trial_records", {}).get(id, {}).get(field, {}).get(category, -1)


func pending_trial_liveries(id: String) -> Array[String]:
	var earned: Array[String] = []
	if id not in Trials.PUBLIC_IDS or profile.get("trial_records", {}).has(id):
		return earned
	var count: int = profile.get("trial_records", {}).size() + 1
	for livery: String in TRIAL_LIVERIES:
		if TRIAL_LIVERIES[livery] == count:
			earned.append(livery)
	return earned


func bank_trial(id: String, field: String, category: String, score: int) -> Error:
	if id not in Trials.PUBLIC_IDS or field not in ["Classic", "Wide"] or category not in [Trials.LOANER, Trials.OWNED] or score < 0:
		return ERR_INVALID_DATA
	var candidate := profile.duplicate(true)
	var records: Dictionary = candidate.get("trial_records", {})
	var fields: Dictionary = records.get(id, {})
	var categories: Dictionary = fields.get(field, {})
	categories[category] = maxi(categories.get(category, 0), score)
	fields[field] = categories
	records[id] = fields
	candidate.trial_records = records
	return save_profile(candidate)


func bank_victory(sector_id: String, rewards: Dictionary[StringName, String], score: int, launch_gear: Dictionary = {}, reflected := false, lives_lost := -1, objective := "", field := "Classic") -> Error:
	if not catalog.sectors.has(sector_id) or score < 0 or field not in ["Classic", "Wide"]:
		return ERR_INVALID_DATA
	var candidate := profile.duplicate(true)
	if not objective.is_empty():
		if Objectives.BY_ROUTE.get(sector_id, {}).get("id") != objective:
			return ERR_INVALID_DATA
		if objective not in candidate.completed_objectives:
			candidate.completed_objectives.append(objective)
	for id in rewards:
		if id not in RECOVERIES:
			return ERR_INVALID_DATA
		if String(id) not in candidate.owned_modules:
			candidate.owned_modules.append(String(id))
	candidate.owned_styles.append_array(victory_styles(sector_id, launch_gear, reflected, rewards.keys(), lives_lost))
	var records: Dictionary = candidate.remix_records if catalog.is_remix(sector_id) else candidate.sector_records
	var previous: Dictionary = records.get(sector_id, {})
	var key := "wide_best_score" if field == "Wide" else "best_score"
	previous[key] = maxi(previous.get(key, 0), score)
	records[sector_id] = previous
	if catalog.is_remix(sector_id) and _quick_charge_available(candidate.remix_records, candidate.owned_modules):
		candidate.owned_modules.append("quick_charge_cell")
	return save_profile(candidate)


func core_revision() -> int:
	return profile.get("core_records", {}).get("revision", 0)


## Separate Core record space; C18 alone decides route progression visibility.
func bank_core_outcome(snapshot: Dictionary, session: NormalCampaign = null) -> Error:
	if not snapshot.is_read_only() or not _valid_core_summary(snapshot):
		return ERR_INVALID_DATA
	var entitlement := 0
	if session != null:
		entitlement = session.entitlement_for(self, snapshot)
		if entitlement < 0:
			return ERR_INVALID_DATA
	var candidate := profile.duplicate(true)
	var records: Dictionary = candidate.get("core_records", {"version": CoreOutcome.VERSION,
		"revision": 0, "routes": {}, "goals": {}, "recent": []})
	for recent: Dictionary in records.recent:
		if recent.receipt == snapshot.receipt:
			return OK if recent == snapshot and (session == null or session.accepted(self, snapshot)) else ERR_INVALID_DATA
	if snapshot.revision != records.revision:
		return ERR_INVALID_DATA
	for id in snapshot.rewards:
		if id not in candidate.owned_modules:
			candidate.owned_modules.append(id)
	records.routes[snapshot.route] = true
	if not snapshot.goal.is_empty():
		records.goals[snapshot.route] = snapshot.goal.duplicate()
		if snapshot.goal.id == CoreCompatibility.SAFFRON and CoreCompatibility.SAFFRON not in candidate.owned_styles:
			candidate.owned_styles.append(CoreCompatibility.SAFFRON)
	records.recent.append(snapshot.duplicate(true))
	if records.recent.size() > CoreOutcome.RECENT_LIMIT:
		records.recent.pop_front()
	records.revision += 1
	candidate.core_records = records
	if session != null and session.origin().kind == "campaign":
		candidate[NormalCampaign.PROGRESS_KEY] = {"version": NormalCampaign.VERSION, "cleared_prefix": entitlement}
	if session != null:
		var projected := ModeRecords.project(self, candidate, snapshot, session)
		if projected.is_empty():
			return ERR_INVALID_DATA
		candidate[ModeRecords.KEY] = projected
	var saved := save_profile(candidate)
	if saved == OK and session != null:
		var advanced := session.accepted(self, snapshot)
		assert(advanced, "Committed campaign receipt must advance once")
	return saved


## Bank the isolated Expert control result in its own bounded sidecar.
## Do not write Normal progression, shared records, permanent rewards or
## public entitlement. One authoritative atomic write and exact replay.
func bank_expert_foundation(snapshot:Dictionary,session:ExpertFoundation)->Error:
	if session==null or not snapshot.is_read_only() or not session.authorized(self,snapshot):return ERR_INVALID_DATA
	var candidate:=profile.duplicate(true)
	var records:Dictionary=candidate.get(ExpertFoundation.KEY,ExpertRecords.fresh())
	for row in records.campaign:
		if row.core.receipt==snapshot.core.receipt:
			return OK if row==snapshot and session.accepted(self,snapshot) else ERR_INVALID_DATA
	if snapshot.core.revision!=records.revision:return ERR_INVALID_DATA
	records.campaign.append(snapshot.duplicate(true))
	if records.campaign.size()>ExpertFoundation.RECENT_LIMIT:records.campaign.pop_front()
	records.revision+=1
	candidate[ExpertFoundation.KEY]=records
	var saved:=save_profile(candidate)
	if saved==OK:assert(session.accepted(self,snapshot),"Actual Expert foundation bank must settle exact receipt")
	return saved


## Isolated expanded Expert completion. Only the exact live frozen journey
## may authorize persistence; no shared Normal records or permanent gear.
func bank_expert_expanded(snapshot:Dictionary,journey:RefCounted)->Error:
	if journey==null or not snapshot.is_read_only() or not journey.authorized(self,snapshot):return ERR_INVALID_DATA
	var candidate:=profile.duplicate(true)
	var records:Dictionary=candidate.get(ExpandedExpertRecords.KEY,ExpandedExpertRecords.fresh())
	var key:="campaigns" if snapshot.origin.kind=="campaign" else "standalone"
	for row in records[key]:
		if row.origin.id==snapshot.origin.id:return OK if row==snapshot and journey.accepted(self,snapshot) else ERR_INVALID_DATA
	if snapshot.revision!=records.revision:return ERR_INVALID_DATA
	records[key].append(snapshot.duplicate(true))
	if records[key].size()>ExpandedExpertRecords.LIMIT:
		var removed:Dictionary=records[key].pop_front()
		if key=="campaigns":records.standalone=records.standalone.filter(func(row):return row.parent!=removed.origin.id)
	records.revision+=1
	candidate[ExpandedExpertRecords.KEY]=records
	var saved:=save_profile(candidate)
	if saved==OK:assert(journey.accepted(self,snapshot),"Exact local expanded Expert result must settle")
	return saved


func bank_bullet_hell(snapshot:Dictionary,journey:RefCounted)->Error:
	if journey==null or not snapshot.is_read_only() or not journey.authorized(self,snapshot):return ERR_INVALID_DATA
	var candidate:=profile.duplicate(true)
	var records:Dictionary=candidate.get(BulletRecords.KEY,BulletRecords.fresh())
	for row in records.runs:
		if row.origin.id==snapshot.origin.id:return OK if row==snapshot and journey.accepted(self,snapshot) else ERR_INVALID_DATA
	if snapshot.revision!=records.revision:return ERR_INVALID_DATA
	records.runs.append(snapshot.duplicate(true))
	if records.runs.size()>BulletRecords.LIMIT:records.runs.pop_front()
	records.revision+=1;candidate[BulletRecords.KEY]=records
	var saved:=save_profile(candidate)
	if saved==OK:assert(journey.accepted(self,snapshot),"Exact private Bullet result must settle")
	return saved


func bank_full_bullet(snapshot:Dictionary,journey:RefCounted)->Error:
	if journey==null or not snapshot.is_read_only() or not journey.authorized(self,snapshot) or snapshot.origin.mode not in FullBulletRecords.MODES:return ERR_INVALID_DATA
	var candidate:=profile.duplicate(true)
	var records:Dictionary=candidate.get(FullBulletRecords.KEY,FullBulletRecords.fresh())
	var bucket:Dictionary=records[snapshot.origin.mode]
	var key:="campaigns" if snapshot.origin.kind=="campaign" else "standalone"
	for row in bucket[key]:
		if row.origin.id==snapshot.origin.id:return OK if row==snapshot and journey.accepted(self,snapshot) else ERR_INVALID_DATA
	if snapshot.revision!=bucket.revision:return ERR_INVALID_DATA
	bucket[key].append(snapshot.duplicate(true))
	if bucket[key].size()>FullBulletRecords.LIMIT:
		var removed:Dictionary=bucket[key].pop_front()
		if key=="campaigns":bucket.standalone=bucket.standalone.filter(func(row):return row.replay_of!=removed.origin.id)
	bucket.revision+=1;candidate[FullBulletRecords.KEY]=records
	var saved:=save_profile(candidate)
	if saved==OK:assert(journey.accepted(self,snapshot),"Exact full private Bullet record must settle")
	return saved


func _valid_core_goal(route: String, goal: Variant) -> bool:
	if goal is not Dictionary:
		return false
	if goal.is_empty():
		return true
	if goal.size() == 2 and route == CoreCompatibility.ORBITAL and goal.get("id") == CoreCompatibility.SAFFRON:
		return goal.get("version") == CoreCompatibility.NO_UNSHIELDED_VERSION
	var actual: Dictionary = Objectives.BY_ROUTE.get(route, {})
	# Reflect objectives stay Legacy until the reviewed C17 rules migration.
	return goal.size() == 2 and not actual.is_empty() and not CoreCompatibility.requires_legacy_reflect(actual.id) and goal.get("id") == actual.id and goal.get("version") == actual.version


func _valid_core_summary(entry: Variant) -> bool:
	if entry is not Dictionary or entry.size() != 10 or entry.get("version") != CoreOutcome.VERSION:
		return false
	if entry.get("receipt") is not String or entry.receipt.length() != 32 or not entry.receipt.is_valid_hex_number(false):
		return false
	if entry.get("revision") is not int or entry.revision < 0 or entry.get("route") is not String or not catalog.sectors.has(entry.route) or entry.get("field") not in ["Classic", "Wide"]:
		return false
	if entry.get("gear") is not Dictionary or entry.gear.size() != SLOT_MODULES.size():
		return false
	for slot in SLOT_MODULES:
		if entry.gear.get(slot) not in SLOT_MODULES[slot]:
			return false
	if not _unique_ids(entry.get("rewards"), RECOVERIES) or entry.get("salvage") is not String or (not entry.salvage.is_empty() and entry.salvage not in entry.rewards):
		return false
	if not _valid_core_goal(entry.route, entry.get("goal")) or not entry.has("score"):
		return false
	return entry.score == null or (entry.score is int and entry.score >= 500 and entry.score <= 1000)


func _valid_core_records(value: Variant) -> bool:
	if value is not Dictionary or value.size() != 5 or value.get("version") != CoreOutcome.VERSION or value.get("revision") is not int or value.revision < 0:
		return false
	if value.get("routes") is not Dictionary or value.get("goals") is not Dictionary or value.get("recent") is not Array or value.recent.size() != mini(value.revision, CoreOutcome.RECENT_LIMIT):
		return false
	for route in value.routes:
		if route is not String or not catalog.sectors.has(route) or value.routes[route] is not bool or not value.routes[route]:
			return false
	for route in value.goals:
		if not value.routes.has(route) or not _valid_core_goal(route, value.goals[route]) or value.goals[route].is_empty():
			return false
	var seen := {}
	var expected: int = value.revision - value.recent.size()
	for entry in value.recent:
		if not _valid_core_summary(entry) or not value.routes.has(entry.route) or entry.revision != expected or seen.has(entry.receipt):
			return false
		seen[entry.receipt] = true
		expected += 1
	return true


func save_profile(candidate: Dictionary) -> Error:
	if bool(get_meta("starfall_lab", false)): return ERR_UNAUTHORIZED
	if recovery_required:
		return ERR_FILE_CORRUPT
	if candidate.get("version") != VERSION or not _valid(candidate) or candidate.equipped_style not in candidate.owned_styles or candidate.equipment != resolved_equipment(candidate):
		return ERR_INVALID_DATA
	var temporary := "%s.%d.tmp" % [save_path, OS.get_process_id()]
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var stored := file.store_var(candidate)
	file.flush()
	var write_error := file.get_error()
	file.close()
	if not stored or write_error != OK:
		return ERR_FILE_CANT_WRITE
	if _read_valid(temporary) != candidate:
		return ERR_FILE_CANT_WRITE

	# Rotate only a validated primary. A damaged primary never replaces the backup.
	if not _read_valid(save_path).is_empty():
		var rotated := DirAccess.rename_absolute(save_path, save_path + ".bak")
		if rotated != OK:
			return rotated
	elif FileAccess.file_exists(save_path) and _read_valid(save_path + ".bak").is_empty():
		# An unreadable primary may still be the only recoverable copy.
		return ERR_FILE_CORRUPT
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
	if value is Dictionary:
		if value.get("version") == 2 and not value.has("equipped_style"):
			value.equipped_style = STANDARD_STYLE
		# Settings are independently recoverable only when the rest of the
		# profile passes the existing strict inventory and record validation.
		if value.get("settings") is not Dictionary:
			value.settings = {}
	if value is Dictionary and _valid(value):
		return value
	return {}


func _valid(value: Dictionary) -> bool:
	if value.get("version") is not int:
		return false
	match value.version:
		1:
			if value.size() != 6 or not _unique_ids(value.get("completed_sectors"), [Catalog.DEFAULT_ID]):
				return false
			if value.get("completed_run_best_score") is not int or value.completed_run_best_score < 0:
				return false
		2, VERSION:
			if value.version == VERSION:
				if value.get("appearance_choices") is not Dictionary or not _valid_slots(value.get("preset_slots")):
					return false
				if value.get("remix_records") is not Dictionary:
					return false
				for id in value.remix_records:
					if id is not String or not catalog.is_remix(id) or not _valid_best(value.remix_records[id]):
						return false
			var extra := 0
			if value.version == VERSION and value.has("completed_objectives"):
				var ids := []
				for rule: Dictionary in Objectives.BY_ROUTE.values():
					ids.append(rule.id)
				if not _unique_ids(value.completed_objectives, ids):
					return false
				extra = 1
			if value.version == VERSION and value.has("trial_records"):
				if not _valid_trial_records(value.trial_records):
					return false
				extra += 1
			if value.version == VERSION and value.has("core_records"):
				if not _valid_core_records(value.core_records):
					return false
				extra += 1
			if value.version == VERSION and value.has(NormalCampaign.PROGRESS_KEY):
				var progress: Variant = value[NormalCampaign.PROGRESS_KEY]
				if progress is not Dictionary or progress.size() != 2 or progress.get("version") != NormalCampaign.VERSION or progress.get("cleared_prefix") is not int or progress.cleared_prefix < 1 or progress.cleared_prefix > NormalCampaign.CHAIN.size():
					return false
				for index in progress.cleared_prefix:
					if not value.get("core_records", {}).get("routes", {}).has(NormalCampaign.CHAIN[index]):
						return false
				extra += 1
			if value.version == VERSION and value.has(ModeRecords.KEY):
				if not ModeRecords.valid(value[ModeRecords.KEY], value):
					return false
				extra += 1
			if value.version==VERSION and value.has(ExpertFoundation.KEY):
				if not ExpertRecords.valid(value[ExpertFoundation.KEY],value,self):return false
				extra+=1
			if value.version==VERSION and value.has(ExpandedExpertRecords.KEY):
				if not ExpandedExpertRecords.valid(value[ExpandedExpertRecords.KEY],value,self):return false
				extra+=1
			if value.version==VERSION and value.has(BulletRecords.KEY):
				if not BulletRecords.valid(value[BulletRecords.KEY],value,self):return false
				extra+=1
			if value.version==VERSION and value.has(FullBulletRecords.KEY):
				if not FullBulletRecords.valid(value[FullBulletRecords.KEY],value,self):return false
				extra+=1
			if value.size() != (7 if value.version == 2 else 10 + extra) or value.get("sector_records") is not Dictionary:
				return false
			if not _unique_ids(value.get("owned_styles"), STYLES) or STANDARD_STYLE not in value.owned_styles or value.get("equipped_style") is not String:
				return false
			for id in value.sector_records:
				var record: Variant = value.sector_records[id]
				if id is not String or not catalog.sectors.has(id) or catalog.is_remix(id) or not _valid_best(record):
					return false
		_:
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
	return true


func _unique_ids(ids: Variant, allowed: Array) -> bool:
	if ids is not Array:
		return false
	var seen := {}
	for id in ids:
		if id not in allowed or seen.has(id):
			return false
		seen[id] = true
	return true


func _valid_trial_records(records: Variant) -> bool:
	if records is not Dictionary:
		return false
	for id in records:
		if id not in Trials.PUBLIC_IDS or records[id] is not Dictionary or records[id].is_empty():
			return false
		for field in records[id]:
			var categories = records[id][field]
			if field not in ["Classic", "Wide"] or categories is not Dictionary or categories.is_empty():
				return false
			for category in categories:
				if category not in [Trials.LOANER, Trials.OWNED] or categories[category] is not int or categories[category] < 0:
					return false
	return true


func _valid_best(record: Variant) -> bool:
	if record is not Dictionary or record.is_empty():
		return false
	for key in record:
		if key not in ["best_score", "wide_best_score"] or record[key] is not int or record[key] < 0:
			return false
	return true

func _valid_slots(slots: Variant) -> bool:
	if slots is not Array or slots.size() != 3:
		return false
	for preset in slots:
		if preset == null:
			continue
		if preset is not Dictionary or preset.size() != 4 or preset.get("name") is not String or preset.get("style") is not String:
			return false
		if preset.get("gear") is not Dictionary or preset.gear.size() != STARTERS.size() or preset.get("choices") is not Dictionary:
			return false
		for slot in STARTERS:
			if preset.gear.get(slot) is not String:
				return false
		for slot in preset.choices:
			if preset.choices[slot] is not String:
				return false
	return true
