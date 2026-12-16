extends "res://profile/expert_stage_session.gd"

## X10 continuation consumes actual local X09 result; no fresh standalone
## stage access and no persistence. Keep exact same Normal/Expert origins.
const ParentStage := preload("res://profile/expert_stage_session.gd")
const Crimson := preload("res://combat/pressure/expert_crimson_library.gd")
const RecoveryCrimson := preload("res://combat/pressure/manifest_recovery.gd")
const QUAL_CRIMSON := "expert_x10_crimson_stage_internal_v1"


static func from_previous(store:Node,prior:RefCounted,previous_scene:Node,fit:Dictionary,diagnostic_root:="")->RefCounted:
	if prior==null or not prior is ParentStage or prior.stage_route()!=Fit.COLONY or not Normal.isolated(store) or not Fit.verify(store,Fit.CRIMSON,fit,true) or not DIAGNOSTICS.has(fit.gear.primary):return null
	var diagnostic:=Seed.derive(diagnostic_root,Seed.EXPERT) if not diagnostic_root.is_empty() else {}
	if not diagnostic_root.is_empty() and (diagnostic.is_empty() or diagnostic.root==prior.attempt().get("receipt","")):return null
	var continuation:Dictionary=prior.consume_stage(store,previous_scene,Fit.CRIMSON)
	if continuation.is_empty():return null
	var session:=new()
	session._store=store;session._normal_witness=continuation.normal_witness;session._origin=continuation.origin;session._prior_stages=continuation.stages;session._armed_module=fit.gear.primary;session._diagnostic_seed=diagnostic
	var owned:Array=store.profile.owned_modules.duplicate();owned.make_read_only()
	var entry:Dictionary={"version":VERSION,"id":QUAL_CRIMSON,"entry_tier":RecoveryCrimson.EXPERT_CRIMSON_ENTRY,"expected_finish_tier":RecoveryCrimson.EXPERT_CRIMSON_EXPECTED,"adaptive_drop_profile":RecoveryCrimson.EXPERT_CRIMSON_PROFILE,"base_chance":RecoveryCrimson.Drop.BASE,"shield_start":0,"shield_cap":3,"effective_cap":PROSPECTIVE_CAP,"prospective_cap":PROSPECTIVE_CAP,"secondary_stock":1 if fit.gear.secondary in ["rail_capacitor","warden_missile_rack","interceptor_pod","sweep_disc"] else 2}
	if not session.prepare_rank_carry(entry):return null
	entry.make_read_only()
	session._entry={"route":Fit.CRIMSON,"gear":fit.gear,"owned":owned,"style":fit.style,"choices":fit.choices,"recovery":entry,"fitting":fit}
	session._entry.make_read_only()
	return session


func diagnostic_label()->String:return "Crimson Nebula expanded stage"
func stage_label()->String:return "Expert Crimson Nebula · Veil Marshal · Internal stage"
func stage_route()->String:return Fit.CRIMSON
func stage_source()->CombatEncounter:return Crimson.Source
func stage_terminal_path()->String:return Crimson.Terminal.resource_path
func stage_compile(seed:String)->Dictionary:return Crimson.compile(seed)
func stage_verify(manifest:Dictionary)->bool:return Crimson.verify(manifest)


func stage_install(scene:Node,manifest:Dictionary)->bool:
	if not Crimson.verify(manifest):return false
	var proof:=Fit.crimson_proofs(manifest.base)
	if not proof.get("ok",false) or not scene._utility.configure_route_proofs(proof.wing,proof.priority):return false
	scene._manifest_recovery=RecoveryCrimson.create_expert_crimson(manifest,scene._attempt_seed.loot)
	if scene._manifest_recovery==null or not scene._waves.install_expert_crimson_budget(manifest,scene._manifest_safe_boundary):return false
	# Exact normal-prefix rank proof library only; actual combat and source
	# manifest remain the new Expert stage and its two authored packets.
	scene._crimson_manifest=manifest.base
	return true


func stage_boss_proof(proof:Dictionary)->bool:
	return proof.openings>=1 and proof.committed_volleys>=1
