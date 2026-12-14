extends RefCounted

## X01 guarded existing-route control, not an Expert stage or public access.
## Normal technical completion is attested only by the actual live same-store
## campaign session, never a saved flag or the terminal-probe class.
const Normal := preload("res://profile/normal_campaign_session.gd")
const Seed := preload("res://combat/core_attempt_seed.gd")
const Fit := preload("res://profile/core_fit_contract.gd")
const CoreOutcome := preload("res://profile/core_outcome.gd")
const Orbital := preload("res://combat/pressure/orbital_trial_library.gd")
const Recovery := preload("res://combat/orbital_recovery_pilot.gd")
const Terminal := preload("res://combat/terminal_encounter.gd")
const VERSION := 1
const MODE := "expert"
const QUALIFICATION := "expert_foundation_orbital_control_v1"
const PULSE_DIAGNOSTIC := "expert_pulse_x02_unbanked_control_v1"
const SPREADER_DIAGNOSTIC := "expert_spreader_x03_unbanked_control_v1"
const WARDEN_DIAGNOSTIC := "expert_warden_x04_unbanked_control_v1"
const FLARE_DIAGNOSTIC := "expert_flare_x05_unbanked_control_v1"
const THREADBEAM_DIAGNOSTIC := "expert_threadbeam_x06_unbanked_control_v1"
const CROSSLINE_DIAGNOSTIC := "expert_crossline_x07_unbanked_control_v1"
const DIAGNOSTICS := {"pulse_cannon":PULSE_DIAGNOSTIC,"plasma_spreader":SPREADER_DIAGNOSTIC,"warden_plasma_cannon":WARDEN_DIAGNOSTIC,"flare_cannon":FLARE_DIAGNOSTIC,"threadbeam":THREADBEAM_DIAGNOSTIC,"crossline_cannon":CROSSLINE_DIAGNOSTIC}
const DIAGNOSTIC_LABELS := {"pulse_cannon":"Pulse","plasma_spreader":"Spreader","warden_plasma_cannon":"Warden","flare_cannon":"Flare","threadbeam":"Threadbeam","crossline_cannon":"Crossline"}
const EFFECTIVE_CAP := 10
const PROSPECTIVE_CAP := 15
const CONTROL_ENTRY := 8
const KEY := "core_expert_foundation_records"
const RECENT_LIMIT := 8
const PROSPECTIVE_PROFILE_ID := "expert_unselected_equal_deficit_v1"


## Paper/mechanical comparison with the same authored C04 opportunities
## and thresholds, but cap15. It is not a selected Expert stage profile,
## and this object is never attached to the effective-cap10 live control.
static func prospective_recovery_profile()->RefCounted:
	var opportunities:Array[Dictionary]=[]
	for slot in Recovery.SLOTS:
		opportunities.append({"id":slot[0],"source":slot[2],"branch":&"orbital_fixed","progress_quarters":slot[3]})
	return Recovery.Profile.create(Recovery.Profile.VERSION,PROSPECTIVE_CAP,Recovery.ANCHORS,opportunities)

var _store:Node
var _normal_witness:Dictionary
var _origin:Dictionary
var _entry:Dictionary
var _issued_scene:=0
var _active:=true
var _attempt:Dictionary
var _snapshot:Dictionary
var _banked_receipt:=""
var _allocator:=Seed.new()
var _armed_module:=""
var _diagnostic_seed:Dictionary={}

static func from_completed_normal(store:Node,normal:Normal,fit:Dictionary,armed_pulse:Variant=false,diagnostic_root:="")->RefCounted:
	if normal==null or not Normal.isolated(store) or not Fit.verify(store,Fit.ROUTE,fit,true):return null
	var witness:=normal.attest_live_completion(store)
	if witness.is_empty():return null
	var armed_module:=""
	if armed_pulse is bool:
		if armed_pulse:armed_module="pulse_cannon"
	elif armed_pulse is String and DIAGNOSTICS.has(armed_pulse):armed_module=armed_pulse
	else:return null
	if not armed_module.is_empty() and fit.gear.primary!=armed_module:return null
	if not diagnostic_root.is_empty() and armed_module.is_empty():return null
	var qualification:String=DIAGNOSTICS.get(armed_module,QUALIFICATION)
	var diagnostic:=Seed.derive(diagnostic_root,Seed.EXPERT) if not diagnostic_root.is_empty() else {}
	if not diagnostic_root.is_empty() and diagnostic.is_empty():return null
	var session:=new()
	session._armed_module=armed_module
	session._diagnostic_seed=diagnostic
	session._store=store
	session._normal_witness=witness
	session._origin={"version":VERSION,"id":Crypto.new().generate_random_bytes(16).hex_encode(),"mode":MODE,"kind":"campaign","qualification":qualification,"public_eligible":false,"normal_origin":witness.origin_id,"normal_final_receipt":witness.ordered_receipts.back().receipt}
	session._origin.make_read_only()
	var owned:Array=store.profile.owned_modules.duplicate()
	owned.make_read_only()
	var recovery:Dictionary={"version":VERSION,"id":QUALIFICATION,"entry_tier":CONTROL_ENTRY,"expected_finish_tier":Recovery.EXPECTED_FINISH_TIER,"adaptive_drop_profile":Recovery.PROFILE_ID,"base_chance":Recovery.Drop.BASE,"shield_start":0,"shield_cap":3,"effective_cap":EFFECTIVE_CAP,"prospective_cap":PROSPECTIVE_CAP,"prospective_profile":PROSPECTIVE_PROFILE_ID,"secondary_stock":1 if fit.gear.secondary in ["rail_capacitor","warden_missile_rack","interceptor_pod","sweep_disc"] else 2}
	if not armed_module.is_empty():
		recovery.id=qualification
		recovery.entry_tier=10
		recovery.effective_cap=PROSPECTIVE_CAP
		recovery.adaptive_drop_profile=PROSPECTIVE_PROFILE_ID
	recovery.make_read_only()
	session._entry={"route":Fit.ROUTE,"gear":fit.gear,"owned":owned,"style":fit.style,"choices":fit.choices,"recovery":recovery,"fitting":fit}
	session._entry.make_read_only()
	return session

func origin()->Dictionary:return _origin
func attempt()->Dictionary:return _attempt
func pulse_armed()->bool:return _armed_module=="pulse_cannon"
func spreader_armed()->bool:return _armed_module=="plasma_spreader"
func warden_armed()->bool:return _armed_module=="warden_plasma_cannon"
func flare_armed()->bool:return _armed_module=="flare_cannon"
func threadbeam_armed()->bool:return _armed_module=="threadbeam"
func crossline_armed()->bool:return _armed_module=="crossline_cannon"
func armed_diagnostic()->bool:return not _armed_module.is_empty()
func diagnostic_label()->String:return DIAGNOSTIC_LABELS.get(_armed_module,"")
func diagnostic_title(valid:bool)->String:
	return "Expert %s diagnostic %s"%[diagnostic_label(),"complete" if valid else "invalid"]


func diagnostic_result_label(_valid:bool)->String:
	return "Expanded Expert stage · Unbanked · No public or successor access" if is_expanded_stage() else "Actual existing-route control · Unbanked · No Expert stage unlock"


func is_expanded_stage()->bool:return false

func bind_control(store:Node,scene:Node,fit:Dictionary)->bool:
	if not _active or store!=_store or not Normal.isolated(store) or _issued_scene!=0 or not is_instance_valid(scene) or scene.is_inside_tree() or fit!=_entry.fitting or not Fit.verify(store,Fit.ROUTE,fit,true):return false
	_issued_scene=scene.get_instance_id()
	return true

func begin_attempt(store:Node,scene:Node)->Dictionary:
	if not _active or store!=_store or not Normal.isolated(store) or not is_instance_valid(scene) or scene.get_instance_id()!=_issued_scene:return {}
	var seed:=_allocator.allocate(Seed.EXPERT) if _diagnostic_seed.is_empty() else _diagnostic_seed
	_diagnostic_seed={}
	var old:String=_attempt.get("receipt","")
	while seed.root==old:seed=_allocator.allocate(Seed.EXPERT)
	_attempt={"origin":_origin,"route":Fit.ROUTE,"entry":_entry,"seed":seed,"receipt":seed.root,"revision":int(store.profile.get(KEY,{}).get("revision",0))}
	_attempt.make_read_only()
	_snapshot={}
	_banked_receipt=""
	return _attempt

func abandon()->void:
	_active=false

func _actual_complete(scene:Node,terminal:Terminal,context:Dictionary,cap:int)->bool:
	if not _active or _attempt.is_empty() or not Normal.isolated(_store) or not is_instance_valid(scene) or scene.get_instance_id()!=_issued_scene or scene._terminal!=terminal or context.get("receipt")!=_attempt.receipt or context.get("revision")!=_attempt.revision or context.get("route")!=Fit.ROUTE or context.get("gear")!=_entry.gear or context.get("field")!="Classic":return false
	if terminal.scene_file_path!=Orbital.Source.waves[-1].terminal_encounter.resource_path or scene.run.primary_tier_cap!=cap or scene.run.passive_shield_cap!=3:return false
	var budget=scene._waves.budget
	var manifest:Dictionary=scene.orbital_qualification_manifest()
	return budget!=null and budget.ended and not budget.failed and budget.resolved_q==Orbital.TOTAL and scene._waves.wave_index==Orbital.Source.waves.size() and manifest.get("seed")=="%016x"%_attempt.seed.enemy and Orbital.verify(manifest) and not CoreOutcome.capture(terminal,context,{}).is_empty()

func diagnostic_completed(scene:Node,terminal:Terminal,context:Dictionary)->bool:
	var armed:bool=(pulse_armed() and scene._cannon.expert_pulse_enabled) or (spreader_armed() and scene._cannon.expert_spreader_enabled) or (warden_armed() and scene._cannon.expert_warden_enabled) or (flare_armed() and scene._cannon.expert_flare_enabled) or (threadbeam_armed() and scene._expert_threadbeam_enabled and scene._threadbeam_profile_enabled) or (crossline_armed() and scene._cannon.expert_crossline_enabled)
	return armed and scene._cannon.module_id==_armed_module and _actual_complete(scene,terminal,context,PROSPECTIVE_CAP)

func capture_terminal(scene:Node,terminal:Terminal,context:Dictionary)->Dictionary:
	# X02's higher-rank matched firing control is explicitly unbanked.
	if armed_diagnostic() or not _actual_complete(scene,terminal,context,EFFECTIVE_CAP):return {}
	if _snapshot.is_empty():
		var outcome:=CoreOutcome.capture(terminal,context,{})
		if outcome.is_empty():return {}
		_snapshot={"version":VERSION,"origin":_origin,"normal_witness":_normal_witness,"seed":_attempt.seed,"entry":_entry.recovery,"fit":_entry.fitting,"core":outcome,"public_eligible":false}
		_snapshot.make_read_only()
	return _snapshot

func authorized(store:Node,snapshot:Dictionary)->bool:
	return not armed_diagnostic() and _active and Normal.isolated(store) and store==_store and not _snapshot.is_empty() and is_same(snapshot,_snapshot) and snapshot.core.receipt==_attempt.receipt and snapshot.core.revision==_attempt.revision and snapshot.origin==_origin and snapshot.seed==_attempt.seed

func accepted(store:Node,snapshot:Dictionary)->bool:
	if not authorized(store,snapshot):return false
	for row in store.profile.get(KEY,{}).get("campaign",[]):
		if row==snapshot:
			_banked_receipt=snapshot.core.receipt
			return true
	return false
