extends RefCounted
const Facts := preload("res://profile/recovery_record_facts.gd")

## Private expanded Expert records; isolated from existing-route X01,
## Normal, Legacy and public entitlement. Historical rows are evidence,
## never an in-process session capability.
const SourceEvidence:=preload("res://profile/strategy_source_evidence.gd")
const KEY := "core_expert_expanded_records"
const VERSION := 1
const RankCarry := preload("res://profile/campaign_rank_carry.gd")
const CLASS := "expert_expanded_campaign_internal_v1"
const LIMIT := 8
const Normal := preload("res://profile/normal_campaign_session.gd")
const NormalRecords := preload("res://profile/core_mode_records.gd")
const Seed := preload("res://combat/core_attempt_seed.gd")
const Fit := preload("res://profile/core_fit_contract.gd")
const ENTRIES := [8,11,13,14,14,14]
const EXPECTED := [11,12,14,15,15,15]
const QUALIFICATIONS := ["expert_x08_orbital_stage_internal_v1","expert_x09_colony_stage_internal_v1","expert_x10_crimson_stage_internal_v1","expert_x11_hive_stage_internal_v1","expert_x12_horizon_stage_internal_v1","expert_x13_armada_stage_internal_v1"]
const PROFILES := [Facts.EXPERT_ORBITAL_ID,Facts.RECOVERY_EXPERT_COLONY_PROFILE,Facts.RECOVERY_EXPERT_CRIMSON_PROFILE,Facts.RECOVERY_EXPERT_HIVE_PROFILE,Facts.RECOVERY_EXPERT_HORIZON_PROFILE,Facts.RECOVERY_EXPERT_ARMADA_PROFILE]
const QUARTERS := [419,324,160,315,174,180]
const PACED_QUARTERS := [717,813,820,1134,1392,1517]
const STRATEGIC_QUARTERS := [765,862,871,1196,1428,1560]
# Preserve the existing script identities, but only load a live stage when
# a playable journey or a diagnostic actually needs it.
const STAGE_PATHS := ["res://profile/expert_stage_session.gd", "res://profile/expert_colony_session.gd", "res://profile/expert_crimson_session.gd", "res://profile/expert_hive_session.gd", "res://profile/expert_horizon_session.gd", "res://profile/expert_armada_session.gd"]
static var STAGES: Array:
	get:
		var scripts:Array=STAGE_PATHS.map(func(path):return load(path))
		scripts.make_read_only()
		return scripts

static func stage_script(index:int)->Script:
	if index<0 or index>=STAGE_PATHS.size():return null
	return load(STAGE_PATHS[index]) as Script

static func fresh()->Dictionary:
	return {"version":VERSION,"revision":0,"campaigns":[],"standalone":[]}

static func deep_freeze(value:Variant)->Variant:
	if value is Dictionary:
		var result:Dictionary={}
		for key in value:result[key]=deep_freeze(value[key])
		result.make_read_only()
		return result
	if value is Array:
		var result:Array=[]
		for row in value:result.append(deep_freeze(row))
		result.make_read_only()
		return result
	return value

static func unlocked(store:Node,route:String)->bool:
	return Normal.isolated(store) and route in Normal.CHAIN and not store.profile.get(KEY,{}).get("campaigns",[]).is_empty() and valid(store.profile[KEY],store.profile,store) and (not preload("res://rc/private_scope.gd").integrated_store(store) or store.profile[KEY].campaigns.back().normal_witness.qualification==Normal.RC2_RECORD_CLASS)

static func entry(index:int,fit:Dictionary,extended:=false)->Dictionary:
	var value:Dictionary={"version":VERSION,"id":QUALIFICATIONS[index],"entry_tier":ENTRIES[index],"expected_finish_tier":EXPECTED[index],"adaptive_drop_profile":PROFILES[index],"base_chance":preload("res://combat/adaptive_recovery.gd").BASE,"shield_start":0,"shield_cap":3,"effective_cap":15,"prospective_cap":15,"secondary_stock":1 if fit.gear.secondary in ["rail_capacitor","warden_missile_rack","interceptor_pod","sweep_disc"] else 2}
	if extended:value.supported_cap=30
	return deep_freeze(value)

static func valid(value:Variant,profile:Dictionary,store:Node)->bool:
	if value is not Dictionary or value.size()!=4 or value.get("version")!=VERSION or value.get("revision") is not int or value.revision<1 or value.get("campaigns") is not Array or value.campaigns.is_empty() or value.campaigns.size()>LIMIT or value.get("standalone") is not Array or value.standalone.size()>LIMIT or value.revision<value.campaigns.size()+value.standalone.size():return false
	var used:={};var parents:={};var revisions:={};var origins:={}
	for row in value.campaigns:
		if not _record(row,profile,store,"campaign",used,origins,revisions,value.revision):return false
		parents[row.origin.id]=row
	for row in value.standalone:
		if not _record(row,profile,store,"standalone",used,origins,revisions,value.revision):return false
		var parent=parents.get(row.get("parent"),{})
		if parent.is_empty() or parent.normal_witness!=row.normal_witness or parent.revision>=row.revision:return false
	return true

static func _record(row:Variant,profile:Dictionary,store:Node,kind:String,used:Dictionary,origins:Dictionary,revisions:Dictionary,revision:int)->bool:
	if row is not Dictionary or row.size()!=8 or row.get("version")!=VERSION or row.get("revision") is not int or row.revision<0 or row.revision>=revision or revisions.has(row.revision) or (row.get("public_eligible") is not bool or row.public_eligible) or row.get("origin") is not Dictionary or row.get("stages") is not Array or row.get("qualification")!=CLASS:return false
	revisions[row.revision]=true
	var origin:Dictionary=row.origin
	var witness:Variant=row.get("normal_witness")
	if origin.size()!=8 or origin.get("version")!=VERSION or origin.get("mode")!="expert" or origin.get("kind")!=kind or origin.get("qualification") not in [QUALIFICATIONS[0],CLASS] or (origin.get("public_eligible") is not bool or origin.public_eligible) or not NormalRecords._hex_id(origin.get("id")) or origins.has(origin.id):return false
	origins[origin.id]=true
	if not NormalRecords.valid_live_witness(profile,witness) or origin.get("normal_origin")!=witness.origin_id or origin.get("normal_final_receipt")!=witness.ordered_receipts.back().receipt:return false
	if kind=="campaign":
		if row.get("parent")!="" or row.stages.size()!=6 or origin.qualification!=QUALIFICATIONS[0]:return false
	else:
		if not NormalRecords._hex_id(row.get("parent")) or row.stages.size()!=1 or origin.qualification!=CLASS:return false
	for i in row.stages.size():
		var s:Variant=row.stages[i]
		var index:int=i
		if kind=="standalone":
			if s is not Dictionary or s.get("core") is not Dictionary:return false
			index=Normal.CHAIN.find(s.core.get("route"))
			if index<0:return false
		if not _stage(s,origin,witness,index,0 if kind=="standalone" else i,profile,store,used):return false
		if s.has("rank_carry"):
			var prior:Dictionary=row.stages[i-1] if i>0 else {}
			if kind!="campaign" or not RankCarry.linked(s.rank_carry,ENTRIES[index],30,prior.get("rank_carry",{}),prior.get("core",{}).get("receipt","")):return false
		elif i>0 and row.stages[i-1].has("rank_carry"):return false
	return true

static func _stage(s:Variant,origin:Dictionary,witness:Dictionary,index:int,stage_revision:int,profile:Dictionary,store:Node,used:Dictionary)->bool:
	if s is not Dictionary:return false
	var paced:bool=s.get("source_profile")=="r38_expert"
	if (paced and witness.get("qualification")!=Normal.RC2_RECORD_CLASS) or (not paced and s.has("source_profile")):return false
	var strategy:Variant=s.get("strategy_source")
	if s.has("strategy_source"):
		if not paced or not SourceEvidence.valid(strategy,"expert",index):return false
	if s.size()!=((11 if paced else 10)+int(s.has("rank_carry"))+int(s.has("strategy_source"))) or s.get("version")!=VERSION or s.get("origin")!=origin or s.get("normal_witness")!=witness or (s.get("public_eligible") is not bool or s.public_eligible) or s.get("seed") is not Dictionary or s.get("fit") is not Dictionary or s.get("entry") is not Dictionary or s.get("boss") is not Dictionary or s.get("resolved_q")!=(strategy.total_q if s.has("strategy_source") else (PACED_QUARTERS[index] if paced else ([710,783,818,1134,1392,1517][index] if witness.get("qualification")==Normal.RC2_RECORD_CLASS else QUARTERS[index]))):return false
	if s.seed.get("director")!=Seed.EXPERT or Seed.reproduce(s.seed).is_empty() or used.has(s.seed.root):return false
	used[s.seed.root]=true
	var core:Variant=s.get("core")
	if not store._valid_core_summary(core) or core.receipt!=s.seed.root or core.revision!=stage_revision or core.field!="Classic" or core.route!=Normal.CHAIN[index]:return false
	var fit:=deep_freeze(s.fit) as Dictionary
	var expected_entry:Dictionary={}
	if fit.get("gear") is Dictionary and fit.gear.has("secondary"):expected_entry=entry(index,fit,s.entry.has("supported_cap")).duplicate()
	if s.has("rank_carry"):
		if not paced or not RankCarry.valid(s.rank_carry,ENTRIES[index],30):return false
		expected_entry.entry_tier=s.rank_carry.entry
	if fit.size()!=8 or fit.get("version")!=Fit.VERSION or fit.get("route")!=core.route or fit.get("status")!=Fit._fit_status(core.route) or fit.get("gear")!=core.gear or fit.get("secondary_path") not in Fit.PATHS or fit.get("utility_path") not in Fit.UTILITY_PATHS.get(core.gear.utility,[]) or fit.get("style") not in profile.owned_styles or fit.get("choices") is not Dictionary or s.entry!=expected_entry or (s.entry.has("supported_cap") and not paced):return false
	if fit.gear.utility==Fit.Utility.Focus.ID and not Fit.Utility.Focus.supports(fit.gear.primary):return false
	if fit.gear.utility==Fit.Utility.Vector.ID and not Fit.Utility.Vector.supports(fit.gear.primary):return false
	if fit.gear.utility==Fit.Utility.Induction.ID and (fit.secondary_path!="Stock" or not Fit.Utility.Induction.supports(fit.gear.secondary)):return false
	if store.available_appearance(profile,fit.style,fit.choices)!=fit.choices:return false
	for id in fit.gear.values():
		if id not in profile.owned_modules:return false
	# Validate exactly the same persisted fields and predicates without
	# constructing a playable stage or loading its encounter dependencies.
	return saved_boss_proof(index,s.boss)

static func saved_boss_proof(index:int,proof:Dictionary)->bool:
	if index<0 or index>=STAGE_PATHS.size():return false
	if proof.get("hp") is not Array or proof.hp.is_empty() or proof.hp[0]!=0 or proof.hp.any(func(v):return v is not int or v<0):return false
	for k in proof:
		if k=="regulator_destroyed":
			if proof[k] is not bool:return false
		elif k!="hp" and (proof[k] is not int or proof[k]<0):return false
	# Each stage-specific checker has the exact required proof fields.
	var expected_keys:Array
	match index:
		0:expected_keys=["openings","early_volleys","committed_volleys"]
		1:expected_keys=["openings","early_heat_rails","committed_rails","early_interrupts"]
		2:expected_keys=["openings","committed_volleys","early_interrupts"]
		3:expected_keys=["openings","committed_volleys","early_interrupts","fallback_volleys"]
		4:expected_keys=["openings","independent_curves","support_curves","regulator_destroyed"]
		5:expected_keys=["openings","flank_openings","command_volleys","relay_volleys","hull_volleys","early_interrupts"]
	for k in expected_keys:
		if not proof.has(k):return false
	# Keep these saved-record predicates in exact parity with the unchanged
	# stage implementations. The qualification tests exercise both sides.
	match index:
		0:return proof.openings>=1 and proof.early_volleys+proof.committed_volleys>=1
		1:return proof.openings>=1 and proof.committed_rails+proof.early_heat_rails>=1
		2:return proof.openings>=1 and proof.committed_volleys>=1
		3:return proof.openings>=1 and proof.committed_volleys+proof.fallback_volleys>=1
		4:return proof.openings>=1 and proof.independent_curves>=1
		5:return proof.openings+proof.flank_openings>=1 and (proof.command_volleys+proof.relay_volleys+proof.hull_volleys>=1 or (proof.flank_openings>=1 and proof.early_interrupts>=1))
	return false
