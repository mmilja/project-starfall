extends RefCounted
const Facts := preload("res://profile/recovery_record_facts.gd")

## N04 private in-process campaign provenance. No saved active session or
## public launch entry. Only the guarded title's explicit actions mint origins.
const SourceEvidence:=preload("res://profile/strategy_source_evidence.gd")
const Catalog := preload("res://profile/sector_catalog.gd")
const Seed := preload("res://combat/core_attempt_seed.gd")
const Run := preload("res://combat/run_state.gd")
const CoreOutcome := preload("res://profile/core_outcome.gd")
const Terminal := preload("res://combat/terminal_encounter.gd")
const Fit := preload("res://profile/core_fit_contract.gd")
const RankCarry := preload("res://profile/campaign_rank_carry.gd")
const VERSION := 1
const RECORD_CLASS := "guarded_terminal_probe_v1"
const LIVE_RECORD_CLASS := "guarded_normal_live_candidate_v1"
const HARDENED_RECORD_CLASS := "guarded_normal_live_candidate_v2"
const RC2_RECORD_CLASS := "guarded_normal_live_candidate_v3"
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
var _rank_evidence := {}
var _active := false
var _fit_only := false
var _live_qualification := false
var _hardening_pacing:=false
var _rc2_candidate:=false
var _rc3_strategy_candidate:=false
var _strategy_evidence:Dictionary={}
var _lab_rank := 0
var _diagnostic_seed := {}
var _lab_strategy_domain:StringName=&""
var _recovery_comparison := false
var _colony_options := {}
var _carried_fit := {}
var _allocator := Seed.new()


static func isolated(store: Node) -> bool:
	return is_instance_valid(store) and not store.is_inside_tree() and (store.save_path.begins_with("user://c16-probe/") or preload("res://rc/private_scope.gd").default_store(store))


static func unlocked(store: Node, route: String) -> bool:
	if not isolated(store) or route not in CHAIN:
		return false
	var index := CHAIN.find(route)
	if index == 0:
		return true
	# Previously accessible historical routes stay accessible. Generic Core
	# route records are deliberately not entitlement or campaign provenance.
	return int(store.profile.get(PROGRESS_KEY, {}).get("cleared_prefix", 0)) >= index or store.profile.sector_records.has(CHAIN[index - 1])


static func from_title(store: Node, route: String, campaign: bool, fitting_only := false, live_qualification := false, diagnostic_root := "", recovery_comparison := false, colony_options: Dictionary = {}, hardened:=false) -> RefCounted:
	if not isolated(store) or bool(store.get_meta("starfall_lab", false)) or not unlocked(store, route) or (campaign and route != CHAIN[0]) or (fitting_only and (campaign or route != Fit.ROUTE or live_qualification)) or (live_qualification and route not in [Fit.ROUTE, Fit.COLONY, Fit.CRIMSON, Fit.HIVE, Fit.HORIZON, Fit.ARMADA]):
		return null
	if hardened and (not live_qualification or fitting_only or recovery_comparison or not colony_options.is_empty()):return null
	var diagnostic := {}
	if recovery_comparison and (diagnostic_root.is_empty() or route != Fit.ROUTE): return null
	if not colony_options.is_empty():
		if route != Fit.COLONY or diagnostic_root.is_empty() or colony_options.size() != 2 or colony_options.get("entry") not in ["baseline", "carryover"] or colony_options.get("pace") not in ["baseline", "early_furnace", "tail_only", "combined"]: return null
	if not diagnostic_root.is_empty():
		# An exact private replay starts an explicitly isolated standalone
		# candidate, never an authentic campaign nor a public Retry.
		if campaign or fitting_only or not live_qualification or not store.profile.get("core_records", {}).is_empty(): return null
		diagnostic = Seed.derive(diagnostic_root, Seed.NORMAL)
		if diagnostic.is_empty(): return null
	var session := new()
	session._store = store
	session._route = route
	session._origin = {"version": VERSION, "id": Crypto.new().generate_random_bytes(16).hex_encode(),
		"kind": "campaign" if campaign else "standalone", "mode": "normal", "rule": "CoreV1", "field": "Classic", "start_route": route}
	session._origin.make_read_only()
	session._active = true
	session._fit_only = fitting_only
	session._live_qualification = live_qualification
	session._hardening_pacing=hardened
	session._rc2_candidate=hardened and preload("res://rc/private_scope.gd").integrated_store(store)
	session._rc3_strategy_candidate=session._rc2_candidate and bool(store.get_meta("starfall_rc3_strategy",false))
	session._diagnostic_seed = diagnostic
	session._recovery_comparison = recovery_comparison
	session._colony_options = colony_options.duplicate()
	session._colony_options.make_read_only()
	return session


static func from_lab(store: Node, route: String, rank: int, extended:=false) -> RefCounted:
	if not preload("res://rc/private_scope.gd").lab_store(store) or route not in CHAIN or rank < 1 or rank > (20 if extended else 10):
		return null
	var session := new()
	session._store = store
	session._route = route
	session._lab_rank = rank
	session._origin = {"version":VERSION,"id":Crypto.new().generate_random_bytes(16).hex_encode(),"kind":"lab","mode":"normal","rule":"CoreV1","field":"Classic","start_route":route}
	session._origin.make_read_only()
	session._active = true
	session._live_qualification = true
	session._hardening_pacing = true
	return session


func is_fit_qualification() -> bool:
	return _fit_only


func is_live_qualification() -> bool:
	return _live_qualification

func is_rc2_candidate()->bool:
	return _rc2_candidate and _live_qualification and _hardening_pacing and preload("res://rc/private_scope.gd").integrated_store(_store)

# Save Retry can temporarily target a blocked path. The source identity is
# frozen on admission; record validation never changes it during retry.
func rc2_source_admitted()->bool:return _rc2_candidate

func authorizes_rc2(source:Dictionary,scene:Node)->bool:
	return source.get("pressure_revision",0)==preload("res://rc/private_scope.gd").campaign_pressure(_store) and _rc2_candidate and preload("res://rc/private_scope.gd").integrated_identity(_store) and _active and is_instance_valid(scene) and scene.get_instance_id()==_issued_scene and scene._normal_campaign==self and not _attempt.is_empty() and not source.get("historical_normal",false) and not source.get("historical_paced",false) and source.get("route")==_route and source.get("recipe")==load("res://combat/pressure/rc2_dynamic_library.gd").NormalRecipes.get(_route) and source.get("seed")=="%016x"%_attempt.seed.enemy



func strategy_rules()->Dictionary:
	return load("res://combat/strategy/campaign_strategy_recipe.gd").rules(_route,Seed.NORMAL) if _rc3_strategy_candidate else {}


func authorizes_strategy(candidate:Dictionary,scene:Node)->bool:
	if strategy_rules().is_empty() or not is_instance_valid(scene):return false
	var base:Dictionary=scene.private_rc2_manifest()
	return authorizes_rc2(base,scene) and load("res://combat/strategy/campaign_strategy_recipe.gd").verify(candidate,base,_attempt.seed)


func authorizes_return(certificate:Dictionary,scene:Node)->bool:
	if not is_instance_valid(scene):return false
	var strategy:Dictionary=scene.private_strategy_manifest()
	return authorizes_strategy(strategy,scene) and is_same(strategy,scene._waves._strategy_manifest) and not certificate.is_empty() and certificate==strategy.get("return_certificate",{})


func authorizes_demo(base:CombatEncounter,specs:Array,scene:Node)->bool:
	if not is_instance_valid(scene):return false
	var strategy:Dictionary=scene.private_strategy_manifest()
	return authorizes_strategy(strategy,scene) and is_same(strategy,scene._waves._strategy_manifest) and is_same(base,strategy.get("demo_base")) and specs==strategy.get("demo_specs",[]) and not specs.is_empty()


func authorizes_terminal_demo(scene:Node,terminal:Node)->bool:
	if not is_instance_valid(scene) or not is_instance_valid(terminal) or scene._terminal!=terminal or terminal.run!=scene.run:return false
	var strategy:Dictionary=scene.private_strategy_manifest()
	return authorizes_strategy(strategy,scene) and is_same(strategy,scene._waves._strategy_manifest) and strategy.has("demo_specs") and strategy.encounter.waves.back().terminal_encounter!=null and terminal.scene_file_path==strategy.encounter.waves.back().terminal_encounter.resource_path and scene._waves._equipment_demo_gates.values().any(func(g):return g.terminal_scene_path==terminal.scene_file_path)


func authorizes_terminal_demo_bank(terminal:Node,context:Dictionary)->bool:
	var scene:=instance_from_id(_issued_scene) as Node
	if not authorizes_terminal_demo(scene,terminal) or terminal._demo_salvage_director!=scene._waves or not terminal._offered_salvage.is_read_only() or not terminal.survivors.is_read_only() or not terminal.final_hp.is_read_only():return false
	if context.get("receipt")!=_attempt.receipt or context.get("revision")!=_attempt.revision or context.get("route")!=_route or context.get("gear")!=_entry.gear or context.get("field")!=_origin.field:return false
	var strategy:Dictionary=scene.private_strategy_manifest()
	var budget=scene._waves.budget
	if budget==null or budget.failed or not budget.ended or budget.resolved_q!=strategy.total_q or budget._receipts!=strategy.receipts or scene.encounter!=strategy.encounter or scene._waves._encounter!=strategy.encounter:return false
	if not scene._waves.equipment_demo_bank_valid(strategy.demo_specs,terminal.run.pending_unlocks,scene._range.capsule_trace,terminal):return false
	for id in terminal.salvage_ids().values():
		if terminal.run.pending_unlocks.has(id) and terminal.confirmed_id!=id:return false
	return true


func live_route_supported(route: String) -> bool:
	return _live_qualification and route in [Fit.ROUTE, Fit.COLONY, Fit.CRIMSON, Fit.HIVE, Fit.HORIZON, Fit.ARMADA]


func origin() -> Dictionary:
	return _origin


func attempt() -> Dictionary:
	return _attempt


func active_for(store: Node, route: String) -> bool:
	return _active and store == _store and route == _route and (unlocked(store, route) or (_lab_rank > 0 and preload("res://rc/private_scope.gd").lab_store(store)))


func can_brief(store: Node, route: String) -> bool:
	return active_for(store, route) and _issued_scene == 0


func bind_sortie(store: Node, route: String, scene: Node, fit: Dictionary = {}) -> bool:
	if not can_brief(store, route) or not is_instance_valid(scene) or scene.is_inside_tree():
		return false
	var selected_mode := _fit_only or _live_qualification
	if selected_mode != (not fit.is_empty()) or (selected_mode and not Fit.verify(store, route, fit, _live_qualification)) or (_live_qualification and not live_route_supported(route)):
		return false
	var gear: Dictionary = store.resolved_equipment(store.profile) if not selected_mode else fit.gear.duplicate()
	gear.make_read_only()
	var owned: Array = store.profile.owned_modules.duplicate()
	owned.make_read_only()
	var style: String = store.profile.equipped_style if not selected_mode else fit.style
	var choices: Dictionary = store.available_appearance(store.profile, style, store.profile.appearance_choices) if not selected_mode else fit.choices.duplicate()
	choices.make_read_only()
	# Each route has a separate profile identity; the C18 baseline starts at
	# the existing Core candidate until C25r–C30r qualify live numeric profiles.
	# No selected finish or drop value is implied by this entry contract.
	var recovery := {"version": VERSION, "id": route + (":normal_fit_candidate_v1" if _fit_only else ":normal_entry_candidate_v1"), "entry_tier": Run.CORE_ENTRY_TIER,
		"expected_finish_tier": null, "adaptive_drop_profile": null, "shield_start": 0, "shield_cap": 3,
		"secondary_stock": 1 if gear.secondary in ["rail_capacitor", "warden_missile_rack", "interceptor_pod", "sweep_disc"] else Run.MAX_MISSILE_CHARGES}
	if _live_qualification:
		recovery.id = route + (":normal_live_candidate_v3" if _rc2_candidate else (":normal_live_candidate_v2" if _hardening_pacing else ":normal_live_candidate_v1"))
		if _hardening_pacing:recovery.pacing_version=1
		if route == Fit.ROUTE:
			# Existing C04 paper candidate, not final balance.
			recovery.entry_tier = Facts.ORBITAL_ENTRY_TIER
			recovery.expected_finish_tier = Facts.ORBITAL_EXPECTED_FINISH_TIER
			recovery.adaptive_drop_profile = Facts.ORBITAL_CALIBRATION_PROFILE_ID if _recovery_comparison else Facts.ORBITAL_PROFILE_ID
			recovery.base_chance = Facts.ORBITAL_CALIBRATION_BASE if _recovery_comparison else preload("res://combat/adaptive_recovery.gd").BASE
		elif route == Fit.COLONY:
			# Candidate uses measured preceding T6 median and the existing
			# C23 relative progression curve. Only private comparisons vary it.
			var entry_mode: String = _colony_options.get("entry", "carryover")
			recovery.entry_tier = 3 if entry_mode == "baseline" else 6
			recovery.expected_finish_tier = 8
			recovery.adaptive_drop_profile = Facts.RECOVERY_BASELINE_PROFILE if entry_mode == "baseline" else Facts.RECOVERY_CARRYOVER_PROFILE
			recovery.pace = _colony_options.get("pace", "combined")
			recovery.base_chance = preload("res://combat/adaptive_recovery.gd").BASE
		elif route == Fit.CRIMSON:
			# C26 measured 24 T6 entries finish median T8.5; round down
			# to retain ordinary headroom rather than promise permanent power.
			recovery.entry_tier = 8
			recovery.expected_finish_tier = 9
			recovery.adaptive_drop_profile = Facts.RECOVERY_CRIMSON_PROFILE
			recovery.base_chance = preload("res://combat/adaptive_recovery.gd").BASE
		elif route == Fit.HIVE:
			# C27's ordinary paired median was T8, not the paper T9.
			# Keep that actual entry plateau while the pressure ramp is held.
			recovery.entry_tier = 8
			recovery.expected_finish_tier = 9
			recovery.adaptive_drop_profile = Facts.RECOVERY_HIVE_PROFILE
			recovery.base_chance = preload("res://combat/adaptive_recovery.gd").BASE
		elif route == Fit.HORIZON:
			# Actual C28 median T9; retain headroom to T10, not protected power.
			recovery.entry_tier = 9
			recovery.expected_finish_tier = 10
			recovery.adaptive_drop_profile = Facts.RECOVERY_HORIZON_PROFILE
			recovery.base_chance = preload("res://combat/adaptive_recovery.gd").BASE
		else:
			# Actual C29 ordinary median T9; final T10 expectation remains
			# provisional and is not a guaranteed floor or free boss power.
			recovery.entry_tier = 9
			recovery.expected_finish_tier = 10
			recovery.adaptive_drop_profile = Facts.RECOVERY_ARMADA_PROFILE
			recovery.base_chance = preload("res://combat/adaptive_recovery.gd").BASE
	if _lab_rank > 0: recovery.entry_tier = _lab_rank
	if (_rc2_candidate and bool(store.get_meta("starfall_rc2_paced_expert",false))) or (_lab_rank>0 and scene._extended_lab_cap==20):recovery.supported_cap=20
	if _rank_carry_enabled():
		var carried_tier:=_entry_with_rank_carry(route,recovery.entry_tier)
		if carried_tier<0:return false
		recovery.entry_tier=carried_tier
	recovery.make_read_only()
	_entry = {"route": route, "gear": gear, "owned": owned, "style": style, "choices": choices, "recovery": recovery}
	if selected_mode:
		_entry["fitting"] = fit
	_entry.make_read_only()
	_issued_scene = scene.get_instance_id()
	return true


# Read-only briefing fact. Admission continues through bind_sortie and
# independently evaluates the same rank-carry rule. This does not create
# a receipt, allocate a seed, select equipment or mutate the session.
func briefing_entry_tier(store:Node,route:String)->int:
	if not can_brief(store,route) or not _rc2_candidate:return -1
	var index:=CHAIN.find(route)
	if index<0:return -1
	return _entry_with_rank_carry(route,RankCarry.NORMAL_BASE[index])


func _entry_with_rank_carry(route:String,authored:int)->int:
	if not _rank_carry_enabled():return authored
	var index:=CHAIN.find(route)
	if index<0 or authored!=RankCarry.NORMAL_BASE[index]:return -1
	if index==0:return authored
	if _accepted_chain.size()<index:return -1
	var prior:Dictionary=_accepted_chain[index-1]
	if prior.origin_id!=_origin.id or prior.route!=CHAIN[index-1] or not RankCarry.valid(prior.get("rank_carry"),RankCarry.NORMAL_BASE[index-1],20):return -1
	return maxi(authored,prior.rank_carry.end)


func _rank_carry_enabled()->bool:
	return _rc2_candidate and _origin.get("kind")=="campaign" and bool(_store.get_meta("starfall_rc2_paced_expert",false)) and bool(_store.get_meta("starfall_rc3_rank_carry",false))


func begin_attempt(store: Node, route: String, scene: Node) -> Dictionary:
	if not active_for(store, route) or not is_instance_valid(scene) or scene.get_instance_id() != _issued_scene or _entry.is_empty():
		return {}
	var previous_root: String = _attempt.get("receipt", "")
	var domain:StringName=_lab_strategy_domain if _origin.get("kind")=="lab" and preload("res://rc/private_scope.gd").lab_store(store) and _lab_strategy_domain in [Seed.NORMAL,Seed.BULLET_CAMPAIGN] else Seed.NORMAL
	var seed := _allocator.allocate(domain) if _diagnostic_seed.is_empty() else _diagnostic_seed
	if domain!=Seed.NORMAL and seed.get("director")!=domain:seed=Seed.derive(seed.root,domain)
	_diagnostic_seed = {}
	if preload("res://rc/private_scope.gd").campaign_pressure(store)==20:
		seed=load("res://rc/rc7_cyclic_seed_bank.gd").choose(route,domain,[previous_root])
		if seed.is_empty():return {}
	else:
		while seed.root == previous_root:
			seed = _allocator.allocate(domain)
	_attempt = {"origin": _origin, "route": route, "entry": _entry, "seed": seed,
		"receipt": seed.root, "revision": store.core_revision()}
	_attempt.make_read_only()
	_banked_receipt = ""
	_terminal_snapshot = {}
	_rank_evidence = {}
	_strategy_evidence = {}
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
	if _rc2_candidate:
		# Authentic new source version: never accept a historical or Lab
		# terminal, disconnected source, partial budget or fabricated seed.
		var expanded:Dictionary=scene.private_rc2_manifest()
		var budget=scene._waves.budget
		if not authorizes_rc2(expanded,scene) or not load("res://combat/pressure/rc2_dynamic_library.gd").verify(expanded):return {}
		var admitted:Dictionary=expanded
		var strategy:Dictionary=scene.private_strategy_manifest()
		if not strategy_rules().is_empty():
			if not authorizes_strategy(strategy,scene) or not is_same(strategy,scene._waves._strategy_manifest):return {}
			admitted=strategy
			if strategy.has("return_certificate") and not scene._waves.return_reserve_completed(strategy.return_certificate):return {}
			if strategy.has("demo_specs") and not scene._waves.equipment_demo_bank_valid(strategy.demo_specs,terminal.run.pending_unlocks,scene._range.capsule_trace,terminal):return {}
		elif not strategy.is_empty() or not scene._waves._strategy_manifest.is_empty():return {}
		if budget==null or budget.failed or not budget.ended or budget.resolved_q!=admitted.total_q or budget._receipts!=admitted.receipts or scene._waves.wave_index!=admitted.encounter.waves.size() or scene.encounter!=admitted.encounter or scene._waves._encounter!=admitted.encounter:return {}
		if not strategy.is_empty() and _terminal_snapshot.is_empty():
			_strategy_evidence=SourceEvidence.capture(strategy)
			if _strategy_evidence.is_empty():return {}
	elif _live_qualification:
		# A real C25 route receipt requires the actual complete live debit,
		# not an injected terminal probe or a disconnected historical clear.
		var budget = scene._waves.budget
		if not live_route_supported(_route) or budget == null or not budget.ended or budget.failed or scene._waves.wave_index != source.waves.size(): return {}
		if _route == Fit.ROUTE:
			var manifest: Dictionary = scene.orbital_qualification_manifest()
			if budget.resolved_q != (365 if _hardening_pacing else load("res://combat/pressure/orbital_trial_library.gd").TOTAL) or manifest.has("pacing_version")!=_hardening_pacing or manifest.get("seed") != "%016x" % _attempt.seed.enemy or not load("res://combat/pressure/orbital_trial_library.gd").verify(manifest): return {}
		elif _route == Fit.COLONY:
			var manifest: Dictionary = scene.colony_qualification_manifest()
			if budget.resolved_q != (291 if _hardening_pacing else 266) or manifest.has("pacing_version")!=_hardening_pacing or manifest.get("qualification_seed") != "%016x" % _attempt.seed.enemy or manifest.get("pace") != _entry.recovery.pace or not load("res://combat/pressure/dead_colony_trial_library.gd").verify_live(manifest): return {}
		elif _route == Fit.CRIMSON:
			var manifest: Dictionary = scene.crimson_qualification_manifest()
			if budget.resolved_q != load("res://combat/pressure/crimson_trial_library.gd").TOTAL or manifest.has("pacing_version")!=_hardening_pacing or manifest.get("seed") != "%016x" % _attempt.seed.enemy or not load("res://combat/pressure/crimson_trial_library.gd").verify(manifest): return {}
		elif _route == Fit.HIVE:
			var manifest: Dictionary = scene.hive_qualification_manifest()
			if budget.resolved_q != load("res://combat/pressure/hive_trial_library.gd").TOTAL or manifest.get("seed") != "%016x" % _attempt.seed.enemy or not load("res://combat/pressure/hive_trial_library.gd").verify(manifest): return {}
		elif _route == Fit.HORIZON:
			var manifest: Dictionary = scene.horizon_qualification_manifest()
			if budget.resolved_q != load("res://combat/pressure/horizon_trial_library.gd").TOTAL or manifest.get("seed") != "%016x" % _attempt.seed.enemy or not load("res://combat/pressure/horizon_trial_library.gd").verify(manifest): return {}
		else:
			var manifest: Dictionary = scene.armada_qualification_manifest()
			if budget.resolved_q != load("res://combat/pressure/armada_trial_library.gd").TOTAL or manifest.get("seed") != "%016x" % _attempt.seed.enemy or not load("res://combat/pressure/armada_trial_library.gd").verify(manifest): return {}
	if _terminal_snapshot.is_empty():
		var captured:=CoreOutcome.capture(terminal, context, goal, score,self)
		if captured.is_empty():return {}
		if _rank_carry_enabled():
			var index:=CHAIN.find(_route)
			var prior:Dictionary=_accepted_chain[index-1] if index>0 and _accepted_chain.size()>=index else {}
			if terminal.run!=scene.run or scene.run.primary_tier_cap!=20:return {}
			var proof:=RankCarry.capture(_entry.recovery.entry_tier,terminal.run.primary_tier,20,prior.get("receipt",""),RankCarry.NORMAL_BASE[index])
			if proof.is_empty() or not RankCarry.linked(proof,RankCarry.NORMAL_BASE[index],20,prior.get("rank_carry",{}),prior.get("receipt","")):return {}
			_rank_evidence=proof
		_terminal_snapshot=captured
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
		"rule": _origin.rule, "field": _origin.field, "qualification": (RC2_RECORD_CLASS if _rc2_candidate else (HARDENED_RECORD_CLASS if _hardening_pacing else LIVE_RECORD_CLASS)) if _live_qualification else RECORD_CLASS,
		"origin_id": _origin.id, "route": _route, "receipt": snapshot.receipt,
		"revision": snapshot.revision, "score": snapshot.score, "entry_profile": _entry.recovery.id}
	if not _rank_evidence.is_empty():row.rank_carry=_rank_evidence
	if not _strategy_evidence.is_empty():row.strategy_source=_strategy_evidence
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


## Internal X01 handoff: a saved JSON witness alone is not authority.
## Require the actual same-store, fully banked live Normal session.
func attest_live_completion(store:Node)->Dictionary:
	if not isolated(store) or not active_for(store,CHAIN[-1]) or not _live_qualification or _origin.kind!="campaign" or _cleared_prefix!=CHAIN.size() or _accepted_chain.size()!=CHAIN.size() or _attempt.is_empty() or _banked_receipt!=_attempt.receipt or _accepted_chain.back().receipt!=_banked_receipt:return {}
	var records:=load("res://profile/core_mode_records.gd")
	if not records.live_candidate_completed(store.profile):return {}
	var witness:Dictionary=store.profile[records.KEY].internal_completion
	if witness.origin_id!=_origin.id or witness.ordered_receipts!=_accepted_chain:return {}
	# Existing accepted chain rows and origin are frozen; duplicate the
	# complete witness for the next private control without exposing access.
	var frozen:=witness.duplicate(true)
	for row in frozen.ordered_receipts:row.make_read_only()
	frozen.ordered_receipts.make_read_only()
	frozen.make_read_only()
	return frozen


func carried_fit_draft() -> Dictionary:
	return _carried_fit.duplicate(true)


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
	if _live_qualification and _entry.has("fitting"):
		_carried_fit = _entry.fitting.duplicate(true)
		for key in ["version", "route", "status"]: _carried_fit.erase(key)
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
	_rank_evidence = {}
	_strategy_evidence = {}


func abandon() -> void:
	_active = false
	_carried_fit = {}
	_clear_launch()
