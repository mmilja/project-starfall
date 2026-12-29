extends RefCounted
const Facts := preload("res://profile/recovery_record_facts.gd")

const NormalRecords := preload("res://profile/core_mode_records.gd")
const Seed := preload("res://combat/core_attempt_seed.gd")
const Fit := preload("res://profile/core_fit_contract.gd")

static func fresh()->Dictionary:
	return {"version":Facts.FOUNDATION_VERSION,"revision":0,"campaign":[],"standalone":[]}

static func valid(value:Variant,profile:Dictionary,store:Node)->bool:
	if value is not Dictionary or value.size()!=4 or value.get("version")!=Facts.FOUNDATION_VERSION or value.get("revision") is not int or value.revision<1 or value.get("campaign") is not Array or value.campaign.size()!=mini(value.revision,Facts.FOUNDATION_RECENT_LIMIT) or value.get("standalone")!=[]:return false
	var revision:int=value.revision-value.campaign.size()
	var used:={}
	var origins:={}
	if not NormalRecords.live_candidate_completed(profile):return false
	for row in value.campaign:
		if row is not Dictionary or row.size()!=8 or row.get("version")!=Facts.FOUNDATION_VERSION or (row.get("public_eligible") is not bool or row.public_eligible) or row.get("origin") is not Dictionary or row.get("seed") is not Dictionary or row.get("entry") is not Dictionary or row.get("fit") is not Dictionary or row.get("core") is not Dictionary:return false
		var origin:Dictionary=row.origin
		if origin.size()!=8 or origin.get("version")!=Facts.FOUNDATION_VERSION or origin.get("mode")!=Facts.FOUNDATION_MODE or origin.get("kind")!="campaign" or origin.get("qualification")!=Facts.FOUNDATION_QUALIFICATION or (origin.get("public_eligible") is not bool or origin.public_eligible) or not NormalRecords._hex_id(origin.get("id")):return false
		var witness=row.get("normal_witness")
		if not NormalRecords.valid_live_witness(profile,witness) or origin.get("normal_origin")!=witness.origin_id or origin.get("normal_final_receipt")!=witness.ordered_receipts[-1].receipt:return false
		if row.seed.get("director")!=Seed.EXPERT or Seed.reproduce(row.seed).is_empty() or used.has(row.seed.root):return false
		used[row.seed.root]=true
		var entry:Dictionary=row.entry
		var core:Dictionary=row.core
		var fit:Dictionary=row.fit
		if entry.size()!=12 or entry.get("version")!=Facts.FOUNDATION_VERSION or entry.get("id")!=Facts.FOUNDATION_QUALIFICATION or entry.get("entry_tier")!=Facts.FOUNDATION_CONTROL_ENTRY or entry.get("expected_finish_tier")!=8 or entry.get("adaptive_drop_profile")!=Facts.ORBITAL_PROFILE_ID or entry.get("base_chance")!=preload("res://combat/adaptive_recovery.gd").BASE or entry.get("shield_start")!=0 or entry.get("shield_cap")!=3 or entry.get("effective_cap")!=Facts.FOUNDATION_EFFECTIVE_CAP or entry.get("prospective_cap")!=Facts.FOUNDATION_PROSPECTIVE_CAP or entry.get("prospective_profile")!=Facts.FOUNDATION_PROSPECTIVE_PROFILE_ID:return false
		if not store._valid_core_summary(core) or core.receipt!=row.seed.root or core.revision!=revision or core.route!=Fit.ROUTE or core.field!="Classic":return false
		if fit.size()!=8 or fit.get("version")!=Fit.VERSION or fit.get("route")!=Fit.ROUTE or fit.get("status")!="guarded_orbital_candidate" or fit.get("gear")!=core.gear or fit.get("secondary_path") not in Fit.PATHS or fit.get("utility_path") not in Fit.UTILITY_PATHS.get(core.gear.utility,[]) or fit.get("style") not in profile.owned_styles or fit.get("choices") is not Dictionary:return false
		if fit.gear.utility==Fit.Utility.Focus.ID and not Fit.Utility.Focus.supports(fit.gear.primary):return false
		if fit.gear.utility==Fit.Utility.Vector.ID and not Fit.Utility.Vector.supports(fit.gear.primary):return false
		if fit.gear.utility==Fit.Utility.Induction.ID and (fit.secondary_path!="Stock" or not Fit.Utility.Induction.supports(fit.gear.secondary)):return false
		if store.available_appearance(profile,fit.style,fit.choices)!=fit.choices:return false
		var facts:={"origin":origin,"witness":witness,"entry":entry,"fit":fit}
		if origins.has(origin.id) and origins[origin.id]!=facts:return false
		origins[origin.id]=facts
		var capacity:=1 if core.gear.secondary in ["rail_capacitor","warden_missile_rack","interceptor_pod","sweep_disc"] else 2
		if entry.get("secondary_stock")!=capacity:return false
		for id in core.gear.values():
			if id not in profile.owned_modules:return false
		revision+=1
	return true
