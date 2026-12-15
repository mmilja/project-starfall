extends RefCounted

const KEY:="core_bullet_hell_records"
const VERSION:=1
const LIMIT:=8
const Normal:=preload("res://profile/normal_campaign_session.gd")
const Mode:=preload("res://profile/core_mode_records.gd")
const Fit:=preload("res://profile/core_fit_contract.gd")
const Seed:=preload("res://combat/core_attempt_seed.gd")
const Probe:=preload("res://profile/bullet_pressure_session.gd")
const Recovery:=preload("res://combat/pressure/manifest_recovery.gd")
const Frozen:=preload("res://profile/expert_campaign_records.gd")

static func fresh()->Dictionary:return {"version":VERSION,"revision":0,"runs":[]}

static func valid(value:Variant,profile:Dictionary,store:Node)->bool:
	if value is not Dictionary or value.size()!=3 or value.get("version")!=VERSION or value.get("revision") is not int or value.revision<1 or value.get("runs") is not Array or value.runs.size()!=mini(value.revision,LIMIT):return false
	var seen:={};var origins:={}
	var revision:int=value.revision-value.runs.size()
	for row in value.runs:
		if row is not Dictionary or row.size()!=12 or row.get("version")!=VERSION or row.get("revision")!=revision or row.get("mode")!="bullet_hell" or row.get("public_eligible")!=false or row.get("nominal")!=2:return false
		var witness:Variant=row.get("normal_witness");var origin:Variant=row.get("origin");var seed:Variant=row.get("seed");var core:Variant=row.get("core");var entry:Variant=row.get("entry");var fit:Variant=row.get("fit")
		if not Mode.valid_live_witness(profile,witness) or row.get("resolved_q")!=(1696 if witness.get("qualification")==Normal.RC2_RECORD_CLASS else 196) or origin is not Dictionary or origin.size()!=8 or origin.get("version")!=VERSION or origin.get("mode")!="bullet_hell" or origin.get("kind")!="qualified" or origin.get("qualification")!=Probe.QUALIFIED or origin.get("public_eligible")!=false or not Mode._hex_id(origin.get("id")) or origins.has(origin.id):return false
		if origin.get("normal_origin")!=witness.origin_id or origin.get("normal_final_receipt")!=witness.ordered_receipts.back().receipt:return false
		if seed is not Dictionary or seed.get("director")!=Seed.BULLET or Seed.reproduce(seed).is_empty() or seen.has(seed.root):return false
		if not store._valid_core_summary(core) or core.receipt!=seed.root or core.route!=Fit.ARMADA or core.revision!=0 or core.field!="Classic":return false
		if fit is not Dictionary or fit.size()!=8 or fit.get("version")!=Fit.VERSION or fit.get("route")!=Fit.ARMADA or fit.get("status")!=Fit._fit_status(Fit.ARMADA) or fit.get("gear")!=core.gear or fit.get("secondary_path") not in Fit.PATHS or fit.get("utility_path") not in Fit.UTILITY_PATHS.get(core.gear.utility,[]) or fit.get("style") not in profile.owned_styles or fit.get("choices") is not Dictionary:return false
		if fit.gear.utility==Fit.Utility.Focus.ID and not Fit.Utility.Focus.supports(fit.gear.primary):return false
		if fit.gear.utility==Fit.Utility.Vector.ID and not Fit.Utility.Vector.supports(fit.gear.primary):return false
		if fit.gear.utility==Fit.Utility.Induction.ID and (fit.secondary_path!="Stock" or not Fit.Utility.Induction.supports(fit.gear.secondary)):return false
		if store.available_appearance(profile,fit.style,fit.choices)!=fit.choices:return false
		for id in fit.gear.values():
			if id not in profile.owned_modules:return false
		if entry is not Dictionary or entry.size()!=11 or entry.get("version")!=1 or entry.get("id")!=Probe.QUALIFIED or entry.get("entry_tier")!=9 or entry.get("expected_finish_tier")!=10 or entry.get("adaptive_drop_profile")!=Recovery.ARMADA_PROFILE or entry.get("base_chance")!=Recovery.Drop.BASE or entry.get("shield_start")!=0 or entry.get("shield_cap")!=3 or entry.get("effective_cap")!=10 or entry.get("prospective_cap")!=10 or entry.get("secondary_stock")!=(1 if fit.gear.secondary in ["rail_capacitor","warden_missile_rack","interceptor_pod","sweep_disc"] else 2):return false
		seen[seed.root]=true;origins[origin.id]=true;revision+=1
	return true
