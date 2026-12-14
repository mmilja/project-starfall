extends "res://profile/expert_stage_session.gd"

## B01 isolated actual pressure comparison. Shares only the private stage
## mounting seam, never Expert rank15, progression, or public authority.
const Pressure:=preload("res://combat/pressure/bullet_hell_pressure_library.gd")
const RecoveryB:=preload("res://combat/pressure/manifest_recovery.gd")
const NormalRecords:=preload("res://profile/core_mode_records.gd")
const QUAL_B:="bullet_armada_pressure_comparison_v1"
var _multiple:=1
const QUALIFIED:="bullet_armada_qualified_internal_v1"


static func start(store:Node,normal:Normal,fit:Dictionary,multiple:int,root_id:String)->RefCounted:
	if normal==null or not Normal.isolated(store) or not Fit.verify(store,Fit.ARMADA,fit,true):return null
	var witness:=normal.attest_live_completion(store)
	return from_witness(store,witness,fit,multiple,root_id,false)

static func from_witness(store:Node,witness:Dictionary,fit:Dictionary,multiple:int,root_id:String,qualified:bool)->RefCounted:
	if not Normal.isolated(store) or not NormalRecords.valid_live_witness(store.profile,witness) or not Fit.verify(store,Fit.ARMADA,fit,true) or (qualified and multiple!=2):return null
	var seed:=Seed.derive(root_id,Seed.BULLET) if not root_id.is_empty() else Seed.derive(Crypto.new().generate_random_bytes(16).hex_encode(),Seed.BULLET)
	if seed.is_empty():return null
	var manifest:=Pressure.compile("%016x"%seed.enemy,multiple)
	if not Pressure.verify(manifest):return null
	var session:=new()
	session._store=store;session._normal_witness=witness;session._diagnostic_seed=seed;session._multiple=multiple
	session._origin={"version":1,"id":Crypto.new().generate_random_bytes(16).hex_encode(),"mode":"bullet_hell","kind":"qualified" if qualified else "comparison","qualification":QUALIFIED if qualified else QUAL_B,"public_eligible":false,"normal_origin":witness.origin_id,"normal_final_receipt":witness.ordered_receipts.back().receipt}
	session._origin.make_read_only()
	var owned:Array=store.profile.owned_modules.duplicate();owned.make_read_only()
	var entry:Dictionary={"version":1,"id":QUALIFIED if qualified else QUAL_B,"entry_tier":9,"expected_finish_tier":10,"adaptive_drop_profile":RecoveryB.ARMADA_PROFILE,"base_chance":RecoveryB.Drop.BASE,"shield_start":0,"shield_cap":3,"effective_cap":10,"prospective_cap":10,"secondary_stock":1 if fit.gear.secondary in ["rail_capacitor","warden_missile_rack","interceptor_pod","sweep_disc"] else 2}
	entry.make_read_only()
	session._entry={"route":Fit.ARMADA,"gear":fit.gear,"owned":owned,"style":fit.style,"choices":fit.choices,"recovery":entry,"fitting":fit}
	session._entry.make_read_only()
	return session


func armed_diagnostic()->bool:return true
func diagnostic_label()->String:return "Bullet Hell pressure"
func diagnostic_title(valid:bool)->String:return "Bullet Hell pressure comparison "+("complete" if valid else "invalid")
func diagnostic_result_label(_valid:bool)->String:return "Private qualified Bullet Hell · Normal cap10" if _origin.get("kind")=="qualified" else "Internal pressure comparison · Normal cap10 · Unbanked"
func stage_label()->String:return "Bullet Hell comparison ×%d · Final Armada · Internal"%_multiple
func stage_cap()->int:return 10
func stage_route()->String:return Fit.ARMADA
func stage_source()->CombatEncounter:return Pressure.Source
func stage_terminal_path()->String:return Pressure.Source.waves.back().terminal_encounter.resource_path
func stage_compile(seed:String)->Dictionary:return Pressure.compile(seed,_multiple)
func stage_verify(manifest:Dictionary)->bool:return Pressure.verify(manifest)


func begin_attempt(store:Node,scene:Node)->Dictionary:
	if not _active or store!=_store or not Normal.isolated(store) or not is_instance_valid(scene) or scene.get_instance_id()!=_issued_scene:return {}
	var seed:=_allocator.allocate(Seed.BULLET) if _diagnostic_seed.is_empty() else _diagnostic_seed
	_diagnostic_seed={}
	while seed.root==_attempt.get("receipt",""):seed=_allocator.allocate(Seed.BULLET)
	_attempt={"origin":_origin,"route":stage_route(),"entry":_entry,"seed":seed,"receipt":seed.root,"revision":0}
	_attempt.make_read_only();_snapshot={};_banked_receipt=""
	return _attempt


func stage_install(scene:Node,manifest:Dictionary)->bool:
	if not Pressure.verify(manifest):return false
	var proof:=Fit.armada_proofs(manifest.base)
	if not proof.get("ok",false) or not scene._utility.configure_route_proofs(proof.wing,proof.priority):return false
	scene._manifest_recovery=RecoveryB.create_bullet_armada(manifest,scene._attempt_seed.loot)
	if scene._manifest_recovery==null or not scene._waves.install_bullet_pressure_budget(manifest,scene._manifest_safe_boundary):return false
	scene._armada_manifest=manifest.base
	return true


func diagnostic_completed(scene:Node,terminal:Terminal,context:Dictionary)->bool:
	if not _active or _attempt.is_empty() or not Normal.isolated(_store) or not is_instance_valid(scene) or scene.get_instance_id()!=_issued_scene or scene._terminal!=terminal or context.get("receipt")!=_attempt.receipt or context.get("revision")!=0 or context.get("route")!=stage_route() or context.get("gear")!=_entry.gear or context.get("field")!="Classic":return false
	if terminal.scene_file_path!=stage_terminal_path() or scene.run.primary_tier_cap!=10 or scene.run.passive_shield_cap!=3 or scene._cannon.module_id!=_entry.gear.primary:return false
	var budget=scene._waves.budget;var manifest:Dictionary=scene.expert_stage_manifest()
	if budget==null or not budget.ended or budget.failed or budget.resolved_q!=manifest.get("total_q") or scene._waves.wave_index!=manifest.encounter.waves.size() or manifest.get("seed")!="%016x"%_attempt.seed.enemy or not stage_verify(manifest):return false
	var outcome:=CoreOutcome.capture(terminal,context,{})
	if outcome.is_empty():return false
	if _snapshot.is_empty():
		_snapshot={"version":1,"mode":"bullet_hell","origin":_origin,"normal_witness":_normal_witness,"seed":_attempt.seed,"entry":_entry.recovery,"fit":_entry.fitting,"core":outcome,"resolved_q":budget.resolved_q,"nominal":_multiple,"public_eligible":false}
		_snapshot.make_read_only()
	return true
