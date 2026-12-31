extends RefCounted

## E17r private selected-fit admission. Meaningful, previously exercised
## component behaviors are candidates; this is not Cartesian balance proof.
const Catalog := preload("res://profile/sector_catalog.gd")
const Modules := preload("res://profile/module_catalog.gd")
const Utility := preload("res://combat/utility_progression.gd")
const Ledger := preload("res://combat/secondary_specialization.gd")
const Scope := preload("res://rc/private_scope.gd")
const VERSION := 1
const ROUTE := Catalog.ORBITAL.id
const COLONY := Catalog.DEAD_COLONY.id
const CRIMSON := Catalog.CRIMSON.id
const HIVE := Catalog.HIVE.id
const HORIZON := Catalog.HORIZON.id
const ARMADA := Catalog.ARMADA.id
const PATHS := ["Stock", "A", "B"]
const SCENES := {
	"missile_burst": "res://combat/e01_missile_specialization_fixture.tscn",
	"sweep_disc": "res://combat/e02_sweep_specialization_fixture.tscn",
	"warden_missile_rack": "res://combat/e03_rack_specialization_fixture.tscn",
	"relay_pod": "res://combat/e04_relay_specialization_fixture.tscn",
	"rail_capacitor": "res://combat/e05_rail_specialization_fixture.tscn",
	"interceptor_pod": "res://combat/e06_interceptor_specialization_fixture.tscn",
	"signal_dart": "res://combat/e07_signal_specialization_fixture.tscn",
	"anchor_shot": "res://combat/e08_anchor_specialization_fixture.tscn"}
const SECONDARY_LABELS := {
	"missile_burst": ["Precision fan", "Coverage fan"], "sweep_disc": ["Close arc", "Coverage return"],
	"warden_missile_rack": ["Fast narrow lock", "Patient guidance"], "relay_pod": ["Quick near pulse", "Delayed forward cover"],
	"rail_capacitor": ["Rapid line", "Deliberate alignment"], "interceptor_pod": ["Reach zone", "Wide cone"],
	"signal_dart": ["Snap mark", "Patient mark"], "anchor_shot": ["Close reaction line", "Planned interception"]}
const UTILITY_PATHS := {
	Utility.RIG: ["Stock", "A", "B"], Utility.ENGINE: ["Stock", "A", "B"],
	Utility.Focus.ID: ["A", "B"], Utility.Vector.ID: ["A", "B"], Utility.SHIELD: ["B"],
	Utility.Induction.ID: ["A", "B"], Utility.FLUX: ["A", "B"], Utility.SUPPLY: ["A", "B"]}
const UTILITY_LABELS := {
	Utility.RIG: ["Weapon recovery", "Ammo and score recovery"], Utility.ENGINE: ["Steering precision", "Transit vs firing"],
	Utility.Focus.ID: ["Narrow pattern", "Wide pattern"], Utility.Vector.ID: ["With motion", "Counter motion"],
	Utility.SHIELD: ["Unavailable", "Shield retrieval (cap 3)"], Utility.Induction.ID: ["Fast short travel", "Slow extended travel"],
	Utility.FLUX: ["Slower weapon item", "Faster weapon item"], Utility.SUPPLY: ["Slower ammo item", "Faster ammo item + reach"]}


static func current_draft(store: Node) -> Dictionary:
	return _current_utility_draft(store, {"gear": store.profile.equipment.duplicate(true), "style": store.profile.equipped_style,
		"choices": store.available_appearance(store.profile, store.profile.equipped_style, store.profile.appearance_choices),
		"secondary_path": "Stock", "utility_path": "Stock"})


static func preset_draft(store: Node, index: int) -> Dictionary:
	if index < 0 or index >= store.profile.preset_slots.size() or store.profile.preset_slots[index] == null:
		return {}
	var preset: Dictionary = store.profile.preset_slots[index]
	# Intentionally raw: do not call the Legacy preset's starter-substitution
	# resolution. A stale/locked ID remains visible and explicitly unavailable.
	return _current_utility_draft(store, {"gear": preset.gear.duplicate(true), "style": preset.style, "choices": preset.choices.duplicate(true),
		"secondary_path": "Stock", "utility_path": "Stock"})


## Pure migration of an owned retired fitting into its canonical Rig path.
## Raw historical save data and reward receipts remain unchanged.
static func _current_utility_draft(store:Node,draft:Dictionary)->Dictionary:
	var id:String=draft.gear.utility
	if Scope.integrated_identity(store) and Modules.RIG_UPGRADES.has(id) and id in store.profile.owned_modules:
		draft.gear.utility=Utility.RIG
		draft.utility_path=Modules.RIG_UPGRADES[id]
	return draft


## Optional current-profile preference only. Neither selecting a fitting nor
## reading this sidecar may modify career equipment, presets, or rewards.
const LAST_FIT_META := &"core_last_valid_fit"
const LAST_FIT_WRITE_PENDING_META := &"core_last_fit_write_pending"
const FIT_PREFERENCE_VERSION := 1
const FIT_PREFERENCE_MAX_BYTES := 16384

static func preference_path(store:Node)->String:
	# Canonical current campaign only; historical probes, Lab, and temporary
	# failed-save destinations never read or write another preference.
	return store.save_path+".fit.json" if Scope.integrated_store(store) else ""


static func _read_preference(path:String)->Dictionary:
	if path.is_empty() or not FileAccess.file_exists(path):return {}
	var file:=FileAccess.open(path,FileAccess.READ)
	if file==null or file.get_length()<=0 or file.get_length()>FIT_PREFERENCE_MAX_BYTES:return {}
	var parser:=JSON.new()
	if parser.parse(file.get_as_text())!=OK:return {}
	var value:Variant=parser.data
	if value is not Dictionary or value.size()!=2 or value.get("version")!=FIT_PREFERENCE_VERSION or value.get("draft") is not Dictionary:return {}
	return value.draft


static func _write_preference(path:String,draft:Dictionary)->bool:
	if path.is_empty():return false
	if DirAccess.make_dir_recursive_absolute(path.get_base_dir())!=OK:return false
	var temporary:="%s.%d.tmp"%[path,OS.get_process_id()]
	var file:=FileAccess.open(temporary,FileAccess.WRITE)
	if file==null:return false
	file.store_string(JSON.stringify({"version":FIT_PREFERENCE_VERSION,"draft":draft}))
	file.flush()
	var error:=file.get_error()
	file.close()
	if error!=OK or _read_preference(temporary)!=draft:
		DirAccess.remove_absolute(temporary)
		return false
	# Atomic publication; a failed write leaves the previous preference
	# available and does not interfere with the campaign save.
	var published:=DirAccess.rename_absolute(temporary,path)
	if published!=OK:DirAccess.remove_absolute(temporary)
	return published==OK


static func last_valid_draft(store:Node,route:String)->Dictionary:
	if not Scope.integrated_identity(store):return {}
	var draft:Dictionary=store.get_meta(LAST_FIT_META,{})
	if draft.is_empty():
		draft=_read_preference(preference_path(store))
		if not draft.is_empty() and inspect(store,route,draft,true).ok:
			store.set_meta(LAST_FIT_META,draft.duplicate(true))
	if draft.is_empty() or not inspect(store,route,draft,true).ok:return {}
	return draft.duplicate(true)


static func preferred_draft(store:Node,route:String)->Dictionary:
	var previous:=last_valid_draft(store,route)
	return current_draft(store) if previous.is_empty() else previous


static func remember_valid_draft(store:Node,route:String,draft:Dictionary)->void:
	if not Scope.integrated_identity(store) or not inspect(store,route,draft,true).ok:return
	var same:bool=store.get_meta(LAST_FIT_META,{})==draft
	if same and not bool(store.get_meta(LAST_FIT_WRITE_PENDING_META,false)):return
	if not same:store.set_meta(LAST_FIT_META,draft.duplicate(true))
	var path:=preference_path(store)
	if path.is_empty():
		store.set_meta(LAST_FIT_WRITE_PENDING_META,true)
		return
	# A transient optional sidecar failure must not make identical future
	# valid selections permanently skip persistence. No career writes.
	if _read_preference(path)==draft or _write_preference(path,draft):
		if store.has_meta(LAST_FIT_WRITE_PENDING_META):store.remove_meta(LAST_FIT_WRITE_PENDING_META)
	else:store.set_meta(LAST_FIT_WRITE_PENDING_META,true)

static func inspect(store: Node, route: String, draft: Dictionary, live_route := false) -> Dictionary:
	if not is_instance_valid(store) or store.is_inside_tree() or (not store.save_path.begins_with("user://c16-probe/") and not preload("res://rc/private_scope.gd").default_store(store)):
		return _deny("Only the isolated internal fitting store is supported")
	if route != ROUTE and not (live_route and route in [COLONY, CRIMSON, HIVE, HORIZON, ARMADA]):
		return _deny("This authored rank-proof library is only admitted for the named internal route")
	if draft.size() != 5 or draft.get("gear") is not Dictionary or draft.gear.size() != Modules.SLOT_MODULES.size() or draft.get("choices") is not Dictionary:
		return _deny("Select all three owned equipment IDs and appearance")
	for slot in Modules.SLOT_MODULES:
		var id: Variant = draft.gear.get(slot)
		if id is not String or id not in Modules.SLOT_MODULES[slot] or id not in store.profile.owned_modules:
			return _deny("Unavailable or unowned %s: %s. Select explicitly." % [slot, str(id)])
	if Scope.integrated_identity(store) and draft.gear.utility not in Modules.ACTIVE_UTILITIES:
		return _deny("Recovered Rig upgrade; equip Standard Rig and choose its path.")
	if draft.get("style") is not String or draft.style not in store.profile.owned_styles or store.available_appearance(store.profile, draft.style, draft.choices) != draft.choices:
		return _deny("Unavailable saved appearance. Select a current compatible fit.")
	var gear: Dictionary = draft.gear
	var secondary_path: Variant = draft.get("secondary_path")
	var utility_path: Variant = draft.get("utility_path")
	if secondary_path not in PATHS or not SCENES.has(gear.secondary):
		return _deny("Select an admitted secondary path")
	if not UTILITY_PATHS.has(gear.utility) or utility_path not in UTILITY_PATHS[gear.utility]:
		if gear.utility == Utility.SHIELD and utility_path == "A":
			return _deny("Shield Carrier A opens a fourth slot; rejected. Retrieval B retains the cap of three.")
		return _deny("This utility has no admitted Core role for that path. Select its candidate A/B or a compatible stock utility.")
	if gear.utility == Utility.Focus.ID and not Utility.Focus.supports(gear.primary):
		return _deny("Focus Lens cannot alter Threadbeam's actual ray")
	if gear.utility == Utility.Vector.ID and not Utility.Vector.supports(gear.primary):
		return _deny("Vector Lens cannot steer Threadbeam's actual ray")
	if gear.utility == Utility.Induction.ID and (secondary_path != "Stock" or not Utility.Induction.supports(gear.secondary)):
		return _deny("Induction admits only stock Burst, Rack, Rail or Signal Dart, never their ranked streams")
	var frozen: Dictionary = draft.duplicate(true)
	frozen.gear.make_read_only()
	frozen.choices.make_read_only()
	frozen["version"] = VERSION
	frozen["route"] = route
	frozen["status"] = _fit_status(route)
	frozen.make_read_only()
	return {"ok": true, "fit": frozen, "reason": "Internal candidate; no public balance or universal pair approval"}


static func verify(store: Node, route: String, fit: Dictionary, live_route := false) -> bool:
	if not fit.is_read_only() or fit.size() != 8 or fit.get("gear") is not Dictionary or not fit.gear.is_read_only() or fit.get("choices") is not Dictionary or not fit.choices.is_read_only() or fit.get("version") != VERSION or fit.get("route") != route or fit.get("status") != (_fit_status(route)):
		return false
	var draft := fit.duplicate()
	for key in ["version", "route", "status"]: draft.erase(key)
	var actual := inspect(store, route, draft, live_route)
	return actual.ok and actual.fit == fit


static func scene_for(fit: Dictionary) -> PackedScene:
	return load(SCENES[fit.gear.secondary]) as PackedScene if SCENES.has(fit.get("gear", {}).get("secondary", "")) else null


static func secondary_enum(path: String) -> Ledger.Path:
	return Ledger.Path.A if path == "A" else (Ledger.Path.B if path == "B" else Ledger.Path.STOCK)


## C26 actual authored fitting proof mapping. Only a verified named
## Colony manifest can supply these distinct source roles. No prefix stripping
## or copying the Orbital marks to a different encounter.
static func colony_proofs(manifest: Dictionary) -> Dictionary:
	if not load("res://combat/pressure/dead_colony_trial_library.gd").verify_live(manifest): return _deny("Unverified Colony proof manifest")
	var encounter: CombatEncounter = manifest.encounter
	if encounter.waves.size() != 7: return _deny("Colony proof wave count")
	for i in [0, 1, 2, 3, 4, 5]:
		if manifest.receipts[i].wave != encounter.waves[i].id: return _deny("Colony proof receipt differs")
	for fact in [[1, &"p01_rook_carrier", false], [4, &"p04_gantry_relay", false], [1, &"p01_salvage_escort", true], [4, &"p04_gantry_left", true]]:
		var present := false
		for actor in encounter.waves[fact[0]].spawns:
			if actor.id == fact[1] and (not fact[2] or actor.attack_at_seconds > 0.0): present = true
		if not present: return _deny("Colony exact actor proof missing: " + String(fact[1]))
	var secondary: Array[Dictionary] = [
		{"id": &"colony_approach_clear", "wave": encounter.waves[0].id, "kind": &"clear"},
		{"id": &"colony_carrier", "wave": encounter.waves[1].id, "kind": &"priority", "source": &"p01_rook_carrier"},
		{"id": &"colony_loading_clear", "wave": encounter.waves[3].id, "kind": &"clear"},
		{"id": &"colony_gantry_relay", "wave": encounter.waves[4].id, "kind": &"priority", "source": &"p04_gantry_relay"}]
	var wing := [encounter.waves[2].id, encounter.waves[5].id]
	var priority := {encounter.waves[1].id: &"p01_salvage_escort", encounter.waves[4].id: &"p04_gantry_left"}
	secondary.make_read_only()
	wing.make_read_only()
	priority.make_read_only()
	return {"ok": true, "secondary": secondary, "wing": wing, "priority": priority}


static func _fit_status(route: String) -> String:
	if route == ARMADA: return "guarded_armada_candidate"
	if route == HORIZON: return "guarded_horizon_candidate"
	if route == HIVE: return "guarded_hive_candidate"
	return "guarded_crimson_candidate" if route == CRIMSON else ("guarded_colony_candidate" if route == COLONY else "guarded_orbital_candidate")

## Actual independent source marks for the original Crimson route. Priority
## marks are named actors, never an arbitrary kill count or reused Orbital IDs.
static func crimson_proofs(manifest: Dictionary) -> Dictionary:
	if not load("res://combat/pressure/crimson_trial_library.gd").verify(manifest): return _deny("Unverified Crimson proof manifest")
	var encounter: CombatEncounter = manifest.encounter
	for fact in [[2, &"escort_relay", false], [4, &"beacon_bastion", false], [0, &"inlet_lead", true], [1, &"signal_needle", true]]:
		if not encounter.waves[fact[0]].spawns.any(func(actor) -> bool: return actor.id == fact[1] and (not fact[2] or actor.attack_at_seconds > 0.0)): return _deny("Missing Crimson proof actor")
	var secondary: Array[Dictionary] = [
		{"id": &"crimson_inlet_clear", "wave": &"red_inlet", "kind": &"clear"},
		{"id": &"crimson_escort_relay", "wave": &"escort_blind", "kind": &"priority", "source": &"escort_relay"},
		{"id": &"crimson_crosswind_clear", "wave": &"crosswind", "kind": &"clear"},
		{"id": &"crimson_beacon_bastion", "wave": &"beacon_approach", "kind": &"priority", "source": &"beacon_bastion"}]
	var wing := [&"escort_blind", &"beacon_approach"]
	var priority := {&"red_inlet": &"inlet_lead", &"split_signal": &"signal_needle"}
	secondary.make_read_only()
	wing.make_read_only()
	priority.make_read_only()
	return {"ok": true, "secondary": secondary, "wing": wing, "priority": priority}


static func hive_proofs(manifest: Dictionary) -> Dictionary:
	if not load("res://combat/pressure/hive_trial_library.gd").verify(manifest): return _deny("Unverified Hive proof manifest")
	var encounter: CombatEncounter = manifest.encounter
	for fact in [[1, &"left_signal", false], [4, &"corridor_signal", false], [2, &"center", true], [3, &"diver", true]]:
		if not encounter.waves[fact[0]].spawns.any(func(actor) -> bool: return actor.id == fact[1] and (not fact[2] or actor.attack_at_seconds > 0.0)): return _deny("Missing Hive proof actor")
	var secondary: Array[Dictionary] = [
		{"id": &"hive_outer_clear", "wave": &"outer_comb", "kind": &"clear"},
		{"id": &"hive_split_signal", "wave": &"split_brood", "kind": &"priority", "source": &"left_signal"},
		{"id": &"hive_shedding_clear", "wave": &"shedding_chamber", "kind": &"clear"},
		{"id": &"hive_corridor_signal", "wave": &"queens_corridor", "kind": &"priority", "source": &"corridor_signal"}]
	var wing := [&"outer_comb", &"queens_corridor"]
	var priority := {&"feeding_lane": &"center", &"shedding_chamber": &"diver"}
	secondary.make_read_only()
	wing.make_read_only()
	priority.make_read_only()
	return {"ok": true, "secondary": secondary, "wing": wing, "priority": priority}


static func horizon_proofs(manifest:Dictionary)->Dictionary:
	if not load("res://combat/pressure/horizon_trial_library.gd").verify(manifest):return _deny("Unverified Horizon proof manifest")
	var encounter:CombatEncounter=manifest.encounter
	for fact in [[1,&"flyby_rook",true],[2,&"pocket_rook",true],[3,&"east_lens",false]]:
		if not encounter.waves[fact[0]].spawns.any(func(actor)->bool:return actor.id==fact[1] and (not fact[2] or actor.attack_at_seconds>0.0)):return _deny("Missing Horizon proof actor")
	var secondary:Array[Dictionary]=[
		{"id":&"horizon_rim_clear","wave":&"gate_rim","kind":&"clear"},
		{"id":&"horizon_flyby_rook","wave":&"flyby","kind":&"priority","source":&"flyby_rook"},
		{"id":&"horizon_east_lens","wave":&"lens_array","kind":&"priority","source":&"east_lens"},
		{"id":&"horizon_anchor_clear","wave":&"anchor_bridge","kind":&"clear"}]
	var wing:=[&"lagrange_pocket",&"lens_array"]
	var priority:={&"flyby":&"flyby_rook",&"lagrange_pocket":&"pocket_rook"}
	secondary.make_read_only()
	wing.make_read_only()
	priority.make_read_only()
	return {"ok":true,"secondary":secondary,"wing":wing,"priority":priority}


static func armada_proofs(manifest:Dictionary)->Dictionary:
	if not load("res://combat/pressure/armada_trial_library.gd").verify(manifest):return _deny("Unverified Armada proof manifest")
	var encounter:CombatEncounter=manifest.encounter
	for fact in [[1,&"outer_signal",false],[1,&"beacon_bastion",true],[0,&"signal_wing",true]]:
		if not encounter.waves[fact[0]].spawns.any(func(actor)->bool:return actor.id==fact[1] and (not fact[2] or actor.attack_at_seconds>0.0)):return _deny("Missing Armada proof actor")
	var secondary:Array[Dictionary]=[
		{"id":&"armada_picket_clear","wave":&"picket_line","kind":&"clear"},
		{"id":&"armada_relay_signal","wave":&"relay_wall","kind":&"priority","source":&"outer_signal"},
		{"id":&"armada_relay_bastion","wave":&"relay_wall","kind":&"priority","source":&"beacon_bastion"},
		{"id":&"armada_fleet_clear","wave":&"fleet_gate","kind":&"clear"}]
	var wing:=[&"picket_line",&"fleet_gate"]
	var priority:={&"picket_line":&"signal_wing",&"relay_wall":&"beacon_bastion"}
	secondary.make_read_only()
	wing.make_read_only()
	priority.make_read_only()
	return {"ok":true,"secondary":secondary,"wing":wing,"priority":priority}


static func _deny(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason}
