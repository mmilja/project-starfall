extends RefCounted

## N04 private in-process campaign provenance. No saved active session or
## public launch entry. Only the guarded title's explicit actions mint origins.
const Catalog := preload("res://profile/sector_catalog.gd")
const Seed := preload("res://combat/core_attempt_seed.gd")
const Run := preload("res://combat/run_state.gd")
const CoreOutcome := preload("res://profile/core_outcome.gd")
const Terminal := preload("res://combat/terminal_encounter.gd")
const Fit := preload("res://profile/core_fit_contract.gd")
const VERSION := 1
const RECORD_CLASS := "guarded_terminal_probe_v1"
const CHAIN := [Catalog.ORBITAL.id, Catalog.DEAD_COLONY.id, Catalog.CRIMSON.id, Catalog.HIVE.id, Catalog.HORIZON.id, Catalog.ARMADA.id]
const PROGRESS_KEY := "normal_campaign_unlocks"

var _store: Node
var _origin := {}
var _route := ""
var _cleared_prefix := 0
var _accepted_chain: Array = []
var _issued_scene := 0
var _entry := {}
var _attempt := {}
var _banked_receipt := ""
var _terminal_snapshot := {}
var _active := false
var _fit_only := false
var _allocator := Seed.new()


static func isolated(store: Node) -> bool:
	return is_instance_valid(store) and not store.is_inside_tree() and store.save_path.begins_with("user://c16-probe/")


static func unlocked(store: Node, route: String) -> bool:
	if not isolated(store) or route not in CHAIN:
		return false
	var index := CHAIN.find(route)
	if index == 0:
		return true
	# Previously accessible historical routes stay accessible. Generic Core
	# route records are deliberately not entitlement or campaign provenance.
	return int(store.profile.get(PROGRESS_KEY, {}).get("cleared_prefix", 0)) >= index or store.profile.sector_records.has(CHAIN[index - 1])


static func from_title(store: Node, route: String, campaign: bool, fitting_only := false) -> RefCounted:
	if not isolated(store) or not unlocked(store, route) or (campaign and route != CHAIN[0]) or (fitting_only and (campaign or route != Fit.ROUTE)):
		return null
	var session := new()
	session._store = store
	session._route = route
	session._origin = {"version": VERSION, "id": Crypto.new().generate_random_bytes(16).hex_encode(),
		"kind": "campaign" if campaign else "standalone", "mode": "normal", "rule": "CoreV1", "field": "Classic", "start_route": route}
	session._origin.make_read_only()
	session._active = true
	session._fit_only = fitting_only
	return session


func is_fit_qualification() -> bool:
	return _fit_only


func origin() -> Dictionary:
	return _origin


func attempt() -> Dictionary:
	return _attempt


func active_for(store: Node, route: String) -> bool:
	return _active and store == _store and route == _route and unlocked(store, route)


func can_brief(store: Node, route: String) -> bool:
	return active_for(store, route) and _issued_scene == 0


func bind_sortie(store: Node, route: String, scene: Node, fit: Dictionary = {}) -> bool:
	if not can_brief(store, route) or not is_instance_valid(scene) or scene.is_inside_tree():
		return false
	if _fit_only != (not fit.is_empty()) or (_fit_only and not Fit.verify(store, route, fit)):
		return false
	var gear: Dictionary = store.resolved_equipment(store.profile) if not _fit_only else fit.gear.duplicate()
	gear.make_read_only()
	var owned: Array = store.profile.owned_modules.duplicate()
	owned.make_read_only()
	var style: String = store.profile.equipped_style if not _fit_only else fit.style
	var choices: Dictionary = store.available_appearance(store.profile, style, store.profile.appearance_choices) if not _fit_only else fit.choices.duplicate()
	choices.make_read_only()
	# Each route has a separate profile identity; the C18 baseline starts at
	# the existing Core candidate until C25r–C30r qualify live numeric profiles.
	# No selected finish or drop value is implied by this entry contract.
	var recovery := {"version": VERSION, "id": route + (":normal_fit_candidate_v1" if _fit_only else ":normal_entry_candidate_v1"), "entry_tier": Run.CORE_ENTRY_TIER,
		"expected_finish_tier": null, "adaptive_drop_profile": null, "shield_start": 0, "shield_cap": 3,
		"secondary_stock": 1 if gear.secondary in ["rail_capacitor", "warden_missile_rack", "interceptor_pod", "sweep_disc"] else Run.MAX_MISSILE_CHARGES}
	recovery.make_read_only()
	_entry = {"route": route, "gear": gear, "owned": owned, "style": style, "choices": choices, "recovery": recovery}
	if _fit_only:
		_entry["fitting"] = fit
	_entry.make_read_only()
	_issued_scene = scene.get_instance_id()
	return true


func begin_attempt(store: Node, route: String, scene: Node) -> Dictionary:
	if not active_for(store, route) or not is_instance_valid(scene) or scene.get_instance_id() != _issued_scene or _entry.is_empty():
		return {}
	var seed := _allocator.allocate(Seed.NORMAL)
	_attempt = {"origin": _origin, "route": route, "entry": _entry, "seed": seed,
		"receipt": seed.root, "revision": store.core_revision()}
	_attempt.make_read_only()
	_banked_receipt = ""
	_terminal_snapshot = {}
	return _attempt


## Produce the only bankable receipt from the actual route's terminal and
## bound live scene. A copied public-facing attempt/summary is not authority.
func capture_terminal(scene: Node, terminal: Terminal, context: Dictionary, goal: Dictionary, score: Dictionary) -> Dictionary:
	if not active_for(_store, _route) or _attempt.is_empty() or not is_instance_valid(scene) or scene.get_instance_id() != _issued_scene or scene._terminal != terminal:
		return {}
	if context.get("receipt") != _attempt.receipt or context.get("revision") != _attempt.revision or context.get("route") != _route or context.get("gear") != _entry.gear or context.get("field") != _origin.field:
		return {}
	var source: CombatEncounter = _store.catalog.sectors[_route].encounter
	if source.waves.is_empty() or source.waves[-1].terminal_encounter == null or terminal.scene_file_path != source.waves[-1].terminal_encounter.resource_path:
		return {}
	if _terminal_snapshot.is_empty():
		_terminal_snapshot = CoreOutcome.capture(terminal, context, goal, score)
	return _terminal_snapshot


## Returns the desired persistent unlock prefix, or -1 for a mismatched/stale
## receipt. Standalone can bank ordinary outcomes, never new entitlements.
func entitlement_for(store: Node, snapshot: Dictionary) -> int:
	if _terminal_snapshot.is_empty() or not is_same(snapshot, _terminal_snapshot) or not active_for(store, snapshot.get("route", "")) or _attempt.is_empty() or snapshot.get("receipt") != _attempt.receipt or snapshot.get("revision") != _attempt.revision or snapshot.get("field") != _origin.field or snapshot.get("gear") != _entry.gear:
		return -1
	var existing: int = store.profile.get(PROGRESS_KEY, {}).get("cleared_prefix", 0)
	if _origin.kind == "standalone":
		return existing
	var index := CHAIN.find(_route)
	if _origin.start_route != CHAIN[0] or index > _cleared_prefix:
		return -1
	return maxi(existing, index + 1)


## N05 projection reads the exact current frozen terminal receipt. Latest
## partition rows and ordered chain facts are source-derived, never caller
## supplied, and are not changed until the atomic save has succeeded.
func record_evidence(store: Node, snapshot: Dictionary) -> Dictionary:
	if entitlement_for(store, snapshot) < 0:
		return {}
	var row := {"version": VERSION, "mode": _origin.mode, "origin_kind": _origin.kind,
		"rule": _origin.rule, "field": _origin.field, "qualification": RECORD_CLASS,
		"origin_id": _origin.id, "route": _route, "receipt": snapshot.receipt,
		"revision": snapshot.revision, "score": snapshot.score, "entry_profile": _entry.recovery.id}
	row.make_read_only()
	return row


func projected_chain(store: Node, snapshot: Dictionary) -> Array:
	var row := record_evidence(store, snapshot)
	if row.is_empty() or _origin.kind != "campaign" or _cleared_prefix != _accepted_chain.size():
		return []
	var chain := _accepted_chain.duplicate()
	var index := CHAIN.find(_route)
	if index == chain.size():
		chain.append(row)
	elif index < 0 or index >= chain.size():
		return []
	chain.make_read_only()
	return chain


func accepted(store: Node, snapshot: Dictionary) -> bool:
	if entitlement_for(store, snapshot) < 0:
		return false
	var last := false
	for record in store.profile.get("core_records", {}).get("recent", []):
		if record == snapshot:
			last = true
			break
	if not last:
		return false
	if _origin.kind == "campaign":
		var chain := projected_chain(store, snapshot)
		if chain.is_empty() or int(store.profile.get(PROGRESS_KEY, {}).get("cleared_prefix", 0)) < CHAIN.find(_route) + 1:
			return false
		_accepted_chain = chain
		_cleared_prefix = chain.size()
	_banked_receipt = snapshot.receipt
	return true


func has_banked_attempt(store: Node, route: String) -> bool:
	return active_for(store, route) and not _attempt.is_empty() and _banked_receipt == _attempt.receipt


func next_route(store: Node) -> String:
	var index := CHAIN.find(_route)
	if _fit_only or not has_banked_attempt(store, _route) or index < 0 or index + 1 >= CHAIN.size():
		return ""
	var next: String = CHAIN[index + 1]
	return next if unlocked(store, next) else ""


func continue_to(store: Node, route: String) -> bool:
	if route.is_empty() or next_route(store) != route:
		return false
	_route = route
	_clear_launch()
	return true


func revisit_after_bank(store: Node, route: String) -> bool:
	if not has_banked_attempt(store, route):
		return false
	_clear_launch()
	return true


func _clear_launch() -> void:
	_issued_scene = 0
	_entry = {}
	_attempt = {}
	_banked_receipt = ""
	_terminal_snapshot = {}


func abandon() -> void:
	_active = false
	_clear_launch()
