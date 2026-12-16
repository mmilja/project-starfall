extends "res://profile/expert_stage_session.gd"

## X09 continuation consumes actual local X08 result; no fresh standalone
## stage access and no persistence. Keep exact same Normal/Expert origins.
const ParentStage := preload("res://profile/expert_stage_session.gd")
const Colony := preload("res://combat/pressure/expert_colony_library.gd")
const RecoveryColony := preload("res://combat/pressure/manifest_recovery.gd")
const QUAL_COLONY := "expert_x09_colony_stage_internal_v1"


static func from_previous(store:Node,prior:RefCounted,previous_scene:Node,fit:Dictionary,diagnostic_root:="")->RefCounted:
	if prior==null or not prior is ParentStage or prior.stage_route()!=Fit.ROUTE or not Normal.isolated(store) or not Fit.verify(store,Fit.COLONY,fit,true) or not DIAGNOSTICS.has(fit.gear.primary):return null
	var diagnostic:=Seed.derive(diagnostic_root,Seed.EXPERT) if not diagnostic_root.is_empty() else {}
	if not diagnostic_root.is_empty() and (diagnostic.is_empty() or diagnostic.root==prior.attempt().get("receipt","")):return null
	var continuation:Dictionary=prior.consume_stage(store,previous_scene,Fit.COLONY)
	if continuation.is_empty():return null
	var session:=new()
	session._store=store;session._normal_witness=continuation.normal_witness;session._origin=continuation.origin;session._prior_stages=continuation.stages;session._armed_module=fit.gear.primary;session._diagnostic_seed=diagnostic
	var owned:Array=store.profile.owned_modules.duplicate();owned.make_read_only()
	var entry:Dictionary={"version":VERSION,"id":QUAL_COLONY,"entry_tier":RecoveryColony.EXPERT_COLONY_ENTRY,"expected_finish_tier":RecoveryColony.EXPERT_COLONY_EXPECTED,"adaptive_drop_profile":RecoveryColony.EXPERT_COLONY_PROFILE,"base_chance":RecoveryColony.Drop.BASE,"shield_start":0,"shield_cap":3,"effective_cap":PROSPECTIVE_CAP,"prospective_cap":PROSPECTIVE_CAP,"secondary_stock":1 if fit.gear.secondary in ["rail_capacitor","warden_missile_rack","interceptor_pod","sweep_disc"] else 2}
	if not session.prepare_rank_carry(entry):return null
	entry.make_read_only()
	session._entry={"route":Fit.COLONY,"gear":fit.gear,"owned":owned,"style":fit.style,"choices":fit.choices,"recovery":entry,"fitting":fit}
	session._entry.make_read_only()
	return session


func diagnostic_label()->String:return "Dead Colony expanded stage"
func stage_label()->String:return "Expert Dead Colony · Foundry Overseer · Internal stage"
func stage_route()->String:return Fit.COLONY
func stage_source()->CombatEncounter:return Colony.Source
func stage_terminal_path()->String:return Colony.Terminal.resource_path
func stage_compile(seed:String)->Dictionary:return Colony.compile(seed)
func stage_verify(manifest:Dictionary)->bool:return Colony.verify(manifest)


func stage_install(scene:Node,manifest:Dictionary)->bool:
	if not Colony.verify(manifest):return false
	var proof:=Fit.colony_proofs(manifest.base)
	if not proof.get("ok",false) or not scene._utility.configure_route_proofs(proof.wing,proof.priority):return false
	scene._manifest_recovery=RecoveryColony.create_expert_colony(manifest,scene._attempt_seed.loot)
	if scene._manifest_recovery==null or not scene._waves.install_expert_colony_budget(manifest,scene._manifest_safe_boundary):return false
	# Exact normal-prefix rank proof library only; actual combat and source
	# manifest remain the new Expert stage and its two authored packets.
	scene._colony_manifest=manifest.base
	return true


func stage_boss_proof(proof:Dictionary)->bool:
	return proof.openings>=1 and proof.committed_rails+proof.early_heat_rails>=1
