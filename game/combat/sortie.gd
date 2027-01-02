extends Node2D


# Provisional Engine Accelerator tuning for combat playtests.
const ACCELERATOR_MULTIPLIER := 1.25
const Vanguard = preload("res://prototype/vanguard.gd")
const UIScale := preload("res://ui/ui_scale.gd")
const CombatField := preload("res://combat/combat_field.gd")
const PulseCannon = preload("res://shared/pulse_cannon.gd")
const ProjectileStream = preload("res://shared/projectile_stream.gd")
const RunState = preload("res://combat/run_state.gd")
const WeaponRange = preload("res://combat/weapon_range.gd")
const WaveDirector = preload("res://combat/wave_director.gd")
const SectorCatalog := preload("res://profile/sector_catalog.gd")
const Encounter = preload("res://combat/encounters/combat_encounter.gd")
const EnemyThreats = preload("res://combat/enemy_threats.gd")
const VolatileIntent := preload("res://combat/intent_presentation.gd")
const Terminal = preload("res://combat/terminal_encounter.gd")
const TerminalRecovery := preload("res://combat/terminal_recovery.gd")
const OpeningWarden := preload("res://combat/iron_warden.gd")
const TerminalCalibration:=preload("res://combat/terminal_calibration.gd")
const ColonySentinel := preload("res://combat/foundry_sentinel.gd")
const ColonyOverseer := preload("res://combat/expert_foundry_overseer.gd")
const CrimsonVeil := preload("res://combat/veil_frigate.gd")
const CrimsonMarshal := preload("res://combat/expert_veil_marshal.gd")
const HiveRegent := preload("res://combat/brood_regent.gd")
const HiveSovereign := preload("res://combat/expert_hive_sovereign.gd")
const HorizonCustodian := preload("res://combat/gravity_custodian.gd")
const HorizonWarden := preload("res://combat/expert_horizon_warden.gd")
const ArmadaBastion := preload("res://combat/command_bastion.gd")
const ArmadaAdmiral := preload("res://combat/expert_armada_admiral.gd")
const Trials := preload("res://combat/trial_catalog.gd")
const AnchorLine := preload("res://combat/anchor_line.gd")
const TERMINAL_WARNING_SECONDS := 2.0
const SECONDARY_FIRE := &"secondary_fire"
const MISSILE_ANGLES := [-6.0, 0.0, 6.0]
const MISSILE_SPEED := 680.0
const MISSILE_DAMAGE := 3
const MISSILE_COLOR := Color("f6d489")

const FIRST_BURST_TIME := 0.6
const BURST_INTERVAL := 1.0
const WARNING_SECONDS := 0.3
const BOLT_X_OFFSETS := [-9.0, 9.0]
const DemoSecondary:=preload("res://combat/strategy/equipment_demo_secondary.gd")
const DemoBeam:=preload("res://combat/strategy/equipment_demo_beam.gd")
const EquipmentDemo:=preload("res://combat/strategy/equipment_demo_patterns.gd")
const BOLT_SPEED := 440.0
const BOLT_RADIUS := 5.0
const BOLT_COLOR := Color("ff926b")
const BURST_ORIGIN := Vector2(360.0, 200.0)
const REFLECT_DAMAGE := 3
const REFLECT_COLOR := Color("a0ffe9")
const SHIELD_COLOR := Color("75abef")
const HEAVY_ORIGIN := Vector2(540.0, 200.0)
const HEAVY_LAUNCH_TIME := 2.4
const HEAVY_WARNING_SECONDS := 0.75
const HEAVY_SPEED := 480.0
const INVULNERABLE_TINT := Color("9dc3ff")


const GravityCurve = preload("res://combat/encounters/gravity_curve.gd")
const ThreatSource := preload("res://combat/threat_source.gd")


class HostileBolt:
	var curve: GravityCurve
	var demonstration_split_remaining:=-1.0
	var demonstration_effect:StringName
	var demonstration_pierced_serial:=-1
	var threat_source: ThreatSource
	var age := 0.0
	var position: Vector2
	var velocity: Vector2
	var radius: float
	var linked_at := -1.0
	var shieldable: bool
	var serial := -1

	func _init(origin: Vector2, motion: Vector2, size: float, can_be_shielded: bool) -> void:
		position = origin
		velocity = motion
		radius = size
		shieldable = can_be_shielded


var run := RunState.new()
var _next_bolt_serial := 0
const Objectives := preload("res://combat/objective_rules.gd")
const CoreCompatibility := preload("res://combat/core_compatibility.gd")
var _objective: Dictionary = {}
var _openings := {}
var _objective_serial := -1
var _missed := ""
var _objective_wave := -1
var _source_seen := false


func _objective_status() -> String:
	if _objective.is_empty():
		return ""
	if not completed_objective().is_empty():
		return "%s • goal met" % _objective.label
	if not _missed.is_empty():
		return "%s • missed: %s" % [_objective.label, _missed]
	return "%s • %d/%d" % [_objective.label, _openings.size(), _objective.threshold]


func _update_objective() -> void:
	%ObjectiveStatus.visible = not _objective.is_empty()
	if _objective.is_empty():
		return
	if _missed.is_empty() and completed_objective().is_empty():
		if _waves.wave_index > _objective_wave:
			_missed = "wave ended"
		var present := false
		for enemy in _waves.live_enemies:
			if enemy.spawn.id != _objective.source or _waves.wave_index != _objective_wave:
				continue
			present = true
			_source_seen = true
			if enemy.spent:
				if _objective.event == &"before_call":
					_missed = "Courier called"
				elif _objective.event == &"before_repair":
					_missed = "repair window closed"
		if _source_seen and not present and _objective.event == &"opening_damage":
			_missed = "Guard gone"
		if _source_seen and _objective.event == &"mine_defused":
			var can_defuse := false
			for mine in _waves.mines:
				if mine.spawn and mine.spawn.id == _objective.source and not mine.active:
					can_defuse = true
			if not can_defuse and (not present or not _waves.mines.is_empty()):
				_missed = "mine window closed"
		var activation = _waves.activations.get(_objective.get("attack", &""))
		if activation and activation.resolved:
			if _objective.event == &"rail_cancel" and activation.committed:
				_missed = "rail locked"
			elif _objective.event == &"curve_reflected":
				if not activation.committed:
					_missed = "volley canceled"
				elif not _bolts.any(func(bolt: HostileBolt) -> bool:
					return bolt.curve != null and bolt.curve.attack_id == _objective.attack and bolt.curve.bolt_index == _objective.bolt):
					_missed = "curve gone"
	%ObjectiveStatus.text = _objective_status()


func select_objective(id: String) -> bool:
	if is_inside_tree() or encounter == null or encounter.id != StringName(sector_id):
		return false
	_objective = Objectives.select(encounter, id)
	if _objective.is_empty() or (core_survival_fixture and fixture_results and CoreCompatibility.requires_legacy_reflect(id)):
		_objective = {}
		return false
	for index in encounter.waves.size():
		if encounter.waves[index].id == _objective.wave:
			_objective_wave = index
	return true


func _record_objective(wave: StringName, source: StringName, event: StringName, serial: int, opening: int, attack: StringName) -> void:
	if not run.is_alive() or _objective.is_empty() or wave != _objective.wave or source != _objective.source or event != _objective.event:
		return
	if attack != _objective.get("attack", &"") or (_objective_serial >= 0 and _objective_serial != serial):
		return
	_objective_serial = serial
	_openings[opening] = true


func completed_objective() -> String:
	if not _objective.is_empty() and _openings.size() >= _objective.threshold:
		return _objective.id
	return ""


var sector_id := SectorCatalog.DEFAULT_ID
# Classic is the only gameplay rectangle.
@export var field_rect := CombatField.CLASSIC
var _launch_snapshot: Dictionary = {}


func capture_launch(store: Node) -> void:
	var style: String = store.profile.equipped_style
	_launch_snapshot = {"gear": store.resolved_equipment(store.profile).duplicate(true),
		"style": style, "choices": store.available_appearance(store.profile, style, store.profile.appearance_choices).duplicate(true)}


var _trial_snapshot: Dictionary = {}
var _trial_finished := false
var _core_thread_probe := false
var _trial_saved := false


func trial_finished() -> bool:
	return _trial_finished


func trial_won() -> bool:
	return _core_thread_probe and CoreCompatibility.thread_met(run, _trial_finished)


## Named, non-banking Core diagnostic only.
func capture_core_thread_probe(snapshot: Dictionary, authored: Encounter) -> bool:
	if is_inside_tree() or not _trial_snapshot.is_empty() or snapshot.get("id") != Trials.THREAD or snapshot.get("field") != "Classic" or snapshot.get("category") != Trials.LOANER or authored == null or authored.id != StringName(Trials.THREAD):
		return false
	if CoreCompatibility.utility_role(String(snapshot.get("gear", {}).get("utility", ""))) != &"movement_only":
		return false
	_trial_snapshot = snapshot.duplicate(true)
	for key in ["gear", "choices"]:
		_trial_snapshot[key].make_read_only()
	_trial_snapshot.make_read_only()
	_launch_snapshot = {"gear": _trial_snapshot.gear, "style": _trial_snapshot.style, "choices": _trial_snapshot.choices}
	field_rect = CombatField.CLASSIC
	encounter = authored
	fixture_results = true
	_core_thread_probe = true
	internal_route_label = "Thread the Gap · Core v2 comparison"
	return true


func field_name() -> String:
	return "Classic"


@export var fixture_results := false
const AdaptivePickupPilot := preload("res://combat/orbital_recovery_pilot.gd")
var _adaptive_pickup: AdaptivePickupPilot
const ManifestEncounter := preload("res://combat/pressure/manifest_encounter.gd")
const DeadColonyTrialLibrary := preload("res://combat/pressure/dead_colony_trial_library.gd")
const ManifestRecovery := preload("res://combat/pressure/manifest_recovery.gd")
const ColonyTactics := preload("res://combat/pressure/colony_tactics.gd")
var _manifest_recovery: ManifestRecovery
var _terminal_recovery: TerminalRecovery
var _manifest_tactics: ColonyTactics
var _manifest_score: Dictionary = {}
const CORE_PILOT_PRIMARIES := ["pulse_cannon", "plasma_spreader", "flare_cannon",
	"warden_plasma_cannon", "threadbeam", "crossline_cannon"]
@export var core_cohesive_fixture := false
var core_cohesive_loaner := "pulse_cannon"
@export var core_manifest_adaptive_fixture := false
@export var core_manifest_fixture := false
@export var core_manifest_trial_seed := ""
@export var core_manifest_trial_early_furnace := false
@export var core_survival_fixture := false
@export var core_adaptive_pickup_fixture := false
@export var core_attempt_seed_fixture := false
@export var core_control_hud_fixture := false
const CoreBindings := preload("res://combat/core_fire_bindings.gd")
var _core_bindings: CoreBindings
var _core_peak := 0
var _core_absorbed := 0
var _core_tier_hits := 0
var _core_end_cause := ""
const AttemptSeed := preload("res://combat/core_attempt_seed.gd")
var _attempt_allocator := AttemptSeed.new()
var _attempt_seed: Dictionary = {}
var _attempt_fittings: Dictionary = {}

@export var core_terminal_tie := RunState.TerminalTie.FATAL_CONTACT
@export_range(0, 3) var core_passive_shield_cap := 0
@export_range(0.35, 0.85, 0.05) var core_contact_grace := RunState.CORE_GRACE_SECONDS
@export var internal_route_label := ""
@export var internal_backdrop: Texture2D
@export var encounter: Encounter = SectorCatalog.ORBITAL.encounter
@export var fixture_hazards := false
@export var preserve_curved_fixture := false
@export var deep_weapon_pilot := false

@onready var _ship: Vanguard = %Vanguard
@onready var _port_plume: Sprite2D = %Vanguard/PortPlume
@onready var _starboard_plume: Sprite2D = %Vanguard/StarboardPlume
@onready var _backdrop: Node2D = $Backdrop
@onready var _planet: TextureRect = $Backdrop/Planet
@onready var _salvage_status: Label = %SalvageStatus
@onready var _muzzle: Marker2D = %Vanguard/Muzzle
@onready var _wave_label: Label = %WaveStatus
@onready var _loadout_label: Label = %Loadout
@onready var _recovery_label: Label = %Recovery
@onready var _invulnerability_label: Label = %Invulnerable
@onready var _defeat_menu: Control = %DefeatMenu
@onready var _final_score: Label = %FinalScore
@onready var _retry_button: Button = %RetryButton

const POD_DELAY := 0.55

class RelayPod extends ProjectileStream.Shot:
	var remaining := POD_DELAY

	func cue_fraction() -> float:
		return 1.0 - remaining / POD_DELAY

class SweepDisc:
	var route := PackedVector2Array()
	var position: Vector2
	var next := 1
	var damaged := {}
	var _firing: Dictionary

	func firing() -> Dictionary:
		return _firing

	func travel_speed() -> float:
		return _firing.get("speed", 740.0)

	func bounded_ranked_contact() -> bool:
		return not _firing.is_empty() and _firing.rank > 1 and _firing.path != &"stock"


	func _init(origin: Vector2, forward: Vector2, captured_route := PackedVector2Array(), captured: Dictionary = {}) -> void:
		position = origin
		_firing = captured.duplicate()
		_firing.make_read_only()
		if not captured_route.is_empty():
			route = captured_route.duplicate()
			return
		var right := Vector2(-forward.y, forward.x)
		for i in 17:
			var t := i / 16.0
			route.append(origin + forward * (510.0 * t) + right * (42.0 * sin(PI * t)))
		for i in 17:
			var t := i / 16.0
			route.append(origin + forward * (510.0 * (1.0 - t)) - right * (36.0 * (1.0 - t) + 100.0 * sin(PI * t)))

var _discs: Array[SweepDisc] = []
var _anchors: Array[AnchorLine] = []
var _pods: Array[RelayPod] = []

const RankedRailContact := preload("res://combat/ranked_rail_contact.gd")
class RailShot extends ProjectileStream.Shot:
	var pierced_serial := -1
	var first_step_fraction := 1.0
	var _firing: Dictionary

	func _init(origin: Vector2, forward: Vector2, captured: Dictionary = {}) -> void:
		super(origin, forward)
		_firing = captured.duplicate()
		_firing.make_read_only()

	func firing() -> Dictionary:
		return _firing


class RackMissile extends ProjectileStream.Shot:
	var enemy: WaveDirector.LiveEnemy
	var part := -1


@onready var _fittings := %Vanguard/Fittings
var _visual_gear := {}
var _launch_style := ""
var _launch_choices := {}
var _secondary := "missile_burst"
var _unbanked_result_shown := false
const CoreOutcome := preload("res://profile/core_outcome.gd")
var _core_record_probe_store: Node
var _core_record_probe_context := {}
var _core_record_probe_snapshot := {}


const UtilityProgression := preload("res://combat/utility_progression.gd")
const SectorModules := preload("res://profile/module_catalog.gd")
var _utility := UtilityProgression.new()
var _utility_comparison_module := ""
var _utility_comparison_path := ""
var _utility_comparison_primary := ""
var _utility_comparison_secondary := ""


## Named non-banking Orbital candidate only; never remaps owned profile gear.
func configure_utility_comparison(module: String, path: String, primary := "", secondary := "") -> bool:
	if is_inside_tree() or not fixture_results or not core_survival_fixture or preserve_curved_fixture or field_rect != CombatField.CLASSIC or encounter != SectorCatalog.ORBITAL.encounter:
		return false
	if not UtilityProgression.LABELS.has(module) or path not in ["A", "B"]:
		return false
	# Existing Threadbeam is a real ray, not a configurable target cone.
	if module == UtilityProgression.Focus.ID and not UtilityProgression.Focus.supports(primary):
		return false
	if module == UtilityProgression.Vector.ID and not UtilityProgression.Vector.supports(primary):
		return false
	if not primary.is_empty() and primary not in SectorModules.SLOT_MODULES.primary:
		return false
	if module == UtilityProgression.Induction.ID and not UtilityProgression.Induction.supports(secondary):
		return false
	if not secondary.is_empty() and secondary not in SectorModules.SLOT_MODULES.secondary:
		return false
	_utility_comparison_secondary = secondary
	_utility_comparison_module = module
	_utility_comparison_path = path
	_utility_comparison_primary = primary
	return true


const CoreCampaign := preload("res://profile/campaign_route_contract.gd")
const NormalCampaign := preload("res://profile/normal_campaign_session.gd")
const CoreFit := preload("res://profile/core_fit_contract.gd")
const OrbitalLibrary := preload("res://combat/pressure/orbital_trial_library.gd")
const ArmadaLibrary := preload("res://combat/pressure/armada_trial_library.gd")
var _armada_qualification := false
var _armada_manifest := {}
const HorizonLibrary := preload("res://combat/pressure/horizon_trial_library.gd")
var _horizon_qualification := false
var _horizon_manifest := {}
const HiveLibrary := preload("res://combat/pressure/hive_trial_library.gd")
var _hive_qualification := false
var _hive_manifest := {}
const CrimsonLibrary := preload("res://combat/pressure/crimson_trial_library.gd")
var _crimson_qualification := false
var _crimson_manifest := {}
var _normal_campaign: NormalCampaign
const ExpertFoundationSession := preload("res://profile/expert_foundation_session.gd")
const ExpertStage := preload("res://profile/expert_stage_session.gd")
const ExpertOrbitalLibrary := preload("res://combat/pressure/expert_orbital_library.gd")
const ExpertOrbitalRecovery := preload("res://combat/expert_orbital_recovery.gd")
var _expert_stage_manifest:Dictionary={}
var _expert_foundation:ExpertFoundationSession
var _expert_diagnostic_finished:=false
var _expert_diagnostic_complete:=false
var _qualified_attempt := {}
var _orbital_qualification := false
var _orbital_manifest := {}
var _colony_qualification := false
var _colony_manifest := {}
var _normal_transition := false
var _expert_journey:RefCounted
var _core_campaign_handoff := false
var _core_campaign_target := ""
var _core_campaign_opportunity := {}
var _core_campaign_owned := []
var _core_campaign_first_clear := false
var _core_compare_button: Button
var _private_lab_boss_only := false
var _private_rc2_recipe := ""
var _rc2_integrated_recovery:=false
var _extended_lab_cap:=0
var _extended_rank_cap:=0
var _rc2_boss_practice:=false
var _private_lab_mode_label:=""
var _lab_pressure_revision:=0
var _full_bullet_lab:=false
var _historical_normal_lab:=false
var _full_bullet_manifest:Dictionary={}
var _private_rc2_manifest: Dictionary = {}
var _strategy_lab_rules:Dictionary={}
var _strategy_lab_current:=false
var _lab_packet_spec:Dictionary={}
var _lab_packet_draft:Dictionary={}
var _lab_packet_rank:=0
var _lab_retry_pending:=false
var _strategy_lab_manifest:Dictionary={}
var _strategy_campaign_manifest:Dictionary={}
const RC2Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")


# S09 test-only entry seam. The ordinary campaign/menus never select
# strategy rules until the source-specific integration cards.
func configure_private_strategy_lab(rules:Dictionary)->bool:
	if is_inside_tree() or not is_private_lab() or _private_lab_boss_only or _private_rc2_recipe.is_empty() or not _strategy_lab_rules.is_empty() or rules.is_empty():return false
	_strategy_lab_rules=rules.duplicate(true)
	return true

func private_strategy_manifest()->Dictionary:return _strategy_campaign_manifest if not _strategy_campaign_manifest.is_empty() else _strategy_lab_manifest


func configure_core_campaign_sortie(store: Node, target: String, opportunities: Dictionary, session: NormalCampaign = null, fit: Dictionary = {}) -> bool:
	configure_core_record_probe(store)
	if _core_record_probe_store != store or store == null or sector_id not in CoreCampaign.CHAIN:
		return false
	if not fit.is_empty():
		if session == null or (not session.is_fit_qualification() and not session.is_live_qualification()) or not CoreFit.verify(store, sector_id, fit, session.is_live_qualification()) or scene_file_path != CoreFit.SCENES[fit.gear.secondary] or not has_method("_specialization_module") or call("_specialization_module") != fit.gear.secondary:
			return false
		set("comparison_path", CoreFit.secondary_enum(fit.secondary_path))
	if session != null:
		if field_rect != CombatField.CLASSIC or encounter != store.catalog.sectors[sector_id].encounter or not _launch_snapshot.is_empty() or not _trial_snapshot.is_empty() or not session.bind_sortie(store, sector_id, self, fit):
			return false
		_normal_campaign = session
		if session.is_rc2_candidate():
			_private_rc2_recipe=RC2Dynamic.NormalRecipes.get(sector_id,"")
			_rc2_integrated_recovery=true
		_orbital_qualification = session.is_live_qualification() and sector_id == CoreFit.ROUTE
		_colony_qualification = session.is_live_qualification() and sector_id == CoreFit.COLONY
		_crimson_qualification = session.is_live_qualification() and sector_id == CoreFit.CRIMSON
		_hive_qualification = session.is_live_qualification() and sector_id == CoreFit.HIVE
		_horizon_qualification = session.is_live_qualification() and sector_id == CoreFit.HORIZON
		_armada_qualification = session.is_live_qualification() and sector_id == CoreFit.ARMADA
		if _colony_qualification:
			core_manifest_fixture = true
			core_manifest_adaptive_fixture = true
		core_control_hud_fixture = true
	_core_campaign_handoff = true
	if opportunities.has(target) and target not in store.profile.owned_modules:
		_core_campaign_target = target
		_core_campaign_opportunity = opportunities[target]
	return true


func normal_campaign_attempt() -> Dictionary:
	return _qualified_attempt if _normal_campaign!=null else {}


func expert_foundation_attempt() -> Dictionary:
	return _qualified_attempt if _expert_foundation!=null else {}


func qualification_attempt() -> Dictionary:
	return _qualified_attempt


func expert_diagnostic_completed()->bool:
	return _expert_diagnostic_complete


## This is an explicitly controlled existing Orbital route, effective cap10.
## It cannot be launched through a public or ordinary Normal menu.
func configure_expert_foundation_control(store:Node,session:ExpertFoundationSession,fit:Dictionary)->bool:
	configure_core_record_probe(store)
	if _core_record_probe_store!=store or session==null or session.is_expanded_stage() or sector_id!=CoreFit.ROUTE or field_rect!=CombatField.CLASSIC or encounter!=OrbitalLibrary.Source or not _launch_snapshot.is_empty() or not _trial_snapshot.is_empty() or not CoreFit.verify(store,sector_id,fit,true) or scene_file_path!=CoreFit.SCENES[fit.gear.secondary] or not has_method("_specialization_module") or call("_specialization_module")!=fit.gear.secondary:return false
	if not session.bind_control(store,self,fit):return false
	_expert_foundation=session
	_orbital_qualification=true
	core_control_hud_fixture=true
	_core_campaign_handoff=true
	internal_route_label="Expert %s 11–15 · unbanked existing-route diagnostic"%session.diagnostic_label() if session.armed_diagnostic() else "Expert foundation · Orbital existing-route control"
	set("comparison_path",CoreFit.secondary_enum(fit.secondary_path))
	return true


func configure_expert_stage_control(store:Node,session:ExpertStage,fit:Dictionary)->bool:
	configure_core_record_probe(store)
	if _core_record_probe_store!=store or session==null or not session.is_expanded_stage() or sector_id!=session.stage_route() or field_rect!=CombatField.CLASSIC or encounter!=session.stage_source() or not _launch_snapshot.is_empty() or not _trial_snapshot.is_empty() or not CoreFit.verify(store,sector_id,fit,true) or scene_file_path!=CoreFit.SCENES[fit.gear.secondary] or not has_method("_specialization_module") or call("_specialization_module")!=fit.gear.secondary:return false
	if not session.bind_control(store,self,fit):return false
	_expert_foundation=session
	if session.is_rc2_candidate():
		_private_rc2_recipe=session.rc2_recipe()
		_rc2_integrated_recovery=true
	core_control_hud_fixture=true
	_core_campaign_handoff=true
	internal_route_label=session.stage_label()
	set("comparison_path",CoreFit.secondary_enum(fit.secondary_path))
	return true


func expert_stage_manifest()->Dictionary:return _expert_stage_manifest


func selected_core_fit() -> Dictionary:
	return _qualified_attempt.get("entry", {}).get("fitting", {})


func orbital_qualification_manifest() -> Dictionary:
	return _orbital_manifest


func colony_qualification_manifest() -> Dictionary:
	return _colony_manifest


func crimson_qualification_manifest() -> Dictionary:
	return _crimson_manifest


func hive_qualification_manifest() -> Dictionary:
	return _hive_manifest


func horizon_qualification_manifest() -> Dictionary:
	return _horizon_manifest


func armada_qualification_manifest() -> Dictionary:
	return _armada_manifest


func leave_normal_campaign() -> bool:
	if is_private_lab():
		if _normal_campaign != null: _normal_campaign.abandon()
		if _expert_foundation != null: _expert_foundation.abandon()
		_normal_transition = true
		get_node("/root/PrivateCoreBoot").open_test_lab()
		return true
	if _expert_foundation!=null:
		if %SaveRetry.visible:return true
		if _expert_journey!=null:_expert_journey.abandon(self)
		_expert_foundation.abandon()
		_normal_transition=true
		CoreCampaign.open_normal_title(get_tree(),_core_record_probe_store)
		return true
	if _normal_campaign == null:
		return false
	if %SaveRetry.visible:
		return true
	_normal_campaign.abandon()
	_normal_transition = true
	CoreCampaign.open_normal_title(get_tree(), _core_record_probe_store)
	return true


## Only an injected off-tree persistence probe, never the default profile.
func configure_core_record_probe(store: Node) -> void:
	if not is_inside_tree() and core_survival_fixture and fixture_results and store != null and not store.is_inside_tree() and (store.save_path.begins_with("user://c16-probe/") or preload("res://rc/private_scope.gd").default_store(store)):
		_core_record_probe_store = store

var _victory_saved := false
var _terminal: Terminal
var _cannon := PulseCannon.new()
var _last_rail: Resource
var _module_audio: AudioStreamPlayer
const CoreSfx := preload("res://rc/core_sfx.gd")
var _core_sfx: CoreSfx
var _scenery_base := {}
const SectorBackdrop := preload("res://rc/sector_backdrop.gd")
const CombatConsole := preload("res://rc/combat_console_skin.gd")
var _core_backdrop: SectorBackdrop
var _rail_audio: AudioStreamPlayer
var _waves: WaveDirector
var _range: WeaponRange
var _threats := EnemyThreats.new()
var _missiles: Array[ProjectileStream.Shot] = []
const INTERCEPT_RANGE := 160.0
const INTERCEPT_HALF_ANGLE := PI / 4
const BEAM_RAMP_SECONDS := 0.6
const UtilityArt := preload("res://art/vanguard/core_utility_art.gd")
var _utility_pulse_until := 0.0
const SecondaryArt := preload("res://art/vanguard/friendly_secondary_art.gd")
const ThreadbeamVisual := preload("res://art/vanguard/friendly_threadbeam_visual.gd")
const ThreadbeamProfile := preload("res://shared/threadbeam_rank_profile.gd")
const ExpertThreadbeam := preload("res://shared/expert_threadbeam_profile.gd")
const ExtendedThreadbeam := preload("res://shared/extended_threadbeam_profile.gd")
# Set only by the dedicated C09 comparison scene, after normal launch reset.
var _threadbeam_profile_enabled := false
var _expert_threadbeam_enabled := false
var _extended_threadbeam_enabled := false
var _beam_expert_gap := 0.0
var _beam_expert_grip := 0.0
var _beam_expert_continuous := 0.0
var _beam_expert_focus_blocked := false
var _intercept_requested := false
var _intercept_until := 0.0
var _cone_origin := Vector2.ZERO
var _cone_angle := 0.0
var _cone_reach := INTERCEPT_RANGE
var _cone_half_angle := INTERCEPT_HALF_ANGLE
var _beam_visible := false
var _beam_start := Vector2.ZERO
var _beam_end := Vector2.ZERO
var _beam_enemy: WaveDirector.LiveEnemy
var _beam_part := -1
var _beam_terminal: Terminal
var _beam_profile_rank := 0
var _beam_ramp_seconds := BEAM_RAMP_SECONDS
var _beam_time := 0.0
var _beam_damage := 0.0
var _secondary_held := false
var _bolts: Array[HostileBolt] = []
var _demo_beams:Array[DemoBeam]=[]
var _demo_secondaries:Array[DemoSecondary]=[]
var _demo_pods:Array[Dictionary]=[]
var _demo_mark_until:=-1.0
var _demo_mark_serial:=-1
var _demo_intercept_until:=-1.0
var _demo_intercept_origin:=Vector2.ZERO
var _previous_ship_position: Vector2
var _next_burst_at := FIRST_BURST_TIME
var _heavy_launched := false


class ContactIndicator extends Node2D:
	func _draw() -> void:
		draw_arc(Vector2.ZERO, Vanguard.CONTACT_RADIUS, 0, TAU, 40, Color.BLACK, 4, true)
		draw_arc(Vector2.ZERO, Vanguard.CONTACT_RADIUS, 0, TAU, 40, Color.WHITE, 2, true)


var _contact_indicator: ContactIndicator


func _ready() -> void:
	var manifest_control := core_manifest_fixture and core_survival_fixture and fixture_results and _trial_snapshot.is_empty() and _launch_snapshot.is_empty() and encounter == SectorCatalog.DEAD_COLONY.encounter and field_rect == CombatField.CLASSIC
	if manifest_control:
		sector_id = SectorCatalog.DEAD_COLONY.id
	_frame_field()
	# Inherited internal fixtures replace a script before entering the tree.
	# Allocate owned children here so earlier initializers cannot orphan them.
	_module_audio = AudioStreamPlayer.new()
	_contact_indicator = ContactIndicator.new()
	_module_audio.bus = &"Effects"
	_module_audio.volume_db = -8
	add_child(_module_audio)
	if private_core_ui():
		_core_sfx=CoreSfx.new()
		_core_sfx.name="CoreFeedbackAudio"
		add_child(_core_sfx)
		_module_audio.volume_db=-22
		$Launch.volume_db=-19
	_ship.add_child(_contact_indicator)
	_contact_indicator.z_index = 5
	_contact_indicator.hide()
	_ship.get_node("Hull").hide()
	_ship.get_node("Canopy").hide()
	if sector_id == SectorCatalog.DEAD_COLONY.id:
		$Backdrop/Planet.texture = preload("res://art/dead_colony/foundry.svg")
		$Backdrop/Planet.modulate = Color.WHITE
		_rail_audio = AudioStreamPlayer.new()
		_rail_audio.bus = &"Warning Signals"
		_rail_audio.stream = preload("res://art/dead_colony/rail_warning.wav")
		add_child(_rail_audio)
	if sector_id in [SectorCatalog.CRIMSON.id, SectorCatalog.HIVE.id] and not private_core_ui():
		var fog := Sprite2D.new()
		fog.texture = preload("res://art/hive/comb.svg") if sector_id == SectorCatalog.HIVE.id else preload("res://art/crimson_nebula/fog.svg")
		fog.centered = false
		fog.z_index = -1
		fog.add_to_group("sortie_scenery")
		if field_rect != CombatField.CLASSIC:
			fog.position = field_rect.position
			fog.scale.x *= field_rect.size.x / CombatField.CLASSIC.size.x
		add_child(fog)
	if sector_id == SectorCatalog.HORIZON.id:
		$Backdrop/Planet.texture = preload("res://art/event_horizon/field.svg")
		$Backdrop/Planet.modulate = Color.WHITE
	if sector_id == SectorCatalog.ARMADA.id:
		$Backdrop/Planet.texture = preload("res://art/final_armada/fleet.svg")
		$Backdrop/Planet.modulate = Color.WHITE
	if internal_backdrop != null and (fixture_results):
		$Backdrop/Planet.texture = internal_backdrop
		$Backdrop/Planet.modulate = Color.WHITE
	if private_core_ui():
		$Backdrop/Planet.texture=SectorBackdrop.texture_for(sector_id)
		$Backdrop/Planet.modulate=Color.WHITE
		_core_backdrop=SectorBackdrop.new()
		_core_backdrop.name="CoreDepth"
		_core_backdrop.configure(sector_id,field_rect.size)
		_core_backdrop.add_to_group("sortie_scenery")
		$Backdrop.add_child(_core_backdrop)
	$Backdrop/Planet.add_to_group("sortie_scenery")
	for node in get_tree().get_nodes_in_group("sortie_scenery"):
		_scenery_base[node] = node.modulate
	apply_ui_scale()
	$Music.play()
	var manifest: Dictionary = {}
	if manifest_control:
		manifest = ManifestEncounter.authored_colony() if core_manifest_trial_seed.is_empty() else DeadColonyTrialLibrary.compile(core_manifest_trial_seed, core_manifest_trial_early_furnace and not core_manifest_adaptive_fixture and not core_cohesive_fixture)
		if manifest.ok:
			encounter = manifest.encounter
	_waves = WaveDirector.new(encounter, field_rect)
	if not manifest.is_empty():
		if manifest.ok:
			_waves.bind_internal_budget(manifest.receipts, manifest.total_q, _manifest_safe_boundary)
		else:
			_waves.validation_errors.append(manifest.reason)
	_waves.objective_fact.connect(_record_objective)
	_waves.curve_launched.connect(_launch_curve)
	_waves.volatile_discharged.connect(_launch_volatile_burst)
	_waves.volatile_armed.connect(func(_record):if _core_sfx!=null:_core_sfx.play(&"volatile_fuse",run.elapsed_time))
	_range = WeaponRange.new(run, _waves)
	%RouteName.text = internal_route_label if fixture_results and not internal_route_label.is_empty() else get_node("/root/LocalProfile").catalog.sectors[sector_id].display_name
	if private_core_ui():
		var entry = get_node("/root/LocalProfile").catalog.sectors.get(sector_id,{})
		%RouteName.text = "Flight practice" if is_core_practice() else entry.get("display_name", "Core sortie")
		if _expert_foundation != null:
			var mode:String=_expert_foundation.origin().get("mode","")
			var label:="Expert Bullet Hell" if mode=="expert_bullet_campaign" else ("Bullet Hell" if mode in ["bullet_hell","bullet_campaign"] else "Expert")
			%RouteName.text = label+" · "+%RouteName.text
		if is_private_lab(): %RouteName.text = "TEST LAB · " + (_private_lab_mode_label+" · "+String(entry.get("display_name","Core sortie")) if not _private_lab_mode_label.is_empty() else %RouteName.text)
	if not _waves.validation_errors.is_empty():
		for error in _waves.validation_errors:
			push_error(error)
		_wave_label.text = "Encounter unavailable"
		set_physics_process(false)
		set_process_unhandled_input(false)
		_ship.set_physics_process(false)
		_ship.set_process_input(false)
		return

	_cannon.fired.connect(_primary_fired)
	run.loadout_changed.connect(_show_loadout)
	run.defeated.connect(_show_defeat)
	run.core_damage_accepted.connect(_core_contact_feedback)
	run.pickup_applied.connect(_pickup_feedback)
	_waves.enemy_defeated.connect(run.record_enemy_kill)
	_waves.priority_defeated.connect(_utility.priority_defeat)
	_waves.authored_enemy_defeated.connect(func(wave: int, source: StringName, position: Vector2) -> void:
		if _adaptive_pickup != null:
			_adaptive_pickup.enemy_killed(_rc2_source_wave(wave), source, position)
		if _manifest_recovery != null:
			_manifest_recovery.actor(_rc2_source_wave(wave), source, &"kill",position)
		if _manifest_tactics != null:
			_manifest_tactics.defeated(wave, source))
	_waves.pickup_spawned.connect(func(kind: int, _at: Vector2):
		if _manifest_recovery != null and kind == RunState.Pickup.WEAPON:
			_manifest_recovery.timed_weapon(_rc2_source_wave(_waves.wave_index),_at))
	_waves.authored_enemy_exited.connect(func(wave: int, source: StringName, _position: Vector2) -> void:
		if _manifest_recovery != null:
			_manifest_recovery.actor(_rc2_source_wave(wave), source, &"exit",_position))
	_waves.authored_enemy_hit.connect(func(wave: int, source: StringName, serial: int) -> void:
		if _core_sfx!=null:_core_sfx.play(&"enemy_hit",run.elapsed_time)
		if _manifest_tactics != null:
			_manifest_tactics.enemy_hit(wave, source, serial))
	_range.equipment_collected.connect(func(_id:StringName,label:String):
		if _core_sfx!=null:_core_sfx.play(&"capsule",run.elapsed_time)
		var upgrade:=preload("res://profile/module_catalog.gd").rig_upgrade_label(String(_id)) if private_core_ui() else ""
		var practice_only:bool=is_private_lab() and (not _lab_packet_spec.is_empty() or preload("res://rc/private_scope.gd").cyclic_active())
		%PickupFact.text="Recovered "+(label if upgrade.is_empty() else upgrade)+(" · practice only" if practice_only else " · bank on victory")
		_pickup_until=run.elapsed_time+1.25
		%PickupFact.show())
	_range.adaptive_offer_removed.connect(func(id: StringName, reason: StringName) -> void:
		if _terminal_recovery!=null and _terminal_recovery.owns(id):
			_terminal_recovery.removed(id,reason)
			return
		if _adaptive_pickup != null:
			_adaptive_pickup.offer_removed(id, reason)
		if _manifest_recovery != null:
			_manifest_recovery.removed(id, reason))
	_waves.wave_cleared.connect(func(index: int) -> void:
		run.record_wave_clear(index, _terminal != null and _terminal.core_destroyed())
		if index >= 0 and index < encounter.waves.size():
			_utility.wing_clear(encounter.waves[index].id)
		if _adaptive_pickup != null:
			_adaptive_pickup.wave_cleared(_rc2_source_wave(index), _range)
		if _manifest_recovery != null:
			_manifest_recovery.clear(_rc2_source_wave(index), _range)
		if _manifest_tactics != null:
			_manifest_tactics.flush_rail())
	_waves.wave_changed.connect(_show_wave)
	_waves.recovery_earned.connect(run.record_recovery)
	_waves.linked_fired.connect(_launch_linked)
	_threats.lane_fired.connect(_launch_lane)
	_threats.picket_fired.connect(_launch_picket)
	_threats.ghostwing_fired.connect(_launch_ghostwing)
	_threats.dreadnought_fired.connect(_launch_dreadnought)
	_threats.demonstration_fired.connect(_launch_demonstration)
	if _core_thread_probe:
		var cues := {
			EnemyDefinition.Behavior.MENDER: preload("res://art/remix/mender.wav"),
			EnemyDefinition.Behavior.MINE_LAYER: preload("res://art/remix/layer.wav"),
			EnemyDefinition.Behavior.BROADSIDE: preload("res://art/remix/broadside.wav"),
		}
		for behavior: int in cues:
			var player := AudioStreamPlayer.new()
			player.stream = cues[behavior]
			player.bus = &"Warning Signals"
			add_child(player)
			_waves.special_warning.connect(func(kind: int):
				if kind == behavior:
					player.play())
	_threats.broadside_fired.connect(_launch_lane)
	_threats.heavy_fired.connect(_launch_heavy)
	_threats.dive_contact_source.connect(func(serial: int, fraction: float):
		var id := StringName("dive:%d" % serial)
		# One physical dive per circuit. Retain the original first-pass
		# identity, but a re-armed living actor is a new committed attack.
		for enemy in _waves.live_enemies:
			if enemy.serial == serial and enemy.cycle_index > 0:
				id = StringName("dive:%d:cycle:%d" % [serial, enemy.cycle_index])
				break
		run.queue_core_contact(RunState.ContactSource.DIVE, serial, id, &"Enemy contact", fraction))
	%DefeatReturnButton.pressed.connect(func() -> void:
		if leave_normal_campaign():
			return
		if _core_campaign_handoff:
			CoreCampaign.open_briefing(get_tree(), _core_record_probe_store, sector_id)
			return
		get_tree().change_scene_to_file("res://ui/title.tscn"))
	%SectorSelect.pressed.connect(func() -> void:
		if leave_normal_campaign():
			return
		if _core_campaign_handoff:
			CoreCampaign.open_briefing(get_tree(), _core_record_probe_store, sector_id)
			return
		get_tree().change_scene_to_file("res://ui/title.tscn"))
	%NextSector.pressed.connect(func() -> void:
		if _expert_journey!=null:_expert_journey.show_next_briefing(self);return
		if _expert_foundation!=null:return
		if _normal_campaign != null:
			var next := _normal_campaign.next_route(_core_record_probe_store)
			if _victory_saved and _normal_campaign.continue_to(_core_record_probe_store, next):
				_normal_transition = true
				CoreCampaign.open_briefing(get_tree(), _core_record_probe_store, next, _normal_campaign)
			return
		if _core_campaign_handoff:
			CoreCampaign.open_briefing(get_tree(), _core_record_probe_store, CoreCampaign.next_original(sector_id))
			return
		return)
	if _core_campaign_handoff:
		_core_compare_button = Button.new()
		_core_compare_button.name = "CoreCompareRecovered"
		_core_compare_button.text = "Compare recovered gear"
		_retry_button.get_parent().add_child(_core_compare_button)
		_core_compare_button.hide()
		_core_compare_button.pressed.connect(_open_core_compare)
	%SaveRetry.pressed.connect(func():
		if _expert_journey!=null and not _expert_journey.frozen_record().is_empty():_expert_journey.retry_save(self);return
		if _trial_snapshot.is_empty():
			_show_victory()
		else:
			_show_trial_result())
	_retry_button.pressed.connect(retry)
	retry()


# Window and fullscreen choices letterbox the same authored field.
func _frame_field() -> void:
	field_rect = CombatField.CLASSIC


func _exit_tree() -> void:
	if OS.has_feature("starfall_rc7_certified_sources"):load("res://rc/certified_source_registry.gd").clear(self)
	if _waves!=null:_waves.close_active_strategy()
	if _expert_foundation!=null and not _normal_transition:_expert_foundation.abandon()
	if _normal_campaign != null and not _normal_transition:
		_normal_campaign.abandon()
	if _core_bindings != null:
		_core_bindings.release()


func retry() -> void:
	if not _lab_packet_spec.is_empty() and is_private_lab() and not _qualified_attempt.is_empty():
		if not _lab_retry_pending:
			_lab_retry_pending=true
			call_deferred("_retry_lab_packet")
		return
	_restart_attempt({})


func _retry_lab_packet()->void:
	if not is_private_lab() or _lab_packet_spec.is_empty():return
	var scene:Node=load("res://rc/test_lab.gd").mount_encounter_spec(_core_record_probe_store,_lab_packet_rank,_lab_packet_draft,_lab_packet_spec)
	if scene==null:
		_lab_retry_pending=false
		_final_score.text="Same encounter unavailable; return to Test Lab."
		return
	get_tree().change_scene_to_node(scene)


func internal_attempt_seed() -> Dictionary:
	return {} if _attempt_seed.is_empty() else _attempt_seed


func reproduce_internal_attempt(record: Dictionary) -> bool:
	if _normal_campaign != null or _expert_foundation!=null or _attempt_seed.is_empty() or %SaveRetry.visible or (core_manifest_adaptive_fixture and _core_record_probe_store != null):
		return false
	if record.get("launch") != _attempt_fittings:
		return false
	var seed_fields := record.duplicate()
	seed_fields.erase("launch")
	var reproduced := AttemptSeed.reproduce(seed_fields)
	if reproduced.is_empty() or reproduced.director != _attempt_seed.director:
		return false
	_restart_attempt(reproduced)
	return true


func is_core_cohesive_pilot() -> bool:
	return core_cohesive_fixture and core_manifest_adaptive_fixture and fixture_results and _waves != null and _waves.budget != null and field_rect == CombatField.CLASSIC and core_manifest_trial_seed.is_empty() and _trial_snapshot.is_empty() and _launch_snapshot.is_empty()


func extended_rank_cap() -> int:
	return _extended_rank_cap


func _activate_extended_ranks(cap:int) -> void:
	assert(cap in [20,30])
	_extended_rank_cap=cap
	run.primary_tier_cap=cap
	_cannon.extended_rank_profiles=true
	_cannon.expert_pulse_enabled=_cannon.module_id=="pulse_cannon"
	_cannon.expert_spreader_enabled=_cannon.module_id=="plasma_spreader"
	_cannon.expert_warden_enabled=_cannon.module_id=="warden_plasma_cannon"
	_cannon.expert_flare_enabled=_cannon.module_id=="flare_cannon"
	_cannon.expert_crossline_enabled=_cannon.module_id=="crossline_cannon"
	_expert_threadbeam_enabled=_cannon.module_id=="threadbeam"
	_extended_threadbeam_enabled=_expert_threadbeam_enabled


func _restart_attempt(reproduced: Dictionary) -> void:
	_extended_rank_cap=0
	_cannon.extended_rank_profiles=false
	_extended_threadbeam_enabled=false
	if _expert_journey!=null and not _expert_journey.can_retry_combat(self):return
	if %SaveRetry.visible:
		return
	if OS.has_feature("starfall_rc7_certified_sources"):load("res://rc/certified_source_registry.gd").clear(self)
	if not _private_rc2_manifest.is_empty():
		encounter=_private_rc2_manifest.base.encounter
		_waves.detach_private_rc2()
		_private_rc2_manifest={}
		_full_bullet_manifest={}
	_expert_diagnostic_finished=false
	_expert_diagnostic_complete=false
	if _normal_campaign != null or _expert_foundation!=null:
		if not reproduced.is_empty():
			return
		_qualified_attempt = _normal_campaign.begin_attempt(_core_record_probe_store, sector_id, self) if _normal_campaign!=null else _expert_foundation.begin_attempt(_core_record_probe_store,self)
		if _qualified_attempt.is_empty():
			set_physics_process(false)
			_ship.set_physics_process(false)
			_ship.set_process_input(false)
			return
	%NextSector.hide()
	if is_instance_valid(_core_compare_button):
		_core_compare_button.hide()
	_module_audio.stop()
	if _core_sfx!=null:_core_sfx.reset()
	_openings.clear()
	_objective_serial = -1
	_missed = ""
	_source_seen = false
	_unbanked_result_shown = false
	_core_record_probe_snapshot = {}
	_core_record_probe_context = {}
	_clear_feedback()
	_victory_saved = false
	_trial_finished = false
	_trial_saved = false
	_retry_button.show()
	%DefeatReturnButton.show()
	%SectorSelect.show()
	if _terminal_recovery!=null:
		_terminal_recovery.finish(_range,&"retry")
		_terminal_recovery=null
	if _terminal != null:
		remove_child(_terminal)
		_terminal.queue_free()
		_terminal = null
	%ResultTitle.text = "Defeated"
	_bolts.clear()
	_demo_beams.clear()
	_demo_secondaries.clear()
	_demo_pods.clear();_demo_mark_until=-1.0;_demo_mark_serial=-1;_demo_intercept_until=-1.0
	_next_bolt_serial = 0
	_reset_beam()
	_intercept_requested = false
	_intercept_until = 0.0
	_cannon.reset()
	_core_peak = 0
	_core_absorbed = 0
	_core_tier_hits = 0
	_core_end_cause = ""
	_range.reset()
	_utility_pulse_until = 0.0
	_missiles.clear()
	_pods.clear()
	_discs.clear()
	_anchors.clear()
	_secondary_held = Input.is_action_pressed(SECONDARY_FIRE)
	_next_burst_at = FIRST_BURST_TIME
	_heavy_launched = false
	if preserve_curved_fixture:
		_ship.prepare_trial(_ship.flight_profile)
	else:
		_ship.prepare_sortie(field_rect)
	_ship.reset_to_center()
	_ship.set_physics_process(true)
	_ship.set_process_input(true)
	_previous_ship_position = to_local(_ship.global_position)
	var store := get_node("/root/LocalProfile")
	var gear: Dictionary
	if is_core_practice():
		gear = store.STARTERS.duplicate(true)
	elif not _attempt_fittings.is_empty():
		gear = _attempt_fittings.gear.duplicate(true)
	else:
		gear = _launch_snapshot.gear.duplicate(true) if not _launch_snapshot.is_empty() else store.resolved_equipment(store.profile)
		if fixture_results and _launch_snapshot.is_empty() and _trial_snapshot.is_empty():
			gear = _internal_comparison_gear(gear)
	if _core_campaign_handoff:
		gear = _core_record_probe_store.resolved_equipment(_core_record_probe_store.profile) if _qualified_attempt.is_empty() else _qualified_attempt.entry.gear.duplicate()
		_core_campaign_owned = _core_record_probe_store.profile.owned_modules.duplicate() if _qualified_attempt.is_empty() else _qualified_attempt.entry.owned.duplicate()
		_core_campaign_first_clear = not CoreCampaign.banked(_core_record_probe_store.profile, sector_id)
	var cohesive := is_core_cohesive_pilot()
	var selected_fit := selected_core_fit()
	if cohesive and _attempt_fittings.is_empty():
		if core_cohesive_loaner not in CORE_PILOT_PRIMARIES:
			_wave_label.text = "Unknown Core pilot loaner"
			set_physics_process(false)
			_ship.set_physics_process(false)
			_ship.set_process_input(false)
			return
		gear = {"primary": core_cohesive_loaner, "secondary": "missile_burst", "utility": "standard_shield"}
	if not _utility_comparison_module.is_empty() and not _core_campaign_handoff and not cohesive and _attempt_fittings.is_empty():
		gear.utility = _utility_comparison_module
		if not _utility_comparison_primary.is_empty():
			gear.primary = _utility_comparison_primary
		if not _utility_comparison_secondary.is_empty():
			gear.secondary = _utility_comparison_secondary
	gear.make_read_only()
	_visual_gear = gear
	_launch_style = _launch_snapshot.style if not _launch_snapshot.is_empty() else store.profile.equipped_style
	_launch_choices = _launch_snapshot.choices.duplicate(true) if not _launch_snapshot.is_empty() else store.available_appearance(store.profile, _launch_style, store.profile.appearance_choices)
	if not _qualified_attempt.is_empty():
		_launch_style = _qualified_attempt.entry.style
		_launch_choices = _qualified_attempt.entry.choices.duplicate(true)
	if not _attempt_fittings.is_empty():
		_launch_style = _attempt_fittings.style
		_launch_choices = _attempt_fittings.choices.duplicate(true)
	_fittings.clear_cues()
	_ship.movement_multiplier = ACCELERATOR_MULTIPLIER if gear.utility == "engine_accelerator" else 1.0
	_cannon.module_id = gear.primary
	var varied := core_manifest_adaptive_fixture and _waves.budget != null and core_manifest_trial_seed.is_empty()
	# Every selected real primary uses its complete Core ladder. Specific
	# comparison loaners remain guarded by their fixture's equipment admission.
	_cannon.flare_profile_enabled = gear.primary == _cannon.DeepProfiles.Flare.MODULE
	_cannon.warden_profile_enabled = gear.primary == _cannon.DeepProfiles.Warden.MODULE
	_cannon.crossline_profile_enabled = gear.primary == _cannon.DeepProfiles.Crossline.MODULE
	_threadbeam_profile_enabled = gear.primary == ThreadbeamProfile.MODULE
	_cannon.deep_profile_enabled = not _threadbeam_profile_enabled
	run.primary_tier_cap = RunState.MAX_PRIMARY_TIER
	_cannon.expert_pulse_enabled=_expert_foundation!=null and _expert_foundation.pulse_armed() and gear.primary=="pulse_cannon"
	_cannon.expert_spreader_enabled=_expert_foundation!=null and _expert_foundation.spreader_armed() and gear.primary=="plasma_spreader"
	_cannon.expert_warden_enabled=_expert_foundation!=null and _expert_foundation.warden_armed() and gear.primary=="warden_plasma_cannon"
	_cannon.expert_flare_enabled=_expert_foundation!=null and _expert_foundation.flare_armed() and gear.primary=="flare_cannon"
	_expert_threadbeam_enabled=_expert_foundation!=null and _expert_foundation.threadbeam_armed() and gear.primary==ExpertThreadbeam.MODULE and _threadbeam_profile_enabled
	_cannon.expert_crossline_enabled=_expert_foundation!=null and _expert_foundation.crossline_armed() and gear.primary=="crossline_cannon"
	if _cannon.expert_pulse_enabled or _cannon.expert_spreader_enabled or _cannon.expert_warden_enabled or _cannon.expert_flare_enabled or _expert_threadbeam_enabled or _cannon.expert_crossline_enabled:run.primary_tier_cap=ExpertFoundationSession.PROSPECTIVE_CAP
	elif _expert_foundation!=null:assert(run.primary_tier_cap==ExpertFoundationSession.EFFECTIVE_CAP,"Existing-route Expert control never fires unsupported tiers")
	_secondary = gear.secondary
	run.missile_capacity = 1 if _secondary in ["rail_capacitor", "warden_missile_rack", "interceptor_pod", "sweep_disc"] else RunState.MAX_MISSILE_CHARGES
	if not _qualified_attempt.is_empty():
		run.missile_capacity = _qualified_attempt.entry.recovery.secondary_stock
	# Core calibration is authored for Classic. Keep a Wide fixture's field
	# and its Legacy rules rather than stretching the new hazard assumptions.
	var core := fixture_results and field_rect == CombatField.CLASSIC and (_core_thread_probe or (core_survival_fixture and _trial_snapshot.is_empty() and _launch_snapshot.is_empty()))
	var shield_cap: int = 3 if _core_thread_probe else core_passive_shield_cap
	if not _qualified_attempt.is_empty():
		shield_cap = _qualified_attempt.entry.recovery.shield_cap
	run.configure_rules(RunState.Rules.CORE_V1, core_terminal_tie, shield_cap if core else 3, core_contact_grace)
	var utility_enabled := false
	if core and not selected_fit.is_empty():
		# Use the immutable admitted-at-launch ownership snapshot, never a
		# pending drop or subsequently edited live profile. Current Lab loans
		# may demonstrate both, but cannot bank the recovered part.
		var scope:=preload("res://rc/private_scope.gd")
		var current:bool=scope.integrated_identity(_core_record_probe_store) or (is_private_lab() and not _private_lab_mode_label.is_empty())
		var owned:Array=_qualified_attempt.entry.get("owned",[])
		var timing:bool=current and gear.utility==UtilityProgression.RIG and ((selected_fit.utility_path=="A" and UtilityProgression.FLUX in owned) or (selected_fit.utility_path=="B" and UtilityProgression.SUPPLY in owned))
		utility_enabled = _utility.configure(gear.utility if selected_fit.utility_path != "Stock" else "", selected_fit.utility_path,timing)
	else:
		utility_enabled = _utility.configure(_utility_comparison_module if core and not _core_campaign_handoff and not cohesive and gear.utility == _utility_comparison_module else "", _utility_comparison_path)
	_range.utility_pickup_candidate = _utility if utility_enabled else null
	_range.utility_playfield = field_rect
	_ship.straight_movement_modifier = Callable()
	_cannon.own_pattern_width = _utility.primary_width if utility_enabled and gear.utility == UtilityProgression.Focus.ID else Callable()
	_cannon.own_motion_heading = Callable()
	if utility_enabled and gear.utility == UtilityProgression.Vector.ID:
		_cannon.own_motion_heading = func() -> float: return _utility.moving_heading(_ship.straight_lateral_ratio)
	if utility_enabled and gear.utility == UtilityProgression.ENGINE:
		_ship.straight_movement_modifier = func() -> float: return _utility.steering(_cannon.fire_held(), _cannon.firing_recovery_active())
	if core and core_control_hud_fixture:
		if _core_bindings == null:
			_core_bindings = CoreBindings.new(get_instance_id())
	elif _core_bindings != null:
		_core_bindings.release()
		_core_bindings = null
	_cannon.fire_action = control_action(PulseCannon.PRIMARY_FIRE)
	_refresh_fire_mode()
	if _core_bindings != null and (core_attempt_seed_fixture or cohesive):
		_retry_button.text = "New variation"
		_retry_button.tooltip_text = "Fresh layout and loot draws; the fixed gates stay." if cohesive else "New loot roll. The authored waves stay the same."
	if _normal_campaign != null or _expert_foundation!=null:
		_retry_button.text = "New Expert control attempt" if _expert_foundation!=null else "New attempt"
		_retry_button.tooltip_text = "Fresh layout and loot draws; fixed gates stay." if (_orbital_qualification or _colony_qualification or _crimson_qualification or _hive_qualification or _horizon_qualification or _armada_qualification) else "Fresh attempt and loot seed; current qualification route uses authored waves."
	var expanded_expert:=_expert_foundation!=null and _expert_foundation.is_expanded_stage()
	var adaptive := not expanded_expert and core and core_adaptive_pickup_fixture and sector_id == &"orbital_defense" and (_orbital_qualification or encounter == SectorCatalog.ORBITAL.encounter) and field_rect == CombatField.CLASSIC and (run.primary_tier_cap == 10 or _cannon.expert_pulse_enabled or _cannon.expert_spreader_enabled or _cannon.expert_warden_enabled or _cannon.expert_flare_enabled or _expert_threadbeam_enabled or _cannon.expert_crossline_enabled) and AdaptivePickupPilot.supports(encounter)
	if (adaptive and core_attempt_seed_fixture) or varied:
		if _attempt_fittings.is_empty():
			# The exact authored route, Classic field and CoreV1 rules are fixed by
			# the fixture guards above. Preserve the editable profile choices too.
			_attempt_fittings = {"route": sector_id, "mode": &"varied_colony_pilot" if varied else (&"live_orbital_candidate_v1" if _orbital_qualification else &"fixed_orbital_pilot"), "rules": RunState.Rules.CORE_V1,
				"field": field_rect, "tie": core_terminal_tie, "shield_cap": core_passive_shield_cap,
				"grace": core_contact_grace, "gear": gear, "style": _launch_style, "choices": _launch_choices.duplicate(true)}
			_attempt_fittings.choices.make_read_only()
			_attempt_fittings.make_read_only()
		_attempt_seed = (reproduced if not reproduced.is_empty() else _attempt_allocator.allocate(AttemptSeed.COLONY if varied else AttemptSeed.DIRECTOR)).duplicate()
		_attempt_seed["launch"] = _attempt_fittings
		_attempt_seed.make_read_only()
	else:
		_attempt_seed = {}
	if not _qualified_attempt.is_empty():
		_attempt_seed = _qualified_attempt.seed.duplicate()
		_attempt_seed["launch"] = _qualified_attempt.entry
		_attempt_seed.make_read_only()
	if _orbital_qualification:
		_orbital_manifest = OrbitalLibrary.compile_paced("%016x" % _attempt_seed.enemy) if _qualified_attempt.entry.recovery.has("pacing_version") else OrbitalLibrary.compile("%016x" % _attempt_seed.enemy)
		if not adaptive or not _waves.install_orbital_budget(_orbital_manifest, _manifest_safe_boundary):
			_wave_label.text = "Orbital qualification unavailable; return to the guarded title"
			set_physics_process(false)
			set_process_unhandled_input(false)
			_ship.set_physics_process(false)
			_ship.set_process_input(false)
			return
		encounter = _orbital_manifest.encounter
	var recovery_base: int = _qualified_attempt.entry.recovery.get("base_chance", AdaptivePickupPilot.Drop.BASE) if _orbital_qualification else AdaptivePickupPilot.Drop.BASE
	_adaptive_pickup = AdaptivePickupPilot.new(_attempt_seed.get("loot", AdaptivePickupPilot.FIXED_SEED), _orbital_qualification and _orbital_manifest.get("choice") == "right_first", recovery_base,run.primary_tier_cap,_orbital_manifest if _orbital_qualification and _orbital_manifest.has("pacing_version") else {}) if adaptive else null
	if _manifest_tactics != null:
		_manifest_tactics.finish(false)
	_manifest_tactics = null
	_manifest_recovery = null
	_manifest_score = {}
	if expanded_expert:
		var stage:=_expert_foundation as ExpertStage
		_expert_stage_manifest=stage.stage_compile("%016x"%_attempt_seed.enemy)
		if not core or run.primary_tier_cap!=stage.stage_cap() or not _expert_stage_manifest.get("ok",false) or not stage.stage_install(self,_expert_stage_manifest):
			_wave_label.text="Expert stage qualification unavailable; return to guarded title"
			set_physics_process(false);set_process_unhandled_input(false);_ship.set_physics_process(false);_ship.set_process_input(false)
			return
		encounter=_expert_stage_manifest.encounter
	var selected: Dictionary = {}
	if varied:
		if _colony_qualification:
			var entry: Dictionary = _qualified_attempt.entry.recovery
			selected = DeadColonyTrialLibrary.compile_paced("%016x" % _attempt_seed.enemy) if entry.has("pacing_version") else DeadColonyTrialLibrary.compile_live("%016x" % _attempt_seed.enemy, entry.pace)
			_colony_manifest = selected
			var proof := CoreFit.colony_proofs(selected)
			if proof.get("ok", false) and _utility.configure_route_proofs(proof.wing, proof.priority) and run.primary_tier_cap == 10:
				_manifest_recovery = ManifestRecovery.create(selected.encounter, selected.receipts, _attempt_seed.loot, entry.adaptive_drop_profile,selected if selected.has("pacing_version") else {})
		else:
			selected = DeadColonyTrialLibrary.compile("%016x" % _attempt_seed.enemy)
			if selected.get("ok", false) and run.primary_tier_cap == 10:
				_manifest_recovery = ManifestRecovery.create(selected.encounter, selected.receipts, _attempt_seed.loot)
		if _manifest_recovery == null or not _waves.replace_internal_budget(selected, _manifest_safe_boundary):
			_wave_label.text = "Internal attempt unavailable; use the authored control"
			set_physics_process(false)
			set_process_unhandled_input(false)
			_ship.set_physics_process(false)
			_ship.set_process_input(false)
			return
		encounter = selected.encounter
	if _crimson_qualification:
		_crimson_manifest = CrimsonLibrary.compile_paced("%016x" % _attempt_seed.enemy) if _qualified_attempt.entry.recovery.has("pacing_version") else CrimsonLibrary.compile("%016x" % _attempt_seed.enemy)
		var proof := CoreFit.crimson_proofs(_crimson_manifest)
		if proof.get("ok", false) and _utility.configure_route_proofs(proof.wing, proof.priority) and run.primary_tier_cap == 10:
			_manifest_recovery = ManifestRecovery.create_crimson(_crimson_manifest, _attempt_seed.loot)
		if _manifest_recovery == null or not _waves.install_crimson_budget(_crimson_manifest, _manifest_safe_boundary):
			_wave_label.text = "Crimson qualification unavailable; return to the guarded title"
			set_physics_process(false)
			set_process_unhandled_input(false)
			_ship.set_physics_process(false)
			_ship.set_process_input(false)
			return
		encounter = _crimson_manifest.encounter
	if _hive_qualification:
		_hive_manifest = HiveLibrary.compile("%016x" % _attempt_seed.enemy)
		var proof := CoreFit.hive_proofs(_hive_manifest)
		if proof.get("ok", false) and _utility.configure_route_proofs(proof.wing, proof.priority) and run.primary_tier_cap == 10:
			_manifest_recovery = ManifestRecovery.create_hive(_hive_manifest, _attempt_seed.loot)
		if _manifest_recovery == null or not _waves.install_hive_budget(_hive_manifest, _manifest_safe_boundary):
			_wave_label.text = "Hive qualification unavailable; return to the guarded title"
			set_physics_process(false)
			set_process_unhandled_input(false)
			_ship.set_physics_process(false)
			_ship.set_process_input(false)
			return
		encounter = _hive_manifest.encounter
	if _horizon_qualification:
		_horizon_manifest = HorizonLibrary.compile("%016x" % _attempt_seed.enemy)
		var proof := CoreFit.horizon_proofs(_horizon_manifest)
		if proof.get("ok", false) and _utility.configure_route_proofs(proof.wing, proof.priority) and run.primary_tier_cap == 10:
			_manifest_recovery = ManifestRecovery.create_horizon(_horizon_manifest, _attempt_seed.loot)
		if _manifest_recovery == null or not _waves.install_horizon_budget(_horizon_manifest, _manifest_safe_boundary):
			_wave_label.text = "Horizon qualification unavailable; return to the guarded title"
			set_physics_process(false)
			set_process_unhandled_input(false)
			_ship.set_physics_process(false)
			_ship.set_process_input(false)
			return
		encounter = _horizon_manifest.encounter
	if _armada_qualification:
		_armada_manifest = ArmadaLibrary.compile("%016x" % _attempt_seed.enemy)
		var proof := CoreFit.armada_proofs(_armada_manifest)
		if proof.get("ok", false) and _utility.configure_route_proofs(proof.wing, proof.priority) and run.primary_tier_cap == 10:
			_manifest_recovery = ManifestRecovery.create_armada(_armada_manifest, _attempt_seed.loot)
		if _manifest_recovery == null or not _waves.install_armada_budget(_armada_manifest, _manifest_safe_boundary):
			_wave_label.text = "Armada qualification unavailable; return to the guarded title"
			set_physics_process(false)
			set_process_unhandled_input(false)
			_ship.set_physics_process(false)
			_ship.set_process_input(false)
			return
		encounter = _armada_manifest.encounter
	var strict_pickup_origins := false
	var certified:Dictionary={}
	if not _private_rc2_recipe.is_empty():
		if (_normal_campaign==null and _expert_foundation==null) or _private_lab_boss_only:
			_wave_label.text="Dynamic candidate requires private source authority"
			set_physics_process(false);_ship.set_physics_process(false);return
		var authority:RefCounted=_normal_campaign if _normal_campaign!=null else _expert_foundation
		var historic_lab:bool=_historical_normal_lab and is_private_lab() and _private_lab_mode_label.is_empty() and _extended_lab_cap==0 and not _strategy_lab_current and _private_rc2_recipe==RC2Dynamic.NormalRecipes.get(sector_id)
		var historical_normal:bool=historic_lab or (authority!=null and authority.has_method("historical_normal_bullet") and authority.historical_normal_bullet())
		# Legacy unstrategic R38 receipts are a distinct source authority.
		# Current Lab and live strategic campaigns keep the RC7 authored prefix.
		var historical_paced:bool=_private_rc2_recipe=="r38_expert" and ((_private_lab_mode_label.is_empty() and is_private_lab()) or (not is_private_lab() and authority!=null and authority.has_method("historical_paced_expert") and authority.historical_paced_expert()))
		var pressure_revision:=_lab_pressure_revision if is_private_lab() else preload("res://rc/private_scope.gd").campaign_pressure(_core_record_probe_store)
		if OS.has_feature("starfall_rc7_certified_sources") and pressure_revision==20 and not historical_normal and not historical_paced and not is_private_lab():
			certified=load("res://rc/certified_source_registry.gd").prepare(self,authority,_core_record_probe_store,_qualified_attempt,_private_rc2_recipe)
			if certified.is_empty():print("RC7 CERTIFIED SOURCE FALLBACK ",sector_id," ",_attempt_seed.root," artifact")
		var candidate:Dictionary=certified.dynamic if not certified.is_empty() else RC2Dynamic.compile(sector_id,"%016x"%_attempt_seed.enemy,_private_rc2_recipe,historical_normal,historical_paced,pressure_revision)
		var dynamic_installed:bool=_waves.install_private_rc2(candidate,_manifest_safe_boundary,_core_record_probe_store,authority,self)
		if not dynamic_installed and not certified.is_empty():
			load("res://rc/certified_source_registry.gd").clear(self);certified={}
			print("RC7 CERTIFIED SOURCE FALLBACK ",sector_id," ",_attempt_seed.root," dynamic")
			candidate=RC2Dynamic.compile(sector_id,"%016x"%_attempt_seed.enemy,_private_rc2_recipe,historical_normal,historical_paced,pressure_revision)
			dynamic_installed=_waves.install_private_rc2(candidate,_manifest_safe_boundary,_core_record_probe_store,authority,self)
		if not dynamic_installed:
			_wave_label.text="Dynamic candidate unavailable: "+String(candidate.get("reason","source mismatch"))
			set_physics_process(false);_ship.set_physics_process(false);return
		_private_rc2_manifest=candidate
		encounter=candidate.encounter
		if _rc2_integrated_recovery:
			var extension:=0
			# The new caps belong only to an authenticated current integrated
			# campaign or explicit current no-save Lab. Preserve exact base
			# qualification factories and older diagnostic scopes.
			var scope:=preload("res://rc/private_scope.gd")
			if (scope.integrated_identity(_core_record_probe_store) and bool(_core_record_probe_store.get_meta("starfall_rc2_paced_expert",false))) or (is_private_lab() and _extended_lab_cap>0):
				extension=30 if candidate.recipe in ["r30_expert","r38_expert"] else 20
			strict_pickup_origins = core and (scope.campaign_store(_core_record_probe_store) or is_private_lab()) and candidate.recipe in [RC2Dynamic.NormalRecipes.get(sector_id), "r38_expert"]
			var recovery:=preload("res://combat/pressure/rc2_integrated_recovery.gd").from_source(candidate,_adaptive_pickup,_manifest_recovery,_attempt_seed.loot,extension,strict_pickup_origins) as ManifestRecovery
			if recovery==null:
				_wave_label.text="Integrated recovery source unavailable"
				set_physics_process(false);_ship.set_physics_process(false);return
			_adaptive_pickup=null
			_manifest_recovery=recovery
			if extension>0:_activate_extended_ranks(extension)
		if _full_bullet_lab or (authority!=null and authority.has_method("authorizes_bullet_campaign")):
			var pressure:Dictionary=certified.density if not certified.is_empty() else preload("res://combat/pressure/bullet_campaign_library.gd").compile(sector_id,"%016x"%_attempt_seed.enemy,_private_rc2_recipe in ["r30_expert","r38_expert"],_private_rc2_recipe=="r38_expert",historical_normal,historical_paced,pressure_revision,2 if is_private_lab() and _lab_pressure_revision!=0 and _private_lab_mode_label=="Bullet Hell ×2" else 1)
			var density_installed:bool=_waves.install_bullet_campaign_lab(pressure,_manifest_safe_boundary,_core_record_probe_store,authority,self)
			if not density_installed and not certified.is_empty():
				load("res://rc/certified_source_registry.gd").clear(self);certified={}
				print("RC7 CERTIFIED SOURCE FALLBACK ",sector_id," ",_attempt_seed.root," density")
				pressure=preload("res://combat/pressure/bullet_campaign_library.gd").compile(sector_id,"%016x"%_attempt_seed.enemy,_private_rc2_recipe in ["r30_expert","r38_expert"],_private_rc2_recipe=="r38_expert",historical_normal,historical_paced,pressure_revision)
				density_installed=_waves.install_bullet_campaign_lab(pressure,_manifest_safe_boundary,_core_record_probe_store,authority,self)
			if not density_installed:
				_wave_label.text="Full Bullet Lab source unavailable"
				set_physics_process(false);_ship.set_physics_process(false);return
			_full_bullet_manifest=pressure
			encounter=pressure.encounter
	_strategy_lab_manifest={}
	_strategy_campaign_manifest={}
	var strategy_authority:RefCounted=_normal_campaign if _normal_campaign!=null else _expert_foundation
	var campaign_rules:Dictionary=strategy_authority.strategy_rules() if strategy_authority!=null and strategy_authority.has_method("strategy_rules") else {}
	if not campaign_rules.is_empty():
		var strategy_base:Dictionary=_full_bullet_manifest if not _full_bullet_manifest.is_empty() else _private_rc2_manifest
		var strategy:Dictionary=certified.strategy if not certified.is_empty() else load("res://combat/strategy/campaign_strategy_recipe.gd").compile(strategy_base,_qualified_attempt.get("seed",{}))
		var migrated:ManifestRecovery
		if strategy.get("ok",false):migrated=load("res://combat/pressure/rc2_integrated_recovery.gd").rebase_strategy(_manifest_recovery,strategy)
		var strategy_installed:bool=migrated!=null and _waves.install_strategy_grammar(strategy,_core_record_probe_store,_volatile_tail_active,strategy_authority,self)
		if not strategy_installed and not certified.is_empty():
			load("res://rc/certified_source_registry.gd").clear(self);certified={}
			print("RC7 CERTIFIED SOURCE FALLBACK ",sector_id," ",_attempt_seed.root," strategy")
			strategy=load("res://combat/strategy/campaign_strategy_recipe.gd").compile(strategy_base,_qualified_attempt.get("seed",{}))
			migrated=load("res://combat/pressure/rc2_integrated_recovery.gd").rebase_strategy(_manifest_recovery,strategy) if strategy.get("ok",false) else null
			strategy_installed=migrated!=null and _waves.install_strategy_grammar(strategy,_core_record_probe_store,_volatile_tail_active,strategy_authority,self)
		if not strategy_installed:
			_wave_label.text="Campaign strategy unavailable: "+String(strategy.get("reason","source admission"))
			set_physics_process(false);_ship.set_physics_process(false);return
		_manifest_recovery=migrated
		_strategy_campaign_manifest=strategy
		encounter=strategy.encounter
		if strategy.has("return_certificate") and not _waves.install_return_reserve(strategy.return_certificate,_core_record_probe_store,_manifest_recovery,strategy_authority,self):
			_wave_label.text="Campaign return reserve unavailable"
			set_physics_process(false);_ship.set_physics_process(false);return
	if not _strategy_lab_rules.is_empty() or _strategy_lab_current:
		var strategy_base:Dictionary=_full_bullet_manifest if not _full_bullet_manifest.is_empty() else _private_rc2_manifest
		var strategy_seed:Dictionary=_qualified_attempt.get("seed",{})
		var recipe=load("res://combat/strategy/campaign_strategy_recipe.gd")
		var lab_rules:Dictionary=recipe.rules(sector_id,strategy_seed.get("director",&"")) if _strategy_lab_current else _strategy_lab_rules
		var lab_returns:Array=recipe.return_rules(strategy_base,strategy_seed.get("director",&"")) if _strategy_lab_current else []
		var lab_demos:Array=recipe.demo_rules(sector_id,strategy_seed.get("director",&"")) if _strategy_lab_current else []
		var candidate:Dictionary=load("res://combat/strategy/strategy_grammar.gd").compile(strategy_base,strategy_seed,lab_rules,true,lab_returns,lab_demos,_strategy_lab_current and strategy_seed.get("director",&"")==AttemptSeed.NORMAL and _lab_pressure_revision==0) if is_private_lab() else {}
		var migrated:ManifestRecovery
		if candidate.get("ok",false):migrated=load("res://combat/pressure/rc2_integrated_recovery.gd").rebase_strategy(_manifest_recovery,candidate)
		if migrated==null or not _waves.install_strategy_grammar(candidate,_core_record_probe_store,_volatile_tail_active):
			_wave_label.text="Strategic source unavailable: "+String(candidate.get("reason","source admission"))
			set_physics_process(false);_ship.set_physics_process(false);return
		_manifest_recovery=migrated
		_strategy_lab_manifest=candidate
		encounter=candidate.encounter
		if candidate.has("return_certificate") and not _waves.install_return_reserve(candidate.return_certificate,_core_record_probe_store,_manifest_recovery):
			_wave_label.text="Lab return reserve unavailable"
			set_physics_process(false);_ship.set_physics_process(false);return
	if is_private_lab() and _private_lab_boss_only and _extended_lab_cap in [20,30]:_activate_extended_ranks(_extended_lab_cap)
	_range.suppress_authored_weapon_pickups = adaptive or expanded_expert or varied or _crimson_qualification or _hive_qualification or _horizon_qualification or _armada_qualification
	# Private RC2 placement v2: isolated real campaign or no-bank Lab,
	# never historical C04/C23/qualification fixtures or public Legacy.
	_range.physical_drop_origins=core and (preload("res://rc/private_scope.gd").campaign_store(_core_record_probe_store) or is_private_lab())
	_waves.physical_equipment_recovery=_range.physical_drop_origins
	# Lab modules are loaners rather than real ownership; all capsules
	# remain testable without banking. Genuine owned items are skipped.
	_range.owned_recovery=[] if is_private_lab() or _qualified_attempt.is_empty() else _qualified_attempt.entry.owned.duplicate()
	_waves.core_sector_rewards = {}
	_waves.physical_reward_plan = {}
	_waves.strict_physical_rewards = strict_pickup_origins
	if strict_pickup_origins:
		var physical := preload("res://combat/pressure/rc2_physical_rewards.gd").bind(encounter, sector_id, _private_rc2_manifest.wave_map)
		if not physical.ok:
			push_error("Core physical pickup source: " + String(physical.error))
			_wave_label.text = "Recovery source unavailable"
			set_physics_process(false);_ship.set_physics_process(false);return
		_waves.physical_reward_plan = physical.rows

	if _range.physical_drop_origins and _rc2_integrated_recovery and _full_bullet_manifest.is_empty() and not _private_rc2_manifest.is_empty() and _private_rc2_manifest.recipe == preload("res://combat/pressure/rc2_dynamic_library.gd").NormalRecipes.get(sector_id):
		var active_strategy:=private_strategy_manifest()
		var bound := preload("res://combat/core_sector_rewards.gd").bind(sector_id, encounter, _range.owned_recovery, active_strategy.get("demo_specs",[]).any(func(spec):return spec.module==&"sweep_disc"),active_strategy.get("demo_specs",[]).any(func(spec):return spec.module==&"signal_dart"))
		if not bound.ok:
			push_error("Core sector recovery source missing: " + str(bound))
			_wave_label.text = "Recovery source unavailable"
			set_physics_process(false);_ship.set_physics_process(false);return
		_waves.core_sector_rewards = bound.rows

	var active_demo_strategy:=private_strategy_manifest()
	if active_demo_strategy.has("demo_specs") and not _waves.install_equipment_demo_gates(active_demo_strategy.demo_base,active_demo_strategy.demo_specs,_core_record_probe_store,_normal_campaign,self):
		_wave_label.text="Campaign equipment demonstration unavailable"
		set_physics_process(false);_ship.set_physics_process(false);return
	if preload("res://rc/private_scope.gd").campaign_pressure(_core_record_probe_store)==20 and not _waves.admit_cyclic_campaign(_core_record_probe_store,strategy_authority,self):
		_wave_label.text="Cyclic candidate source unavailable; return to sector selection"
		push_error("RC7 L42 cyclic source certificate rejected")
		set_physics_process(false);_ship.set_physics_process(false);return
	if not certified.is_empty():print("RC7 CERTIFIED SOURCE READY ",sector_id," ",_attempt_seed.root)
	if not _lab_packet_spec.is_empty() and not _waves.configure_lab_packet(_core_record_probe_store,_lab_packet_spec):
		_wave_label.text="Isolated encounter source mismatch"
		set_physics_process(false);_ship.set_physics_process(false);return
	if _adaptive_pickup!=null:_adaptive_pickup.physical_drop_origins=_range.physical_drop_origins
	if _manifest_recovery!=null:_manifest_recovery.physical_drop_origins=_range.physical_drop_origins
	if core and _core_record_probe_store != null and reproduced.is_empty() and not is_core_practice():
		_core_record_probe_context = {"receipt": Crypto.new().generate_random_bytes(16).hex_encode(),
			"revision": _core_record_probe_store.core_revision(), "route": sector_id, "field": field_name(),
			"gear": _visual_gear}
		if not _qualified_attempt.is_empty():
			_core_record_probe_context.receipt = _qualified_attempt.receipt
			_core_record_probe_context.revision = _qualified_attempt.revision
	if _qualified_attempt.is_empty():
		run.reset()
	else:
		var recovery: Dictionary = _qualified_attempt.entry.recovery
		run.reset(recovery.entry_tier)
		assert(run.primary_tier == recovery.entry_tier and run.passive_shields == recovery.shield_start and run.passive_shield_cap == recovery.shield_cap and run.missile_charges == recovery.secondary_stock, "N04 entry reset must match the frozen candidate profile")
	if varied and _private_rc2_manifest.is_empty():
		var score_cohort := {}
		if _colony_qualification:
			score_cohort = {"pace": _qualified_attempt.entry.recovery.pace, "profile": _qualified_attempt.entry.recovery.adaptive_drop_profile,
				"secondary_path": selected_core_fit().secondary_path, "utility_path": selected_core_fit().utility_path}
		_manifest_tactics = ColonyTactics.new(run, selected.receipts, gear, score_cohort)
	_last_rail = null
	_waves.private_lab_terminal_only = is_private_lab() and _private_lab_boss_only
	if _waves.private_lab_terminal_only:
		_adaptive_pickup = null
		_manifest_recovery = null
		_manifest_tactics = null
	_waves.reset()
	_update_objective()
	_show_damage_feedback()
	if is_core_practice():
		get_node("PracticeCoach").restart()
	_defeat_menu.hide()
	queue_redraw()


func _practice_primary_hit(from: Vector2, to: Vector2, downstream: Callable) -> bool:
	return get_node("PracticeCoach").blocks_primary(from, to) or downstream.call(from, to)


func _practice_profiled_hit(shot: ProjectileStream.Shot, from: Vector2, to: Vector2, downstream: Callable) -> bool:
	return get_node("PracticeCoach").blocks_primary(from, to) or downstream.call(shot, from, to)


func _launch_practice_bolt(origin: Vector2, planned_time: float) -> void:
	var bolt := HostileBolt.new(origin, Vector2.DOWN * BOLT_SPEED, BOLT_RADIUS, true)
	bolt.threat_source = ThreatSource.new(ThreatSource.Kind.PRACTICE_EMITTER, &"practice/coach", 0, origin, planned_time)
	_append_bolt(bolt)


func is_core_practice() -> bool:
	return fixture_results and _launch_snapshot.is_empty() and _trial_snapshot.is_empty() and encounter != null and encounter.id == &"core_practice_v1" and has_node("PracticeCoach")


func control_action(action: StringName) -> StringName:
	return _core_bindings.action_for(action) if _core_bindings != null else action


func core_control_hint() -> String:
	if _core_bindings == null:
		return ""
	var access := get_node("/root/Access")
	var primary: String = access.binding_label(_core_bindings.primary)
	var secondary: String = access.binding_label(_core_bindings.secondary)
	return "Primary: %s · Secondary: %s\nShield pickups absorb one hit each." % [primary, secondary] + (
		"\nShared input assigned to one weapon. Change bindings to use both." if _core_bindings.conflict else "")


func _secondary_is_held() -> bool:
	return PulseCannon.action_physically_held(_core_bindings.secondary) if _core_bindings != null else Input.is_action_pressed(SECONDARY_FIRE)


func _refresh_fire_mode() -> void:
	var access := get_node("/root/Access")
	var settings: Dictionary = get_node("/root/LocalProfile").profile.settings
	if _core_bindings != null:
		_core_bindings.refresh(access.Preferences.sanitized(settings))
		_intercept_requested = false
		_secondary_held = _secondary_is_held()
	_cannon.set_fire_mode(str(settings.get("Primary fire mode", "Hold")))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"drill_restart"):
		retry()
	elif _terminal != null and _terminal.outcome != Terminal.Outcome.FIGHTING:
		return
	elif event.is_action_pressed(&"drill_hitboxes"):
		_contact_indicator.visible = not _contact_indicator.visible
	elif event.is_action_pressed(control_action(SECONDARY_FIRE)):
		if not _secondary_held and _secondary == "interceptor_pod":
			_intercept_requested = true
		elif not _secondary_held and run.try_spend_missile():
			_launch_missiles()
		_secondary_held = true
	elif event.is_action_released(control_action(SECONDARY_FIRE)):
		_secondary_held = _secondary_is_held()
	elif _cannon.toggle_mode_enabled() and event.is_action(_cannon.fire_action) and run.is_alive() and not _defeat_menu.visible:
		_cannon.observe_primary_input(event)
		# A physical release does not break the beam when toggled on.
		if _cannon.module_id == "threadbeam" and not _cannon.fire_held():
			_reset_beam()
	elif event.is_action_released(_cannon.fire_action):
		_cannon.observe_primary_input(event)
		if _cannon.module_id == "threadbeam":
			_reset_beam()
	else:
		return
	get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	if _trial_finished or not run.is_alive() or (_terminal != null and _terminal.outcome != Terminal.Outcome.FIGHTING):
		return

	run.advance(delta)
	_waves.advance(run.elapsed_time)
	if not _secondary_is_held():
		_secondary_held = false
	var bounds := field_rect.grow(WeaponRange.PICKUP_RADIUS)
	var ship_position := to_local(_ship.global_position)
	var muzzle := global_transform.affine_inverse() * _muzzle.global_transform
	if _waves.terminal_scene() != null and _terminal == null and run.elapsed_time >= _waves._wave_started_at + TERMINAL_WARNING_SECONDS:
		_terminal = _waves.terminal_scene().instantiate()
		_terminal.field_rect = field_rect
		_terminal.bolt_launched.connect(_launch_owned_terminal_bolt)
		_terminal.curve_launched.connect(_launch_curve)
		_terminal.ship = _ship
		_terminal.run = run
		if is_private_lab():_terminal.configure_demo_salvage_gate(_waves,_core_record_probe_store)
		elif _strategy_campaign_manifest.has("demo_specs"):
			var terminal_demo_required:bool=_waves._equipment_demo_gates.values().any(func(g):return g.terminal_scene_path==_terminal.scene_file_path)
			if terminal_demo_required and not _terminal.configure_demo_salvage_gate(_waves,_core_record_probe_store,_normal_campaign,self):
				_wave_label.text="Campaign terminal demonstration unavailable";set_physics_process(false);_ship.set_physics_process(false);return
		var strategy_source:=private_strategy_manifest()
		if _terminal is OpeningWarden:
			_terminal.configure_core_campaign_hull(strategy_source)
		elif _terminal is ColonySentinel:
			_terminal.configure_core_campaign_timing(strategy_source)
		elif _terminal is ColonyOverseer:
			_terminal.configure_core_campaign_hull(strategy_source)
		elif _terminal is CrimsonVeil:
			_terminal.configure_core_campaign_shutter(strategy_source)
		elif _terminal is CrimsonMarshal:
			_terminal.configure_core_campaign_hull(strategy_source)
		elif _terminal is HiveRegent:
			_terminal.configure_core_campaign_organ_window(strategy_source)
		elif _terminal is HiveSovereign:
			_terminal.configure_core_campaign_hull(strategy_source)
		elif _terminal is HorizonCustodian or _terminal is HorizonWarden:
			_terminal.configure_core_campaign_hull(strategy_source)
		elif _terminal is ArmadaBastion:
			_terminal.configure_core_campaign_mounts(strategy_source)
		elif _terminal is ArmadaAdmiral:
			_terminal.configure_core_campaign_hull(strategy_source)
		if not TerminalCalibration.apply(_terminal,strategy_source):
			_wave_label.text="Current flagship calibration unavailable"
			_terminal.free();_terminal=null;set_physics_process(false);_ship.set_physics_process(false);return
		add_child(_terminal)
		_terminal.set_physics_process(false)
		_terminal.core_threat_sources = private_core_ui()
		_terminal.rc2_redesign = _rc2_boss_practice or (not _private_rc2_manifest.is_empty() and (_private_rc2_recipe in ["r18_orbital","r19_colony","r20_crimson","r21_hive","r22_horizon","r23_armada"] or _private_rc2_recipe.begins_with("r30_bullet")))
		_terminal.capture_rc2_pose()
		# Only the authenticated live strategy or its no-save full Lab
		# uses this offer contract; historical qualification is unchanged.
		if _range.physical_drop_origins and _manifest_recovery!=null and _manifest_recovery.strict_origins_enabled and strategy_source.get("ok",false):
			var expected:=_manifest_recovery.terminal_expected_rank_centi()
			if expected>=100:
				_terminal_recovery=TerminalRecovery.new(_terminal,self,_attempt_seed.loot,expected)
		if _core_sfx!=null:
			_terminal.actual_part_damage.connect(func(_part:int,_destroyed:bool):_core_sfx.play(&"enemy_hit",run.elapsed_time))
		_terminal.apply_ui_scale(get_node("/root/LocalProfile").profile.settings.get("UI scale", 100))
		_terminal.salvage_confirmed.connect(_show_victory)
		if _manifest_tactics != null and _terminal is ColonyTactics.Sentinel:
			_terminal.actual_part_damage.connect(func(part: int, destroyed: bool) -> void:
				_manifest_tactics.boss_hit(_terminal, part, destroyed))
		_wave_label.text = String(_terminal.name).capitalize() if private_core_ui() else "Wave %d / %d   %s" % [_waves.wave_index + 1, encounter.waves.size(), String(_terminal.name).capitalize()]
	var rail := _waves.current_rail()
	if rail != _last_rail:
		_last_rail = rail
		if rail != null and is_instance_valid(_rail_audio):
			_rail_audio.play()
	var rail_active := rail != null and _waves.rail_active(rail)
	var rail_slot: int = encounter.waves[_waves.wave_index].rails.find(rail) if rail != null else -1
	var rail_contact_slot:int=_waves.rail_contact_slot(rail)
	var rail_inside := false
	if rail_active:
		var left := minf(ship_position.x, _previous_ship_position.x) - Vanguard.CONTACT_RADIUS
		var right := maxf(ship_position.x, _previous_ship_position.x) + Vanguard.CONTACT_RADIUS
		rail_inside = left <= rail.right and right >= rail.left
		if rail_inside:
			var cause := &"Debris passage" if rail.debris_passage else &"Rail"
			_ship_contact(RunState.ContactSource.RAIL, rail_contact_slot, StringName("rail:%d:%d" % [_waves.wave_index, rail_contact_slot]), cause)
	if _manifest_tactics != null:
		_manifest_tactics.rail_step(_waves.wave_index, rail_slot, rail_active, rail_inside)
		_manifest_tactics.gantry_step(_waves)
	var previous_contacts := 0
	var previous_parts: Array[Vector2] = []
	if _terminal != null:
		if not _anchors.is_empty():
			for part in _terminal.hp.size():
				previous_parts.append(_terminal.target_center(part))
		previous_contacts = _terminal.contacts
		_terminal.capture_rc2_pose()
		_terminal.advance_pattern(delta)
		var boss_rail:=_terminal.active_pressure_rail()
		if boss_rail!=null:
			var left:=minf(ship_position.x,_previous_ship_position.x)-Vanguard.CONTACT_RADIUS
			var right:=maxf(ship_position.x,_previous_ship_position.x)+Vanguard.CONTACT_RADIUS
			if left<=boss_rail.right and right>=boss_rail.left:
				var serial:=_terminal.pressure_rail_serial()
				_ship_contact(RunState.ContactSource.RAIL,serial,StringName("expert-forge-rail:%d"%serial),&"Forge rail")
		if _manifest_tactics != null and _terminal is ColonyTactics.Sentinel:
			_manifest_tactics.boss_step(_terminal, _previous_ship_position, ship_position)
	_range.update_mark()
	if _cannon.module_id == "threadbeam":
		_advance_beam(delta, muzzle, bounds)
	else:
		var hit := _range.hit_target.bind(_cannon.damage, _terminal, true)
		var profiled := _range.hit_profiled.bind(_terminal) if _cannon.deep_profile_enabled else Callable()
		if is_core_practice():
			hit = _practice_primary_hit.bind(hit)
			if profiled.is_valid():
				profiled = _practice_profiled_hit.bind(profiled)
		if _terminal == null and not is_core_practice() and _cannon.pulses.size() >= 8:
			_range.begin_primary_bounds()
		_cannon.advance(delta, muzzle, bounds, hit, run.primary_tier, profiled)
		_range.end_primary_bounds()
	if _intercept_requested:
		_intercept_requested = false
		if run.try_spend_missile():
			if _core_sfx!=null:_core_sfx.play(&"secondary",run.elapsed_time)
			else:_play_module_cue(preload("res://art/remix/intercept.wav"))
			_intercept(ship_position, -muzzle.y.normalized())
	if _secondary == "warden_missile_rack" and not _uses_profiled_warden_rack():
		_steer_rack_missiles()
	if _secondary == "relay_pod":
		_advance_pods(delta)
	_advance_secondary_projectiles(delta, bounds)
	_advance_discs(delta)
	_advance_anchors(delta, previous_parts)
	_waves.resolve_controllers()
	_waves.resolve_belt()
	for source: StringName in _waves.belt.contact_sources(_previous_ship_position, ship_position, run.elapsed_time - delta, run.elapsed_time, Vanguard.CONTACT_RADIUS):
		_ship_contact(RunState.ContactSource.TETHER, 0, StringName("tether:%d:%s" % [_waves.wave_index, source]), &"Tether sweep")
	_waves.resolve_specials()
	for mine in _waves.mines:
		if mine.active and maxf(ship_position.y, _previous_ship_position.y) >= mine.origin.y - Vanguard.CONTACT_RADIUS:
			var width:=WaveDirector.Wellwright.WIDTH if mine.field_pulse_index>=0 else mine.spawn.mine_width
			var extent := width * 0.5 + Vanguard.CONTACT_RADIUS
			if minf(ship_position.x, _previous_ship_position.x) <= mine.origin.x + extent and maxf(ship_position.x, _previous_ship_position.x) >= mine.origin.x - extent:
				if mine.field_pulse_index>=0:
					var id := StringName("well:%d:%s:%d" % [_waves.wave_index, mine.spawn.id, mine.field_pulse_index])
					# The lens index is a physical position, not an attack ID:
					# rate-two/interleaved and recurring pulses reuse the lens.
					# Keep the original first pulse of each lens's receipt,
					# but identify later actual commitments by their fixed-step
					# physical source clock (even if the owner has since died).
					if mine.threat_source != null:
						var rate := mine.spawn.firing_rate_multiplier
						var first_at := _waves._wave_started_at + mine.spawn.at_seconds + WaveDirector.Wellwright.clock(mine.spawn.attack_at_seconds, mine.field_pulse_index * rate, rate, mine.spawn.firing_interval_scale)
						if absf(mine.threat_source.committed_at - first_at) > 1.0 / 60.0 + RunState.TIME_EPSILON:
							id = StringName("well-event:%d:%s:%d" % [_waves.wave_index, mine.spawn.id, roundi(mine.threat_source.committed_at * 60.0)])
					_ship_contact(RunState.ContactSource.RAIL, 0, id, &"Lens pulse")
				else:
					var id := StringName("mine:%d:%s" % [_waves.wave_index, mine.spawn.id])
					# Recurring and rate-two mines already carry distinct physical
					# source identities. Use them without changing the historical
					# first mine or legacy source-less fixture contact identity.
					var original := StringName("%s/%d/mine/%s" % [_waves._encounter.id, _waves.wave_index, mine.spawn.id])
					if mine.threat_source != null and mine.threat_source.authored_id != original:
						id = StringName("mine-event:%s" % mine.threat_source.authored_id)
					_ship_contact(RunState.ContactSource.MINE, 0, id, &"Mine")
	_waves.resolve_groups()
	if _terminal != null:
		# Resolve the entire projectile step before freezing salvage eligibility.
		if _terminal.contacts != previous_contacts:
			_ship_contact(RunState.ContactSource.BOSS, _terminal.contacts, StringName("boss:%d" % _terminal.contacts), &"Boss attack", _terminal.core_destroyed())
		_advance_bolts(delta, bounds, ship_position, _terminal.core_destroyed())
		_advance_core_dive_sources(ship_position)
		run.settle_core_contacts(_terminal.core_destroyed())
		_terminal.resolve_step()
		if _terminal.outcome != Terminal.Outcome.FIGHTING:
			if _terminal_recovery!=null:
				_terminal_recovery.finish(_range,&"victory" if run.is_alive() else &"fatal")
			_cannon.require_fresh_fire()
			_reset_beam()
			%SalvageStatus.hide()
		if _terminal.core_destroyed():
			_range.expire_capsules(&"victory")
			if _adaptive_pickup != null:
				_adaptive_pickup.settle(run, _range, _waves.wave_index)
			if _manifest_recovery != null:
				_manifest_recovery.settle(run, _range, _waves.wave_index, _waves.current_rail())
			if _manifest_tactics != null:
				_manifest_score = _manifest_tactics.finish(run.allows_terminal_victory(true))
			if run.allows_terminal_victory(true):
				_waves.resolve_clear(true)
			if _terminal.outcome == Terminal.Outcome.VICTORY:
				_settle_tier_progression()
				_show_victory()
			queue_redraw()
			return
	else:
		_advance_bolts(delta, bounds, ship_position)
		_advance_core_dive_sources(ship_position)
		run.settle_core_contacts()
		if run.is_alive():
			_waves.resolve_clear()
	if run.is_alive():
		_range.advance_pickups(delta, bounds, _previous_ship_position, ship_position)
		if fixture_hazards:
			_launch_due_bolts()
	if _adaptive_pickup != null:
		_adaptive_pickup.settle(run, _range, _waves.wave_index)
	if _manifest_recovery != null:
		_manifest_recovery.settle(run, _range, _waves.wave_index, _waves.current_rail())
	if _terminal_recovery!=null:
		_terminal_recovery.settle(run,_range,_waves.wave_index)
	# Ordinary clear may precede a hostile bolt or dive contact this step.
	# Settle only after those and ordinary pickup collection.
	_settle_tier_progression()
	if _waves.lab_packet_finished and not _lab_packet_spec.is_empty() and is_private_lab():
		_show_lab_packet_result(true)
		return
	if not _trial_snapshot.is_empty() and _waves.wave_index >= encounter.waves.size():
		_trial_finished = true
		_cannon.require_fresh_fire()
		_ship.set_physics_process(false)
		_ship.set_process_input(false)
		_show_trial_result()
	_previous_ship_position = ship_position
	_show_damage_feedback()
	_update_objective()
	_update_clear_hint()
	if run.elapsed_time >= _contact_until:
		%ContactFact.hide()
	if run.elapsed_time >= _pickup_until:
		%PickupFact.hide()
	if private_core_ui():
		%PickupFact.visible = not %ContactFact.visible and run.elapsed_time < _pickup_until
		%ClearFact.visible = %ClearFact.visible and not %ContactFact.visible and not %PickupFact.visible
	if is_core_practice():
		get_node("PracticeCoach").observe_step()
	queue_redraw()


func _advance_core_dive_sources(ship_position: Vector2) -> void:
	if not fixture_hazards:
		_threats.advance(_waves.live_enemies, run.elapsed_time, _previous_ship_position, ship_position)


func _ship_contact(source: RunState.ContactSource, serial: int, id: StringName, cause: StringName, _sector_cleared := false, fraction := -1.0) -> void:
	run.queue_core_contact(source, serial, id, cause, fraction)


func _reset_beam() -> void:
	_beam_visible = false
	if is_instance_valid(_fittings) and _cannon.module_id == "threadbeam":
		_fittings.get_node("Primary/Cue").hide()
	_beam_enemy = null
	_beam_part = -1
	_beam_terminal = null
	_beam_profile_rank = 0
	_beam_ramp_seconds = BEAM_RAMP_SECONDS
	_beam_time = 0.0
	_beam_damage = 0.0
	_beam_expert_gap = 0.0
	_beam_expert_grip = 0.0
	_beam_expert_continuous = 0.0
	_beam_expert_focus_blocked = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		_cannon.require_fresh_fire()
		if _core_bindings != null:
			_secondary_held = _secondary_is_held()
		_reset_beam()
		_intercept_requested = false
		queue_redraw()


func _beam_grace_identity_valid() -> bool:
	if _beam_enemy != null:
		return _beam_enemy in _waves.live_enemies and _beam_enemy.health>0 and _waves.can_damage(_beam_enemy)
	return is_instance_valid(_beam_terminal) and _beam_terminal==_terminal and _beam_part>=0 and _beam_part<_terminal.hp.size() and _terminal.exposed(_beam_part)


func _advance_beam(delta: float, muzzle: Transform2D, bounds: Rect2) -> void:
	if not _cannon.fire_held():
		_reset_beam()
		return
	if not _beam_visible:
		if _core_sfx!=null:_core_sfx.play(&"beam",run.elapsed_time)
		else:_play_module_cue(preload("res://art/remix/beam.wav"))
	var extended:=_extended_threadbeam_enabled and _expert_threadbeam_enabled and _threadbeam_profile_enabled and _cannon.module_id==ExpertThreadbeam.MODULE and ExtendedThreadbeam.supported(run.primary_tier)
	var expert:=_expert_threadbeam_enabled and _threadbeam_profile_enabled and _cannon.module_id==ExpertThreadbeam.MODULE and (ExpertThreadbeam.supported(run.primary_tier) or extended)
	if run.primary_tier>ThreadbeamProfile.MAX_TIER and not expert:
		_reset_beam()
		return
	var advanced_rank := run.primary_tier if expert else (clampi(run.primary_tier, 4, ThreadbeamProfile.MAX_TIER) if _threadbeam_profile_enabled and run.primary_tier > 3 else 0)
	var profile := ExtendedThreadbeam.rank(advanced_rank) if extended else (ExpertThreadbeam.rank(advanced_rank) if expert else ThreadbeamProfile.rank(advanced_rank))
	var start := muzzle.origin
	var forward := -muzzle.y.normalized()
	var reach := bounds.size.length()
	if advanced_rank != 0:
		reach = minf(reach, field_rect.size.y * ThreadbeamProfile.HEIGHT_RATIO + float(profile.reach_delta))
	var end := start + forward * reach
	var boss := Vector2(-1, INF)
	if _terminal:
		boss = _terminal.first_contact(start, end) if advanced_rank == 0 else _threadbeam_boss_contact(start, end, forward, profile.aim_cos)
	var nearest := boss.y
	var part := int(boss.x)
	var target: WaveDirector.LiveEnemy
	for enemy in _waves.live_enemies:
		if not _waves.can_damage(enemy):
			continue
		if advanced_rank != 0 and not ThreadbeamProfile.aimed_at(start, forward, enemy.position, profile.aim_cos):
			continue
		var fraction := 0.0 if start.distance_squared_to(enemy.position) <= enemy.radius ** 2 else Geometry2D.segment_intersects_circle(start, end, enemy.position, enemy.radius)
		if fraction >= 0 and fraction < nearest:
			nearest = fraction
			part = -1
			target = enemy
	var first_mine: WaveDirector.Mine
	for mine in _waves.mines:
		var fraction := mine.contact_fraction(start, end)
		if fraction >= 0 and fraction < nearest:
			nearest = fraction
			first_mine = mine
	var terminal_target := _terminal if part >= 0 else null
	var crossover := advanced_rank != _beam_profile_rank
	var changed_terminal := advanced_rank != 0 and terminal_target != _beam_terminal
	var grace:=false
	var tracks_small_gaps:=float(profile.get("grace",0.0))>0.0
	if tracks_small_gaps and first_mine==null and nearest==INF and not crossover and _beam_grace_identity_valid():
		# No damage or fractional bank while the exact live/exposed
		# identity is briefly off the ray. Re-lock needs a real contact
		# grip before another gap; grace can never refill terminal focus.
		grace=(_beam_expert_gap>0.0 or _beam_expert_grip+0.000001>=ExpertThreadbeam.GRIP_SECONDS) and _beam_expert_gap+delta<=float(profile.grace)+0.000001
	if grace:
		# Normal can keep part of a lock through a brief miss. Expert
		# retains the whole lock, but neither can damage a missed target.
		if not expert and _beam_expert_gap == 0.0:
			_beam_time*=0.70
		_beam_expert_gap+=delta
		_beam_expert_grip=0.0
		_beam_expert_continuous=0.0
		_beam_expert_focus_blocked=true
		_beam_damage=0.0
	elif first_mine != null or target != _beam_enemy or part != _beam_part or nearest == INF or crossover or changed_terminal:
		_reset_beam()
	_fittings.get_node("Primary/Cue").show()
	_beam_visible = true
	_beam_start = start
	_beam_end = start.lerp(end, minf(1.0, nearest))
	if first_mine != null:
		_waves.remove_defused_mine(first_mine)
		return
	if nearest == INF:
		return
	_beam_enemy = target
	_beam_part = part
	_beam_terminal = terminal_target
	_beam_profile_rank = advanced_rank
	if advanced_rank == 0:
		# Retain the Legacy ramp and accumulation order exactly at ranks 1–3.
		_beam_time = minf(BEAM_RAMP_SECONDS, _beam_time + delta)
		_beam_damage += delta * clampi(run.primary_tier, 1, 3) * lerpf(4.0, 14.0, _beam_time / BEAM_RAMP_SECONDS)
	else:
		_beam_ramp_seconds = profile.ramp
		var already_ramped := _beam_time >= _beam_ramp_seconds - 0.000001
		_beam_time = minf(_beam_ramp_seconds, _beam_time + delta)
		var rate := lerpf(4.0, 14.0, _beam_time / _beam_ramp_seconds) * ThreadbeamProfile.BASE_RANK
		if already_ramped:
			rate = ThreadbeamProfile.MAX_BASE_RATE * float(profile.hold_bonus)
		_beam_damage += delta * rate
		if tracks_small_gaps:
			_beam_expert_gap=0.0
			_beam_expert_grip=minf(ExpertThreadbeam.GRIP_SECONDS,_beam_expert_grip+delta)
		if expert:
			var before:=_beam_expert_continuous
			_beam_expert_continuous=minf(1.05,_beam_expert_continuous+delta)
			if terminal_target!=null and already_ramped and not _beam_expert_focus_blocked:
				_beam_damage+=rate*ExpertThreadbeam.extra_seconds(mini(advanced_rank,15),before,_beam_expert_continuous)
	var damage := floori(_beam_damage)
	if damage > 0:
		_beam_damage -= damage
		if target != null:
			_range.resolve_contact(target, -1, damage, true, false)
		else:
			_range.resolve_contact(_terminal, part, damage, true, false)


func _threadbeam_boss_contact(start: Vector2, end: Vector2, forward: Vector2, aim_cos: float) -> Vector2:
	var nearest := INF
	var target := -1
	for part in _terminal.hp.size():
		if not _terminal.exposed(part):
			continue
		var center := _terminal.target_center(part)
		if not ThreadbeamProfile.aimed_at(start, forward, center, aim_cos):
			continue
		var fraction := Geometry2D.segment_intersects_circle(start, end, center, _terminal.target_radius(part))
		if fraction >= 0.0 and fraction < nearest:
			nearest = fraction
			target = part
	return Vector2(target, nearest)


func _intercept(origin: Vector2, forward: Vector2) -> void:
	_resolve_intercept(origin, forward, INTERCEPT_RANGE, INTERCEPT_HALF_ANGLE)


## The paid activation selects only this step's bolts. The visual preview
## persists; neither this function nor the cue establishes an ongoing shield.
func _resolve_intercept(origin: Vector2, forward: Vector2, reach: float, half_angle: float,
		eligible := Callable()) -> Array[int]:
	_cone_origin = origin
	_cone_angle = forward.angle()
	_cone_reach = reach
	_cone_half_angle = half_angle
	_intercept_until = run.elapsed_time + 0.18
	var removed: Array[int] = []
	_pulse_fitting("Secondary")
	if _core_sfx!=null:_core_sfx.play(&"secondary",run.elapsed_time)
	else:$Launch.play()
	# Iteration order is launch order, retained on equal distances.
	for shot in 4:
		var nearest: HostileBolt
		var best := INF
		for bolt in _bolts:
			var offset := bolt.position - origin
			var distance := offset.length_squared()
			if bolt.shieldable and distance <= reach ** 2 and distance < best:
				if absf(forward.angle_to(offset)) <= half_angle + 0.000001 and (not eligible.is_valid() or eligible.call(bolt)):
					best = distance
					nearest = bolt
		if nearest == null:
			break
		removed.append(nearest.serial)
		_bolts.erase(nearest)
	return removed


## Named fixtures may supply a fixed loaner before the existing Core
## attempt captures its immutable equipment. Public fits never call this.
func _internal_comparison_gear(gear: Dictionary) -> Dictionary:
	return gear


func _uses_profiled_warden_rack() -> bool:
	return false


func _advance_profiled_warden_rack(_delta: float, _bounds: Rect2) -> void:
	pass


## Only the dedicated E01 fixture can opt in. Production modules keep
## their exact original paths and never consume primary-only mark bonuses.
func _uses_profiled_missile_burst() -> bool:
	return false


func _hit_profiled_burst(shot: ProjectileStream.Shot, from: Vector2, to: Vector2) -> bool:
	return _hit_target(from, to, shot.profile_payload)


func _hit_target(from: Vector2, to: Vector2, damage: int) -> bool:
	return _range.hit_target(from, to, damage, _terminal)


func _show_victory() -> void:
	if is_core_practice() or _victory_saved or _unbanked_result_shown or _expert_diagnostic_finished or _terminal == null or _terminal.outcome != Terminal.Outcome.VICTORY:
		return
	if not _core_record_probe_context.is_empty():
		_show_core_record_probe_result()
		return
	# Directly mounted scenes have no live campaign or test-probe authority.
	# Show a useful diagnostic result, but never bank equipment, an old
	# score, route entitlement or an extra recovery. Retry is still local.
	_unbanked_result_shown = true
	_terminal.results.hide()
	_show_results()
	%ResultTitle.text = "Diagnostic clear · not banked"
	if not _terminal.confirmed_module.is_empty():
		%ResultTitle.text += " · " + _terminal.confirmed_module
	var summary := _core_result_summary() if _core_bindings != null else "Score %d" % run.score
	if _manifest_tactics != null:
		summary = _manifest_grade() + "\n" + summary
	_final_score.text = summary + "\nNo campaign authority · not banked"
	for id in run.pending_unlocks:
		_final_score.text += "\n%s · diagnostic recovery only" % run.pending_unlocks[id]
	%SaveRetry.hide()
	%NextSector.hide()
	_retry_button.show()
	%DefeatReturnButton.show()
	_recovery_label.hide()
	_retry_button.grab_focus()


func _manifest_grade() -> String:
	if _manifest_score.get("evaluated", false):
		return "%s %d/1000" % [String(_manifest_score.grade).capitalize(), _manifest_score.score]
	return "Unscored"


func _show_core_record_probe_result() -> void:
	_terminal.results.hide()
	_show_results()
	if is_private_lab():
		_expert_diagnostic_finished = true
		%ResultTitle.text = "Test clear"
		_final_score.text = private_result_summary() + "\nTest Lab · No progression or rewards"
		%SaveRetry.hide(); %NextSector.hide(); %SectorSelect.hide()
		_private_result_actions()
		%DefeatReturnButton.show(); _retry_button.show(); _retry_button.grab_focus()
		_recovery_label.hide()
		return
	if _expert_foundation!=null and _expert_foundation.armed_diagnostic():
		_expert_diagnostic_finished=true
		_expert_diagnostic_complete=_expert_foundation.diagnostic_completed(self,_terminal,_core_record_probe_context)
		%ResultTitle.text=_expert_foundation.diagnostic_title(_expert_diagnostic_complete)
		_final_score.text=_expert_foundation.diagnostic_result_label(_expert_diagnostic_complete)
		%SaveRetry.hide()
		%NextSector.hide()
		_recovery_label.hide()
		_retry_button.show()
		%DefeatReturnButton.show()
		%SectorSelect.show()
		_retry_button.grab_focus()
		if _expert_journey!=null:_expert_journey.on_stage_result(self,_expert_diagnostic_complete)
		return
	if _core_record_probe_snapshot.is_empty():
		var goal := {}
		var proof := completed_objective()
		if not proof.is_empty():
			var rule: Dictionary = Objectives.BY_ROUTE.get(sector_id, {})
			if rule.get("id") == proof:
				goal = {"id": proof, "version": rule.version}
		if _expert_foundation!=null:
			_core_record_probe_snapshot=_expert_foundation.capture_terminal(self,_terminal,_core_record_probe_context)
		else:
			_core_record_probe_snapshot = CoreOutcome.capture(_terminal, _core_record_probe_context, goal, _manifest_score) if _normal_campaign == null else _normal_campaign.capture_terminal(self, _terminal, _core_record_probe_context, goal, _manifest_score)
	var saved := ERR_INVALID_DATA
	if not _core_record_probe_snapshot.is_empty():
		saved = _core_record_probe_store.bank_expert_foundation(_core_record_probe_snapshot,_expert_foundation) if _expert_foundation!=null else _core_record_probe_store.bank_core_outcome(_core_record_probe_snapshot, _normal_campaign)
	_victory_saved = saved == OK
	%ResultTitle.text = "Core fixture victory"
	_final_score.text = _manifest_grade() + " · " + ("Probe snapshot saved" if _victory_saved else "Pending · " + error_string(saved))
	%SaveRetry.visible = not _victory_saved
	_retry_button.visible = _victory_saved
	%DefeatReturnButton.visible = _victory_saved
	%SectorSelect.visible = _victory_saved
	%NextSector.hide()
	_recovery_label.hide()
	if _expert_foundation!=null:
		%ResultTitle.text="Expert foundation existing-route control"
		_final_score.text=("Control result banked" if _victory_saved else "Pending · "+error_string(saved))+"\nEffective cap10 · cap15 mechanism separate · No Expert stage unlock"
		(_retry_button if _victory_saved else %SaveRetry).grab_focus()
		return
	if _core_campaign_handoff:
		_finish_core_campaign_handoff()
		return
	(_retry_button if _victory_saved else %SaveRetry).grab_focus()


func _finish_core_campaign_handoff() -> void:
	var snapshot := _core_record_probe_snapshot
	if not snapshot.is_empty():
		var target_fact := CoreCampaign.target_fact(_core_campaign_target, _core_campaign_opportunity, snapshot, _terminal, _core_campaign_owned)
		if not target_fact.is_empty():
			_final_score.text += "\n" + target_fact
		for id: String in snapshot.rewards:
			if id != _core_campaign_target:
				_final_score.text += "\n%s · %s" % [id.capitalize(), "already owned" if id in _core_campaign_owned else ("recovered" if _victory_saved else "pending")]
		if not _victory_saved and not _core_campaign_target.is_empty():
			_final_score.text = _final_score.text.replace(" · recovered", " · pending")
	if _armada_qualification and _victory_saved and _normal_campaign.origin().kind == "campaign":
		var records := load("res://profile/core_mode_records.gd")
		if records.live_candidate_completed(_core_record_probe_store.profile):
			%ResultTitle.text = "Internal Normal route complete — Command Bastion defeated"
			_final_score.text += "\nSix actual route receipts banked · Public qualification pending"
	var next := CoreCampaign.next_original(sector_id) if _normal_campaign == null else _normal_campaign.next_route(_core_record_probe_store)
	var can_continue := _victory_saved and not next.is_empty() and (_normal_campaign != null or CoreCampaign.available(_core_record_probe_store, next))
	%NextSector.visible = can_continue
	if can_continue:
		%NextSector.text = ("Continue to " if _core_campaign_first_clear else "Open briefing: ") + _core_record_probe_store.catalog.sectors[next].display_name
	_core_compare_button.visible = _victory_saved and not snapshot.is_empty() and not snapshot.rewards.is_empty() and not private_core_ui()
	if private_core_ui():
		%ResultTitle.text = "Campaign complete" if _armada_qualification and _victory_saved and _normal_campaign.origin().kind == "campaign" else "Sector cleared"
		%ResultTitle.add_theme_color_override("font_color", Color("9be7e2"))
		_final_score.text = private_result_summary() + ("\nProgress saved" if _victory_saved else "\nNot saved yet. Retry save to keep this clear.")
		if not snapshot.is_empty() and not _current_result_progress():
			for id: String in snapshot.rewards:
				_final_score.text += "\n%s · %s" % [id.capitalize(), "already owned" if id in _core_campaign_owned else ("recovered" if _victory_saved else "pending")]
		%SectorSelect.hide()
		_private_result_actions()
	if can_continue and _core_campaign_first_clear:
		%NextSector.grab_focus()
	else:
		(_retry_button if _victory_saved else %SaveRetry).grab_focus()


func _open_core_compare() -> void:
	if not _victory_saved or _core_record_probe_snapshot.rewards.is_empty():
		return
	var id: String = _core_record_probe_snapshot.salvage
	if id.is_empty():
		id = _core_record_probe_snapshot.rewards[0]
	var hangar := (load("res://profile/hangar.tscn") as PackedScene).instantiate()
	if _normal_campaign != null:
		if not _normal_campaign.has_banked_attempt(_core_record_probe_store, sector_id):
			hangar.free()
			return
		_normal_transition = true
	hangar.configure_core_recovery_comparison(_core_record_probe_store, sector_id, id, _normal_campaign)
	get_tree().change_scene_to_node(hangar)


func _primary_fired() -> void:
	if _core_sfx!=null:_core_sfx.play(&"primary",run.elapsed_time)
	if _cannon.module_id == "crossline_cannon":
		_fittings.set_crossline_side(_cannon.next_side)
	else:
		_pulse_fitting("Primary")


func _pulse_fitting(slot: String) -> void:
	var visual: Dictionary = get_node("/root/LocalProfile").profile.settings
	if not visual.get("Reduced flash", false) and visual.get("Gameplay Effects", "Standard") != "Low":
		_fittings.pulse(slot)


func _launch_missiles() -> void:
	_pulse_fitting("Secondary")
	if _core_sfx!=null:_core_sfx.play(&"secondary",run.elapsed_time)
	else:$Launch.play()
	var muzzle := global_transform.affine_inverse() * _muzzle.global_transform
	var forward := -muzzle.y.normalized()
	if _secondary == "anchor_shot":
		_anchors.append(AnchorLine.new(muzzle.origin, forward, run.elapsed_time))
		return
	if _secondary == "signal_dart":
		_append_secondary_shot(ProjectileStream.Shot.new(muzzle.origin, forward))
		return
	if _secondary == "sweep_disc":
		_discs.append(SweepDisc.new(muzzle.origin, forward))
		return
	if _secondary == "relay_pod":
		_pods.append(RelayPod.new(muzzle.origin + forward * 44.0, forward))
		return
	if _secondary == "rail_capacitor":
		_append_secondary_shot(RailShot.new(muzzle.origin, forward))
		return
	if _secondary == "warden_missile_rack":
		var missile := RackMissile.new(muzzle.origin, forward)
		var alignment := 0.0
		if _terminal != null:
			for part in _terminal.hp.size():
				var aim := forward.dot(muzzle.origin.direction_to(_terminal.target_center(part)))
				if _terminal.exposed(part) and aim > alignment:
					alignment = aim
					missile.part = part
		else:
			for enemy in _waves.live_enemies:
				if enemy.visibility < 1.0:
					continue
				var aim := forward.dot(muzzle.origin.direction_to(enemy.position))
				if aim > alignment:
					alignment = aim
					missile.enemy = enemy
		_append_secondary_shot(missile)
		return
	for angle in MISSILE_ANGLES:
		var direction := forward.rotated(deg_to_rad(angle))
		_append_secondary_shot(ProjectileStream.Shot.new(muzzle.origin, direction))


func _append_secondary_shot(shot: ProjectileStream.Shot) -> void:
	var profile := _utility.secondary_travel(_secondary)
	if not profile.is_empty():
		shot.induction_profiled = true
		shot.profile_speed = profile.speed
		shot.profile_range = profile.range
		shot.profile_payload = 0 if _secondary == "signal_dart" else MISSILE_DAMAGE
	_missiles.append(shot)


func _advance_secondary_projectiles(delta: float, bounds: Rect2) -> void:
	if _secondary == "signal_dart":
		_advance_signal_darts(delta, bounds)
	elif _secondary in ["relay_pod", "rail_capacitor"]:
		_advance_contact_shots(MISSILE_SPEED * delta, bounds, delta)
	elif _uses_profiled_warden_rack():
		_advance_profiled_warden_rack(delta, bounds)
	elif _uses_profiled_missile_burst():
		ProjectileStream.advance_profiled(_missiles, delta, bounds, _hit_profiled_burst)
	elif not _missiles.is_empty() and _missiles.front().induction_profiled:
		_advance_induction_direct(delta)
	else:
		ProjectileStream.advance(_missiles, MISSILE_SPEED * delta, bounds, _hit_target.bind(MISSILE_DAMAGE))


func _advance_induction_direct(delta: float) -> void:
	for index in range(_missiles.size() - 1, -1, -1):
		var shot := _missiles[index]
		var planned := minf(shot.profile_range, shot.profile_speed * delta)
		var travel := UtilityProgression.Induction.inside_step(shot.position, shot.direction, planned, field_rect)
		var end := shot.position + shot.direction * travel
		if travel <= 0.000001 or _range.hit_target(shot.position, end, shot.profile_payload, _terminal, false, _secondary == "signal_dart"):
			_missiles.remove_at(index)
			continue
		shot.position = end
		shot.profile_range -= travel
		if travel < planned or shot.profile_range <= 0.000001:
			_missiles.remove_at(index)


func _advance_anchors(delta: float, previous_parts: Array[Vector2]) -> void:
	for anchor in _anchors.duplicate():
		var first := INF
		var target: WaveDirector.LiveEnemy
		var boss_part := -1
		var now := run.elapsed_time
		var earlier := now - delta
		if _terminal != null:
			for part in previous_parts.size():
				if not _terminal.exposed(part):
					continue
				var fraction: float = anchor.entry_fraction(_terminal.previous_contact_center(part,previous_parts[part]), _terminal.target_center(part), _terminal.target_radius(part), earlier, now)
				if fraction >= 0 and fraction < first:
					first = fraction
					boss_part = part
		for enemy in _waves.live_enemies:
			if not _waves.can_damage(enemy) or (enemy.definition.behavior == EnemyDefinition.Behavior.SCREEN_GUARD and not enemy.plate_normal.is_zero_approx()):
				continue
			var fraction: float = anchor.entry_fraction(enemy.previous_position, enemy.position, enemy.radius, earlier, now)
			if fraction >= 0 and fraction < first:
				first = fraction
				target = enemy
				boss_part = -1
		if boss_part >= 0:
			_range.resolve_contact(_terminal, boss_part, AnchorLine.DAMAGE, false, false)
		elif target != null:
			_range.resolve_contact(target, -1, AnchorLine.DAMAGE, false, false)
		if first < INF or now >= anchor.expires_at:
			_anchors.erase(anchor)


func _advance_discs(delta: float) -> void:
	for disc in _discs.duplicate():
		var travel: float = disc.travel_speed() * delta
		var remaining := travel
		while remaining > 0.00001:
			var target: Vector2 = disc.route[disc.next]
			var start: Vector2 = disc.position
			var distance := start.distance_to(target)
			var step := minf(remaining, distance)
			var end := start.move_toward(target, step)
			var t0 := 1.0 - remaining / travel
			remaining -= step
			var t1 := 1.0 - remaining / travel
			if _disc_contact(disc, start, end, t0, t1):
				_discs.erase(disc)
				break
			disc.position = end
			if step == distance:
				disc.next += 1
				if disc.next == disc.route.size():
					_discs.erase(disc)
					break


func _disc_contact(disc: SweepDisc, start: Vector2, end: Vector2, t0: float, t1: float) -> bool:
	var boss := _terminal.first_moving_contact(start, end, t0, t1) if _terminal else Vector2(-1, INF)
	var bounded := disc.bounded_ranked_contact()
	if bounded and boss.x >= 0 and not field_rect.has_point(start.lerp(end, boss.y)):
		boss = Vector2(-1, INF)
	var contacts: Array[Array] = []
	for enemy in _waves.live_enemies:
		if enemy.serial in disc.damaged or enemy.visibility < 1.0:
			continue
		var a := start - enemy.previous_position.lerp(enemy.position, t0)
		var b := end - enemy.previous_position.lerp(enemy.position, t1)
		var fraction := 0.0 if a.length_squared() <= enemy.radius ** 2 else Geometry2D.segment_intersects_circle(a, b, Vector2.ZERO, enemy.radius)
		if fraction >= 0.0 and fraction < boss.y:
			var actor_at := enemy.previous_position.lerp(enemy.position, lerpf(t0, t1, fraction))
			if not bounded or (field_rect.has_point(start.lerp(end, fraction)) and field_rect.has_point(actor_at)):
				contacts.append([fraction, enemy])
	contacts.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for contact in contacts:
		var enemy := contact[1] as WaveDirector.LiveEnemy
		if _waves.can_damage(enemy):
			_waves.damage(enemy, MISSILE_DAMAGE)
			disc.damaged[enemy.serial] = true
	if boss.x >= 0:
		_terminal.damage_part(int(boss.x), MISSILE_DAMAGE)
		return true
	return false


func _advance_signal_darts(delta: float, bounds: Rect2) -> void:
	if not _missiles.is_empty() and _missiles.front().induction_profiled:
		_advance_induction_direct(delta)
	else:
		ProjectileStream.advance(_missiles, MISSILE_SPEED * delta, bounds, _range.hit_target.bind(0, _terminal, false, true))


func _advance_pods(delta: float) -> void:
	for i in range(_pods.size() - 1, -1, -1):
		var pod := _pods[i]
		pod.remaining -= delta
		if pod.remaining <= 0:
			for angle: float in [-0.055, 0.0, 0.055]:
				_missiles.append(ProjectileStream.Shot.new(pod.position, pod.direction.rotated(angle)))
			_pods.remove_at(i)


func _advance_contact_shots(travel: float, bounds: Rect2, delta := 0.0) -> void:
	for index in range(_missiles.size() - 1, -1, -1):
		var shot := _missiles[index]
		var rail := shot as RailShot
		if rail != null and rail.firing().get("ranked_contact", false):
			if RankedRailContact.advance(rail, travel / MISSILE_SPEED, field_rect, _waves, _terminal):
				_missiles.remove_at(index)
			continue
		var tuned := shot.induction_profiled
		var planned := minf(shot.profile_range, shot.profile_speed * delta) if tuned else travel
		var step := UtilityProgression.Induction.inside_step(shot.position, shot.direction, planned, field_rect) if tuned else planned
		if tuned and step <= 0.000001:
			_missiles.remove_at(index)
			continue
		var end := shot.position + shot.direction * step
		if _waves.defuse(shot.position, end):
			_missiles.remove_at(index)
			continue
		var boss_hit := _terminal.first_moving_contact(shot.position, end) if _terminal else Vector2(-1, INF)
		var contacts: Array[Array] = []
		for enemy in _waves.live_enemies:
			if enemy.visibility < 1.0 or (rail != null and enemy.serial == rail.pierced_serial):
				continue
			var start := shot.position - enemy.previous_position
			var fraction := 0.0 if start.length_squared() <= enemy.radius ** 2 else Geometry2D.segment_intersects_circle(start, end - enemy.position, Vector2.ZERO, enemy.radius)
			if fraction >= 0 and fraction < boss_hit.y:
				contacts.append([fraction, enemy])
		contacts.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		var stopped := false
		for contact: Array in contacts:
			var enemy := contact[1] as WaveDirector.LiveEnemy
			var before := enemy.health
			_waves.damage(enemy, MISSILE_DAMAGE)
			if rail == null or enemy.health == before or rail.pierced_serial >= 0:
				stopped = true
				break
			rail.pierced_serial = enemy.serial
		if not stopped and boss_hit.x >= 0:
			_terminal.damage_part(int(boss_hit.x), MISSILE_DAMAGE)
			stopped = true
		if stopped or not bounds.has_point(end):
			_missiles.remove_at(index)
		else:
			shot.position = end
			if tuned:
				shot.profile_range -= step
				if step < planned or shot.profile_range <= 0.000001:
					_missiles.remove_at(index)


func _steer_rack_missiles() -> void:
	for shot in _missiles:
		var missile := shot as RackMissile
		if missile.enemy != null and missile.enemy in _waves.live_enemies:
			missile.direction = missile.position.direction_to(missile.enemy.position)
		elif missile.part >= 0 and _terminal != null and _terminal.hp[missile.part] > 0:
			missile.direction = missile.position.direction_to(_terminal.target_center(missile.part))


func _launch_due_bolts() -> void:
	var time := run.elapsed_time + RunState.TIME_EPSILON
	if time >= _next_burst_at:
		_launch_lane(BURST_ORIGIN)
		_next_burst_at += BURST_INTERVAL
	if not _heavy_launched and time >= HEAVY_LAUNCH_TIME:
		_launch_heavy(HEAVY_ORIGIN)
		_heavy_launched = true




signal hostile_bolt_committed(bolt: HostileBolt)

func _append_bolt(bolt: HostileBolt) -> void:
	bolt.serial = _next_bolt_serial
	_next_bolt_serial += 1
	_bolts.append(bolt)
	hostile_bolt_committed.emit(bolt)


func _launch_curve(curve: GravityCurve) -> void:
	var bolt := HostileBolt.new(curve.position_at(0), Vector2.ZERO, BOLT_RADIUS, true)
	bolt.linked_at = curve.launched_at
	bolt.curve = curve
	bolt.threat_source = curve.threat_source
	_append_bolt(bolt)


# Only an explicitly admitted actual source can arm the registry. This
# candidate API provides no menu or campaign/record authority.
func _volatile_tail_active()->bool:
	return _bolts.any(func(b):return b.threat_source!=null and b.threat_source.kind==ThreatSource.Kind.VOLATILE_DEATH)

func _launch_volatile_burst(record:Dictionary)->void:
	if not run.is_alive():return
	var pattern=load("res://combat/strategy/volatile_death.gd")
	for direction:Vector2 in pattern.directions():
		var bolt:=HostileBolt.new(record.origin,direction*BOLT_SPEED,BOLT_RADIUS,true)
		bolt.linked_at=record.commit_at
		bolt.threat_source=ThreatSource.new(ThreatSource.Kind.VOLATILE_DEATH,record.source,record.serial,record.origin,record.commit_at)
		_append_bolt(bolt)

func _launch_owned_terminal_bolt(origin: Vector2, direction: Vector2) -> void:
	var bolt := HostileBolt.new(origin, direction * BOLT_SPEED, BOLT_RADIUS, true)
	bolt.threat_source = _terminal.emitting_bolt_source
	_append_bolt(bolt)


func _launch_terminal_bolt(origin: Vector2, direction: Vector2) -> void:
	_append_bolt(HostileBolt.new(origin, direction * BOLT_SPEED, BOLT_RADIUS, true))


func _launch_linked(_id: StringName, at: Vector2, time: float) -> void:
	var bolt := HostileBolt.new(at, Vector2.DOWN * BOLT_SPEED, BOLT_RADIUS, true)
	bolt.linked_at = time
	bolt.threat_source = _waves.emitting_linked_source
	_append_bolt(bolt)


## Receipt candidate emitted only after actual hostile bolts enter the
## live contact stream; no warning, timer, or enemy-death credit.
signal equipment_demonstration_committed(module:StringName,source:ThreatSource,index:int,bolts:Array)
signal equipment_demonstration_split_completed(source:ThreatSource,parent_serial:int,children:Array)
signal equipment_demonstration_beam_started(beam:DemoBeam)
signal equipment_demonstration_beam_completed(beam:DemoBeam)
signal equipment_demonstration_secondary_started(value:DemoSecondary)
signal equipment_demonstration_secondary_witnessed(value:DemoSecondary)
signal equipment_demonstration_pod_started(pod:Dictionary)
signal equipment_demonstration_pod_fired(pod:Dictionary,bolts:Array)
signal equipment_demonstration_intercepted(source:ThreatSource,index:int,removed:Array)
signal equipment_demonstration_rail_pierced(bolt:HostileBolt,target_serial:int,before:int,after:int)

func _launch_demonstration(at:Vector2,module:StringName,index:int)->void:
	var source:=_threats.emitting_source
	if not run.is_alive() or source==null or source.kind!=ThreatSource.Kind.ENEMY_MUZZLE or not source.launch_anchor.is_equal_approx(at):return
	if _waves==null or not _waves.live_enemies.any(func(actor):return actor.serial==source.instance_serial and actor.spawn.id==source.authored_id and actor.spawn.demonstration_module==module and actor.demonstration_index==index and absf(actor.next_attack_at-source.committed_at)<=1.0/60.0+RunState.TIME_EPSILON and absf(run.elapsed_time-source.committed_at)<=RunState.TIME_EPSILON and actor.visibility>=1.0 and actor.position.is_equal_approx(at-Vector2(0,actor.radius))):return
	if module==EquipmentDemo.INTERCEPT:
		var before:Array=_cannon.pulses.duplicate()
		var removed:Array=[]
		for i in EquipmentDemo.INTERCEPT_LIMIT:
			var nearest:ProjectileStream.Shot
			var best:=INF
			for shot in _cannon.pulses:
				var distance:=shot.position.distance_squared_to(at)
				if distance<best and EquipmentDemo.in_intercept(at,shot.position):nearest=shot;best=distance
			if nearest==null:break
			_cannon.pulses.erase(nearest);removed.append(nearest)
		_demo_intercept_origin=at;_demo_intercept_until=run.elapsed_time+.18
		_waves.observe_equipment_intercept(source,index,before,removed,_cannon.pulses)
		equipment_demonstration_intercepted.emit(source,index,removed)
		return
	if module==EquipmentDemo.RELAY:
		var pod:={"source":source,"position":at+Vector2.DOWN*EquipmentDemo.POD_ANCHOR,"due":source.committed_at+EquipmentDemo.POD_DELAY,"serial":_next_bolt_serial}
		pod.make_read_only();_next_bolt_serial+=1;_demo_pods.append(pod)
		_waves.observe_equipment_pod_start(pod,_demo_pods)
		equipment_demonstration_pod_started.emit(pod)
		return
	if module in [EquipmentDemo.ANCHOR,EquipmentDemo.SWEEP]:
		var demo:=DemoSecondary.new(module,source,_next_bolt_serial)
		_next_bolt_serial+=1;_demo_secondaries.append(demo)
		_waves.observe_equipment_secondary_start(demo,_demo_secondaries)
		equipment_demonstration_secondary_started.emit(demo)
		return
	if module==EquipmentDemo.THREADBEAM:
		var beam:=DemoBeam.new(source,_next_bolt_serial)
		_next_bolt_serial+=1;_demo_beams.append(beam)
		_waves.observe_equipment_beam_start(beam,_demo_beams)
		equipment_demonstration_beam_started.emit(beam)
		return
	var actual:Array[HostileBolt]=[]
	for ray in EquipmentDemo.shots(module,index):
		var origin:Vector2=at+ray.offset
		var radius:float=ray.get("radius",BOLT_RADIUS)
		var effect:StringName=ray.get("effect",&"")
		if effect==&"followup" and not (_demo_mark_serial==source.instance_serial and run.elapsed_time<_demo_mark_until):radius=BOLT_RADIUS
		var bolt:=HostileBolt.new(origin,ray.velocity,radius,bool(ray.get("shieldable",true)))
		bolt.demonstration_effect=effect
		bolt.demonstration_split_remaining=float(ray.get("split",-1.0))
		bolt.linked_at=source.committed_at
		bolt.threat_source=source.at_muzzle(origin)
		_append_bolt(bolt)
		actual.append(bolt)
	if module==EquipmentDemo.FLARE and actual.size()==1:_waves.observe_equipment_flare_launch(actual[0],_bolts)
	if not actual.is_empty() and module not in [EquipmentDemo.FLARE,EquipmentDemo.RAIL]:
		_waves.observe_equipment_demo(module,source,index,actual,_bolts)
		equipment_demonstration_committed.emit(module,source,index,actual)

## Experimental Lab-only Bullet Hell longitudinal projectile density.
## Original ray, muzzle, release time and collision behavior stay intact.
## The second, slower ray travels on the same readable path, and uses
## exactly the original physical source. No ability, demo, curve, rail,
## unblockable projectile or boss attack is modified.
func _append_ordinary_muzzle_bolt(bolt:HostileBolt)->void:
	_append_bolt(bolt)
	if _lab_pressure_revision!=0 or _private_lab_mode_label!="Bullet Hell ×2" or not is_private_lab() or not _full_bullet_lab:return
	if bolt.threat_source==null or bolt.threat_source.kind!=ThreatSource.Kind.ENEMY_MUZZLE or not bolt.threat_source.is_valid() or not bolt.shieldable:return
	var companion:=HostileBolt.new(bolt.position,bolt.velocity*.65,bolt.radius,bolt.shieldable)
	companion.threat_source=bolt.threat_source.at_muzzle(bolt.position)
	companion.linked_at=bolt.linked_at
	_append_bolt(companion)


func _launch_lane(at: Vector2, half_spread := 9.0) -> void:
	if run.is_alive():
		for offset: float in [-half_spread, half_spread]:
			var origin := at + Vector2(offset, 0.0)
			var bolt := HostileBolt.new(origin, Vector2.DOWN * BOLT_SPEED, BOLT_RADIUS, true)
			if _threats.emitting_source != null:
				bolt.threat_source = _threats.emitting_source.at_muzzle(origin)
			_append_ordinary_muzzle_bolt(bolt)


func _launch_picket(at:Vector2,direction:Vector2)->void:
	if not run.is_alive():return
	var pattern:=preload("res://combat/strategy/picket_pattern.gd")
	var bolt:=HostileBolt.new(at,direction*pattern.SPEED,pattern.RADIUS,true)
	bolt.threat_source=_threats.emitting_source
	_append_ordinary_muzzle_bolt(bolt)


func _launch_dreadnought(at:Vector2,direction:Vector2)->void:
	if not run.is_alive():return
	var pattern:=preload("res://combat/strategy/dreadnought_pattern.gd")
	var bolt:=HostileBolt.new(at,direction*pattern.SPEED,pattern.RADIUS,true)
	bolt.threat_source=_threats.emitting_source
	_append_ordinary_muzzle_bolt(bolt)


func _launch_ghostwing(at:Vector2)->void:
	if not run.is_alive():return
	var pattern:=preload("res://combat/strategy/ghostwing_pattern.gd")
	for ray in pattern.directions():
		var bolt:=HostileBolt.new(at,ray*pattern.SPEED,pattern.RADIUS,true)
		bolt.threat_source=_threats.emitting_source
		_append_ordinary_muzzle_bolt(bolt)


func _launch_heavy(at: Vector2) -> void:
	if run.is_alive():
		var bolt := HostileBolt.new(at, Vector2.DOWN * HEAVY_SPEED, EnemyThreats.HEAVY_RADIUS, false)
		bolt.threat_source = _threats.emitting_source
		_append_bolt(bolt)


func _advance_demo_beams(delta:float,ship_position:Vector2,sector_cleared:bool)->void:
	for index in range(_demo_beams.size()-1,-1,-1):
		var beam:=_demo_beams[index]
		if not run.is_alive():_demo_beams.remove_at(index);continue
		var travel:=minf(delta,maxf(0.0,run.elapsed_time-beam.source.committed_at))
		if travel<=RunState.TIME_EPSILON:continue
		var start_fraction:=1.0-travel/delta
		var old:=_previous_ship_position.lerp(ship_position,start_fraction)
		var event:=beam.advance(travel,old,ship_position)
		if event.fraction>=0.0:
			_ship_contact(RunState.ContactSource.BOLT,beam.serial,StringName("beam:%d"%beam.serial),&"Threadbeam",sector_cleared,clampf(start_fraction+event.fraction*travel/delta,0.0,1.0))
		if event.finished:
			if _waves!=null:_waves.observe_equipment_beam_completion(beam,_demo_beams)
			_demo_beams.remove_at(index)
			equipment_demonstration_beam_completed.emit(beam)

func _advance_demo_secondaries(delta:float,ship_position:Vector2,sector_cleared:bool)->void:
	for index in range(_demo_secondaries.size()-1,-1,-1):
		var demo:=_demo_secondaries[index]
		if not run.is_alive():_demo_secondaries.remove_at(index);continue
		var travel:=minf(delta,maxf(0.0,run.elapsed_time-demo.source.committed_at))
		if travel<=RunState.TIME_EPSILON:continue
		var start_fraction:=1.0-travel/delta
		var old:=_previous_ship_position.lerp(ship_position,start_fraction)
		var event:=demo.advance(travel,old,ship_position,run.elapsed_time)
		if event.proof:
			if _waves!=null:_waves.observe_equipment_secondary_witness(demo,_demo_secondaries)
			equipment_demonstration_secondary_witnessed.emit(demo)
		if event.fraction>=0.0:
			_ship_contact(RunState.ContactSource.BOLT,demo.serial,StringName("secondary:%d"%demo.serial),&"Enemy secondary",sector_cleared,clampf(start_fraction+event.fraction*travel/delta,0.0,1.0))
		if event.finished:_demo_secondaries.remove_at(index)

func _advance_demo_pods()->void:
	for index in range(_demo_pods.size()-1,-1,-1):
		var pod:=_demo_pods[index]
		if not run.is_alive():_demo_pods.remove_at(index);continue
		if run.elapsed_time+RunState.TIME_EPSILON<pod.due:continue
		var rays:Array[HostileBolt]=[]
		var parent_source:ThreatSource=pod.source
		for velocity in EquipmentDemo.pod_rays():
			var bolt:=HostileBolt.new(pod.position,velocity,BOLT_RADIUS,true)
			bolt.linked_at=run.elapsed_time
			bolt.threat_source=ThreatSource.new(ThreatSource.Kind.POD_MUZZLE,parent_source.authored_id,parent_source.instance_serial,pod.position,run.elapsed_time)
			_append_bolt(bolt);rays.append(bolt)
		if _waves!=null:_waves.observe_equipment_pod_fired(pod,rays,_bolts)
		_demo_pods.remove_at(index)
		equipment_demonstration_pod_fired.emit(pod,rays)

func _advance_bolts(delta: float, bounds: Rect2, ship_position: Vector2, sector_cleared := false) -> void:
	_advance_demo_pods()
	if run.elapsed_time>=_demo_mark_until:_demo_mark_serial=-1
	_advance_demo_secondaries(delta,ship_position,sector_cleared)
	_advance_demo_beams(delta,ship_position,sector_cleared)
	for index in range(_bolts.size() - 1, -1, -1):
		var bolt := _bolts[index]
		var travel := minf(delta, maxf(0.0, run.elapsed_time - bolt.linked_at)) if bolt.linked_at >= 0.0 else delta
		if travel == 0.0 or (bolt.curve != null and bolt.linked_at >= 0.0 and travel <= RunState.TIME_EPSILON):
			continue
		var start_fraction := 1.0 - travel / delta if bolt.linked_at >= 0.0 else 0.0
		if bolt.demonstration_effect==&"rack":bolt.velocity=EquipmentDemo.rack_velocity(bolt.position,bolt.velocity,ship_position,bolt.age,travel)
		var split_now:=false
		if bolt.demonstration_split_remaining>=0.0:
			var remaining_time:=bolt.demonstration_split_remaining/bolt.velocity.length()
			if remaining_time<=travel+RunState.TIME_EPSILON:
				travel=minf(travel,remaining_time);split_now=true
		var next_position := bolt.position + bolt.velocity * travel
		if bolt.curve != null:
			travel = minf(travel, GravityCurve.DURATION - bolt.age)
			next_position = bolt.curve.position_at(bolt.age + travel)
		if bolt.demonstration_effect==&"rail" and bolt.demonstration_pierced_serial<0 and _waves!=null:
			var stopped:=false
			for enemy in _waves.live_enemies.duplicate():
				if enemy.spawn.demo_rail_panel_for!=bolt.threat_source.authored_id:continue
				var radius:float=enemy.radius+bolt.radius
				var hit:=0.0 if bolt.position.distance_to(enemy.position)<=radius else Geometry2D.segment_intersects_circle(bolt.position,next_position,enemy.position,radius)
				if hit<0.0:continue
				var before:int=enemy.health
				_waves.damage_rail_panel(enemy,bolt.threat_source,MISSILE_DAMAGE)
				if enemy.health<before:
					bolt.demonstration_pierced_serial=enemy.serial
					_waves.observe_equipment_rail(bolt,enemy,before,_bolts)
					equipment_demonstration_rail_pierced.emit(bolt,enemy.serial,before,enemy.health)
				else:stopped=true
				break
			if stopped:_bolts.remove_at(index);continue
		var from := bolt.position - _previous_ship_position.lerp(ship_position, start_fraction)
		var ship_end := _previous_ship_position.lerp(ship_position, clampf(start_fraction + travel / delta, 0.0, 1.0))
		var to := next_position - ship_end
		var hit_radius := Vanguard.CONTACT_RADIUS + bolt.radius
		var closest := Geometry2D.get_closest_point_to_segment(Vector2.ZERO, from, to)
		if closest.length_squared() <= hit_radius * hit_radius:
			_bolts.remove_at(index)
			if bolt.demonstration_effect==&"mark":
				_demo_mark_serial=bolt.threat_source.instance_serial
				_demo_mark_until=run.elapsed_time+EquipmentDemo.DART_MARK_SECONDS
				continue
			if bolt.demonstration_effect==&"followup" and _demo_mark_serial==bolt.threat_source.instance_serial:
				_demo_mark_until=-1.0;_demo_mark_serial=-1
			var cause := &"Curved shot" if bolt.curve != null else (&"Incoming shot" if bolt.shieldable else &"Unblockable shot")
			var fraction := _ship_contact_fraction(from, to, hit_radius)
			if fraction >= 0.0:
				fraction = clampf(start_fraction + fraction * travel / delta, 0.0, 1.0)
			_ship_contact(RunState.ContactSource.BOLT, bolt.serial, StringName("bolt:%d" % bolt.serial), cause, sector_cleared, fraction)
			if not run.is_alive():
				break
		elif not bounds.has_point(next_position) or (bolt.curve != null and bolt.age + travel + RunState.TIME_EPSILON >= GravityCurve.DURATION):
			_bolts.remove_at(index)
		elif split_now:
			_bolts.remove_at(index)
			var children:Array[HostileBolt]=[]
			var parent_source:=bolt.threat_source
			for velocity in EquipmentDemo.split_velocities(bolt.velocity):
				var child:=HostileBolt.new(next_position,velocity,bolt.radius,bolt.shieldable)
				child.linked_at=run.elapsed_time
				child.threat_source=ThreatSource.new(ThreatSource.Kind.PROJECTILE_SPLIT,parent_source.authored_id,parent_source.instance_serial,next_position,run.elapsed_time)
				_append_bolt(child);children.append(child)
			if _waves!=null:_waves.observe_equipment_flare_split(bolt,children,_bolts)
			equipment_demonstration_split_completed.emit(parent_source,bolt.serial,children)
		else:
			if bolt.demonstration_split_remaining>=0.0:bolt.demonstration_split_remaining-=bolt.velocity.length()*travel
			bolt.position = next_position
			bolt.age += travel


func _ship_contact_fraction(from: Vector2, to: Vector2, radius: float) -> float:
	if from.length_squared() <= radius * radius:
		return 0.0
	return Geometry2D.segment_intersects_circle(from, to, Vector2.ZERO, radius)


func _manifest_safe_boundary() -> bool:
	return _bolts.is_empty() and _demo_beams.is_empty() and _demo_secondaries.is_empty() and _demo_pods.is_empty()


func _rc2_source_wave(index:int)->int:
	return index if _private_rc2_manifest.is_empty() or _rc2_integrated_recovery else int(_private_rc2_manifest.wave_map.get(index,-1))

func private_rc2_manifest()->Dictionary:
	return _private_rc2_manifest

func full_bullet_manifest()->Dictionary:return _full_bullet_manifest


func is_private_lab() -> bool:
	return preload("res://rc/private_scope.gd").lab_store(_core_record_probe_store)


func private_core_ui() -> bool:
	return preload("res://rc/private_scope.gd").valid() and (core_control_hud_fixture or _normal_campaign != null or _expert_foundation != null or is_core_practice())


func _show_wave(index: int, total: int) -> void:
	if not fixture_hazards and _waves.budget == null:
		_bolts.assign(_bolts.filter(func(bolt: HostileBolt) -> bool: return bolt.linked_at >= 0.0))
	if private_core_ui():
		if _waves.terminal_scene() != null:
			$Warning.play()
			_wave_label.text = "Boss approaching"
		elif index < total: _wave_label.text = ""
		else: _wave_label.text = "Sector cleared"
		return
	if _waves.terminal_scene() != null:
		$Warning.play()
		_wave_label.text = "Wave %d / %d   Warning: %s inbound" % [index + 1, total, String(encounter.waves[index].id).trim_prefix("p%02d_" % index).capitalize()]
	elif fixture_results and encounter.id == &"final_armada" and index == total:
		$Warning.play()
		_wave_label.text = "Warning: flagship inbound"
	elif index < total and (sector_id in [SectorCatalog.HORIZON.id, SectorCatalog.ARMADA.id] or encounter.id == &"final_armada"):
		_wave_label.text = "Wave %d / %d   %s" % [index + 1, total, String(encounter.waves[index].id).capitalize()]
	elif index < total:
		_wave_label.text = "Wave %d / %d" % [index + 1, total]
	else:
		_wave_label.text = "Fixture cleared" if fixture_hazards else "Sector cleared"


func _settle_tier_progression() -> void:
	if _utility.settle(run):
		_utility_pulse_until = run.elapsed_time + .42
		_show_loadout()


const CoreStatusStrip := preload("res://ui/core_status_strip.gd")
var _core_status: CoreStatusStrip

func _compact_status() -> bool:
	# Current Lab modes and admitted campaigns share the player HUD.
	# Explicit historical weapon diagnostics retain their detailed readout.
	var current_route: bool = not _private_lab_mode_label.is_empty() or not _full_bullet_manifest.is_empty() or (_expert_foundation!=null and _expert_foundation.has_method("is_rc2_candidate") and _expert_foundation.is_rc2_candidate())
	return (private_core_ui() or core_control_hud_fixture) and (current_route or not (_expert_foundation != null and _expert_foundation.armed_diagnostic()))

func _show_loadout() -> void:
	_fittings.fit_core(_launch_style,_visual_gear,run.primary_tier,_launch_choices)
	if _cannon.module_id == "crossline_cannon":
		_fittings.set_crossline_side(_cannon.next_side)
	if _core_bindings != null:
		_core_peak = maxi(_core_peak, run.primary_tier)
		if _compact_status():
			if _core_status == null:
				_core_status = CoreStatusStrip.new()
				_core_status.name = "CoreStatusStrip"
				_core_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
				var column := _loadout_label.get_parent()
				column.add_child(_core_status)
				column.move_child(_core_status, _loadout_label.get_index())
			var settings: Dictionary = get_node("/root/LocalProfile").profile.settings
			_core_status.show()
			_core_status.apply_scale(settings.get("UI scale",100))
			_core_status.configure(run.primary_tier, run.primary_tier_cap, run.missile_charges, run.missile_capacity, run.passive_shields, run.passive_shield_cap, settings.get("High contrast", false))
			var critical := run.primary_tier == 1 and run.passive_shields == 0 and run.is_alive()
			_loadout_label.text = "Critical · next hit ends sortie" if critical else ""
			_loadout_label.visible = critical
			_recovery_label.visible = not run.pending_unlocks.is_empty()
			_recovery_label.text = ("Practice recoveries: %d" if is_private_lab() and preload("res://rc/private_scope.gd").cyclic_active() else "Recovery pending: %d") % run.pending_unlocks.size()
			return
		_loadout_label.show()
		if _core_status != null: _core_status.hide()
		var shield := "Shield %d / %d" % [run.passive_shields, run.passive_shield_cap]
		if run.passive_shield_cap > 0:
			shield += "  " + "●".repeat(run.passive_shields) + "○".repeat(run.passive_shield_cap - run.passive_shields)
		_loadout_label.text = "Tier %d / %d · Secondary %d / %d\n%s" % [
			run.primary_tier, run.primary_tier_cap, run.missile_charges, run.missile_capacity, shield]
		if run.primary_tier == 1 and run.passive_shields == 0 and run.is_alive():
			_loadout_label.text += "\nCritical · next unshielded hit ends the sortie"
	else:
		var shield := "Shield %d / %d" % [run.passive_shields, run.passive_shield_cap] if run.passive_shield_cap > 0 else "Shield off"
		_loadout_label.text = "%s sortie tier %d / %d    %s %d / %d\n%s    Score %d" % [
			"Pulse" if _cannon.module_id == "pulse_cannon" else _cannon.module_id.capitalize(),
			run.primary_tier, run.primary_tier_cap,
			"Missiles" if _secondary == "missile_burst" else _secondary.capitalize(),
			run.missile_charges, run.missile_capacity, shield, run.score,
		]
	if _range.utility_pickup_candidate != null:
		var candidate := _utility.snapshot()
		_loadout_label.text += "\n%s · R%d · Path %s%s" % [
			_utility.label(), candidate.rank, candidate.path,
			" · slower while firing" if candidate.id == UtilityProgression.ENGINE and candidate.path == "B" and candidate.rank >= 3 else ""]
		if candidate.id == UtilityProgression.FLUX:
			_loadout_label.text += " · new weapon pickup fall %d px/s" % int(_utility.fall_speed(RunState.Pickup.WEAPON, WeaponRange.PICKUP_SPEED))
		elif candidate.id == UtilityProgression.SUPPLY:
			_loadout_label.text += " · new ammo pickups %d px/s" % int(_utility.fall_speed(RunState.Pickup.MISSILE, WeaponRange.PICKUP_SPEED))
	if _cannon.deep_profile_enabled:
		_loadout_label.text += "\n" + _cannon.feature_label(run.primary_tier)
	elif _threadbeam_profile_enabled and run.primary_tier > 3:
		_loadout_label.text += "\n" + String((ExtendedThreadbeam.rank(run.primary_tier) if _extended_threadbeam_enabled and ExtendedThreadbeam.supported(run.primary_tier) else (ExpertThreadbeam.rank(run.primary_tier) if _expert_threadbeam_enabled else ThreadbeamProfile.rank(run.primary_tier))).get("label", "Precision comparison"))
	_recovery_label.visible = not run.pending_unlocks.is_empty()
	_recovery_label.text = "Pending recovery\n" + "\n".join(run.pending_unlocks.values())


var _contact_kind := &""
var _contact_position := Vector2.ZERO
var _contact_until := 0.0
var _pickup_until := 0.0
var _last_loss := ""
var _clear_hint := {}


func _core_contact_feedback(event: Dictionary) -> void:
	if run.passive_shield_cap == 0 and _core_bindings == null:
		return
	if _core_bindings != null:
		_core_absorbed += int(event.absorbed)
		_core_tier_hits += int(event.after < event.before)
		if event.fatal:
			_core_end_cause = String(event.cause)
	if _core_sfx!=null:
		_core_sfx.play(&"shield" if event.absorbed else (&"fatal" if event.fatal else &"rank_loss"),run.elapsed_time)
	_contact_position = _ship.position
	_contact_kind = &"Absorbed" if event.absorbed else &"Core contact"
	_contact_until = run.elapsed_time + 0.9
	var cause:String=String(event.cause)
	if is_core_practice() and preload("res://rc/private_scope.gd").cyclic_active() and cause=="Incoming shot":cause="Shot"
	%ContactFact.text = "%s · %s" % [cause, "Shield spent" if event.absorbed else
		("Ship destroyed" if event.fatal else "Tier %d → %d" % [event.before, event.after])]
	%ContactFact.visible = not event.fatal


func _pickup_feedback(kind: int, before: Dictionary, after: Dictionary) -> void:
	if _core_sfx!=null and (after.primary>before.primary or after.shield>before.shield or after.missiles>before.missiles or (kind==RunState.Pickup.SCORE and after.score>before.score)):
		_core_sfx.play(&"pickup",run.elapsed_time)
	match kind:
		RunState.Pickup.WEAPON:
			if _core_bindings != null:
				%PickupFact.text = "Primary +1 · Tier %d" % after.primary if after.primary > before.primary else "Primary at max tier"
			else:
				%PickupFact.text = "Primary tier %d" % after.primary if after.primary > before.primary else "Tier max · +%d score" % (after.score - before.score)
		RunState.Pickup.SHIELD:
			%PickupFact.text = "Shield +1 · %d / %d" % [after.shield, run.passive_shield_cap]
		RunState.Pickup.MISSILE:
			%PickupFact.text = "Secondary +%d" % (after.missiles - before.missiles) if after.missiles > before.missiles else "Secondary already full"
		RunState.Pickup.SCORE:
			%PickupFact.text = "+%d score" % (after.score - before.score)
	_pickup_until = run.elapsed_time + 1.25
	%PickupFact.show()


func _update_clear_hint() -> void:
	_clear_hint = _waves.visible_clear_hint()
	if not _clear_hint.is_empty() and not field_rect.has_point(_clear_hint.position):
		_clear_hint.clear()
	%ClearFact.visible = not _clear_hint.is_empty() and run.is_alive()
	if not _clear_hint.is_empty():
		match _clear_hint.kind:
			&"carrier": %ClearFact.text = "Remaining: marked carrier"
			&"arming_mine": %ClearFact.text = "Remaining: disarm mine"
			&"active_mine": %ClearFact.text = "Remaining: avoid mine until it expires"


func _clear_feedback() -> void:
	_contact_kind = &""
	_contact_until = 0.0
	_pickup_until = 0.0
	_last_loss = ""
	_clear_hint.clear()
	%ContactFact.hide()
	%PickupFact.hide()
	%ClearFact.hide()


func apply_ui_scale() -> void:
	var percent: int = get_node("/root/LocalProfile").profile.settings.get("UI scale", 100)
	var hud := $Overlay/Hud as Control
	UIScale.apply(hud, percent, 22)
	if _core_status != null:
		_core_status.high_contrast = get_node("/root/LocalProfile").profile.settings.get("High contrast", false)
		_core_status.apply_scale(percent)
	var readout := $Overlay/Hud/Readout as Control
	readout.size.x = field_rect.size.x - 60
	if percent > 100:
		readout.size.x = field_rect.size.x - 48
	var recovery := %Recovery as Label
	recovery.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var recovery_parent: Control = readout if percent > 100 else hud
	if recovery.get_parent() != recovery_parent:
		recovery.reparent(recovery_parent)
	if percent == 100:
		recovery.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		recovery.offset_left = -212
		recovery.offset_right = -20
		recovery.offset_top = 116
		recovery.offset_bottom = 116
		recovery.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	else:
		recovery.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var panel := $Overlay/Hud/DefeatMenu/Center/Panel as Control
	panel.custom_minimum_size.x = minf(field_rect.size.x - 64, 480.0 * percent / 100.0)
	for label in [%ResultTitle, %FinalScore]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for control in readout.get_children():
		if control is Label:
			control.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if private_core_ui():
		readout.size.x = field_rect.size.x - maxf(180, 122 * percent / 100.0)
		readout.add_theme_constant_override("separation", 3)
		if recovery.get_parent() != readout: recovery.reparent(readout)
		recovery.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var content := get_node_or_null("%FinalScore").get_parent() as VBoxContainer
		var scroll := panel.get_node_or_null("PrivateResultScroll") as ScrollContainer
		if scroll == null and not _cyclic_result_layout():
			scroll = ScrollContainer.new()
			scroll.name = "PrivateResultScroll"
			scroll.follow_focus = true
			scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			panel.add_child(scroll)
			content.reparent(scroll)
			content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if scroll != null:
			scroll.custom_minimum_size = Vector2(0, minf(700, 360 * percent / 100.0))
		elif _cyclic_result_layout():
			content.add_theme_constant_override("separation", 8)
			panel.custom_minimum_size.x = field_rect.size.x - 56
			%ResultTitle.add_theme_font_size_override("font_size",roundi(27*percent/100.0))
		preload("res://rc/console_theme.gd").apply(panel, percent)
		CombatConsole.paint_local_theme(panel)
	if is_instance_valid(_terminal):
		_terminal.apply_ui_scale(percent)


func _apply_scenery(settings: Dictionary) -> void:
	var brightness: float = settings.get("Background Brightness", 100.0) / 100.0
	for node in _scenery_base:
		if is_instance_valid(node):
			var base: Color = _scenery_base[node]
			node.modulate = Color(base.r * brightness, base.g * brightness, base.b * brightness, base.a)


func _show_damage_feedback() -> void:
	var invulnerable := run.invulnerability_remaining > 0.0
	var settings: Dictionary = get_node("/root/LocalProfile").profile.settings
	var low: bool = settings.get("Gameplay Effects", "Standard") == "Low"
	var reduced_flash:bool = settings.get("Reduced flash", false)
	var reduced:bool = reduced_flash or low
	_fittings.set_reduced_effects(reduced)
	_port_plume.visible = not reduced
	_starboard_plume.visible = not reduced
	_apply_scenery(settings)
	_ship.modulate = INVULNERABLE_TINT if invulnerable and not reduced_flash else Color.WHITE
	var impact := maxf(0, run.invulnerability_remaining - (run._core_grace - 0.16))
	var offset_y := sin(impact * 70) * impact * 16 if not settings.get("Reduced shake", false) else 0.0
	# Move only the decorative backdrop. Aim, warnings and HUD use stable coordinates.
	_backdrop.position.y = offset_y
	# Background motion is decorative; its setting never changes hit feedback or cues.
	if _core_backdrop != null:
		# Base art fills the field; only the separate dim depth layer moves.
		_planet.position.y = 0.0
		_core_backdrop.compose(run.elapsed_time, settings)
	else:
		_planet.position.y = sin(run.elapsed_time * 0.3) * 2.0 if settings.get("Background Motion", true) else 0.0
	var salvage_visible := false
	if _terminal != null and _terminal.outcome == Terminal.Outcome.FIGHTING:
		var salvage := PackedStringArray()
		var intact := 0
		for part in _terminal.salvage_names():
			intact += int(_terminal.hp[part] > 0)
			salvage.append("%s %s" % [_terminal.part_name(part), "intact" if _terminal.hp[part] > 0 else "lost"])
		_salvage_status.tooltip_text = "Salvage: " + " / ".join(salvage)
		_salvage_status.text = ("Salvage %d/%d intact" % [intact, salvage.size()] if private_core_ui() else
			"Salvage   " + "   /   ".join(salvage))
		salvage_visible = not salvage.is_empty()
	_salvage_status.visible = salvage_visible
	_invulnerability_label.visible = invulnerable


func _play_module_cue(stream: AudioStream) -> void:
	_module_audio.stream = stream
	_module_audio.play()


func _show_defeat() -> void:
	_range.expire_capsules(&"fatal")
	if _waves.budget != null:
		_waves.budget.stop()
	if _manifest_tactics != null:
		_manifest_score = _manifest_tactics.finish(false)
	if not _lab_packet_spec.is_empty() and is_private_lab():
		_show_lab_packet_result(false)
		return
	if not _trial_snapshot.is_empty():
		_trial_finished = true
		_show_trial_result()
		return
	var attempt := _objective_status()
	_openings.clear()
	_objective_serial = -1
	_show_results()
	if not _last_loss.is_empty():
		_final_score.text += "\nFatal hit: " + _last_loss
	if not attempt.is_empty():
		_final_score.text += "\nAttempt: " + attempt + " • unbanked"


func _show_lab_packet_result(cleared:bool)->void:
	_trial_finished=true
	_show_results()
	%ResultTitle.text="Encounter cleared" if cleared else "Encounter lost"
	var row:Dictionary=_lab_packet_spec.row
	var chain:Array=_lab_packet_spec.get("chain_rows",[])
	var label:String=String(row.wave) if chain.is_empty() else "%s → %s (%d receipts)"%[row.wave,chain.back().wave,chain.size()]
	_final_score.text="%s · seed %d · %s\n%.1fs · Tier %d → %d · %d contacts · %d shields spent\n%s q · Practice only · No progress"%[label,_lab_packet_spec.number,row.variant,run.elapsed_time,_lab_packet_rank,run.primary_tier,run.core_unshielded_contacts,_core_absorbed,row.debit_q]
	%SaveRetry.hide();%NextSector.hide();%SectorSelect.hide();_recovery_label.hide()
	_retry_button.text="Repeat encounter"
	_retry_button.tooltip_text="Repeat the same seed, packet and fitting."
	# The shared Results layout measured the shorter Retry caption before
	# this isolated-encounter label was assigned. Reserve its real width.
	if _cyclic_result_layout():preload("res://rc/console_theme.gd").require_full_caption(_retry_button)
	_retry_button.show();%DefeatReturnButton.show();_retry_button.grab_focus()


func _show_trial_result() -> void:
	if not _core_thread_probe or not _trial_finished or _trial_saved:
		return
	_show_results()
	_trial_saved = true
	%ResultTitle.text = "Core comparison complete" if trial_won() else "Core comparison goal missed"
	_final_score.text = "Thread the Gap · v2 · unshielded contacts %d\nInternal comparison · not banked" % run.core_unshielded_contacts
	%SaveRetry.hide()
	%NextSector.hide()


func _show_results() -> void:
	_cannon.require_fresh_fire()
	%ContactFact.hide()
	%PickupFact.hide()
	%ClearFact.hide()
	get_node("/root/Access").require_fresh_confirm()
	_range.clear_mark()
	_reset_beam()
	_intercept_requested = false
	_ship.clear_mouse_target()
	_ship.set_physics_process(false)
	_ship.set_process_input(false)
	_final_score.text = _core_result_summary() if _core_bindings != null else "Score %d" % run.score
	if private_core_ui():
		_final_score.text = private_result_summary()
		if not run.is_alive():
			%ResultTitle.text = "Sortie lost"
			%ResultTitle.add_theme_color_override("font_color", Color("ffb3aa"))
		_private_result_actions()
	%SectorSelect.visible = not private_core_ui()
	_defeat_menu.show()
	if _cyclic_result_layout():
		_focus_visible_result_action()
	else:
		_retry_button.grab_focus()


func _cyclic_result_layout()->bool:
	return private_core_ui() and preload("res://rc/private_scope.gd").cyclic_active()


func _focus_visible_result_action()->void:
	for action:Button in [%SaveRetry, %NextSector, _retry_button, %DefeatReturnButton]:
		if action.is_visible_in_tree() and not action.disabled:
			action.grab_focus()
			return


func _current_result_progress()->bool:
	return preload("res://rc/private_scope.gd").integrated_identity(_core_record_probe_store) or (is_private_lab() and not _private_lab_mode_label.is_empty())


func _refresh_result_progress(content:VBoxContainer,percent:int)->void:
	if not _current_result_progress():return
	var view:=preload("res://rc/campaign_fit_view.gd")
	var owned:Array=[] if _core_record_probe_store==null else _core_record_probe_store.profile.owned_modules
	var normal:bool=not is_private_lab() and _normal_campaign!=null
	var remaining:Array=[]
	if normal:
		for id in view.RECOVERY_ROUTES.get(sector_id,[]):
			if id not in owned:remaining.append(id)
	var rewards:Array=_core_record_probe_snapshot.get("rewards",[]) if normal else []
	var stats:={"tier":run.primary_tier,"peak":_core_peak,"ammo":run.missile_charges,"ammo_cap":run.missile_capacity,"shield":run.passive_shields,"shield_cap":run.passive_shield_cap,"spent":_core_absorbed}
	preload("res://rc/results_progress.gd").render(content,stats,rewards,_core_campaign_owned,owned,remaining,normal,_victory_saved,is_private_lab(),percent,bool(get_node("/root/LocalProfile").profile.settings.get("High contrast",false)),maxi(220,roundi(178*percent/100.0)) if _cyclic_result_layout() else 0)


func _private_result_actions() -> void:
	var console := preload("res://rc/console_theme.gd")
	var percent: int = get_node("/root/LocalProfile").profile.settings.get("UI scale", 100)
	var actions := _retry_button.get_parent() as HFlowContainer
	var content := actions.get_parent()
	_refresh_result_progress(content,percent)
	if _cyclic_result_layout() and not actions.child_entered_tree.is_connected(_style_result_offer):
		actions.child_entered_tree.connect(_style_result_offer)
	var main := content.get_node_or_null("ResultsPrimaryAction") as VBoxContainer
	if main == null:
		main = VBoxContainer.new()
		main.name = "ResultsPrimaryAction"
		main.add_theme_constant_override("separation", 8)
		content.add_child(main)
		content.move_child(main, actions.get_index())
		var next_button := %NextSector as Button
		var save_button := %SaveRetry as Button
		next_button.reparent(main, false)
		save_button.reparent(main, false)
	var onward := %NextSector as Button
	var save := %SaveRetry as Button
	# A single full-width primary action at any UI size; secondary actions
	# and the mode offers stay in their original shared flow.
	onward.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save.text = "Retry save"
	save.tooltip_text = "Save this result without repeating the sortie."
	_retry_button.text = "Retry sortie"
	_retry_button.tooltip_text = "Start a new variation."
	%DefeatReturnButton.text = "Back to Test Lab" if is_private_lab() else "Back to Campaign"
	%DefeatReturnButton.tooltip_text = %DefeatReturnButton.text
	var retry_role := "primary" if not onward.visible and not save.visible else "secondary"
	console.action(_retry_button, percent, retry_role, "restart")
	CombatConsole.paint_action(_retry_button, retry_role)
	console.action(onward, percent, "primary", "forward")
	CombatConsole.paint_action(onward, "primary")
	console.action(save, percent, "primary")
	CombatConsole.paint_action(save, "primary")
	var return_role := "primary" if _cyclic_result_layout() and not onward.visible and not save.visible and not _retry_button.visible else "back"
	console.action(%DefeatReturnButton, percent, return_role, "back", _cyclic_result_layout())
	CombatConsole.paint_action(%DefeatReturnButton, return_role)
	if _cyclic_result_layout():
		# Result captions are navigation, not decorative labels. Their intrinsic
		# minimum width must drive the flow rather than adding an ellipsis.
		for button in [_retry_button,onward,save,%DefeatReturnButton]:
			console.require_full_caption(button)
		for child in actions.get_children():_style_result_offer(child)
	if save.visible and not save.has_focus(): save.grab_focus()
	elif onward.visible and not onward.has_focus(): onward.grab_focus()


func _style_result_offer(child:Node)->void:
	if not child is Button or child.name not in ["StartExpertBriefing","ExpertReplay","StartBulletHellBriefing","StartExpertBulletBriefing"]:return
	var button:=child as Button
	var captions:={"StartExpertBriefing":"Start Expert campaign","ExpertReplay":"Replay Expert sector","StartBulletHellBriefing":"Start Bullet Hell campaign","StartExpertBulletBriefing":"Start Expert Bullet Hell campaign"}
	button.text=captions[button.name]
	button.tooltip_text=button.text
	button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	preload("res://rc/console_theme.gd").action(button,int(get_node("/root/LocalProfile").profile.settings.get("UI scale",100)),"secondary","forward",true)
	preload("res://rc/console_theme.gd").require_full_caption(button)


func private_result_summary() -> String:
	var summary := "Time %.1fs · Tier %d at end (peak %d)\nUnshielded contacts %d · Shields spent %d" % [run.elapsed_time, run.primary_tier, _core_peak, run.core_unshielded_contacts, _core_absorbed]
	if _current_result_progress():summary="Time %.1fs · Unshielded contacts %d"%[run.elapsed_time,run.core_unshielded_contacts]
	if not _core_end_cause.is_empty(): summary += "\nShip lost: " + _core_end_cause
	return summary


func _core_result_summary() -> String:
	var summary := "Tier %d peak · %d at end\nShields spent %d · Tier losses %d" % [
		_core_peak, run.primary_tier, _core_absorbed, _core_tier_hits]
	if not _core_end_cause.is_empty():
		summary += "\nShip lost: " + _core_end_cause
	if is_core_cohesive_pilot():
		summary += "\nNew variation draws layout and loot again."
	elif core_attempt_seed_fixture:
		summary += "\nNew variation rerolls loot, not waves."
	return summary


func _draw() -> void:
	var visual: Dictionary = get_node("/root/LocalProfile").profile.settings
	if private_core_ui():
		visual = visual.duplicate()
		visual["Core threat sources"] = true
	if run.is_alive() and not _defeat_menu.visible:
		for anchor in _anchors:
			anchor.draw(self, run.elapsed_time, visual)
		for pod in _pods:
			var at := pod.position
			if visual.get("Core threat sources", false):
				SecondaryArt.pod(self,at,pod.direction,pod.cue_fraction(),
					visual.get("Reduced flash", false) or visual.get("Gameplay Effects", "Standard")=="Low",
					visual.get("High contrast", false))
			else:
				draw_circle(at, 8, Color("#283344"))
				draw_arc(at, 11, -PI / 2, TAU * pod.cue_fraction() - PI / 2, 32, Color("#ffd481"), 3, true)
				draw_line(at, at + pod.direction * 22, Color("#a5f1f1"), 3, true)
	if _waves != null and run.is_alive():
		if visual.get("Core threat sources", false):
			var pending_rail := _waves.precommit_rail_width()
			if pending_rail != null:
				pending_rail.draw_precommit_width(self, field_rect.end.y, visual)
			for parked in _waves.startup_projectors:
				if not _waves.world_projectors.any(func(active): return active.kind == parked.kind and active.muzzle == parked.muzzle):
					parked.draw(self, visual.get("High contrast", false))
			for projector in _waves.world_projectors:
				projector.draw(self, visual.get("High contrast", false))
		for activation in _waves.activations.values():
			if not activation.charging:
				continue
			for guide in activation.guides:
				guide.draw_warning(self, visual)
			var owner := _waves._member(activation.owner.id, run.elapsed_time)
			if owner == null:
				continue
			var target: Vector2
			if activation.rail != null:
				target = Vector2((activation.rail.left + activation.rail.right) / 2, 24)
				if visual.get("Core threat sources", false):
					var projector := _waves.rail_projector(activation.rail)
					if projector != null:
						target = projector.muzzle
						draw_dashed_line(owner.position, target, Color.WHITE if visual.get("High contrast", false) else Color("ffe3a0"), 2, 8)
			else:
				var escort := _waves._member(activation.owner.escort_id, run.elapsed_time)
				if escort == null:
					continue
				target = escort.position
			for center: Vector2 in [owner.position, target]:
				for side: int in [-1, 1]:
					draw_line(center + Vector2(26 * side, -14), center + Vector2(26 * side, 14), Color.WHEAT, 3)
					for y in [-10, 0, 10]:
						draw_line(center + Vector2(26 * side, y), center + Vector2(32 * side, y - 5), Color.WHEAT, 3)
		for fuse in _waves.volatile_fuses():
			var progress:=clampf(inverse_lerp(float(fuse.armed_at),float(fuse.commit_at),run.elapsed_time),0.0,1.0)
			var ink:=Color.WHITE if visual.get("High contrast",false) else (Color("ffd28b") if visual.get("Reduced flash",false) or visual.get("Gameplay Effects","Standard")=="Low" else Color("d98b6f").lerp(Color("fff0d6"),progress))
			# Physical detached cells retain the actual death anchor. The
			# steady bright charge is not a full-screen danger overlay.
			draw_texture_rect(VolatileIntent.volatile_cell_texture(),Rect2(fuse.origin-Vector2(22,16),Vector2(44,32)),false,ink)
		var rail := _waves.current_rail()
		if rail != null:
			rail.draw(self, field_rect.end.y, _waves.rail_active(rail), visual)
			if visual.get("Core threat sources", false):
				var projector := _waves.rail_projector(rail)
				if projector != null:
					projector.draw(self, visual.get("High contrast", false), Color("ff956f") if _waves.rail_active(rail) else Color("ffe399"))
			if sector_id == SectorCatalog.HORIZON.id and not visual.get("Core threat sources", false):
				draw_texture(preload("res://art/event_horizon/gap.svg"), Vector2(rail.escape_x - 30, 794))
	if _waves != null and run.is_alive():
		for cue in _waves.visible_curve_warnings():
			if visual.get("Core threat sources", false) and not cue.visual_source_owner.is_empty():
				var source := _waves._member(cue.visual_source_owner, run.elapsed_time)
				if source != null:
					draw_dashed_line(source.position, cue.position_at(0.0), Color.WHITE if visual.get("High contrast", false) else Color("ffe3a0"), 2, 8)
			cue.draw_warning(self, visual)
	if run.is_alive() and fixture_hazards and run.elapsed_time >= _next_burst_at - WARNING_SECONDS:
		var width: float = 2.0 * (BOLT_X_OFFSETS.back() + BOLT_RADIUS)
		var lane := Rect2(BURST_ORIGIN.x - width * 0.5, BURST_ORIGIN.y,
				width, field_rect.size.y - BURST_ORIGIN.y)
		draw_rect(lane, Color(BOLT_COLOR, 0.16))
		draw_rect(lane.grow(-1.0), BOLT_COLOR, false, 2.0)
	if run.is_alive() and fixture_hazards and not _heavy_launched and run.elapsed_time >= HEAVY_LAUNCH_TIME - HEAVY_WARNING_SECONDS:
		_threats.draw_heavy_warning(self, HEAVY_ORIGIN, field_rect.end.y, visual)
	var draw_threats := run.is_alive() and not fixture_hazards
	if draw_threats and not _waves.has_ambushes():
		_threats.draw(self, _waves.live_enemies, run.elapsed_time, field_rect.end.y, field_rect.position.x, field_rect.end.x, visual)
	if run.passive_shields > 0 and run.is_alive():
		var ink := Color.WHITE if visual.get("High contrast", false) else SHIELD_COLOR
		var ship_center := to_local(_ship.global_position)
		draw_arc(ship_center, Vanguard.CONTACT_RADIUS, 0, TAU, 28, ink, 2.0, true)
		for pip in run.passive_shields:
			var at := ship_center + Vector2(6.0 * pip - 3.0 * (run.passive_shields - 1), Vanguard.CONTACT_RADIUS + 5.0)
			draw_rect(Rect2(at - Vector2(2, 1), Vector2(4, 3)), ink)
	if visual.get("Core threat sources", false) and run.is_alive() and run.elapsed_time < _utility_pulse_until:
		var utility_effect := _utility.snapshot()
		if UtilityArt.LABELS.has(utility_effect.id):
			var point := to_local(_ship.global_position) + Vector2(0,-32)
			var ink := Color.WHITE if visual.get("High contrast", false) else Color("a6e7d8")
			UtilityArt.glyph(self,point,utility_effect.id,utility_effect.path,ink)
	_range.draw(self, visual)
	if draw_threats and _waves.has_ambushes():
		# Current concealed entrants already have an authored side cue and
		# reveal by actual hull opacity. A solid disk leaks hull size/location
		# and reads as an unrelated hazard; preserve only the legacy fog.
		if not visual.get("Core threat sources", false):
			_draw_ambush_fog()
		_threats.draw(self, _waves.live_enemies, run.elapsed_time, field_rect.end.y, field_rect.position.x, field_rect.end.x, visual)
		_draw_ambush_markers()
	var expert_lane:=_cannon.expert_crossline_preview(run.primary_tier)
	if (_cannon.own_motion_heading.is_valid() or not expert_lane.is_empty()) and run.is_alive() and not _defeat_menu.visible:
		var muzzle := global_transform.affine_inverse() * _muzzle.global_transform
		var axis := -muzzle.y.normalized().rotated(_cannon.next_motion_axis(run.primary_tier))
		var ink := Color.WHITE if visual.get("High contrast", false) else Color("8ee3ec")
		var lane_origin:=muzzle.origin if expert_lane.is_empty() else muzzle * Vector2(float(expert_lane.offset),0)
		draw_line(lane_origin + axis * 7.0, lane_origin + axis * (25.0 if expert_lane.is_empty() else 35.0), ink, 2.0, true)
	if _beam_visible:
		var ramp := 0.0 if _beam_expert_gap>0.0 else _beam_time / _beam_ramp_seconds
		if visual.get("Core threat sources", false):
			var reduced: bool = visual.get("Reduced flash", false) or visual.get("Gameplay Effects", "Standard") == "Low"
			ThreadbeamVisual.draw_ray(self,_beam_start,_beam_end,run.primary_tier,ramp,_beam_time>0.0,_beam_expert_gap>0.0,reduced,visual.get("High contrast", false))
		else:
			draw_line(_beam_start, _beam_end, Color("79c8ff"), 1.5 + ramp * 3, true)
			draw_circle(_beam_end, 2 + ramp * 4, Color("d6ffff"))
	if run.elapsed_time < _intercept_until:
		if visual.get("Core threat sources", false):
			SecondaryArt.intercept_pulse(self,_cone_origin,_cone_angle,_cone_reach,_cone_half_angle,
				visual.get("Reduced flash",false) or visual.get("Gameplay Effects","Standard")=="Low",
				visual.get("High contrast",false))
		else:
			var left := _cone_angle - _cone_half_angle
			var right := _cone_angle + _cone_half_angle
			draw_arc(_cone_origin, _cone_reach, left, right, 32, REFLECT_COLOR, 2, true)
			for angle: float in [left, right]:
				draw_line(_cone_origin, _cone_origin + Vector2.from_angle(angle) * _cone_reach, REFLECT_COLOR, 1, true)
	_cannon.draw(self, visual)
	var modern_secondary: bool = visual.get("Core threat sources", false)
	var low_secondary: bool = visual.get("Reduced flash", false) or visual.get("Gameplay Effects", "Standard")=="Low"
	var high_secondary: bool = visual.get("High contrast", false)
	for missile in _missiles:
		if modern_secondary and _secondary in ["missile_burst","warden_missile_rack","relay_pod"]:
			var delay := false
			if missile is SecondaryArt.Rack.ProfileShot:
				delay = SecondaryArt.rack_waiting(missile)
			SecondaryArt.missile(self,missile.position,missile.direction,_secondary=="warden_missile_rack",delay,low_secondary,high_secondary)
		elif modern_secondary and _secondary=="rail_capacitor":
			SecondaryArt.lance(self,missile.position,missile.direction,low_secondary,high_secondary)
		elif modern_secondary and _secondary=="signal_dart":
			SecondaryArt.dart(self,missile.position,missile.direction,low_secondary,high_secondary)
		else:
			draw_line(missile.position - missile.direction * 16.0, missile.position, MISSILE_COLOR, 4.0, true)
	for disc in _discs:
		if modern_secondary:
			var target := disc.route[mini(disc.next,disc.route.size()-1)]
			var direction := disc.position.direction_to(target)
			SecondaryArt.disc(self,disc.position,direction,SecondaryArt.disc_returning(disc.next),low_secondary,high_secondary)
		else:
			draw_arc(disc.position, 7.0, 0.0, TAU, 16, Color.GOLD, 3.0)
	if run.elapsed_time<_demo_intercept_until:
		var ink:=Color.WHITE if visual.get("High contrast",false) else Color("f5a66c")
		draw_arc(_demo_intercept_origin,EquipmentDemo.INTERCEPT_RANGE,PI/4,3*PI/4,32,ink,3.0,true)
	for pod in _demo_pods:
		var ink:=Color.WHITE if visual.get("High contrast",false) else Color("f5a66c")
		draw_arc(pod.position,11.0,0.0,TAU,24,ink,3.0,true)
		draw_line(pod.source.launch_anchor,pod.position,Color(ink,.3),1.5,true)
	if _demo_mark_serial>=0 and run.elapsed_time<_demo_mark_until:
		var ink:=Color.WHITE if visual.get("High contrast",false) else Color("f5a66c")
		draw_arc(_previous_ship_position,20.0,0.0,TAU,24,ink,2.0,true)
	for demo in _demo_secondaries:
		var ink:=Color.WHITE if visual.get("High contrast",false) else Color("f5a66c")
		if demo.module==EquipmentDemo.ANCHOR:
			if run.elapsed_time<demo.anchor.arms_at:draw_dashed_line(demo.anchor.a,demo.anchor.b,ink,3.0,9.0)
			else:draw_line(demo.anchor.a,demo.anchor.b,ink,4.0,true)
			for endpoint in [demo.anchor.a,demo.anchor.b]:draw_circle(endpoint,4.0,ink,true,-1,true)
		else:
			draw_arc(demo.position,7.0,0.0,TAU,24,ink,3.0,true)
	for beam in _demo_beams:
		var from:=beam.source.launch_anchor
		var to:=Vector2(from.x,field_rect.end.y)
		var strength:=beam.grip/EquipmentDemo.BEAM_RAMP
		var ink:=Color.WHITE if visual.get("High contrast",false) else Color("f5a66c")
		draw_line(from,to,Color(ink,.3),EquipmentDemo.BEAM_HALF_WIDTH*2,true)
		draw_line(from,to,ink,2.0+strength*4.0,true)
	for bolt in _bolts:
		if bolt.curve != null and visual.get("Core threat sources", false) and bolt.age <= 0.18:
			bolt.curve.draw_source(self, visual, true)
		if bolt.demonstration_effect==&"mark":
			draw_arc(bolt.position,7.0,0.0,TAU,16,Color.WHITE if visual.get("High contrast",false) else Color("f7c888"),2.0,true)
		elif bolt.shieldable:
			var ink := Color.WHITE if visual.get("High contrast",false) else BOLT_COLOR
			if visual.get("Core threat sources",false):
				# Hollow warm capsule, separated by silhouette from cool
				# friendly stream and from solid heavy-threat diamonds.
				# Use the actual radius, never a render-derived collision.
				var at: Vector2 = bolt.position
				var heading: Vector2 = bolt.velocity.normalized()
				if heading.is_zero_approx(): heading=Vector2.DOWN
				var side := heading.orthogonal()
				var r: float = bolt.radius
				var shell := PackedVector2Array([at+heading*r,at+(heading*.55+side*.78)*r,at+(-heading*.55+side*.78)*r,at-heading*r,at+(-heading*.55-side*.78)*r,at+(heading*.55-side*.78)*r])
				draw_colored_polygon(shell,Color("#1d1720") if visual.get("High contrast",false) else Color("#4b211c"))
				shell.append(shell[0])
				draw_polyline(shell,ink,1.4,true)
				draw_line(at-heading*r*.45,at+heading*r*.45,ink,1.1,true)
			else:
				draw_circle(bolt.position, bolt.radius, ink, true, -1.0, true)
		else:
			var edge := bolt.radius
			draw_colored_polygon(PackedVector2Array([
				bolt.position + Vector2.UP * edge, bolt.position + Vector2.RIGHT * edge,
				bolt.position + Vector2.DOWN * edge, bolt.position + Vector2.LEFT * edge,
			]), Color.WHITE if visual.get("High contrast",false) else EnemyThreats.HEAVY_COLOR)


	_draw_specials()
	if _waves != null and run.is_alive():
		_waves.belt.draw(self, run.elapsed_time, _waves.belt_member, _waves.belt_route, visual)
	if run.is_alive() and not _defeat_menu.visible:
		if run.elapsed_time < _contact_until:
			var at := _contact_position
			match _contact_kind:
				&"Life lost":
					draw_arc(at, 24, 0.25, 2.85, 16, Color.WHITE, 2)
					draw_arc(at, 24, 3.4, 6.0, 16, Color.WHITE, 2)
				&"Reflected":
					draw_polyline(PackedVector2Array([at + Vector2(-9, 5), at + Vector2(0, -6), at + Vector2(9, 5)]), Color.WHITE, 2)
				&"Absorbed":
					var low: bool = visual.get("Reduced flash",false) or visual.get("Gameplay Effects","Standard")=="Low"
					var time := clampf((_contact_until-run.elapsed_time)/.9,0.0,1.0)
					var radius := 16.0 if low else 16.0+12.0*(1.0-time)
					var ink := Color.WHITE if visual.get("High contrast",false) else Color("b0e8ed")
					draw_arc(at,radius,.16,2.95,18,ink,2,true)
					draw_arc(at,radius,3.33,6.12,18,ink,2,true)
				&"Core contact":
					for side in [-1.0,1.0]:
						draw_line(at+Vector2(side*13,-9),at+Vector2(side*18,-3),Color.WHITE,2,true)
						draw_line(at+Vector2(side*18,-3),at+Vector2(side*14,4),Color.WHITE,2,true)
		if not _clear_hint.is_empty():
			var at: Vector2 = _clear_hint.position
			var radius: float = _clear_hint.radius + 6
			draw_arc(at, radius, 0, TAU, 24, Color.WHITE, 2)


func _draw_specials() -> void:
	var visual: Dictionary = get_node("/root/LocalProfile").profile.settings
	var high: bool = visual.get("High contrast", false)
	var extra := 2.0 if visual.get("Warning outlines", false) else 0.0
	var mine_ink := Color.WHITE if high else Color.ORANGE
	var hazard_ink := Color.WHITE if high else Color.ORANGE_RED
	var broadside_ink := Color.WHITE if high else EnemyThreats.ROOK_COLOR
	var bottom := field_rect.end.y
	for enemy in _waves.live_enemies:
		var lead := enemy.next_attack_at - run.elapsed_time
		if enemy.definition.behavior==EnemyDefinition.Behavior.WELLWRIGHT:
			if enemy.spawn.firing_rate_multiplier==2:
				for cue in enemy.well_pending:
					var lens:=WaveDirector.Wellwright.lens(cue.center,enemy.radius,cue.index)
					draw_arc(lens,10,0,TAU,24,hazard_ink,2+extra,true)
					draw_line(lens,Vector2(lens.x,bottom),Color(hazard_ink,.45),2+extra,true)
			elif enemy.lane_locked and lead<=WaveDirector.Wellwright.WARNING:
				var lens:=WaveDirector.Wellwright.lens(enemy.lane_origin,enemy.radius,enemy.lane_index)
				draw_arc(lens,10,0,TAU,24,hazard_ink,2+extra,true)
				draw_line(lens,Vector2(lens.x,bottom),Color(hazard_ink,.45),2+extra,true)
			continue
		if enemy.spent or lead < 0 or lead > WaveDirector.SPECIAL_WARNING:
			continue
		var progress := clampf(1.0 - lead / WaveDirector.SPECIAL_WARNING, 0, 1)
		match enemy.definition.behavior:
			EnemyDefinition.Behavior.MENDER:
				draw_arc(enemy.position, enemy.radius + 5, 0, TAU, 32, Color.AQUAMARINE, 2)
				var escort := _waves.repair_target(enemy)
				if escort and progress > 0:
					draw_dashed_line(enemy.position, enemy.position.lerp(escort.position, progress), Color.AQUAMARINE, 3, 8)
			EnemyDefinition.Behavior.MINE_LAYER:
				var center := enemy.position + Vector2.DOWN * (enemy.radius + 22)
				draw_arc(center, 18, 0, TAU, 24, mine_ink, 2 + extra)
				draw_line(enemy.position, center, mine_ink, 2 + extra)
			EnemyDefinition.Behavior.BROADSIDE:
				if enemy.lane_locked:
					var origin := enemy.lane_origin
					var width := enemy.spawn.broadside_lanes[EnemyThreats.DirectCadence.pattern_index(enemy.lane_index,enemy.spawn.firing_rate_multiplier)].y
					draw_line(enemy.position, enemy.position.lerp(origin, 0.4 + 0.6 * progress), EnemyThreats.ROOK_COLOR, 6)
					draw_rect(Rect2(origin - Vector2(width/2, 0), Vector2(width, bottom-origin.y)), broadside_ink, false, 2 + extra)
	for mine in _waves.mines:
		if mine.field_pulse_index>=0:
			# Actual fitted lens, charged vertical field, no generic hazard label.
			draw_line(mine.origin,Vector2(mine.origin.x,bottom),Color(hazard_ink,.40),WaveDirector.Wellwright.WIDTH,true)
			draw_line(mine.origin,Vector2(mine.origin.x,bottom),hazard_ink,4+extra,true)
			draw_circle(mine.origin,5,hazard_ink)
			continue
		var half_width := mine.spawn.mine_width / 2
		for side: float in [-1, 1]:
			var edge := mine.origin + Vector2(side * half_width, 0)
			draw_line(edge, edge + Vector2(-side * 8, 0), mine_ink, 3 + extra)
			draw_line(edge, edge + Vector2(0, 12), mine_ink, 3 + extra)
			if mine.active:
				draw_dashed_line(edge, Vector2(edge.x, bottom), hazard_ink, 4 + extra, 9)
		if mine.active:
			draw_rect(Rect2(mine.origin - Vector2(half_width, 0), Vector2(half_width * 2, bottom-mine.origin.y)), Color(1, 0.3, 0.1, 0.24))
		else:
			draw_circle(mine.origin, 12, Color.DARK_ORANGE)
			var fraction := clampf((mine.active_at - run.elapsed_time) / mine.spawn.mine_fuse, 0, 1)
			draw_arc(mine.origin, 16, -PI/2, -PI/2 + TAU * fraction, 32, Color.WHITE, 2 + extra)


func _draw_ambush_fog() -> void:
	for enemy in _waves.live_enemies:
		if enemy.ambush != null and enemy.visibility < 1.0:
			draw_circle(enemy.position, maxf(enemy.radius, enemy.definition.sprite_size) + 8.0,
					Color(Color("432448"), 1.0 - enemy.visibility), true, -1.0, true)


func _draw_ambush_markers() -> void:
	for enemy in _waves.live_enemies:
		if enemy.ambush == null or enemy.visibility >= 1.0:
			continue
		var left := enemy.ambush.side == AmbushEvent.Side.LEFT
		AmbushEvent.draw_exit(self, enemy.position.y, left, field_rect)
