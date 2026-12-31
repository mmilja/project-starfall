extends RefCounted
## Non-banking authority. Does not fabricate or consume a Normal witness.
const Seed := preload("res://combat/core_attempt_seed.gd")
const Scope := preload("res://rc/private_scope.gd")
const Store := preload("res://profile/local_profile.gd")
const Normal := preload("res://profile/normal_campaign_session.gd")
const Fit := preload("res://profile/core_fit_contract.gd")
const Records := preload("res://profile/expert_campaign_records.gd")
const Bullet := preload("res://profile/bullet_pressure_session.gd")
const Recovery := preload("res://combat/pressure/manifest_recovery.gd")
const MODES := ["Normal","Expert","Bullet Hell"] # historical source fixture
const DISPLAY_MODES := ["Normal","Expert","Bullet Hell","Expert Bullet Hell"]
const STRESS_MODE := "Bullet Hell ×2"
const CALIBRATED_REVISION:=17
static func selected_calibration()->int:
	return Scope.CYCLIC_PRESSURE if Scope.cyclic_active() else (Scope.RC7_PRESSURE if Scope.rc7_active() else CALIBRATED_REVISION)

const MENU_MODES := ["Normal","Expert","Bullet Hell","Expert Bullet Hell",STRESS_MODE]

# Current menu and mounted extended Lab share one admitted tier domain.
# Historical nonextended fixtures remain independently capped at 10/15.
static func current_rank_cap(mode:String)->int:
	return 30 if mode in ["Expert","Expert Bullet Hell"] else 20

static func fresh() -> Node:
	if not Scope.valid(): return null
	var store := Store.new()
	store.save_path = "user://c16-probe/rc2-lab/never-save.save"
	store.set_meta("starfall_lab",true)
	store.profile = store.fresh_profile()
	for slot in Fit.Modules.SLOT_MODULES:
		for id in Fit.Modules.SLOT_MODULES[slot]:
			if id not in store.profile.owned_modules: store.profile.owned_modules.append(id)
	return store

static func mount(store: Node, mode: String, route: String, rank: int, draft: Dictionary, boss_only := false, candidate_recipe := "", extended:=false) -> Node:
	if not candidate_recipe.is_empty():
		if boss_only:return null
		if mode=="Expert" and candidate_recipe not in ["r30_expert","r38_expert"]:return null
		if mode=="Bullet Hell" and not candidate_recipe.begins_with("r30_bullet"):return null
		if mode=="Normal" and candidate_recipe.begins_with("r30_"):return null
	if not Scope.lab_store(store) or mode not in MODES or route not in Normal.CHAIN or (mode == "Bullet Hell" and route != Fit.ARMADA) or rank < 1 or rank > (current_rank_cap(mode) if extended else (15 if mode == "Expert" else 10)): return null
	var info := Fit.inspect(store,route,draft,true)
	if not info.ok: return null
	var fit: Dictionary = info.fit
	var packed := Fit.scene_for(fit)
	if packed == null: return null
	var scene := packed.instantiate()
	scene.sector_id = route
	var ok := false
	if mode == "Normal":
		var session := Normal.from_lab(store,route,rank,extended) as Normal
		scene.encounter = store.catalog.sectors[route].encounter
		ok = session != null and scene.configure_core_campaign_sortie(store,"",{},session,fit)
	else:
		var index := Normal.CHAIN.find(route)
		var stage = Bullet.new() if mode == "Bullet Hell" else Records.STAGES[index].new()
		stage._store = store
		stage._normal_witness = {} # intentionally absent; never grants qualification
		stage._armed_module = fit.gear.primary if mode == "Expert" else ""
		stage._origin = Records.deep_freeze({"version":1,"id":Crypto.new().generate_random_bytes(16).hex_encode(),"mode":"bullet_hell" if mode == "Bullet Hell" else "expert","kind":"lab","qualification":"private_test_lab","public_eligible":false})
		var recovery: Dictionary
		if mode == "Expert":
			recovery = Records.entry(index,fit).duplicate()
			recovery.entry_tier = rank
		else:
			stage._multiple = 2
			recovery = {"version":1,"id":Bullet.QUAL_B,"entry_tier":rank,"expected_finish_tier":10,"adaptive_drop_profile":Recovery.ARMADA_PROFILE,"base_chance":Recovery.Drop.BASE,"shield_start":0,"shield_cap":3,"effective_cap":10,"prospective_cap":10,"secondary_stock":1 if fit.gear.secondary in ["rail_capacitor","warden_missile_rack","interceptor_pod","sweep_disc"] else 2}
		stage._entry = Records.deep_freeze({"route":route,"gear":fit.gear,"owned":store.profile.owned_modules.duplicate(),"style":fit.style,"choices":fit.choices,"recovery":recovery,"fitting":fit})
		scene.encounter = stage.stage_source()
		ok = scene.configure_expert_stage_control(store,stage,fit)
	if not ok:
		scene.free()
		return null
	scene._private_lab_boss_only = boss_only
	scene._private_rc2_recipe=candidate_recipe
	if extended:scene._extended_lab_cap=current_rank_cap(mode)
	return scene

# Full modes select the corresponding actual Normal/Expert base and overlay
# the exact densified source. The historical 1-sector fixture remains callable
# by previous source tests, never by the private RC menu.
static func mount_current(store:Node,mode:String,route:String,rank:int,draft:Dictionary,boss_only:=false,calibration_revision:=0)->Node:
	if not Scope.lab_store(store) or mode not in MENU_MODES or calibration_revision not in [0,CALIBRATED_REVISION,selected_calibration()]:return null
	if calibration_revision!=0 and (boss_only or not bool(store.get_meta("starfall_rc3_lab_strategy",false))):return null
	if mode==STRESS_MODE and (boss_only or not bool(store.get_meta("starfall_rc3_lab_strategy",false))):return null
	var expert:=mode in ["Expert","Expert Bullet Hell"]
	var dense:=mode in ["Bullet Hell","Expert Bullet Hell",STRESS_MODE]
	var recipe:String="" if boss_only else ("r38_expert" if expert else preload("res://combat/pressure/rc2_dynamic_library.gd").NormalRecipes.get(route,""))
	var scene:=mount(store,"Expert" if expert else "Normal",route,rank,draft,boss_only,recipe,true)
	if scene==null:return null
	scene._full_bullet_lab=dense and not boss_only
	scene._rc2_integrated_recovery=not boss_only
	scene._rc2_boss_practice=boss_only and not expert
	scene._private_lab_mode_label=mode
	scene._lab_pressure_revision=calibration_revision
	if not boss_only and bool(store.get_meta("starfall_rc3_lab_strategy",false)):
		scene._strategy_lab_current=true
		if expert:scene._expert_foundation._lab_strategy_domain=Seed.EXPERT_BULLET_CAMPAIGN if dense else Seed.EXPERT
		else:scene._normal_campaign._lab_strategy_domain=Seed.BULLET_CAMPAIGN if dense else Seed.NORMAL
	return scene


static func mount_encounter(store:Node,mode:String,route:String,rank:int,draft:Dictionary,number:int,wave:StringName,calibration_revision:=0)->Node:
	if not Scope.lab_store(store) or not bool(store.get_meta("starfall_rc3_lab_strategy",false)):return null
	var spec:Dictionary=preload("res://rc/encounter_lab.gd").choose(mode,route,number,wave,calibration_revision)
	return mount_encounter_spec(store,rank,draft,spec)

# A comparison matrix may reuse a preview instead of compiling it again
# for each fitting. The live director still recompiles and validates its
# full source, receipt, selected wave, and nonbanking authority on launch.
static func mount_encounter_spec(store:Node,rank:int,draft:Dictionary,spec:Dictionary)->Node:
	if not Scope.lab_store(store) or not bool(store.get_meta("starfall_rc3_lab_strategy",false)) or spec.is_empty():return null
	var mode:String=spec.get("mode","")
	var route:String=spec.get("route","")
	if preload("res://rc/encounter_lab.gd").attempt_seed(mode,int(spec.get("number",0)))!=spec.get("seed") or not spec.has("row") or not spec.has("signature"):return null
	var scene:=mount_current(store,mode,route,rank,draft,false)
	if scene==null:return null
	var revision:int=spec.get("pressure_revision",0)
	if revision not in [0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,19,20]:scene.free();return null
	scene._lab_pressure_revision=revision
	scene._lab_packet_spec=spec.duplicate(true)
	scene._lab_packet_draft=draft.duplicate(true)
	scene._lab_packet_rank=rank
	if scene._normal_campaign!=null:scene._normal_campaign._diagnostic_seed=spec.seed
	else:scene._expert_foundation._diagnostic_seed=spec.seed
	return scene
