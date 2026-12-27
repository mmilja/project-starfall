extends "res://profile/expert_stage_session.gd"

## Exact full matched Bullet stage, bound to one live session and scene.
## Reuses the verified Normal/Expert source and fitting, not old single-stage
## Bullet authority. No public activation or Lab banking.
const FullRecords := preload("res://profile/full_bullet_records.gd")
const Density := preload("res://combat/pressure/bullet_campaign_library.gd")
const Dynamic := preload("res://combat/pressure/rc2_dynamic_library.gd")
const MR := preload("res://combat/pressure/manifest_recovery.gd")
const Expanded := preload("res://profile/expert_campaign_records.gd")
const Scope := preload("res://rc/private_scope.gd")
const NormalSources := [Dynamic.Orbital,Dynamic.Colony,Dynamic.Crimson,Dynamic.Hive,Dynamic.Horizon,Dynamic.Armada]
var _index:=0
var _mode:="bullet_campaign"
var _parent_witness:Dictionary={}

static func make(store:Node,mode:String,index:int,fit:Dictionary,parent:Dictionary,origin:Dictionary,prior:Array,root_id:="")->RefCounted:
	if not Scope.integrated_store(store) or mode not in FullRecords.MODES or index<0 or index>=6 or not Fit.verify(store,Normal.CHAIN[index],fit,true) or not FullRecords.parent_valid(parent,mode,store.profile,store):return null
	var seed:=Seed.derive(root_id,FullRecords.domain(mode)) if not root_id.is_empty() else {}
	if not root_id.is_empty() and seed.is_empty():return null
	var session:=new()
	session._store=store;session._mode=mode;session._index=index;session._parent_witness=parent;session._origin=origin
	session._normal_witness=parent.normal_witness if mode==FullRecords.MODES[1] else parent
	session._prior_stages.assign(prior);session._diagnostic_seed=seed
	if mode==FullRecords.MODES[1]:session._armed_module=fit.gear.primary
	var entry:Dictionary=FullRecords.entry(mode,index,fit,bool(store.get_meta("starfall_rc2_paced_expert",false))).duplicate()
	if not session.prepare_rank_carry(entry):return null
	session._entry=Expanded.deep_freeze({"route":Normal.CHAIN[index],"gear":fit.gear,"owned":store.profile.owned_modules.duplicate(),"style":fit.style,"choices":fit.choices,"recovery":entry,"fitting":fit})
	return session

func armed_diagnostic()->bool:return true
func diagnostic_label()->String:return "Expert Bullet Hell" if _mode==FullRecords.MODES[1] else "Bullet Hell"
func diagnostic_title(valid:bool)->String:return diagnostic_label()+(" sector complete" if valid else " invalid")
func diagnostic_result_label(_valid:bool)->String:return "Private full %s campaign · exact stage proof"%diagnostic_label()
func stage_label()->String:return diagnostic_label()+" · "+stage_route()
func stage_route()->String:return Normal.CHAIN[_index]
func stage_cap()->int:return 15 if _mode==FullRecords.MODES[1] else 10
func stage_source()->CombatEncounter:
	return Expanded.STAGES[_index].new().stage_source() if stage_cap()==15 else (Dynamic.Colony.Binding.COLONY if _index==1 else NormalSources[_index].Source)
func stage_terminal_path()->String:
	return Expanded.STAGES[_index].new().stage_terminal_path() if stage_cap()==15 else stage_source().waves.back().terminal_encounter.resource_path
func rc2_recipe()->String:return ("r38_expert" if bool(_store.get_meta("starfall_rc2_paced_expert",false)) else "r30_expert") if stage_cap()==15 else Dynamic.NormalRecipes[stage_route()]
func stage_compile(seed:String)->Dictionary:return Dynamic.base_for(stage_route(),seed,rc2_recipe())
func stage_verify(manifest:Dictionary)->bool:return Dynamic.base_valid(stage_route(),manifest,rc2_recipe())
func is_rc2_candidate()->bool:return Scope.integrated_store(_store) and _origin.get("mode")==_mode

func begin_attempt(store:Node,scene:Node)->Dictionary:
	if not _active or store!=_store or not Scope.integrated_identity(store) or not is_instance_valid(scene) or scene.get_instance_id()!=_issued_scene:return {}
	var seed:=_allocator.allocate(FullRecords.domain(_mode)) if _diagnostic_seed.is_empty() else _diagnostic_seed
	_diagnostic_seed={}
	if Scope.campaign_pressure(store)==20:
		seed=load("res://rc/rc7_cyclic_seed_bank.gd").choose(stage_route(),FullRecords.domain(_mode),[_attempt.get("receipt","")]+_prior_stages.map(func(row):return row.core.receipt))
		if seed.is_empty():return {}
	else:
		while seed.root==_attempt.get("receipt","") or _prior_stages.any(func(row):return row.core.receipt==seed.root):seed=_allocator.allocate(FullRecords.domain(_mode))
	_attempt=Expanded.deep_freeze({"origin":_origin,"route":stage_route(),"entry":_entry,"seed":seed,"receipt":seed.root,"revision":_prior_stages.size()})
	_snapshot={};_banked_receipt=""
	return _attempt

func _bound(scene:Node)->bool:
	return Scope.integrated_identity(_store) and _active and not _attempt.is_empty() and is_instance_valid(scene) and scene.get_instance_id()==_issued_scene and scene._expert_foundation==self

# Old non-Strategic Normal Bullet records use their exact released packet prices.
# Current authenticated strategy and no-save Lab retain the revised sources.
func historical_normal_bullet()->bool:
	return _mode=="bullet_campaign" and strategy_rules().is_empty()

func historical_paced_expert()->bool:
	return _mode=="expert_bullet_campaign" and rc2_recipe()=="r38_expert" and strategy_rules().is_empty()

func authorizes_rc2(candidate:Dictionary,scene:Node)->bool:
	return candidate.get("pressure_revision",0)==Scope.campaign_pressure(_store) and _bound(scene) and candidate.get("route")==stage_route() and candidate.get("recipe")==rc2_recipe() and candidate.get("historical_normal",false)==historical_normal_bullet() and candidate.get("historical_paced",false)==historical_paced_expert() and candidate.get("seed")=="%016x"%_attempt.seed.enemy

func authorizes_bullet_campaign(candidate:Dictionary,scene:Node)->bool:
	return candidate.get("pressure_revision",0)==Scope.campaign_pressure(_store) and _bound(scene) and candidate.get("mode")==_mode and candidate.get("historical_normal",false)==historical_normal_bullet() and candidate.get("historical_paced",false)==historical_paced_expert() and candidate.get("version")== (2 if rc2_recipe()=="r38_expert" else Density.VERSION) and candidate.get("route")==stage_route() and candidate.get("seed")=="%016x"%_attempt.seed.enemy and candidate.get("base",{}).get("receipts")==scene.private_rc2_manifest().get("receipts")

func authorizes_colony_base(candidate:Dictionary,scene:Node)->bool:
	return _bound(scene) and _index==1 and stage_cap()==10 and candidate.get("qualification_seed")=="%016x"%_attempt.seed.enemy and stage_verify(candidate)

func stage_install(scene:Node,manifest:Dictionary)->bool:
	if not stage_verify(manifest):return false
	if stage_cap()==15:return Expanded.STAGES[_index].new().stage_install(scene,manifest)
	var safe:Callable=scene._manifest_safe_boundary
	var loot:int=scene._attempt_seed.loot
	if _index==0:
		if not scene._waves.install_orbital_budget(manifest,safe):return false
		scene._orbital_manifest=manifest
		scene._adaptive_pickup=scene.AdaptivePickupPilot.new(loot,manifest.get("choice")=="right_first",_entry.recovery.base_chance,10,manifest)
		return true
	var proof:Dictionary
	match _index:
		1:proof=Fit.colony_proofs(manifest)
		2:proof=Fit.crimson_proofs(manifest)
		3:proof=Fit.hive_proofs(manifest)
		4:proof=Fit.horizon_proofs(manifest)
		5:proof=Fit.armada_proofs(manifest)
	if not proof.get("ok",false) or not scene._utility.configure_route_proofs(proof.wing,proof.priority):return false
	match _index:
		1:
			scene._colony_manifest=manifest
			scene._manifest_recovery=MR.create(manifest.encounter,manifest.receipts,loot,_entry.recovery.adaptive_drop_profile,manifest)
			return scene._manifest_recovery!=null and scene._waves.install_full_bullet_colony_base(manifest,safe,_store,self,scene)
		2:
			scene._crimson_manifest=manifest;scene._manifest_recovery=MR.create_crimson(manifest,loot)
			return scene._manifest_recovery!=null and scene._waves.install_crimson_budget(manifest,safe)
		3:
			scene._hive_manifest=manifest;scene._manifest_recovery=MR.create_hive(manifest,loot)
			return scene._manifest_recovery!=null and scene._waves.install_hive_budget(manifest,safe)
		4:
			scene._horizon_manifest=manifest;scene._manifest_recovery=MR.create_horizon(manifest,loot)
			return scene._manifest_recovery!=null and scene._waves.install_horizon_budget(manifest,safe)
		5:
			scene._armada_manifest=manifest;scene._manifest_recovery=MR.create_armada(manifest,loot)
			return scene._manifest_recovery!=null and scene._waves.install_armada_budget(manifest,safe)
	return false

func strategy_rules()->Dictionary:
	if not Scope.integrated_identity(_store) or not bool(_store.get_meta("starfall_rc3_strategy",false)) or (_mode=="expert_bullet_campaign" and rc2_recipe()!="r38_expert"):return {}
	var domain:StringName=FullRecords.domain(_mode)
	if _attempt.get("seed",{}).get("director")!=domain:return {}
	return preload("res://combat/strategy/campaign_strategy_recipe.gd").rules(stage_route(),domain)

func authorizes_strategy(candidate:Dictionary,scene:Node)->bool:
	if strategy_rules().is_empty():return false
	var base:Dictionary=scene.full_bullet_manifest() if is_instance_valid(scene) else {}
	return authorizes_bullet_campaign(base,scene) and preload("res://combat/strategy/campaign_strategy_recipe.gd").verify(candidate,base,_attempt.seed)

func actual_stage_ledger(scene:Node,manifest:Dictionary)->bool:
	var budget=scene._waves.budget
	var dense:Dictionary=scene.full_bullet_manifest()
	if not _bound(scene) or not authorizes_bullet_campaign(dense,scene) or not Density.verify(dense) or not stage_verify(manifest) or manifest.receipts!=dense.base.base.receipts or budget==null or not budget.ended or budget.failed:return false
	var admitted:=dense
	var strategy:Dictionary=scene.private_strategy_manifest()
	if not strategy_rules().is_empty():
		if not authorizes_strategy(strategy,scene) or not is_same(strategy,scene._waves._strategy_manifest) or (strategy.has("return_certificate") and not scene._waves.return_reserve_completed(strategy.return_certificate)):return false
		admitted=strategy
	elif not strategy.is_empty() or not scene._waves._strategy_manifest.is_empty():return false
	return budget._receipts==admitted.receipts and budget.resolved_q==admitted.total_q and scene._waves.wave_index==admitted.encounter.waves.size() and scene.encounter==admitted.encounter and scene._waves._encounter==admitted.encounter

func diagnostic_completed(scene:Node,terminal:Terminal,context:Dictionary)->bool:
	if not _bound(scene) or scene._terminal!=terminal or context.get("receipt")!=_attempt.receipt or context.get("revision")!=_attempt.revision or context.get("route")!=stage_route() or context.get("gear")!=_entry.gear or context.get("field")!="Classic":return false
	if terminal.scene_file_path!=stage_terminal_path() or scene.run.primary_tier_cap!=((30 if stage_cap()==15 else 20) if scene.extended_rank_cap()>0 and Scope.integrated_identity(_store) else stage_cap()) or scene.run.passive_shield_cap!=3 or scene._cannon.module_id!=_entry.gear.primary or not actual_stage_ledger(scene,scene.expert_stage_manifest()):return false
	var outcome:=CoreOutcome.capture(terminal,context,{})
	if outcome.is_empty():return false
	var proof:Dictionary={"terminal_clear":true}
	if stage_cap()==15:
		if not terminal.has_method("proof"):return false
		proof=terminal.proof()
		if not Expanded.STAGES[_index].new().stage_boss_proof(proof):return false
	if _snapshot.is_empty():
		var rank_proof:=rank_carry_capture(scene,terminal)
		if rank_carry_enabled() and rank_proof.is_empty():return false
		var row:Dictionary={"version":VERSION,"origin":_origin,"seed":_attempt.seed,"entry":_entry.recovery,"fit":_entry.fitting,"core":outcome,"boss":proof,"resolved_q":scene._waves.budget.resolved_q}
		if rc2_recipe()=="r38_expert":row.source_profile="r38_expert_bullet"
		if not strategy_rules().is_empty():
			var source:Dictionary=scene.private_strategy_manifest()
			row.strategy_source=SourceEvidence.capture(source)
			if row.strategy_source.is_empty():return false
		if not rank_proof.is_empty():row.rank_carry=rank_proof
		_snapshot=Expanded.deep_freeze(row)
	return true
