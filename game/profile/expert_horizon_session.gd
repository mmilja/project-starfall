extends "res://profile/expert_stage_session.gd"

## X12 continuation consumes actual local X11 result; no fresh standalone
## stage access and no persistence. Keep exact same Normal/Expert origins.
const ParentStage := preload("res://profile/expert_stage_session.gd")
const Horizon := preload("res://combat/pressure/expert_horizon_library.gd")
const RecoveryHorizon := preload("res://combat/pressure/manifest_recovery.gd")
const QUAL_HORIZON := "expert_x12_horizon_stage_internal_v1"


static func from_previous(store:Node,prior:RefCounted,previous_scene:Node,fit:Dictionary,diagnostic_root:="")->RefCounted:
	if prior==null or not prior is ParentStage or prior.stage_route()!=Fit.HIVE or not Normal.isolated(store) or not Fit.verify(store,Fit.HORIZON,fit,true) or not DIAGNOSTICS.has(fit.gear.primary):return null
	var diagnostic:=Seed.derive(diagnostic_root,Seed.EXPERT) if not diagnostic_root.is_empty() else {}
	if not diagnostic_root.is_empty() and (diagnostic.is_empty() or diagnostic.root==prior.attempt().get("receipt","")):return null
	var continuation:Dictionary=prior.consume_stage(store,previous_scene,Fit.HORIZON)
	if continuation.is_empty():return null
	var session:=new()
	session._store=store;session._normal_witness=continuation.normal_witness;session._origin=continuation.origin;session._prior_stages=continuation.stages;session._armed_module=fit.gear.primary;session._diagnostic_seed=diagnostic
	var owned:Array=store.profile.owned_modules.duplicate();owned.make_read_only()
	var entry:Dictionary={"version":VERSION,"id":QUAL_HORIZON,"entry_tier":RecoveryHorizon.EXPERT_HORIZON_ENTRY,"expected_finish_tier":RecoveryHorizon.EXPERT_HORIZON_EXPECTED,"adaptive_drop_profile":RecoveryHorizon.EXPERT_HORIZON_PROFILE,"base_chance":RecoveryHorizon.Drop.BASE,"shield_start":0,"shield_cap":3,"effective_cap":PROSPECTIVE_CAP,"prospective_cap":PROSPECTIVE_CAP,"secondary_stock":1 if fit.gear.secondary in ["rail_capacitor","warden_missile_rack","interceptor_pod","sweep_disc"] else 2}
	if not session.prepare_rank_carry(entry):return null
	entry.make_read_only()
	session._entry={"route":Fit.HORIZON,"gear":fit.gear,"owned":owned,"style":fit.style,"choices":fit.choices,"recovery":entry,"fitting":fit}
	session._entry.make_read_only()
	return session


func diagnostic_label()->String:return "Event Horizon expanded stage"
func stage_label()->String:return "Expert Event Horizon · Horizon Warden · Internal stage"
func stage_route()->String:return Fit.HORIZON
func stage_source()->CombatEncounter:return Horizon.Source
func stage_terminal_path()->String:return Horizon.Terminal.resource_path
func stage_compile(seed:String)->Dictionary:return Horizon.compile(seed)
func stage_verify(manifest:Dictionary)->bool:return Horizon.verify(manifest)


func stage_install(scene:Node,manifest:Dictionary)->bool:
	if not Horizon.verify(manifest):return false
	var proof:=Fit.horizon_proofs(manifest.base)
	if not proof.get("ok",false) or not scene._utility.configure_route_proofs(proof.wing,proof.priority):return false
	scene._manifest_recovery=RecoveryHorizon.create_expert_horizon(manifest,scene._attempt_seed.loot)
	if scene._manifest_recovery==null or not scene._waves.install_expert_horizon_budget(manifest,scene._manifest_safe_boundary):return false
	# Exact normal-prefix rank proof library only; actual combat and source
	# manifest remain the new Expert stage and its two authored packets.
	scene._horizon_manifest=manifest.base
	return true


func stage_boss_proof(proof:Dictionary)->bool:
	return proof.openings>=1 and proof.independent_curves>=1
