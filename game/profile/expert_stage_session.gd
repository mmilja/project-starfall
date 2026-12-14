extends "res://profile/expert_foundation_session.gd"

## X08 stage authority deliberately distinct from the existing-route
## cap10 control and six unbankable weapon diagnostics. Session-local
## exact completion only; stage progression and public records wait X14.
const StageLibrary := preload("res://combat/pressure/expert_orbital_library.gd")
const StageRecovery := preload("res://combat/expert_orbital_recovery.gd")
const QUAL_STAGE := "expert_x08_orbital_stage_internal_v1"


static func start_orbital(store:Node,normal:Normal,fit:Dictionary,diagnostic_root:="")->RefCounted:
	if normal==null or not Normal.isolated(store) or not Fit.verify(store,Fit.ROUTE,fit,true) or not DIAGNOSTICS.has(fit.gear.primary):return null
	var witness:=normal.attest_live_completion(store)
	if witness.is_empty():return null
	var diagnostic:=Seed.derive(diagnostic_root,Seed.EXPERT) if not diagnostic_root.is_empty() else {}
	if not diagnostic_root.is_empty() and diagnostic.is_empty():return null
	var session:=new()
	session._store=store;session._normal_witness=witness;session._armed_module=fit.gear.primary;session._diagnostic_seed=diagnostic
	session._origin={"version":VERSION,"id":Crypto.new().generate_random_bytes(16).hex_encode(),"mode":MODE,"kind":"campaign","qualification":QUAL_STAGE,"public_eligible":false,"normal_origin":witness.origin_id,"normal_final_receipt":witness.ordered_receipts.back().receipt}
	session._origin.make_read_only()
	var owned:Array=store.profile.owned_modules.duplicate();owned.make_read_only()
	var entry:Dictionary={"version":VERSION,"id":QUAL_STAGE,"entry_tier":StageRecovery.ENTRY,"expected_finish_tier":StageRecovery.EXPECTED,"adaptive_drop_profile":StageRecovery.ID,"base_chance":StageRecovery.Drop.BASE,"shield_start":0,"shield_cap":3,"effective_cap":PROSPECTIVE_CAP,"prospective_cap":PROSPECTIVE_CAP,"secondary_stock":1 if fit.gear.secondary in ["rail_capacitor","warden_missile_rack","interceptor_pod","sweep_disc"] else 2}
	entry.make_read_only()
	session._entry={"route":Fit.ROUTE,"gear":fit.gear,"owned":owned,"style":fit.style,"choices":fit.choices,"recovery":entry,"fitting":fit}
	session._entry.make_read_only()
	return session


func is_expanded_stage()->bool:return true
func diagnostic_label()->String:return "Orbital expanded stage"
func stage_receipt()->Dictionary:return _snapshot


func diagnostic_completed(scene:Node,terminal:Terminal,context:Dictionary)->bool:
	if not _active or _attempt.is_empty() or not Normal.isolated(_store) or not is_instance_valid(scene) or scene.get_instance_id()!=_issued_scene or scene._terminal!=terminal or context.get("receipt")!=_attempt.receipt or context.get("revision")!=_attempt.revision or context.get("route")!=Fit.ROUTE or context.get("gear")!=_entry.gear or context.get("field")!="Classic":return false
	if terminal.scene_file_path!=StageLibrary.Terminal.resource_path or scene.run.primary_tier_cap!=PROSPECTIVE_CAP or scene.run.passive_shield_cap!=3 or scene._cannon.module_id!=_armed_module:return false
	var budget=scene._waves.budget
	var manifest:Dictionary=scene.expert_stage_manifest()
	if budget==null or not budget.ended or budget.failed or budget.resolved_q!=manifest.get("total_q") or scene._waves.wave_index!=manifest.encounter.waves.size() or manifest.get("seed")!="%016x"%_attempt.seed.enemy or not StageLibrary.verify(manifest):return false
	var outcome:=CoreOutcome.capture(terminal,context,{})
	if outcome.is_empty() or not terminal.has_method("proof"):return false
	var proof:Dictionary=terminal.proof()
	if proof.openings<1 or proof.early_volleys+proof.committed_volleys<1:return false
	proof.hp.make_read_only();proof.make_read_only()
	if _snapshot.is_empty():
		_snapshot={"version":VERSION,"origin":_origin,"normal_witness":_normal_witness,"seed":_attempt.seed,"entry":_entry.recovery,"fit":_entry.fitting,"core":outcome,"boss":proof,"resolved_q":budget.resolved_q,"public_eligible":false}
		_snapshot.make_read_only()
	return true
