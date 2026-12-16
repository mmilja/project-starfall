extends RefCounted

## N05 versioned sidecar. C16's historical shape and Legacy maps stay intact.
## Guarded terminal probes and fully live route witnesses remain distinct in v1.
const Session := preload("res://profile/normal_campaign_session.gd")
const KEY := "core_mode_records"
const VERSION := 1
const RankCarry := preload("res://profile/campaign_rank_carry.gd")


static func fresh() -> Dictionary:
	return {"version": VERSION, "modes": {"normal": {"campaign": {}, "standalone": {}},
		"expert": {}, "bullet_hell": {}}, "access_prefix_evidence": [], "internal_completion": {}}


## Build the sidecar inside the *same* candidate write as C16 outcomes,
## recovery, and N04 entitlement. No second persistence or live mutation.
static func project(store: Node, candidate: Dictionary, snapshot: Dictionary, session: Session) -> Dictionary:
	var row := session.record_evidence(store, snapshot)
	if row.is_empty():
		return {}
	var records: Dictionary = candidate.get(KEY, fresh()).duplicate(true)
	records.modes.normal[row.origin_kind][row.route] = row
	if row.origin_kind == "campaign":
		var chain := session.projected_chain(store, snapshot)
		if chain.is_empty():
			return {}
		# Retain the longest actually observed contiguous access evidence, not
		# weaker later runs or disconnected historical clear flags.
		if chain.size() > records.access_prefix_evidence.size() or (chain.size()==records.access_prefix_evidence.size() and row.qualification in [Session.LIVE_RECORD_CLASS,Session.HARDENED_RECORD_CLASS,Session.RC2_RECORD_CLASS] and records.access_prefix_evidence[0].qualification!=row.qualification and (records.access_prefix_evidence[0].qualification!=Session.RC2_RECORD_CLASS or row.qualification==Session.RC2_RECORD_CLASS)):
			records.access_prefix_evidence = chain
		if chain.size() == Session.CHAIN.size() and chain.back().receipt == row.receipt and (records.internal_completion.get("qualification")!=Session.RC2_RECORD_CLASS or row.qualification==Session.RC2_RECORD_CLASS) and (row.qualification in [Session.LIVE_RECORD_CLASS,Session.HARDENED_RECORD_CLASS,Session.RC2_RECORD_CLASS] or records.internal_completion.get("qualification") not in [Session.LIVE_RECORD_CLASS,Session.HARDENED_RECORD_CLASS,Session.RC2_RECORD_CLASS]):
			records.internal_completion = {"version": VERSION, "mode": row.mode, "rule": row.rule,
				"qualification": row.qualification, "public_eligible": false, "origin_id": row.origin_id,
				"ordered_receipts": chain}
	return records


## There is deliberately no public eligibility in the v1 guarded proof.
## The qualified public Normal completion writer/consumer belongs to C30r/N06.
static func publicly_eligible(_profile: Dictionary) -> bool:
	return false


static func live_candidate_completed(profile:Dictionary)->bool:
	var records:Variant=profile.get(KEY,{})
	return records is Dictionary and not records.is_empty() and valid(records,profile) and records.internal_completion.get("qualification") in [Session.LIVE_RECORD_CLASS,Session.HARDENED_RECORD_CLASS,Session.RC2_RECORD_CLASS] and records.internal_completion.get("public_eligible")==false


static func private_live_candidate_completed(store:Node)->bool:
	if not live_candidate_completed(store.profile):return false
	return not preload("res://rc/private_scope.gd").integrated_store(store) or store.profile[KEY].internal_completion.qualification==Session.RC2_RECORD_CLASS


## Validate historical technical witness structure even if a later actual
## Normal run replaces today's latest witness. This is not authorization:
## Expert admission separately requires an in-process accepted Normal origin.
static func valid_live_witness(profile:Dictionary,witness:Variant)->bool:
	if witness is not Dictionary or witness.size()!=7 or witness.get("version")!=VERSION or witness.get("mode")!="normal" or witness.get("rule")!="CoreV1" or witness.get("qualification") not in [Session.LIVE_RECORD_CLASS,Session.HARDENED_RECORD_CLASS,Session.RC2_RECORD_CLASS] or (witness.get("public_eligible") is not bool or witness.public_eligible) or not _hex_id(witness.get("origin_id")):return false
	var chain:Variant=witness.get("ordered_receipts")
	var core:Dictionary=profile.get("core_records",{})
	return not core.is_empty() and _valid_chain(chain,core,{},{}) and chain.size()==Session.CHAIN.size() and chain[0].origin_id==witness.origin_id and chain[0].qualification==witness.qualification


static func _hex_id(value: Variant) -> bool:
	if value is not String or value.length() != 32:
		return false
	for digit in value:
		if digit not in "0123456789abcdef":
			return false
	return true


static func _valid_row(row: Variant, route: String, kind: String, core: Dictionary, seen: Dictionary, revisions: Dictionary) -> bool:
	if row is not Dictionary or row.size() != (12+int(row.has("rank_carry"))+int(row.has("strategy_source"))) or row.get("version") is not int or row.version != VERSION or row.get("mode") != "normal" or row.get("origin_kind") != kind or row.get("rule") != "CoreV1" or row.get("field") != "Classic" or row.get("qualification") not in [Session.RECORD_CLASS, Session.LIVE_RECORD_CLASS,Session.HARDENED_RECORD_CLASS,Session.RC2_RECORD_CLASS]:
		return false
	if route not in Session.CHAIN or row.get("route") != route or not _hex_id(row.get("origin_id")) or not _hex_id(row.get("receipt")):
		return false
	if row.has("rank_carry"):
		if kind!="campaign" or row.qualification!=Session.RC2_RECORD_CLASS or not RankCarry.valid(row.rank_carry,RankCarry.NORMAL_BASE[Session.CHAIN.find(route)],20):return false
		if (Session.CHAIN.find(route)==0)!=row.rank_carry.prior.is_empty():return false
	if row.has("strategy_source"):
		var strategy:Variant=row.strategy_source
		if row.qualification!=Session.RC2_RECORD_CLASS or strategy is not Dictionary or strategy.size()!=3 or strategy.get("version")!=1 or strategy.get("total_q") is not int or strategy.total_q<1 or strategy.total_q>preload("res://combat/pressure/quarter_pricing.gd").MAX_Q or strategy.get("source") is not String or strategy.source.length()!=64:return false
		for digit in strategy.source:
			if digit not in "0123456789abcdef":return false
	var entry: Variant = row.get("entry_profile")
	if row.qualification in [Session.LIVE_RECORD_CLASS,Session.HARDENED_RECORD_CLASS,Session.RC2_RECORD_CLASS]:
		if route not in Session.CHAIN or entry != route + (":normal_live_candidate_v3" if row.qualification==Session.RC2_RECORD_CLASS else (":normal_live_candidate_v2" if row.qualification==Session.HARDENED_RECORD_CLASS else ":normal_live_candidate_v1")): return false
	elif entry != route + ":normal_entry_candidate_v1" and not (kind == "standalone" and route == Session.CHAIN[0] and entry == route + ":normal_fit_candidate_v1"):
		return false
	var revision: Variant = row.get("revision")
	if revision is not int or revision < 0 or revision >= core.get("revision", 0) or not core.get("routes", {}).has(route) or not row.has("score"):
		return false
	if row.score != null and (row.score is not int or row.score < 500 or row.score > 1000):
		return false
	# While the C16 receipt is available, all comparable actual facts must
	# match exactly. Older read-only chain witnesses outlive bounded recent.
	for actual in core.get("recent", []):
		if actual.receipt == row.receipt or actual.revision == revision:
			if actual.receipt != row.receipt or actual.revision != revision or actual.route != route or actual.field != row.field or actual.score != row.score:
				return false
	if (seen.has(row.receipt) and seen[row.receipt] != row) or (revisions.has(revision) and revisions[revision] != row.receipt):
		return false
	seen[row.receipt] = row
	revisions[revision] = row.receipt
	return true


static func _valid_chain(chain: Variant, core: Dictionary, seen: Dictionary, revisions: Dictionary) -> bool:
	if chain is not Array or chain.size() > Session.CHAIN.size():
		return false
	var origin := ""
	var qualification := ""
	var previous_revision := -1
	for i in chain.size():
		var row: Variant = chain[i]
		if not _valid_row(row, Session.CHAIN[i], "campaign", core, seen, revisions):
			return false
		if i == 0:
			origin = row.origin_id
			qualification = row.qualification
		if row.origin_id != origin or row.qualification != qualification or row.revision <= previous_revision:
			return false
		if row.has("rank_carry"):
			var prior:Dictionary=chain[i-1] if i>0 else {}
			if not RankCarry.linked(row.rank_carry,RankCarry.NORMAL_BASE[i],20,prior.get("rank_carry",{}),prior.get("receipt","")):return false
		elif i>0 and chain[i-1].has("rank_carry"):return false
		previous_revision = row.revision
	return true


static func valid(value: Variant, profile: Dictionary) -> bool:
	if value is not Dictionary or value.size() != 4 or value.get("version") is not int or value.version != VERSION or value.get("modes") is not Dictionary or value.modes.size() != 3:
		return false
	if value.modes.get("normal") is not Dictionary or value.modes.normal.size() != 2 or value.modes.get("expert") != {} or value.modes.get("bullet_hell") != {}:
		return false
	var core: Dictionary = profile.get("core_records", {})
	if core.is_empty():
		return false
	var seen := {}
	var revisions := {}
	for kind in ["campaign", "standalone"]:
		var routes: Variant = value.modes.normal.get(kind)
		if routes is not Dictionary or routes.size() > Session.CHAIN.size():
			return false
		for route in routes:
			if route is not String or not _valid_row(routes[route], route, kind, core, seen, revisions):
				return false
	var chain: Variant = value.get("access_prefix_evidence")
	if not _valid_chain(chain, core, seen, revisions) or chain.size() > profile.get(Session.PROGRESS_KEY, {}).get("cleared_prefix", 0):
		return false
	var witness: Variant = value.get("internal_completion")
	if witness is not Dictionary:
		return false
	if witness.is_empty():
		return true
	if witness.size() != 7 or witness.get("version") is not int or witness.version != VERSION or witness.get("mode") != "normal" or witness.get("rule") != "CoreV1" or witness.get("qualification") not in [Session.RECORD_CLASS,Session.LIVE_RECORD_CLASS,Session.HARDENED_RECORD_CLASS,Session.RC2_RECORD_CLASS] or witness.get("public_eligible") is not bool or witness.public_eligible or not _hex_id(witness.get("origin_id")):
		return false
	var completed: Variant = witness.get("ordered_receipts")
	return _valid_chain(completed, core, seen, revisions) and completed.size() == Session.CHAIN.size() and completed[0].origin_id == witness.origin_id and completed[0].qualification == witness.qualification and chain.size() == Session.CHAIN.size()
