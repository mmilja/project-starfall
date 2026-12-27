extends "res://profile/expert_foundation_session.gd"

## X08 stage authority deliberately distinct from the existing-route
## cap10 control and six unbankable weapon diagnostics. Session-local
## exact completion only; stage progression and public records wait X14.
const SourceEvidence:=preload("res://profile/strategy_source_evidence.gd")
const StageLibrary := preload("res://combat/pressure/expert_orbital_library.gd")
const StageRecovery := preload("res://combat/expert_orbital_recovery.gd")
const RankCarry := preload("res://profile/campaign_rank_carry.gd")
const QUAL_STAGE := "expert_x08_orbital_stage_internal_v1"
var _lab_strategy_domain:StringName=&""


static func start_orbital(store:Node,normal:Normal,fit:Dictionary,diagnostic_root:="")->RefCounted:
	if normal==null or not Normal.isolated(store) or not Fit.verify(store,Fit.ROUTE,fit,true) or not DIAGNOSTICS.has(fit.gear.primary):return null
	var witness:=normal.attest_live_completion(store)
	if witness.is_empty():return null
	return _start_admitted(store,witness,fit,diagnostic_root)


static func start_saved_normal(store:Node,fit:Dictionary)->RefCounted:
	var scope:=preload("res://rc/private_scope.gd")
	var records:=preload("res://profile/core_mode_records.gd")
	if not scope.campaign_store(store) or not records.private_live_candidate_completed(store) or not Fit.verify(store,Fit.ROUTE,fit,true) or not DIAGNOSTICS.has(fit.gear.primary):return null
	var witness:Dictionary=store.profile[records.KEY].internal_completion
	if not records.valid_live_witness(store.profile,witness):return null
	var frozen:=witness.duplicate(true)
	for row in frozen.ordered_receipts:row.make_read_only()
	frozen.ordered_receipts.make_read_only();frozen.make_read_only()
	return _start_admitted(store,frozen,fit,"")


static func _start_admitted(store:Node,witness:Dictionary,fit:Dictionary,diagnostic_root:String)->RefCounted:
	var diagnostic:=Seed.derive(diagnostic_root,Seed.EXPERT) if not diagnostic_root.is_empty() else {}
	if not diagnostic_root.is_empty() and diagnostic.is_empty():return null
	var session:=new()
	session._store=store;session._normal_witness=witness;session._armed_module=fit.gear.primary;session._diagnostic_seed=diagnostic
	session._origin={"version":VERSION,"id":Crypto.new().generate_random_bytes(16).hex_encode(),"mode":MODE,"kind":"campaign","qualification":QUAL_STAGE,"public_eligible":false,"normal_origin":witness.origin_id,"normal_final_receipt":witness.ordered_receipts.back().receipt}
	session._origin.make_read_only()
	var owned:Array=store.profile.owned_modules.duplicate();owned.make_read_only()
	var entry:Dictionary={"version":VERSION,"id":QUAL_STAGE,"entry_tier":StageRecovery.ENTRY,"expected_finish_tier":StageRecovery.EXPECTED,"adaptive_drop_profile":StageRecovery.ID,"base_chance":StageRecovery.Drop.BASE,"shield_start":0,"shield_cap":3,"effective_cap":PROSPECTIVE_CAP,"prospective_cap":PROSPECTIVE_CAP,"secondary_stock":1 if fit.gear.secondary in ["rail_capacitor","warden_missile_rack","interceptor_pod","sweep_disc"] else 2}
	if not session.prepare_rank_carry(entry):return null
	entry.make_read_only()
	session._entry={"route":Fit.ROUTE,"gear":fit.gear,"owned":owned,"style":fit.style,"choices":fit.choices,"recovery":entry,"fitting":fit}
	session._entry.make_read_only()
	return session


# Current same-mode journey only. Historical qualification and standalone
# do not gain rank authority from their saved parent witness.
func rank_carry_enabled()->bool:
	return _origin.get("kind")=="campaign" and preload("res://rc/private_scope.gd").integrated_identity(_store) and bool(_store.get_meta("starfall_rc2_paced_expert",false)) and bool(_store.get_meta("starfall_rc3_rank_carry",false))

func rank_authored()->Array:
	return RankCarry.EXPERT_BASE if stage_cap()==15 else RankCarry.NORMAL_BASE

func prepare_rank_carry(entry:Dictionary)->bool:
	if not rank_carry_enabled():return true
	var index:=Normal.CHAIN.find(stage_route())
	var bases:=rank_authored()
	var cap:=30 if stage_cap()==15 else 20
	if index<0 or _prior_stages.size()!=index or entry.entry_tier!=bases[index]:return false
	if index>0:
		var prior:Dictionary=_prior_stages.back()
		if prior.origin!=_origin or prior.core.route!=Normal.CHAIN[index-1] or not RankCarry.valid(prior.get("rank_carry"),bases[index-1],cap):return false
		entry.entry_tier=maxi(entry.entry_tier,prior.rank_carry.end)
	return true

func rank_carry_capture(scene:Node,terminal:Terminal)->Dictionary:
	if not rank_carry_enabled():return {}
	var index:=Normal.CHAIN.find(stage_route())
	var cap:=30 if stage_cap()==15 else 20
	if index<0 or terminal.run!=scene.run or scene.run.primary_tier_cap!=cap or _prior_stages.size()!=index:return {}
	var prior:Dictionary=_prior_stages.back() if index>0 else {}
	var receipt:String=prior.get("core",{}).get("receipt","")
	var proof:=RankCarry.capture(_entry.recovery.entry_tier,terminal.run.primary_tier,cap,receipt,rank_authored()[index])
	if proof.is_empty() or not RankCarry.linked(proof,rank_authored()[index],cap,prior.get("rank_carry",{}),receipt):return {}
	return proof

func is_expanded_stage()->bool:return true
func stage_cap()->int:return PROSPECTIVE_CAP
func diagnostic_label()->String:return "Orbital expanded stage"
func stage_label()->String:return "Expert Orbital · Dual-flank command · Internal stage"
func stage_route()->String:return Fit.ROUTE
func stage_source()->CombatEncounter:return StageLibrary.Source
func stage_receipt()->Dictionary:return _snapshot
func stage_terminal_path()->String:return StageLibrary.Terminal.resource_path
func stage_compile(seed:String)->Dictionary:return StageLibrary.compile(seed)
func stage_verify(manifest:Dictionary)->bool:return StageLibrary.verify(manifest)


func rc2_recipe()->String:return "r38_expert" if is_instance_valid(_store) and bool(_store.get_meta("starfall_rc2_paced_expert",false)) else "r30_expert"

func is_rc2_candidate()->bool:
	return preload("res://rc/private_scope.gd").integrated_store(_store) and _normal_witness.get("qualification")==Normal.RC2_RECORD_CLASS and _origin.get("kind") in ["campaign","standalone","qualified"]

func historical_paced_expert()->bool:
	return rc2_recipe()=="r38_expert" and strategy_rules().is_empty()

func authorizes_rc2(candidate:Dictionary,scene:Node)->bool:
	return candidate.get("pressure_revision",0)==preload("res://rc/private_scope.gd").campaign_pressure(_store) and preload("res://rc/private_scope.gd").integrated_identity(_store) and _normal_witness.get("qualification")==Normal.RC2_RECORD_CLASS and _origin.get("kind") in ["campaign","standalone","qualified"] and _active and not _attempt.is_empty() and is_instance_valid(scene) and scene.get_instance_id()==_issued_scene and scene._expert_foundation==self and not candidate.get("historical_normal",false) and candidate.get("historical_paced",false)==historical_paced_expert() and candidate.get("route")==stage_route() and candidate.get("recipe")==rc2_recipe() and candidate.get("seed")=="%016x"%_attempt.seed.enemy

func strategy_rules()->Dictionary:
	if not is_instance_valid(_store) or not preload("res://rc/private_scope.gd").integrated_identity(_store) or not bool(_store.get_meta("starfall_rc3_strategy",false)) or rc2_recipe()!="r38_expert" or _attempt.get("seed",{}).get("director")!=Seed.EXPERT:return {}
	return preload("res://combat/strategy/campaign_strategy_recipe.gd").rules(stage_route(),Seed.EXPERT)

func authorizes_strategy(candidate:Dictionary,scene:Node)->bool:
	if strategy_rules().is_empty():return false
	var base:Dictionary=scene.private_rc2_manifest() if is_instance_valid(scene) else {}
	return authorizes_rc2(base,scene) and preload("res://combat/strategy/campaign_strategy_recipe.gd").verify(candidate,base,_attempt.seed)

func authorizes_return(certificate:Dictionary,scene:Node)->bool:
	if not is_instance_valid(scene):return false
	var strategy:Dictionary=scene.private_strategy_manifest()
	return authorizes_strategy(strategy,scene) and is_same(strategy,scene._waves._strategy_manifest) and not certificate.is_empty() and certificate==strategy.get("return_certificate",{})

func actual_stage_ledger(scene:Node,manifest:Dictionary)->bool:
	var budget=scene._waves.budget
	if budget==null or not budget.ended or budget.failed or manifest.get("seed")!="%016x"%_attempt.seed.enemy or not stage_verify(manifest):return false
	if _normal_witness.get("qualification")==Normal.RC2_RECORD_CLASS:
		var candidate:Dictionary=scene.private_rc2_manifest()
		var lib:=preload("res://combat/pressure/rc2_dynamic_library.gd")
		if not authorizes_rc2(candidate,scene) or not lib.verify(candidate) or candidate.base.receipts!=manifest.receipts:return false
		var admitted:=candidate
		var strategy:Dictionary=scene.private_strategy_manifest()
		if not strategy_rules().is_empty():
			if not authorizes_strategy(strategy,scene) or not is_same(strategy,scene._waves._strategy_manifest) or (strategy.has("return_certificate") and not scene._waves.return_reserve_completed(strategy.return_certificate)):return false
			admitted=strategy
		elif not strategy.is_empty() or not scene._waves._strategy_manifest.is_empty():return false
		return budget.resolved_q==admitted.total_q and budget._receipts==admitted.receipts and scene._waves.wave_index==admitted.encounter.waves.size() and scene.encounter==admitted.encounter and scene._waves._encounter==admitted.encounter
	return budget.resolved_q==manifest.get("total_q") and scene._waves.wave_index==manifest.encounter.waves.size()


func stage_install(scene:Node,manifest:Dictionary)->bool:
	if StageRecovery.validated_profile(manifest)==null or not scene._waves.install_expert_orbital_budget(manifest,scene._manifest_safe_boundary):return false
	scene._adaptive_pickup=StageRecovery.new(manifest,scene._attempt_seed.loot)
	return true


func bind_control(store:Node,scene:Node,fit:Dictionary)->bool:
	if not _active or store!=_store or not Normal.isolated(store) or _issued_scene!=0 or not is_instance_valid(scene) or scene.is_inside_tree() or fit!=_entry.fitting or not Fit.verify(store,stage_route(),fit,true):return false
	_issued_scene=scene.get_instance_id()
	return true


func begin_attempt(store:Node,scene:Node)->Dictionary:
	if not _active or store!=_store or not Normal.isolated(store) or not is_instance_valid(scene) or scene.get_instance_id()!=_issued_scene:return {}
	var domain:StringName=_lab_strategy_domain if _origin.get("kind")=="lab" and preload("res://rc/private_scope.gd").lab_store(store) and _lab_strategy_domain in [Seed.EXPERT,Seed.EXPERT_BULLET_CAMPAIGN] else Seed.EXPERT
	var seed:=_allocator.allocate(domain) if _diagnostic_seed.is_empty() else _diagnostic_seed
	if domain!=Seed.EXPERT and seed.get("director")!=domain:seed=Seed.derive(seed.root,domain)
	_diagnostic_seed={}
	var old:String=_attempt.get("receipt","")
	if preload("res://rc/private_scope.gd").campaign_pressure(store)==20:
		seed=load("res://rc/rc7_cyclic_seed_bank.gd").choose(stage_route(),domain,[old]+_prior_stages.map(func(row):return row.core.receipt))
		if seed.is_empty():return {}
	else:
		while seed.root==old or _prior_stages.any(func(row):return row.core.receipt==seed.root):seed=_allocator.allocate(domain)
	_attempt={"origin":_origin,"route":stage_route(),"entry":_entry,"seed":seed,"receipt":seed.root,"revision":_prior_stages.size()}
	_attempt.make_read_only();_snapshot={};_banked_receipt=""
	return _attempt


var _prior_stages:Array[Dictionary]=[]


## Consume only the exact actually completed live preceding stage
## issued to this same session and store. A copied result, defeat,
## Normal witness alone or abandoned stage cannot advance the origin.
func consume_stage(store:Node,scene:Node,next_route:String)->Dictionary:
	var current:=Normal.CHAIN.find(stage_route())
	if _origin.get("kind")!="campaign" or current<0 or current+1>=Normal.CHAIN.size() or next_route!=Normal.CHAIN[current+1] or not _active or store!=_store or not Normal.isolated(store) or not is_instance_valid(scene) or scene.get_instance_id()!=_issued_scene or scene._expert_foundation!=self or not scene.expert_diagnostic_completed() or _snapshot.is_empty() or not _snapshot.is_read_only() or _snapshot.core.receipt!=_attempt.receipt or _snapshot.origin!=_origin:return {}
	if not diagnostic_completed(scene,scene._terminal,scene._core_record_probe_context):return {}
	var chain:=_prior_stages.duplicate()
	chain.append(_snapshot);chain.make_read_only()
	_active=false
	return {"origin":_origin,"normal_witness":_normal_witness,"stages":chain}



func diagnostic_completed(scene:Node,terminal:Terminal,context:Dictionary)->bool:
	if not _active or _attempt.is_empty() or not Normal.isolated(_store) or not is_instance_valid(scene) or scene.get_instance_id()!=_issued_scene or scene._terminal!=terminal or context.get("receipt")!=_attempt.receipt or context.get("revision")!=_attempt.revision or context.get("route")!=stage_route() or context.get("gear")!=_entry.gear or context.get("field")!="Classic":return false
	if terminal.scene_file_path!=stage_terminal_path() or scene.run.primary_tier_cap!=(30 if scene.extended_rank_cap()==30 and preload("res://rc/private_scope.gd").integrated_identity(_store) else PROSPECTIVE_CAP) or scene.run.passive_shield_cap!=3 or scene._cannon.module_id!=_armed_module:return false
	var budget=scene._waves.budget
	var manifest:Dictionary=scene.expert_stage_manifest()
	if not actual_stage_ledger(scene,manifest):return false
	var outcome:=CoreOutcome.capture(terminal,context,{})
	if outcome.is_empty() or not terminal.has_method("proof"):return false
	var proof:Dictionary=terminal.proof()
	if not stage_boss_proof(proof):return false
	proof.hp.make_read_only();proof.make_read_only()
	if _snapshot.is_empty():
		var rank_proof:=rank_carry_capture(scene,terminal)
		if rank_carry_enabled() and rank_proof.is_empty():return false
		_snapshot={"version":VERSION,"origin":_origin,"normal_witness":_normal_witness,"seed":_attempt.seed,"entry":_entry.recovery,"fit":_entry.fitting,"core":outcome,"boss":proof,"resolved_q":budget.resolved_q,"public_eligible":false}
		if rc2_recipe()=="r38_expert":_snapshot.source_profile="r38_expert"
		if not strategy_rules().is_empty():
			var source:Dictionary=scene.private_strategy_manifest()
			var evidence:=SourceEvidence.capture(source)
			if evidence.is_empty():_snapshot={};return false
			_snapshot.strategy_source=evidence
		if not rank_proof.is_empty():_snapshot.rank_carry=rank_proof
		_snapshot.make_read_only()
	return true


func stage_boss_proof(proof:Dictionary)->bool:
	return proof.openings>=1 and proof.early_volleys+proof.committed_volleys>=1
