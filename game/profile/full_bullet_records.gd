extends RefCounted

## Separate private full-campaign records. Neither historic one-sector
## Bullet records nor test-Lab outcomes grant these mode entitlements.
const KEY := "core_full_bullet_records"
const VERSION := 1
const RankCarry := preload("res://profile/campaign_rank_carry.gd")
const CLASS := "full_bullet_campaign_rc2_v1"
const MODES := ["bullet_campaign", "expert_bullet_campaign"]
const LIMIT := 8
const Normal := preload("res://profile/normal_campaign_session.gd")
const NormalRecords := preload("res://profile/core_mode_records.gd")
const ExpertRecords := preload("res://profile/expert_campaign_records.gd")
const Seed := preload("res://combat/core_attempt_seed.gd")
const Fit := preload("res://profile/core_fit_contract.gd")
const Recovery := preload("res://combat/pressure/manifest_recovery.gd")
const OrbitalRecovery := preload("res://combat/orbital_recovery_pilot.gd")
const NORMAL_ENTRY := [3,6,8,8,9,9]
const NORMAL_EXPECTED := [8,8,9,9,10,10]
const PROFILES := [OrbitalRecovery.PROFILE_ID,Recovery.CARRYOVER_PROFILE,Recovery.CRIMSON_PROFILE,Recovery.HIVE_PROFILE,Recovery.HORIZON_PROFILE,Recovery.ARMADA_PROFILE]
const QUARTERS := [[812,979,1114,1479,1838,1841],[1051,1260,1584,2060,2522,2386]]
const PACED_EXPERT_QUARTERS := [1058,1290,1586,2060,2522,2386]
const STRATEGIC_NORMAL_QUARTERS := [875,1033,1180,1542,1891,1896]
const STRATEGIC_EXPERT_QUARTERS := [1090,1338,1644,2114,2566,2444]

static func fresh()->Dictionary:
	return {"version":VERSION,"bullet_campaign":{"revision":0,"campaigns":[],"standalone":[]},"expert_bullet_campaign":{"revision":0,"campaigns":[],"standalone":[]}}

static func domain(mode:String)->StringName:
	return Seed.EXPERT_BULLET_CAMPAIGN if mode==MODES[1] else Seed.BULLET_CAMPAIGN

static func entry(mode:String,index:int,fit:Dictionary,extended:=false)->Dictionary:
	var cap:=15 if mode==MODES[1] else 10
	var e:Dictionary=ExpertRecords.entry(index,fit).duplicate() if cap==15 else {"version":VERSION,"entry_tier":NORMAL_ENTRY[index],"expected_finish_tier":NORMAL_EXPECTED[index],"adaptive_drop_profile":PROFILES[index],"base_chance":Recovery.Drop.BASE,"shield_start":0,"shield_cap":3,"effective_cap":10,"prospective_cap":10,"secondary_stock":1 if fit.gear.secondary in ["rail_capacitor","warden_missile_rack","interceptor_pod","sweep_disc"] else 2}
	e.id=mode+":"+Normal.CHAIN[index]+":v1"
	if extended:e.supported_cap=30 if mode==MODES[1] else 20
	return ExpertRecords.deep_freeze(e)

static func parent_witness(store:Node,mode:String)->Dictionary:
	if not preload("res://rc/private_scope.gd").integrated_store(store) or mode not in MODES:return {}
	if mode==MODES[0]:
		if not NormalRecords.private_live_candidate_completed(store):return {}
		var witness:Dictionary=store.profile[NormalRecords.KEY].internal_completion
		return ExpertRecords.deep_freeze(witness) if witness.qualification==Normal.RC2_RECORD_CLASS else {}
	if not ExpertRecords.unlocked(store,Normal.CHAIN[0]):return {}
	var parent:Dictionary=store.profile[ExpertRecords.KEY].campaigns.back()
	return ExpertRecords.deep_freeze(parent) if parent.normal_witness.qualification==Normal.RC2_RECORD_CLASS else {}

static func parent_valid(parent:Variant,mode:String,profile:Dictionary,store:Node)->bool:
	if mode==MODES[0]:return NormalRecords.valid_live_witness(profile,parent) and parent.qualification==Normal.RC2_RECORD_CLASS
	if parent is not Dictionary or parent.get("normal_witness",{}).get("qualification")!=Normal.RC2_RECORD_CLASS or parent.get("revision") is not int:return false
	return ExpertRecords._record(parent,profile,store,"campaign",{},{},{},parent.revision+1)

static func unlocked(store:Node,mode:String,route:String)->bool:
	return preload("res://rc/private_scope.gd").integrated_store(store) and route in Normal.CHAIN and mode in MODES and valid(store.profile.get(KEY,{}),store.profile,store) and not store.profile[KEY][mode].campaigns.is_empty()

static func valid(value:Variant,profile:Dictionary,store:Node)->bool:
	if value is not Dictionary or value.size()!=3 or value.get("version")!=VERSION:return false
	var used:={};var origins:={}
	for mode in MODES:
		var bucket:Variant=value.get(mode)
		if bucket is not Dictionary or bucket.size()!=3 or bucket.get("revision") is not int or bucket.revision<0 or bucket.get("campaigns") is not Array or bucket.get("standalone") is not Array or bucket.campaigns.size()>LIMIT or bucket.standalone.size()>LIMIT or bucket.revision<bucket.campaigns.size()+bucket.standalone.size():return false
		var parents:={};var revisions:={}
		for kind in ["campaign","standalone"]:
			for row in bucket["campaigns" if kind=="campaign" else "standalone"]:
				if not _row(row,mode,kind,profile,store,bucket.revision,used,origins,revisions):return false
				if kind=="campaign":parents[row.origin.id]=row
				else:
					var parent:Dictionary=parents.get(row.replay_of,{})
					if parent.is_empty() or parent.revision>=row.revision or parent.parent!=row.parent:return false
	return true

static func _row(row:Variant,mode:String,kind:String,profile:Dictionary,store:Node,revision:int,used:Dictionary,origins:Dictionary,revisions:Dictionary)->bool:
	if row is not Dictionary or row.size()!=8 or row.get("version")!=VERSION or row.get("qualification")!=CLASS or (row.get("public_eligible") is not bool or row.public_eligible) or row.get("revision") is not int or row.revision<0 or row.revision>=revision or revisions.has(row.revision) or row.get("origin") is not Dictionary or not parent_valid(row.get("parent"),mode,profile,store) or row.get("stages") is not Array:return false
	var origin:Dictionary=row.origin
	if origin.size()!=6 or origin.get("version")!=VERSION or origin.get("mode")!=mode or origin.get("kind")!=kind or origin.get("qualification")!=CLASS or (origin.get("public_eligible") is not bool or origin.public_eligible) or not NormalRecords._hex_id(origin.get("id")) or origins.has(origin.id):return false
	if kind=="campaign":
		if row.get("replay_of")!="" or row.stages.size()!=6:return false
	elif row.stages.size()!=1 or not NormalRecords._hex_id(row.get("replay_of")):return false
	revisions[row.revision]=true;origins[origin.id]=true
	for i in row.stages.size():
		var stage:Variant=row.stages[i]
		if stage is not Dictionary:return false
		var paced:bool=stage.get("source_profile")=="r38_expert_bullet"
		if (paced and mode!=MODES[1]) or (not paced and stage.has("source_profile")):return false
		if stage.size()!=((9 if paced else 8)+int(stage.has("rank_carry"))+int(stage.has("strategy_source"))) or stage.get("version")!=VERSION or stage.get("origin")!=origin or stage.get("seed") is not Dictionary or stage.get("fit") is not Dictionary or stage.get("core") is not Dictionary or stage.get("boss") is not Dictionary:return false
		var core:Dictionary=stage.core
		if not store._valid_core_summary(core) or core.field!="Classic" or core.revision!=i:return false
		var index:=Normal.CHAIN.find(core.route)
		if index<0 or (kind=="campaign" and index!=i):return false
		var strategy:Variant=stage.get("strategy_source")
		var strategic_q:int=(STRATEGIC_EXPERT_QUARTERS if mode==MODES[1] else STRATEGIC_NORMAL_QUARTERS)[index]
		if stage.has("strategy_source"):
			if (mode==MODES[1] and not paced) or strategy is not Dictionary or strategy.size()!=3 or strategy.get("version")!=1 or strategy.get("total_q")!=strategic_q or strategy.get("source") is not String or strategy.source.length()!=64:return false
			for digit in strategy.source:
				if digit not in "0123456789abcdef":return false
		if stage.get("resolved_q")!=(strategic_q if stage.has("strategy_source") else (PACED_EXPERT_QUARTERS[index] if paced else QUARTERS[MODES.find(mode)][index])):return false
		if stage.seed.get("director")!=domain(mode) or Seed.reproduce(stage.seed).is_empty() or core.receipt!=stage.seed.root or used.has(core.receipt):return false
		used[core.receipt]=true
		var fit:=ExpertRecords.deep_freeze(stage.fit) as Dictionary
		var expected_entry:Dictionary={}
		if fit.get("gear") is Dictionary and fit.gear.has("secondary") and stage.get("entry") is Dictionary:expected_entry=entry(mode,index,fit,stage.entry.has("supported_cap")).duplicate()
		if stage.has("rank_carry"):
			var cap:=30 if mode==MODES[1] else 20
			var bases:=RankCarry.EXPERT_BASE if mode==MODES[1] else RankCarry.NORMAL_BASE
			var prior:Dictionary=row.stages[i-1] if i>0 else {}
			if kind!="campaign" or stage.get("entry") is not Dictionary or not stage.entry.has("supported_cap") or not RankCarry.valid(stage.rank_carry,bases[index],cap) or not RankCarry.linked(stage.rank_carry,bases[index],cap,prior.get("rank_carry",{}),prior.get("core",{}).get("receipt","")):return false
			expected_entry.entry_tier=stage.rank_carry.entry
		elif i>0 and row.stages[i-1].has("rank_carry"):return false
		if fit.size()!=8 or fit.get("version")!=Fit.VERSION or fit.get("route")!=core.route or fit.get("status")!=Fit._fit_status(core.route) or fit.get("gear")!=core.gear or fit.get("secondary_path") not in Fit.PATHS or fit.get("utility_path") not in Fit.UTILITY_PATHS.get(core.gear.utility,[]) or fit.get("style") not in profile.owned_styles or fit.get("choices") is not Dictionary or stage.get("entry") is not Dictionary or stage.entry!=expected_entry or (stage.entry.has("supported_cap") and mode==MODES[1] and not paced):return false
		for id in fit.gear.values():
			if id not in profile.owned_modules:return false
		if store.available_appearance(profile,fit.style,fit.choices)!=fit.choices:return false
		if fit.gear.utility==Fit.Utility.Focus.ID and not Fit.Utility.Focus.supports(fit.gear.primary):return false
		if fit.gear.utility==Fit.Utility.Vector.ID and not Fit.Utility.Vector.supports(fit.gear.primary):return false
		if fit.gear.utility==Fit.Utility.Induction.ID and (fit.secondary_path!="Stock" or not Fit.Utility.Induction.supports(fit.gear.secondary)):return false
		if mode==MODES[1]:
			if not _expert_boss(stage.boss,index):return false
		elif stage.boss!= {"terminal_clear":true}:return false
	return true

static func _expert_boss(proof:Dictionary,index:int)->bool:
	if proof.get("hp") is not Array or proof.hp.is_empty() or proof.hp[0]!=0 or proof.hp.any(func(v):return v is not int or v<0):return false
	for key in proof:
		if key=="regulator_destroyed":
			if proof[key] is not bool:return false
		elif key!="hp" and (proof[key] is not int or proof[key]<0):return false
	var required:Array=[
		["openings","early_volleys","committed_volleys"],
		["openings","early_heat_rails","committed_rails","early_interrupts"],
		["openings","committed_volleys","early_interrupts"],
		["openings","committed_volleys","early_interrupts","fallback_volleys"],
		["openings","independent_curves","support_curves","regulator_destroyed"],
		["openings","flank_openings","command_volleys","relay_volleys","hull_volleys","early_interrupts"]][index]
	for key in required:
		if not proof.has(key):return false
	return ExpertRecords.STAGES[index].new().stage_boss_proof(proof)
