extends RefCounted

const EncounterCatalog = preload("res://combat/encounters/encounter_catalog.gd")
const CombatField := preload("res://combat/combat_field.gd")
const Encounter = preload("res://combat/encounters/combat_encounter.gd")
const Enemy = preload("res://combat/encounters/enemy_definition.gd")
const Route = preload("res://combat/encounters/flight_route.gd")
const CyclicFlight = preload("res://combat/strategy/cyclic_flight.gd")
const CyclicPressureProof = preload("res://combat/strategy/cyclic_pressure_proof.gd")
const Reward = preload("res://combat/encounters/encounter_reward.gd")
const Spawn = preload("res://combat/encounters/spawn_event.gd")
const Drop = preload("res://combat/encounters/timed_drop.gd")
const Clear = preload("res://combat/encounters/wave_clear.gd")
const RunState = preload("res://combat/run_state.gd")
const BeltThreats := preload("res://combat/encounters/belt_threats.gd")
const BudgetRun := preload("res://combat/pressure/budget_run.gd")
var budget: BudgetRun
var private_lab_terminal_only := false
var _rc2_base: Dictionary = {}
var _safe_boundary: Callable
var belt := BeltThreats.new()

const ThreatSource := preload("res://combat/threat_source.gd")
var emitting_linked_source: ThreatSource

signal linked_fired(id: StringName, at: Vector2, time: float)
signal linked_announced(id: StringName, time: float)

signal objective_fact(wave: StringName, source: StringName, event: StringName, serial: int, opening: int, attack: StringName)

signal special_warning(behavior: int)
signal enemy_entered(wave: int, actor: LiveEnemy)
signal enemy_defeated(serial: int)
signal authored_enemy_defeated(wave: int, source: StringName, position: Vector2)
signal authored_enemy_exited(wave: int, source: StringName, position: Vector2)
signal enemy_flight_repeated(wave: int, source: StringName, serial: int, cycle: int)
signal cyclic_pressure_unlocked(wave:int,serial:int,allowance:int,time:float)
signal authored_enemy_withdrew(wave:int,source:StringName,serial:int,position:Vector2)
signal authored_panel_removed(wave:int,source:StringName,serial:int)
signal authored_enemy_hit(wave: int, source: StringName, serial: int)
signal priority_defeated(wave: StringName, source: StringName, before_first_attack: bool)
signal pickup_spawned(kind: RunState.Pickup, position: Vector2)
var pickup_origin_context: Dictionary = {}
signal recovery_earned(unlock_id: StringName, display_name: String)
signal recovery_capsule_spawned(unlock_id: StringName, display_name: String, position: Vector2, proof: StringName)
var physical_equipment_recovery := false
signal wave_cleared(index: int)
signal wave_changed(index: int, total: int)

const WITHDRAW_SECONDS := 0.9
# Presentation-only notices may outlast the cleared wave; never targetable.
var withdrawal_notices: Array[Dictionary] = []
const WorldProjector := preload("res://combat/world_projector.gd")
var world_projectors: Array[WorldProjector] = []
var startup_projectors: Array[WorldProjector] = []
var _curve_projector_by_index: Dictionary = {}
var _rail_projector_by_resource: Dictionary = {}

var _field: Rect2
## Experimental candidate only. No ordinary campaign or Lab selector opts in
## until the recurring role and budget proofs have been qualified.
var _cyclic_flights := false
var _cyclic_periods:Dictionary={}
var cycle_pressure_allowance:=CyclicPressureProof.BASE

func certify_cyclic_lab_packet(store:Node)->Dictionary:
	if not preload("res://rc/private_scope.gd").lab_store(store) or _time!=0.0 or not live_enemies.is_empty() or _strategy_manifest.is_empty() or _lab_packet_index<0 or _lab_packet_index!=_lab_packet_end or not validation_errors.is_empty():
		return {"ok":false,"reason":"Exact isolated packet authority required"}
	var wave:=_encounter.waves[_lab_packet_index]
	var id:=wave.id
	var plan:=preload("res://combat/strategy/cyclic_source_plan.gd")
	if not plan.requires_recurring(wave,_catalog,core_sector_rewards.get(id,{})):
		return {"ok":true,"unchanged":true,"source_signature":_strategy_manifest.source_signature,"wave":id,"version":plan.VERSION}
	var result:Dictionary=plan.build(_strategy_manifest,id,core_sector_rewards.get(id,{}))
	if not result.ok:return result
	_cyclic_flights=true
	_cyclic_periods[id]=result.proof.periods.duplicate(true)
	return result

func certify_cyclic_lab_route(store:Node)->Dictionary:
	if not preload("res://rc/private_scope.gd").lab_store(store) or _time!=0.0 or not live_enemies.is_empty() or _strategy_manifest.is_empty() or _lab_packet_index>=0 or private_lab_terminal_only or not validation_errors.is_empty():
		return {"ok":false,"reason":"Exact isolated full Lab route authority required"}
	var result:Dictionary=preload("res://combat/strategy/cyclic_source_plan.gd").build_route(_strategy_manifest,core_sector_rewards)
	if not result.ok:return result
	var periods:={}
	for id in result.certified:periods[id]=result.certified[id].proof.periods.duplicate(true)
	_cyclic_flights=true
	_cyclic_periods=periods
	return result

# Banked candidate: authenticated newly installed actual campaign source.
# The scene may be a Retry, so old time/actors are reset by the existing
# restart transaction, not used as authority for the newly compiled source.
func admit_cyclic_campaign(store:Node,authority:RefCounted,scene:Node)->bool:
	if preload("res://rc/private_scope.gd").campaign_pressure(store)!=20 or authority==null or not is_instance_valid(scene) or not authority.authorizes_strategy(_strategy_manifest,scene) or not is_same(_strategy_manifest,scene.private_strategy_manifest()) or not validation_errors.is_empty() or _lab_packet_index>=0:return false
	var receipt:Dictionary=load("res://rc/rc7_cyclic_seed_bank.gd").admit(_strategy_manifest,core_sector_rewards)
	if receipt.is_empty():return false
	_cyclic_flights=true
	_cyclic_periods=receipt.periods
	return true

func enable_cyclic_flight_fixture(periods:Dictionary={}) -> bool:
	if _time != 0.0 or not live_enemies.is_empty():return false
	_cyclic_flights = true
	# Explicit harness-only schedule. Production/nonbanking admission will
	# bind a separately verified exact source certificate, not raw input.
	_cyclic_periods=periods.duplicate(true)
	return true


class LiveEnemy:
	var return_source_serial:=-1
	var convoy_source_serial:=-1
	var demonstration_index:=0
	var expert_defense_commits:=0
	var rook_cadence_index:=0
	var rail_panel_opened:=false
	var field_shield_hit_at:=-INF
	var commander_tell := false
	var command_first_at := -1.0
	var command_resume_at := -1.0
	var command_route: Route
	var command_junction_at := -1.0
	var command_protected_ids: Array[StringName] = []
	var class_plan: RefCounted
	var class_plan_selected := false
	var support_plan: RefCounted
	var support_plan_selected := false
	var volatile_selected := false
	var ambush: WaveDefinition.Ambush
	var visibility := 1.0
	var first_visible_at := -1.0
	var last_threat_at := -1.0
	var serial: int
	var spawn: Spawn
	var definition: Enemy
	var route: Route
	var admitted_route:Route
	var primary_sweep: Rect2
	var radius: float
	var health: int
	var max_health: int
	var required: bool
	var started_at: float
	var arrived_at: float
	var cycle_index := 0
	var cyclic := false
	var cycle_seconds:=0.0
	var first_cycle_completed_at:=-1.0
	var cycle_period_ticks:=0
	var return_duration:=0.0
	var return_started_at := -1.0
	var return_points := PackedVector2Array()
	func returning() -> bool:
		return return_started_at >= 0.0
	var previous_position: Vector2
	var position: Vector2
	var warned_attack_at := -INF
	var next_attack_at: float
	var spent := false
	var lane_index := 0
	var well_warning_index:=0
	var well_pending:Array[Dictionary]=[]
	var lane_locked := false
	var lane_origin := Vector2.ZERO
	var picket_direction := Vector2.DOWN
	var dive_contact := false
	var plate_normal := Vector2.ZERO
	var opening_index := -1
	var withdraw_at := -1.0
	var withdraw_from := Vector2.ZERO
	var withdraw_to := Vector2.ZERO

	func withdrawing() -> bool:
		return withdraw_at >= 0.0

	func snapshot_plate(age: float) -> void:
		var cycle := spawn.plate_hold_seconds + spawn.plate_recovery_seconds
		var elapsed := age + spawn.plate_phase_seconds
		opening_index = floori(elapsed / cycle)
		plate_normal = Vector2.ZERO
		if fposmod(elapsed, cycle) < spawn.plate_hold_seconds:
			plate_normal = spawn.plate_normals[opening_index % spawn.plate_normals.size()].normalized()

	var core_open_until := 0.0

	func _init(spawn_serial: int, event: Spawn, enemy: Enemy,
			flight: Route, carrier: bool, time: float) -> void:
		serial = spawn_serial
		spawn = event
		definition = enemy
		route = flight
		admitted_route = flight
		radius = enemy.radius
		health = enemy.health - spawn.starting_damage
		max_health = enemy.health
		required = carrier
		started_at = time
		arrived_at = time
		next_attack_at = time + event.attack_at_seconds
		position = flight.points[0]
		previous_position = position


class Mine:
	var field_pulse_index:=-1
	const RADIUS := 12.0
	var origin: Vector2
	var active_at: float
	var ends_at: float
	var spawn: Spawn
	var threat_source: ThreatSource
	var deploying_enemy_id: StringName
	var active := false

	func contact_fraction(from: Vector2, to: Vector2) -> float:
		if active or field_pulse_index>=0:
			return -1.0
		if from.distance_squared_to(origin) <= RADIUS * RADIUS:
			return 0.0
		return Geometry2D.segment_intersects_circle(from, to, origin, RADIUS)

var mines: Array[Mine] = []
const SPECIAL_WARNING := 0.6

class Sequence:
	var group: WaveDefinition.Group
	var index := 0
	var due: float
	var pending: LiveEnemy
	var resolving := false
	var repeat_period:=0.0
	var last_fire:=INF


var sequences: Array[Sequence] = []
var live_enemies: Array[LiveEnemy] = []
var _existing_class_plans: RefCounted
var _support_role_plans: RefCounted
var _volatile_deaths:RefCounted
var _commander_orders:RefCounted
var _strategy_manifest:Dictionary={}
var _return_reserve:RefCounted
var _equipment_demo_gates:Dictionary={}
var _equipment_demo_store:Node
var _terminal_demo_wave:=-1
var _equipment_lethal_actor:LiveEnemy
signal volatile_armed(record:Dictionary)
signal volatile_discharged(record:Dictionary)
var validation_errors := PackedStringArray()
var wave_index := 0
var _lab_packet_index:=-1
var _lab_packet_end:=-1
var lab_packet_finished:=false
var core_sector_rewards: Dictionary = {}
var physical_reward_plan: Dictionary = {}
var strict_physical_rewards := false


func sector_recovery(actor: StringName) -> Dictionary:
	if wave_index < 0 or wave_index >= _encounter.waves.size():return {}
	return core_sector_rewards.get(_encounter.waves[wave_index].id, {}).get(actor, {})


var _encounter: Encounter
var _catalog: EncounterCatalog
var _time := 0.0
var _wave_started_at := 0.0
var _next_serial := 0
var _next_spawn := 0
var _next_wave_drop := 0
var _next_drop := 0
var _spawns: Array[Spawn] = []
var _timed_drops: Array[Drop] = []
var _ambushes := {}
var pending_pairs: Dictionary[StringName, Array] = {}
var _committed_convoy_bays:Dictionary={}
signal convoy_deployed(source:StringName,serial:int,bay:Vector2,children:Array[StringName])
signal convoy_child_entered(source_serial:int,child_serial:int,child:StringName,origin:Vector2)
var _clear: Clear


const GravityCurve = preload("res://combat/encounters/gravity_curve.gd")
signal curve_launched(curve: GravityCurve)
var warning_curve: GravityCurve
var _pending_physical_curves:Dictionary={}
var _cycle_curves:Array[Dictionary]=[]
var _cycle_curve_tail_until:=-INF
var _cycle_rails:Array[WaveDefinition.Rail]=[]
var _cycle_rail_slots:Dictionary={}
var _next_curve := 0
signal controller_resolved(controller_id: StringName, attack_id: StringName, committed: bool, at: float)

class Activation:
	var owner: Spawn
	var rail: WaveDefinition.Rail
	var volley: WaveDefinition.CurveEvent
	var escort_at: float
	var start: float
	var boundary: float
	var charging := false
	var resolved := false
	var committed := false
	var disabled_by_hit := false
	var guides: Array[GravityCurve] = []
	var repeated_cycle:=0
	var source_serial:=-1
	var template_id:StringName
	var blocked:=false

var activations: Dictionary[StringName, Activation] = {}


func resolve_controllers() -> void:
	for activation: Activation in activations.values():
		if activation.resolved:
			continue
		var owner := activation.owner
		var actual_id:StringName=activation.rail.attack_id if activation.rail!=null else activation.volley.attack_id
		var present := not _due(_wave_started_at + owner.at_seconds) or _member(owner.id, _time) != null
		var repeating:=activation.repeated_cycle>0
		var plan_id:=activation.template_id if repeating else actual_id
		var repeat_owner:LiveEnemy
		if repeating:
			if not _due(activation.start):continue
			repeat_owner=_member(owner.id,_time)
			present=repeat_owner!=null and repeat_owner.serial==activation.source_serial and repeat_owner.cycle_index==activation.repeated_cycle and repeat_owner.visibility>=1.0 and _field.has_point(repeat_owner.position)
			if activation.blocked:present=false
		var escort: LiveEnemy
		if activation.volley != null:
			escort = _member(owner.escort_id, _time)
			# A later entrant can still arm the volley.
			if _due(activation.escort_at):
				present = present and escort != null
			if repeating:
				present=present and escort!=null and escort.visibility>=1.0 and _field.has_point(escort.position)
		# Once a recurring cue loses a real participant, cancel that
		# circuit. Never restart it late with a shortened warning.
		if repeating and not present and repeat_owner!=null and repeat_owner.serial==activation.source_serial and repeat_owner.cycle_index==activation.repeated_cycle:
			activation.blocked=true
			activation.charging=false
			activation.guides.clear()
			if not _due(activation.boundary):continue
		if present and not _due(activation.start):
			continue
		if present and not activation.charging:
			activation.charging = true
			if activation.volley != null:
				var mirrors: Array[bool] = [activation.volley.mirrored]
				mirrors.append_array(activation.volley.additional_mirrors)
				for mirrored in mirrors:
					var curve := GravityCurve.new(mirrored)
					curve.origin = escort.position
					if mirrored:
						curve.origin.x = GravityCurve.FIELD_WIDTH - curve.origin.x
					curve.controller_id = owner.id
					curve.attack_id = actual_id
					curve.emitter_id = owner.escort_id
					curve.bolt_index = activation.guides.size()
					curve.threat_source = ThreatSource.new(ThreatSource.Kind.ENEMY_MUZZLE, escort.spawn.id, escort.serial, curve.position_at(0.0), activation.boundary)
					activation.guides.append(curve)
		if present and not _due(activation.boundary):
			continue
		var live_owner:=_member(owner.id,_time)
		var effect:=&"rail" if activation.rail!=null else &"curve"
		if repeating and present and activation.volley!=null:
			for guide in activation.guides:
				if not escort.position.is_equal_approx(guide.position_at(0.0)):present=false
		if present and not _support_permits(live_owner,plan_id,effect,activation.boundary):present=false
		if repeating and not present and live_owner!=null and live_owner.cycle_index==activation.repeated_cycle and _due(activation.boundary):
			_support_skip(live_owner,plan_id,effect,activation.boundary,&"effect_canceled")
		activation.charging = false
		activation.resolved = true
		activation.committed = present
		if not present and activation.rail != null and activation.disabled_by_hit:
			objective_fact.emit(_encounter.waves[wave_index].id, owner.id, &"rail_cancel", -1, 0, actual_id)
		controller_resolved.emit(owner.id, actual_id, present, activation.boundary if present else _time)
		if present:
			for curve in activation.guides:
				curve.launched_at = activation.boundary
				curve_launched.emit(curve)
			if activation.rail!=null:
				_support_commit(live_owner,plan_id,effect,activation.boundary,[],{"attack_id":actual_id,"left":activation.rail.left,"right":activation.rail.right,"escape_x":activation.rail.escape_x,"ends_at":_wave_started_at+activation.rail.ends_at()})
			else:
				var origins:Array[Vector2]=[]
				for curve in activation.guides:origins.append(curve.position_at(0.0))
				_support_commit(live_owner,plan_id,effect,activation.boundary,[owner.escort_id],{"attack_id":actual_id,"origins":origins})
		activation.guides.clear()



func _init(encounter: Encounter, field: Rect2 = CombatField.CLASSIC) -> void:
	_field = field
	_encounter = encounter
	_catalog = EncounterCatalog.new(encounter, field)
	validation_errors = _catalog.errors
	if validation_errors.is_empty():
		_timed_drops = encounter.timed_drops.duplicate()
		_timed_drops.sort_custom(func(a: Drop, b: Drop) -> bool:
			return a.at_seconds < b.at_seconds or (a.at_seconds == b.at_seconds and a.reward_id < b.reward_id))


func bind_internal_budget(receipts: Array[Dictionary], total: int, safe_boundary: Callable) -> void:
	if not validation_errors.is_empty() or _encounter.id != &"c21_internal_manifest" or receipts.size() != _encounter.waves.size() or not safe_boundary.is_valid():
		validation_errors.append("C21 budget requires a validated internal manifest")
		return
	budget = BudgetRun.new(receipts, total)
	_safe_boundary = safe_boundary


## A separate exact, nonbanking Lab candidate. Existing verified install
## methods are unchanged. Retry detaches the prior expansion first.
func install_private_rc2(candidate:Dictionary,safe_boundary:Callable,store:Node,authority:RefCounted=null,scene:Node=null)->bool:
	var scope:=preload("res://rc/private_scope.gd")
	var library:=preload("res://combat/pressure/rc2_dynamic_library.gd")
	var sig:=preload("res://combat/pressure/hardening_pacing.gd")
	var admitted:bool=scope.lab_store(store) or (scope.integrated_store(store) and authority!=null and is_instance_valid(scene) and authority.has_method("authorizes_rc2") and authority.authorizes_rc2(candidate,scene))
	if not admitted or not validation_errors.is_empty() or _field!=preload("res://combat/combat_field.gd").CLASSIC or not safe_boundary.is_valid() or not library.verify(candidate):return false
	if budget==null or budget._receipts!=candidate.base.receipts or sig.signature(_encounter)!=candidate.base_signature:return false
	var next_catalog:=EncounterCatalog.new(candidate.encounter,_field)
	if not next_catalog.errors.is_empty():return false
	_rc2_base=candidate.base
	_encounter=candidate.encounter;_catalog=next_catalog
	budget=BudgetRun.new(candidate.receipts,candidate.total_q)
	_safe_boundary=safe_boundary
	return true

# This matched-density seam is deliberately Lab-only until the separately
# authenticated full Bullet campaign authority is implemented.
func install_bullet_campaign_lab(candidate:Dictionary,safe_boundary:Callable,store:Node,authority:RefCounted=null,scene:Node=null)->bool:
	var scope:=preload("res://rc/private_scope.gd")
	var library:=preload("res://combat/pressure/bullet_campaign_library.gd")
	var sig:=preload("res://combat/pressure/hardening_pacing.gd")
	var admitted:bool=scope.lab_store(store) or (scope.integrated_store(store) and authority!=null and is_instance_valid(scene) and authority.has_method("authorizes_bullet_campaign") and authority.authorizes_bullet_campaign(candidate,scene))
	if not admitted or _rc2_base.is_empty() or not safe_boundary.is_valid() or not library.verify(candidate):return false
	if budget==null or budget._receipts!=candidate.base.receipts or sig.signature(_encounter)!=candidate.base_signature:return false
	var next_catalog:=EncounterCatalog.new(candidate.encounter,_field)
	if not next_catalog.errors.is_empty():return false
	_encounter=candidate.encounter;_catalog=next_catalog
	budget=BudgetRun.new(candidate.receipts,candidate.total_q)
	_safe_boundary=safe_boundary
	return true


## S09/S10 explicit grammar admission, either nonbanking Lab or the exact
## current live campaign authority for a known source recipe. No live actor,
## stale budget, foreign seed, or unauthenticated save can opt into this.
func install_strategy_grammar(candidate:Dictionary,store:Node,tail_active:Callable,authority:RefCounted=null,scene:Node=null)->bool:
	var scope:=preload("res://rc/private_scope.gd")
	var grammar=load("res://combat/strategy/strategy_grammar.gd")
	var signature:=preload("res://combat/pressure/hardening_pacing.gd")
	var admitted:bool=scope.lab_store(store) or (scope.integrated_store(store) and authority!=null and is_instance_valid(scene) and authority.has_method("authorizes_strategy") and authority.authorizes_strategy(candidate,scene))
	if not admitted or _rc2_base.is_empty() or _time!=0.0 or not live_enemies.is_empty() or private_lab_terminal_only or not validation_errors.is_empty() or _field!=CombatField.CLASSIC or budget==null or not _safe_boundary.is_valid() or not tail_active.is_valid():return false
	if not _strategy_manifest.is_empty() or _existing_class_plans!=null or _support_role_plans!=null or _commander_orders!=null or _volatile_deaths!=null:return false
	if not grammar.verify(candidate) or budget._receipts!=candidate.base.receipts or signature.signature(_encounter)!=candidate.base_signature:return false
	var next_catalog:=EncounterCatalog.new(candidate.encounter,_field)
	if not next_catalog.errors.is_empty():return false
	# Create and validate every instance first; commit the replacement as a
	# single source admission, not partially installed runtime rules.
	var classes:RefCounted
	var support:RefCounted
	var commander:RefCounted
	var volatile:RefCounted
	if not candidate.existing.is_empty():
		classes=load("res://combat/strategy/existing_role_registry.gd").new(candidate.encounter,StringName(candidate.route),candidate.seed,candidate.existing)
		if not classes.valid:return false
	if not candidate.support.is_empty():
		support=load("res://combat/strategy/support_role_registry.gd").new(candidate.encounter,StringName(candidate.route),candidate.seed,candidate.support,candidate.source_signature)
		if not support.valid:return false
	if not candidate.commanders.is_empty():
		commander=load("res://combat/strategy/commander_orders.gd").new(candidate.encounter,candidate.commanders)
		if not commander.valid:return false
	if not candidate.cells.is_empty():
		volatile=load("res://combat/strategy/volatile_death.gd").new(candidate.encounter,candidate.cells,tail_active)
		if not volatile.valid:return false
	_encounter=candidate.encounter
	_catalog=next_catalog
	budget=BudgetRun.new(candidate.receipts,candidate.total_q)
	_existing_class_plans=classes
	_support_role_plans=support
	_commander_orders=commander
	_volatile_deaths=volatile
	_strategy_manifest=candidate
	return true

# The production grammar and full paid receipts must already be installed.
# Only this isolated off-tree Lab store may request a single ordinary packet.
func configure_lab_packet(store:Node,spec:Dictionary)->bool:
	var scope:=preload("res://rc/private_scope.gd")
	var lab:=preload("res://rc/encounter_lab.gd")
	if not scope.lab_store(store) or _lab_packet_index!=-1 or private_lab_terminal_only or _time!=0.0 or not live_enemies.is_empty() or budget==null or not validation_errors.is_empty():return false
	if not lab.matches(_strategy_manifest,spec) or budget._receipts!=_strategy_manifest.receipts:return false
	_lab_packet_index=spec.row.index
	var chain:Array=spec.get("chain_rows",[])
	_lab_packet_end=_lab_packet_index if chain.is_empty() else int(chain.back().index)
	return true


func detach_private_rc2()->void:
	var discard_cyclic_attempt:=_cyclic_flights
	_cyclic_flights=false
	_cyclic_periods.clear()
	_lab_packet_index=-1;_lab_packet_end=-1;lab_packet_finished=false
	if _rc2_base.is_empty():return
	if _return_reserve!=null:_return_reserve.reset()
	for gate in _equipment_demo_gates.values():gate.reset()
	_equipment_demo_gates.clear();_equipment_demo_store=null;_terminal_demo_wave=-1
	_equipment_lethal_actor=null;_return_reserve=null
	if not _strategy_manifest.is_empty():
		if _existing_class_plans!=null:_existing_class_plans.close()
		if _support_role_plans!=null:_support_role_plans.close()
		if _commander_orders!=null:_commander_orders.close()
		if _volatile_deaths!=null:_volatile_deaths.reset()
		_existing_class_plans=null;_support_role_plans=null;_commander_orders=null;_volatile_deaths=null
		_strategy_manifest={}
	if discard_cyclic_attempt:
		# Retry abandons the old physical attempt before installing a
		# different certified seed. Never admit new grammar over live actors.
		live_enemies.clear()
		withdrawal_notices.clear()
		mines.clear()
		belt.clear()
		activations.clear()
		_cycle_curves.clear()
		_cycle_rails.clear()
		_cycle_rail_slots.clear()
		_cycle_curve_tail_until=-INF
		_time=0.0
	_encounter=_rc2_base.encounter
	_catalog=EncounterCatalog.new(_encounter,_field)
	validation_errors=_catalog.errors
	# Restore the previously verified base receipt contract, not its old
	# consumed state. Colony's retry replaces this fresh ledger with the
	# newly compiled seed; a null ledger silently disables that branch.
	budget=BudgetRun.new(_rc2_base.receipts,_rc2_base.total_q)
	_rc2_base={}

## C25r admits only the independently validated source-fixed Orbital
## library, with its exact canonical receipts; not a generalized manifest
## guard. Retry replaces its resources on the same live director.
func install_full_bullet_colony_base(candidate:Dictionary,safe_boundary:Callable,store:Node,authority:RefCounted,scene:Node)->bool:
	var lib:=preload("res://combat/pressure/dead_colony_trial_library.gd")
	if not preload("res://rc/private_scope.gd").integrated_store(store) or authority==null or not authority.has_method("authorizes_colony_base") or not authority.authorizes_colony_base(candidate,scene) or not validation_errors.is_empty() or _field!=preload("res://combat/combat_field.gd").CLASSIC or (_encounter!=lib.Binding.COLONY and _encounter.id!=&"c21_internal_manifest") or not safe_boundary.is_valid() or not lib.verify_live(candidate) or candidate.get("pacing_version")!=1:return false
	var next_catalog:=EncounterCatalog.new(candidate.encounter,_field)
	if not next_catalog.errors.is_empty():return false
	_encounter=candidate.encounter;_catalog=next_catalog
	bind_internal_budget(candidate.receipts,candidate.total_q,safe_boundary)
	return validation_errors.is_empty()


func install_orbital_budget(candidate: Dictionary, safe_boundary: Callable) -> bool:
	var library := preload("res://combat/pressure/orbital_trial_library.gd")
	if not validation_errors.is_empty() or _field != preload("res://combat/combat_field.gd").CLASSIC or (_encounter != library.Source and _encounter.id != library.ID) or not safe_boundary.is_valid() or not library.verify(candidate):
		return false
	var next_encounter: Encounter = candidate.encounter
	var next_catalog := EncounterCatalog.new(next_encounter, _field)
	if not next_catalog.errors.is_empty(): return false
	_encounter = next_encounter
	_catalog = next_catalog
	budget = BudgetRun.new(candidate.receipts, candidate.total_q)
	_safe_boundary = safe_boundary
	return true


## X08 stage-specific exact source guard, not a widening of C25.
func install_expert_orbital_budget(candidate:Dictionary,safe_boundary:Callable)->bool:
	var library:=preload("res://combat/pressure/expert_orbital_library.gd")
	if not validation_errors.is_empty() or _field!=preload("res://combat/combat_field.gd").CLASSIC or (_encounter!=library.Source and _encounter.id!=library.ID) or not safe_boundary.is_valid() or not library.verify(candidate):return false
	var next_encounter:Encounter=candidate.encounter
	var next_catalog:=EncounterCatalog.new(next_encounter,_field)
	if not next_catalog.errors.is_empty():return false
	_encounter=next_encounter;_catalog=next_catalog
	budget=BudgetRun.new(candidate.receipts,candidate.total_q)
	_safe_boundary=safe_boundary
	return true


func install_expert_colony_budget(candidate:Dictionary,safe_boundary:Callable)->bool:
	var library:=preload("res://combat/pressure/expert_colony_library.gd")
	if not validation_errors.is_empty() or _field!=preload("res://combat/combat_field.gd").CLASSIC or (_encounter!=library.Source and _encounter.id!=library.ID) or not safe_boundary.is_valid() or not library.verify(candidate):return false
	var next_encounter:Encounter=candidate.encounter
	var next_catalog:=EncounterCatalog.new(next_encounter,_field)
	if not next_catalog.errors.is_empty():return false
	_encounter=next_encounter;_catalog=next_catalog
	budget=BudgetRun.new(candidate.receipts,candidate.total_q)
	_safe_boundary=safe_boundary
	return true


func install_expert_crimson_budget(candidate:Dictionary,safe_boundary:Callable)->bool:
	var library:=preload("res://combat/pressure/expert_crimson_library.gd")
	if not validation_errors.is_empty() or _field!=preload("res://combat/combat_field.gd").CLASSIC or (_encounter!=library.Source and _encounter.id!=library.ID) or not safe_boundary.is_valid() or not library.verify(candidate):return false
	var next_encounter:Encounter=candidate.encounter
	var next_catalog:=EncounterCatalog.new(next_encounter,_field)
	if not next_catalog.errors.is_empty():return false
	_encounter=next_encounter;_catalog=next_catalog
	budget=BudgetRun.new(candidate.receipts,candidate.total_q)
	_safe_boundary=safe_boundary
	return true


func install_expert_hive_budget(candidate:Dictionary,safe_boundary:Callable)->bool:
	var library:=preload("res://combat/pressure/expert_hive_library.gd")
	if not validation_errors.is_empty() or _field!=preload("res://combat/combat_field.gd").CLASSIC or (_encounter!=library.Source and _encounter.id!=library.ID) or not safe_boundary.is_valid() or not library.verify(candidate):return false
	var next_encounter:Encounter=candidate.encounter
	var next_catalog:=EncounterCatalog.new(next_encounter,_field)
	if not next_catalog.errors.is_empty():return false
	_encounter=next_encounter;_catalog=next_catalog
	budget=BudgetRun.new(candidate.receipts,candidate.total_q)
	_safe_boundary=safe_boundary
	return true


func install_expert_horizon_budget(candidate:Dictionary,safe_boundary:Callable)->bool:
	var library:=preload("res://combat/pressure/expert_horizon_library.gd")
	if not validation_errors.is_empty() or _field!=preload("res://combat/combat_field.gd").CLASSIC or (_encounter!=library.Source and _encounter.id!=library.ID) or not safe_boundary.is_valid() or not library.verify(candidate):return false
	var next_encounter:Encounter=candidate.encounter
	var next_catalog:=EncounterCatalog.new(next_encounter,_field)
	if not next_catalog.errors.is_empty():return false
	_encounter=next_encounter;_catalog=next_catalog
	budget=BudgetRun.new(candidate.receipts,candidate.total_q)
	_safe_boundary=safe_boundary
	return true


func install_expert_armada_budget(candidate:Dictionary,safe_boundary:Callable)->bool:
	var library:=preload("res://combat/pressure/expert_armada_library.gd")
	if not validation_errors.is_empty() or _field!=preload("res://combat/combat_field.gd").CLASSIC or (_encounter!=library.Source and _encounter.id!=library.ID) or not safe_boundary.is_valid() or not library.verify(candidate):return false
	var next_encounter:Encounter=candidate.encounter
	var next_catalog:=EncounterCatalog.new(next_encounter,_field)
	if not next_catalog.errors.is_empty():return false
	_encounter=next_encounter;_catalog=next_catalog
	budget=BudgetRun.new(candidate.receipts,candidate.total_q)
	_safe_boundary=safe_boundary
	return true


## C27r admits only a verified canonical Crimson source with mirrored ambush cues.
func install_crimson_budget(candidate: Dictionary, safe_boundary: Callable) -> bool:
	var library := preload("res://combat/pressure/crimson_trial_library.gd")
	if not validation_errors.is_empty() or _field != preload("res://combat/combat_field.gd").CLASSIC or (_encounter != library.Source and _encounter.id != library.ID) or not safe_boundary.is_valid() or not library.verify(candidate):
		return false
	var next_encounter: Encounter = candidate.encounter
	var next_catalog := EncounterCatalog.new(next_encounter, _field)
	if not next_catalog.errors.is_empty(): return false
	_encounter = next_encounter
	_catalog = next_catalog
	budget = BudgetRun.new(candidate.receipts, candidate.total_q)
	_safe_boundary = safe_boundary
	return true


## C28r admits only a verified canonical Hive source with unaltered group ownership.
func install_hive_budget(candidate: Dictionary, safe_boundary: Callable) -> bool:
	var library := preload("res://combat/pressure/hive_trial_library.gd")
	if not validation_errors.is_empty() or _field != preload("res://combat/combat_field.gd").CLASSIC or (_encounter != library.Source and _encounter.id != library.ID) or not safe_boundary.is_valid() or not library.verify(candidate):
		return false
	var next_encounter: Encounter = candidate.encounter
	var next_catalog := EncounterCatalog.new(next_encounter, _field)
	if not next_catalog.errors.is_empty(): return false
	_encounter = next_encounter
	_catalog = next_catalog
	budget = BudgetRun.new(candidate.receipts, candidate.total_q)
	_safe_boundary = safe_boundary
	return true


## C29r admits only exact source-fixed Horizon with independent mirrored Flyby.
func install_horizon_budget(candidate: Dictionary, safe_boundary: Callable) -> bool:
	var library := preload("res://combat/pressure/horizon_trial_library.gd")
	if not validation_errors.is_empty() or _field != preload("res://combat/combat_field.gd").CLASSIC or (_encounter != library.Source and _encounter.id != library.ID) or not safe_boundary.is_valid() or not library.verify(candidate):
		return false
	var next_encounter: Encounter = candidate.encounter
	var next_catalog := EncounterCatalog.new(next_encounter, _field)
	if not next_catalog.errors.is_empty(): return false
	_encounter = next_encounter
	_catalog = next_catalog
	budget = BudgetRun.new(candidate.receipts, candidate.total_q)
	_safe_boundary = safe_boundary
	return true


## C30r admits only a verified exact original Picket mirror/Armada manifest.
func install_armada_budget(candidate: Dictionary, safe_boundary: Callable) -> bool:
	var library := preload("res://combat/pressure/armada_trial_library.gd")
	if not validation_errors.is_empty() or _field != preload("res://combat/combat_field.gd").CLASSIC or (_encounter != library.Source and _encounter.id != library.ID) or not safe_boundary.is_valid() or not library.verify(candidate):
		return false
	var next_encounter: Encounter = candidate.encounter
	var next_catalog := EncounterCatalog.new(next_encounter, _field)
	if not next_catalog.errors.is_empty(): return false
	_encounter = next_encounter
	_catalog = next_catalog
	budget = BudgetRun.new(candidate.receipts, candidate.total_q)
	_safe_boundary = safe_boundary
	return true



func install_bullet_pressure_budget(candidate:Dictionary,safe_boundary:Callable)->bool:
	var library:=preload("res://combat/pressure/bullet_hell_pressure_library.gd")
	if not validation_errors.is_empty() or _field!=preload("res://combat/combat_field.gd").CLASSIC or (_encounter!=library.Source and _encounter.id!=library.ID) or not safe_boundary.is_valid() or not library.verify(candidate):return false
	var next_encounter:Encounter=candidate.encounter
	var next_catalog:=EncounterCatalog.new(next_encounter,_field)
	if not next_catalog.errors.is_empty():return false
	_encounter=next_encounter;_catalog=next_catalog
	budget=BudgetRun.new(candidate.receipts,candidate.total_q)
	_safe_boundary=safe_boundary
	return true



## Retry replaces immutable generated resources while retaining signal wiring
## and the existing WeaponRange's reference to this director.
func replace_internal_budget(candidate: Dictionary, safe_boundary: Callable) -> bool:
	if budget == null or not candidate.get("ok", false):
		return false
	var next_encounter: Encounter = candidate.encounter
	if next_encounter.id != &"c21_internal_manifest":
		return false
	var next_catalog := EncounterCatalog.new(next_encounter, _field)
	if not next_catalog.errors.is_empty():
		return false
	_encounter = next_encounter
	_catalog = next_catalog
	bind_internal_budget(candidate.receipts, candidate.total_q, safe_boundary)
	return validation_errors.is_empty()


# S03: explicit source-slot opt-in. The active campaign has no caller yet;
# S09 will integrate only source-admitted and priced plan variants.
func install_existing_role_plans(route_id: StringName, seed: Dictionary, selected: Dictionary) -> bool:
	if _time != 0.0 or not live_enemies.is_empty() or _existing_class_plans != null or private_lab_terminal_only or not validation_errors.is_empty() or wave_index >= _encounter.waves.size():
		return false
	var adapter = load("res://combat/strategy/existing_role_registry.gd").new(_encounter,route_id,seed,selected)
	if not adapter.valid:return false
	_existing_class_plans=adapter
	_existing_class_plans.begin(_encounter.waves[wave_index])
	return true

func install_commander_orders(selected:Dictionary)->bool:
	if _time!=0.0 or not live_enemies.is_empty() or _commander_orders!=null or private_lab_terminal_only or not validation_errors.is_empty() or _field!=CombatField.CLASSIC or wave_index>=_encounter.waves.size():return false
	var adapter=load("res://combat/strategy/commander_orders.gd").new(_encounter,selected)
	if not adapter.valid:return false
	_commander_orders=adapter
	_commander_orders.begin(_encounter.waves[wave_index],_wave_started_at)
	return true

func commander_events()->Array[Dictionary]:
	var out:Array[Dictionary]=[]
	if _commander_orders!=null:out.assign(_commander_orders.events)
	return out

# Explicit private Lab candidate until the route-specific recipe contains
# the certified later reserve source and matching actual budget receipts.
func install_return_reserve(certificate:Dictionary,store:Node,recovery:RefCounted=null,authority:RefCounted=null,scene:Node=null)->bool:
	var scope:=preload("res://rc/private_scope.gd")
	var admitted:bool=scope.lab_store(store) or (scope.integrated_store(store) and authority!=null and is_instance_valid(scene) and authority.has_method("authorizes_return") and authority.authorizes_return(certificate,scene))
	if not admitted or _time!=0.0 or not live_enemies.is_empty() or _return_reserve!=null or private_lab_terminal_only or not validation_errors.is_empty() or _field!=CombatField.CLASSIC or budget==null:return false
	var registry=load("res://combat/strategy/return_reserve.gd")
	if certificate.has("budget_limit"):
		var revision:int=_strategy_manifest.get("base",{}).get("pressure_revision",0)
		var authenticated_rc7:=revision in [19,20] and scope.campaign_pressure(store)==revision
		if not (scope.lab_store(store) or authenticated_rc7) or _strategy_manifest.is_empty() or revision not in [8,9,10,11,12,13,14,15,16,17,19,20] or _strategy_manifest.get("return_certificate",{})!=certificate:return false
		# Only admitted revision-19/20 Lab or isolated revision-19 RC7
		# campaign manifests may use uncapped sector debit; retain old receipts.
		if certificate.budget_limit==0 and revision not in [19,20]:return false
	if not _strategy_manifest.is_empty() and recovery==null:return false
	if recovery!=null and (preload("res://combat/pressure/hardening_pacing.gd").signature(recovery._encounter)!=preload("res://combat/pressure/hardening_pacing.gd").signature(_encounter) or not registry.recovery_compatible(_encounter,certificate,recovery._slots)):return false
	var adapter=registry.new(_encounter,budget._receipts,certificate)
	if not adapter.valid:return false
	_return_reserve=adapter
	return true

func return_reserve_completed(certificate:Dictionary)->bool:
	return _return_reserve!=null and _return_reserve.completed(certificate)


# Candidate-only Lab admission of the exact source reconstructed from
# its original and finite paid signature. No profile write authority.
func install_equipment_demo_gate(base:CombatEncounter,wave:StringName,owner:StringName,module:StringName,available:int,store:Node,reference:Dictionary={})->bool:
	return install_equipment_demo_gates(base,[{"wave":wave,"owner":owner,"module":module,"available":available,"reference":reference}],store)

## Reconstruct all ordered paid variants atomically. Each receipt owns
## distinct source and recovery facts; no one module may satisfy another.
## The last complete reconstructed resource must equal the actual
## director source. No intermediate or partially valid install escapes.
func install_equipment_demo_gates(base:CombatEncounter,specs:Array,store:Node,authority:RefCounted=null,scene:Node=null)->bool:
	var scope:=preload("res://rc/private_scope.gd")
	var lab:=scope.lab_store(store)
	var admitted:bool=lab or (scope.integrated_store(store) and authority!=null and is_instance_valid(scene) and authority.has_method("authorizes_demo") and authority.authorizes_demo(base,specs,scene))
	if base==null or specs.is_empty() or not admitted or _time!=0.0 or not live_enemies.is_empty() or not _equipment_demo_gates.is_empty() or private_lab_terminal_only or not validation_errors.is_empty() or not physical_equipment_recovery:return false
	var gates:={}
	var seen:={}
	var source:=base
	var variants=load("res://combat/strategy/physical_source_variants.gd")
	var adapter=load("res://combat/strategy/equipment_demo_receipt.gd")
	var moved:=core_sector_rewards
	if not lab:
		var canonical:=preload("res://combat/core_sector_rewards.gd").bind(scene.sector_id,_encounter,[],specs.any(func(spec):return spec.get("module")==&"sweep_disc"),specs.any(func(spec):return spec.get("module")==&"signal_dart"))
		if not canonical.ok:return false
		moved=canonical.rows
	for spec in specs:
		if spec is not Dictionary or spec.get("wave") is not StringName or spec.get("owner") is not StringName or spec.get("module") is not StringName or spec.get("available") is not int or spec.get("reference",{}) is not Dictionary:return false
		var key:=String(spec.wave)+"/"+String(spec.owner)
		if gates.has(spec.module) or seen.has(key):return false
		var result:Dictionary=variants.equipment_demo(source,spec.wave,spec.owner,spec.module,spec.available)
		if not result.get("ok",false):return false
		var gate=adapter.new(source,result.encounter,spec.wave,spec.owner,spec.module,spec.available,moved,spec.get("reference",{}))
		if not gate.valid:return false
		gates[spec.module]=gate;seen[key]=true;source=result.encounter
	if preload("res://combat/pressure/hardening_pacing.gd").signature(source)!=preload("res://combat/pressure/hardening_pacing.gd").signature(_encounter):return false
	var exact_count:=0
	for wave in _encounter.waves:
		for actor in wave.spawns:
			if actor.demonstration_module.is_empty():continue
			if not gates.has(actor.demonstration_module) or not seen.has(String(wave.id)+"/"+String(actor.id)):return false
			exact_count+=1
	if exact_count!=gates.size():return false
	_equipment_demo_gates=gates
	_equipment_demo_store=store
	return true

func observe_equipment_demo(module:StringName,source,index:int,bolts:Array,live_bolts:Array)->bool:
	return _equipment_demo_gates.has(module) and _equipment_demo_gates[module].observe(self,module,source,index,bolts,live_bolts)

func observe_equipment_beam_start(beam,live:Array)->bool:
	var gate=_equipment_demo_gates.get(&"threadbeam")
	return gate!=null and gate.observe_beam_start(self,beam,live)

func observe_equipment_beam_completion(beam,live:Array)->bool:
	var gate=_equipment_demo_gates.get(&"threadbeam")
	return gate!=null and gate.observe_beam_completion(self,beam,live)

func observe_equipment_secondary_start(value,live:Array)->bool:
	var gate=_equipment_demo_gates.get(value.module)
	return gate!=null and gate.observe_secondary_start(self,value,live)

func observe_equipment_secondary_witness(value,live:Array)->bool:
	var gate=_equipment_demo_gates.get(value.module)
	return gate!=null and gate.observe_secondary_witness(self,value,live)

func observe_equipment_intercept(source,index:int,before:Array,removed:Array,remaining:Array)->bool:
	var gate=_equipment_demo_gates.get(&"interceptor_pod")
	return gate!=null and gate.observe_intercept(self,source,index,before,removed,remaining)

func observe_equipment_rail(bolt,target,before:int,live:Array)->bool:
	var gate=_equipment_demo_gates.get(&"rail_capacitor")
	return gate!=null and gate.observe_rail(self,bolt,target,before,live)

func observe_equipment_flare_launch(bolt,live:Array)->bool:
	var gate=_equipment_demo_gates.get(&"flare_cannon")
	return gate!=null and gate.observe_flare_launch(self,bolt,live)

func observe_equipment_flare_split(parent,children:Array,live:Array)->bool:
	var gate=_equipment_demo_gates.get(&"flare_cannon")
	return gate!=null and gate.observe_flare_split(self,parent,children,live)

func observe_equipment_pod_start(pod:Dictionary,live:Array)->bool:
	var gate=_equipment_demo_gates.get(&"relay_pod")
	return gate!=null and gate.observe_pod_start(self,pod,live)

func observe_equipment_pod_fired(pod:Dictionary,bolts:Array,live:Array)->bool:
	var gate=_equipment_demo_gates.get(&"relay_pod")
	return gate!=null and gate.observe_pod_fired(self,pod,bolts,live)

func terminal_demo_bound(store:Node,scene_path:String,authority:RefCounted=null,scene:Node=null,terminal:Node=null)->bool:
	var scope:=preload("res://rc/private_scope.gd")
	var admitted:bool=scope.lab_store(store) or (scope.integrated_identity(store) and authority!=null and is_instance_valid(scene) and is_instance_valid(terminal) and authority.has_method("authorizes_terminal_demo") and authority.authorizes_terminal_demo(scene,terminal))
	if not admitted or store!=_equipment_demo_store or terminal_scene()==null or terminal_scene().resource_path!=scene_path:return false
	var found:=_equipment_demo_gates.values().any(func(g):return not g.terminal_scene_path.is_empty() and g.terminal_scene_path==scene_path)
	if found:_terminal_demo_wave=wave_index
	return found

func terminal_demo_eligible(module:StringName,scene_path:String)->bool:
	var gate=_equipment_demo_gates.get(module)
	return gate==null or (_terminal_demo_wave>=0 and wave_index in [_terminal_demo_wave,_terminal_demo_wave+1] and gate.terminal_eligible(module,_terminal_demo_wave,scene_path))

func consume_terminal_demo(module:StringName,scene_path:String,part:int)->bool:
	var gate=_equipment_demo_gates.get(module)
	return gate==null or (_terminal_demo_wave>=0 and wave_index in [_terminal_demo_wave,_terminal_demo_wave+1] and gate.consume_terminal(module,_terminal_demo_wave,scene_path,part))

func equipment_demo_bank_valid(specs:Array,pending:Dictionary,trace:Array,terminal:Node=null)->bool:
	if specs.size()!=_equipment_demo_gates.size():return false
	for spec in specs:
		var gate=_equipment_demo_gates.get(spec.module)
		if gate==null or not gate.valid:return false
		if pending.has(spec.module):
			if not gate._used:return false
			if gate.terminal_scene_path.is_empty():
				if not trace.any(func(e):return e.id==spec.module and e.outcome=="collected"):return false
			elif terminal==null or terminal.confirmed_id!=spec.module or not gate.events.any(func(e):return e.kind==&"terminal_recovered" and e.module==spec.module and e.part in terminal.survivors and terminal.final_hp[e.part]>0):return false
	return true

func equipment_demo_events()->Array[Dictionary]:
	var out:Array[Dictionary]=[]
	for gate in _equipment_demo_gates.values():out.append_array(gate.events)
	return out

func _equipment_recovery_allowed(module:StringName,actor:StringName,serial:int)->bool:
	var gate=_equipment_demo_gates.get(module)
	if gate==null:return true
	if not physical_equipment_recovery or _equipment_lethal_actor==null or _equipment_lethal_actor.health!=0 or _equipment_lethal_actor in live_enemies or _equipment_lethal_actor.spawn.id!=actor or _equipment_lethal_actor.serial!=serial:return false
	return gate.consume(module,wave_index,actor,serial)

func return_events()->Array[Dictionary]:
	var out:Array[Dictionary]=[]
	if _return_reserve!=null:out.assign(_return_reserve.events)
	return out

func install_volatile_sources(selected:Dictionary,tail_active:Callable)->bool:
	if _time!=0.0 or not live_enemies.is_empty() or _volatile_deaths!=null or private_lab_terminal_only or not validation_errors.is_empty() or _field!=CombatField.CLASSIC or wave_index>=_encounter.waves.size():return false
	var adapter=load("res://combat/strategy/volatile_death.gd").new(_encounter,selected,tail_active)
	if not adapter.valid:return false
	_volatile_deaths=adapter
	_volatile_deaths.begin(_encounter.waves[wave_index])
	return true

func volatile_fuses()->Array[Dictionary]:
	var out:Array[Dictionary]=[]
	if _volatile_deaths!=null:out.assign(_volatile_deaths.pending)
	return out

func install_support_role_plans(route_id:StringName,seed:Dictionary,selected:Dictionary)->bool:
	if _time!=0.0 or not live_enemies.is_empty() or _support_role_plans!=null or private_lab_terminal_only or not validation_errors.is_empty() or wave_index>=_encounter.waves.size():return false
	var adapter=load("res://combat/strategy/support_role_registry.gd").new(_encounter,route_id,seed,selected)
	if not adapter.valid:return false
	_support_role_plans=adapter
	_support_role_plans.begin(_encounter.waves[wave_index],_wave_started_at)
	return true

func support_plan_events()->Array[Dictionary]:
	var result:Array[Dictionary]=[]
	if _support_role_plans!=null:result.assign(_support_role_plans.events)
	return result

func _support_permits(actor:LiveEnemy,id:StringName,effect:StringName,time:float)->bool:
	return _support_role_plans==null or _support_role_plans.permits(actor,id,effect,time)

func _support_commit(actor:LiveEnemy,id:StringName,effect:StringName,time:float,recipients:Array,fact:Dictionary)->void:
	if _support_role_plans!=null:_support_role_plans.commit(actor,id,effect,time,recipients,fact)

func _support_skip(actor:LiveEnemy,id:StringName,effect:StringName,time:float,reason:StringName)->void:
	if _support_role_plans!=null:_support_role_plans.skip(actor,id,effect,time,reason)

func class_plan_events() -> Array[Dictionary]:
	var result: Array[Dictionary]=[]
	if _existing_class_plans!=null:result.assign(_existing_class_plans.events)
	return result

## End the active finite plan owner lifetimes when the sortie leaves
## its tree, including a defeat before the wave can settle. A live actor
## and its bound plan otherwise retain each other through RefCounted refs.
## Already-emitted effects are untouched; callers use this only at exit.
func close_active_strategy() -> void:
	if _existing_class_plans!=null:_existing_class_plans.close()
	if _support_role_plans!=null:_support_role_plans.close()
	if _commander_orders!=null:_commander_orders.close()


func reset() -> void:
	lab_packet_finished=false
	_terminal_demo_wave=-1
	if not validation_errors.is_empty():
		return
	if _volatile_deaths!=null:_volatile_deaths.reset()
	if _commander_orders!=null:_commander_orders.reset()
	if _return_reserve!=null:_return_reserve.reset()
	for gate in _equipment_demo_gates.values():gate.reset()
	_equipment_lethal_actor=null
	if _existing_class_plans!=null:_existing_class_plans.close()
	if _support_role_plans!=null:_support_role_plans.close()
	mines.clear()
	belt.clear()
	live_enemies.clear()
	withdrawal_notices.clear()
	wave_index = 0
	_time = 0.0
	_next_serial = 0
	_next_drop = 0
	_park_zero_time_projectors()
	if private_lab_terminal_only:
		wave_index = _encounter.waves.size() - 1
		_next_drop = _timed_drops.size()
	elif budget != null:
		budget.reset()
		if _lab_packet_index>=0:
			wave_index=_lab_packet_index
			_next_drop=_timed_drops.size() # no global prefix/timed rewards
			if not budget.begin_lab_window(wave_index,_lab_packet_end):
				validation_errors.append("Isolated Lab receipt boundary unavailable")
				return
	_begin_wave()
	wave_changed.emit(wave_index, _encounter.waves.size())


func advance(time: float) -> void:
	if lab_packet_finished or not validation_errors.is_empty():
		return
	_time = time
	if _volatile_deaths!=null:
		for record in _volatile_deaths.due(time):volatile_discharged.emit(record)
	for index in range(withdrawal_notices.size() - 1, -1, -1):
		if _due(withdrawal_notices[index].until):
			withdrawal_notices.remove_at(index)
	while _next_drop < _timed_drops.size() and _due(_timed_drops[_next_drop].at_seconds):
		var drop := _timed_drops[_next_drop]
		_next_drop += 1
		if not strict_physical_rewards:
			_award_reward(drop.reward_id, drop.position, &"timed")

	if wave_index == _encounter.waves.size():
		return
	var drops := _encounter.waves[wave_index].drops
	while _next_wave_drop < drops.size() and _due(_wave_started_at + drops[_next_wave_drop].at_seconds):
		var drop := drops[_next_wave_drop]
		_next_wave_drop += 1
		if not strict_physical_rewards:
			_award_reward(drop.reward_id, drop.position, &"timed")
	while _next_spawn < _spawns.size() and _due(_wave_started_at + _spawns[_next_spawn].at_seconds):
		var spawn := _spawns[_next_spawn]
		_next_spawn += 1
		var definition := _catalog.enemies[spawn.enemy_id] as Enemy
		var route := _catalog.routes[spawn.route_id] as Route
		var carrier := _clear.required_carriers.has(spawn.id)
		var entrant := LiveEnemy.new(_next_serial, spawn, definition, route, carrier,
				_wave_started_at + spawn.at_seconds)
		if _cyclic_flights:
			var nonretiring:=carrier or not sector_recovery(spawn.id).is_empty()
			if CyclicFlight.completion(_encounter.waves[wave_index],spawn,nonretiring)==CyclicFlight.Completion.REPEAT:
				entrant.cycle_seconds=CyclicFlight.circuit_seconds(_encounter.waves[wave_index],spawn,definition,route)
				entrant.cyclic=entrant.cycle_seconds>0.0
				if entrant.cyclic and _cyclic_periods.has(_encounter.waves[wave_index].id):
					var scheduled:Dictionary=_cyclic_periods[_encounter.waves[wave_index].id]
					entrant.cycle_period_ticks=int(scheduled.get(spawn.id,0))
					if entrant.cycle_period_ticks<=0:validation_errors.append("Missing recurring actor phase certificate")
		entrant.ambush = _ambushes.get(spawn.id)
		if entrant.ambush != null:
			entrant.visibility = 0.0
			entrant.next_attack_at = entrant.started_at + entrant.ambush.first_attack
		live_enemies.append(entrant)
		enemy_entered.emit(wave_index, entrant)
		if _committed_convoy_bays.has(spawn.id):
			var release:Dictionary=_committed_convoy_bays[spawn.id]
			_committed_convoy_bays.erase(spawn.id)
			if not entrant.position.is_equal_approx(release.origin):validation_errors.append("Convoy child source bay mismatch")
			else:
				entrant.convoy_source_serial=release.serial
				convoy_child_entered.emit(release.serial,entrant.serial,spawn.id,entrant.position)
		if _existing_class_plans!=null:_existing_class_plans.attach(entrant)
		if _support_role_plans!=null:_support_role_plans.attach(entrant)
		if _volatile_deaths!=null and not _volatile_deaths.attach(entrant):validation_errors.append("Volatile source changed after admission")
		if _return_reserve!=null and not _return_reserve.attach(entrant,_time):validation_errors.append("Return source changed after admission")
		_next_serial += 1

	# Catch up earlier events before removing ships that exit on this tick.
	_step_groups(false)
	for index in range(live_enemies.size() - 1, -1, -1):
		var enemy := live_enemies[index]
		if enemy.withdrawing():
			if enemy.class_plan!=null:enemy.class_plan.interrupt(&"withdrawn")
			if enemy.support_plan!=null:enemy.support_plan.interrupt(&"withdrawn")
			if _due(enemy.withdraw_at + WITHDRAW_SECONDS):
				if _return_reserve!=null or _cyclic_flights:enemy.position=enemy.withdraw_to
				if _return_reserve!=null:_return_reserve.track_exit(enemy,_time,true)
				if _cyclic_flights:authored_enemy_withdrew.emit(wave_index,enemy.spawn.id,enemy.serial,enemy.position)
				live_enemies.remove_at(index)
			else:
				enemy.previous_position = enemy.position
				enemy.position = enemy.withdraw_from.lerp(enemy.withdraw_to, clampf((_time - enemy.withdraw_at) / WITHDRAW_SECONDS, 0.0, 1.0))
			continue
		if enemy.returning():
			_advance_flight_return(enemy)
			continue
		if enemy.command_route!=null and _due(enemy.command_junction_at):
			enemy.route=enemy.command_route
			enemy.command_route=null
		var age := _time - enemy.started_at
		if enemy.definition.behavior == Enemy.Behavior.SCREEN_GUARD:
			enemy.snapshot_plate(age)
		if enemy.ambush != null:
			var event := enemy.ambush
			enemy.visibility = maxf(enemy.visibility, clampf(inverse_lerp(event.reveal_start, event.reveal_end, age), 0.0, 1.0))
			if enemy.visibility == 1.0 and enemy.first_visible_at < 0.0:
				enemy.first_visible_at = _time
			age = maxf(0.0, age - event.reveal_start)
		if enemy.definition.behavior == Enemy.Behavior.MENDER:
			# Hold the route clock for the same interval used by the repair cue.
			age -= clampf(age - enemy.spawn.attack_at_seconds + SPECIAL_WARNING, 0, SPECIAL_WARNING)
		if enemy.cyclic and age + RunState.TIME_EPSILON >= enemy.cycle_seconds:
			_begin_flight_return(enemy)
			continue
		if enemy.route.exits_on_completion and not enemy.required and age + RunState.TIME_EPSILON >= enemy.route.travel_seconds:
			if enemy.class_plan!=null:enemy.class_plan.interrupt(&"source_exit")
			if enemy.support_plan!=null:enemy.support_plan.interrupt(&"source_exit")
			# Report the same authored exit endpoint used by finite return authority.
			enemy.previous_position=enemy.position
			enemy.position=enemy.route.position_at(enemy.route.travel_seconds)
			authored_enemy_exited.emit(wave_index, enemy.spawn.id, enemy.position)
			if _return_reserve!=null:
				_return_reserve.track_exit(enemy,_time,false)
			live_enemies.remove_at(index)
		else:
			enemy.previous_position = enemy.position
			enemy.position = enemy.route.position_at(age)
			if _return_reserve!=null:_return_reserve.observe(enemy)
			if _existing_class_plans!=null and enemy.class_plan_selected:_existing_class_plans.advance_actor(enemy,time)

	if _commander_orders!=null:_commander_orders.advance(live_enemies,time)
	if _support_role_plans!=null:
		for enemy in live_enemies:
			if enemy.support_plan_selected:_support_role_plans.advance_actor(enemy,time,self)

	_step_curves()
	if _cyclic_flights:
		_update_cyclic_pressure()
		_step_cycle_curves()
		_prune_cycle_controllers()


## The same actual movement clock is available to the isolated comparison
## pilot. No additional target prediction is granted to the hostile actor.
func cyclic_position_at(enemy:LiveEnemy,time:float)->Vector2:
	if enemy.returning():
		var elapsed:=time-enemy.return_started_at
		var duration:=enemy.return_duration
		if elapsed<=duration:return CyclicFlight.return_position(enemy.return_points,elapsed,duration)
		return enemy.admitted_route.position_at(maxf(0.0,elapsed-duration))
	var age:=time-enemy.started_at
	if enemy.ambush!=null:age=maxf(0.0,age-enemy.ambush.reveal_start)
	if enemy.definition.behavior==Enemy.Behavior.MENDER:
		age-=clampf(age-enemy.spawn.attack_at_seconds+SPECIAL_WARNING,0,SPECIAL_WARNING)
	if not enemy.cyclic or age<enemy.cycle_seconds:return enemy.route.position_at(age)
	var path:=CyclicFlight.certified_return_path(enemy.route) if enemy.volatile_selected else CyclicFlight.actor_return_path(enemy.route,enemy.definition,_field)
	return CyclicFlight.return_position(path,age-enemy.cycle_seconds)


## Recurring motion keeps the same actor and health. The initial candidate
## covers source-owned clocked attacks; plan and recurring support bindings
## are qualified separately before exposing this switch to any real profile.
func _begin_flight_return(enemy:LiveEnemy)->void:
	enemy.previous_position=enemy.position
	enemy.position=enemy.route.position_at(enemy.route.travel_seconds)
	enemy.return_points=CyclicFlight.certified_return_path(enemy.route) if enemy.volatile_selected else CyclicFlight.actor_return_path(enemy.route,enemy.definition,_field)
	enemy.return_started_at=_time
	if enemy.first_cycle_completed_at<0.0:enemy.first_cycle_completed_at=_time
	enemy.return_duration=CyclicFlight.return_seconds(enemy.return_points)
	if enemy.cycle_period_ticks>0:
		var anchor:=ceili((enemy.arrived_at-_wave_started_at)*60.0-RunState.TIME_EPSILON)
		var next_at:=_wave_started_at+float(anchor+(enemy.cycle_index+1)*enemy.cycle_period_ticks)/60.0
		if next_at-_time+RunState.TIME_EPSILON<enemy.return_duration:
			validation_errors.append("Proven recurring phase shorter than actual physical return")
		else:enemy.return_duration=maxf(enemy.return_duration,next_at-_time)
	enemy.next_attack_at=INF
	enemy.lane_locked=false
	enemy.well_pending.clear()
	if enemy.class_plan!=null:enemy.class_plan.interrupt(&"cycle_complete")
	if enemy.support_plan!=null:enemy.support_plan.interrupt(&"cycle_complete")


func _advance_flight_return(enemy:LiveEnemy)->void:
	var elapsed:=_time-enemy.return_started_at
	enemy.previous_position=enemy.position
	enemy.position=CyclicFlight.return_position(enemy.return_points,elapsed,enemy.return_duration)
	if elapsed+RunState.TIME_EPSILON<enemy.return_duration:return
	enemy.return_started_at=-1.0
	enemy.return_points.clear()
	enemy.cycle_index+=1
	# A prior commander-selected alternate has identical endpoints;
	# its committed motion is not a permanent replacement of the route.
	enemy.route=enemy.admitted_route
	enemy.started_at=_time
	enemy.next_attack_at=_time+(enemy.ambush.first_attack if enemy.ambush!=null else enemy.spawn.attack_at_seconds)
	enemy.warned_attack_at=-INF
	enemy.lane_index=0
	enemy.rook_cadence_index=0
	enemy.well_warning_index=0
	enemy.expert_defense_commits=0
	enemy.dive_contact=false
	enemy.spent=false
	enemy.core_open_until=0.0
	enemy.commander_tell=false
	enemy.command_first_at=-1.0
	enemy.command_resume_at=-1.0
	enemy.command_route=null
	enemy.command_junction_at=-1.0
	enemy.command_protected_ids.clear()
	if not enemy.spawn.demonstration_module.is_empty():
		# The same fitted ship can fire its signature again. The existing
		# equipment receipt remains one-shot and no panel/child is respawned.
		enemy.demonstration_index=0
	if enemy.ambush!=null:
		enemy.visibility=0.0
		enemy.first_visible_at=-1.0
	if _existing_class_plans!=null and enemy.class_plan_selected:
		_existing_class_plans.attach(enemy)
		if enemy.class_plan==null:validation_errors.append("Cyclic class plan could not restart")
		else:_existing_class_plans.advance_actor(enemy,_time)
	if _support_role_plans!=null and enemy.support_plan_selected and _support_role_plans.repeatable(enemy):
		_support_role_plans.attach(enemy)
		if enemy.support_plan==null:validation_errors.append("Cyclic support plan could not restart")
	_schedule_cycle_curves(enemy)
	_schedule_cycle_controllers(enemy)
	for event in _encounter.waves[wave_index].tethers:
		if event.owner_id==enemy.spawn.id:belt.repeat_tether(event,enemy.started_at-enemy.arrived_at,enemy.serial,enemy.cycle_index)
	enemy_flight_repeated.emit(wave_index,enemy.spawn.id,enemy.serial,enemy.cycle_index)


## Only a genuine autonomous physical Lens event can be repeated here.
## Its original resource and first-wave schedule stay immutable.
func _schedule_cycle_curves(enemy:LiveEnemy)->void:
	var curves:=_encounter.waves[wave_index].curves
	for i in curves.size():
		var event:WaveDefinition.CurveEvent=curves[i]
		if not event.physical_origin or event.emitter!=enemy.spawn.id or activations.has(event.attack_id):continue
		var warning:=enemy.started_at+event.warning_at-enemy.spawn.at_seconds
		_cycle_curves.append({"source":enemy.spawn.id,"serial":enemy.serial,"cycle":enemy.cycle_index,
			"event":event,"key":StringName("curve_%d"%i),"warning":warning,"commit":warning+event.lead,"cue":null,"canceled":false})


func _step_cycle_curves()->void:
	for index in range(_cycle_curves.size()-1,-1,-1):
		var state:Dictionary=_cycle_curves[index]
		var owner:=_member(state.source,_time)
		if owner==null or owner.serial!=state.serial or owner.cycle_index!=state.cycle:
			_cycle_curves.remove_at(index)
			continue
		if not _due(state.warning):continue
		var event:WaveDefinition.CurveEvent=state.event
		if state.cue==null and not state.canceled:
			if owner.visibility<1.0 or not _field.has_point(owner.position) or _time>state.warning+1.0/60.0+RunState.TIME_EPSILON:
				state.canceled=true
			else:
				var cue:=GravityCurve.new(event.mirrored)
				cue.visual_source_owner=owner.spawn.id
				cue.emitter_id=owner.spawn.id
				cue.origin=owner.position
				if event.mirrored:cue.origin.x=GravityCurve.FIELD_WIDTH-cue.origin.x
				state.cue=cue
		if not _due(state.commit):continue
		var cue:GravityCurve=state.cue
		if not state.canceled and cue!=null and owner.visibility>=1.0 and owner.position.distance_to(cue.position_at(0.0))<=.001 and _support_permits(owner,state.key,&"curve",state.commit):
			cue.launched_at=state.commit
			cue.threat_source=ThreatSource.new(ThreatSource.Kind.ENEMY_MUZZLE,owner.spawn.id,owner.serial,cue.position_at(0.0),state.commit)
			curve_launched.emit(cue)
			_support_commit(owner,state.key,&"curve",state.commit,[],{"origin":cue.position_at(0.0),"emitter":owner.spawn.id})
			_cycle_curve_tail_until=maxf(_cycle_curve_tail_until,state.commit+GravityCurve.DURATION)
		else:
			_support_skip(owner,state.key,&"curve",state.commit,&"effect_canceled")
		_cycle_curves.remove_at(index)


## Re-use the exact original charge/commit intervals and projector. New
## activations have a distinct ID; immutable wave resources are not edited.
## The existing single-rail lane contract is preserved: a subsequent
## conflicting repeat misses that circuit instead of exposing an invisible
## second rail. The next circuit can take the same physical opportunity.
func _schedule_cycle_controllers(enemy:LiveEnemy)->void:
	var wave:=_encounter.waves[wave_index]
	var offset:=enemy.started_at-enemy.arrived_at
	for id in activations.keys():
		var original:Activation=activations[id]
		if original.owner!=enemy.spawn or original.repeated_cycle!=0:continue
		var repeat:=Activation.new()
		repeat.owner=enemy.spawn
		repeat.repeated_cycle=enemy.cycle_index
		repeat.source_serial=enemy.serial
		repeat.template_id=id
		repeat.start=original.start+offset
		repeat.boundary=original.boundary+offset
		var key:=StringName("%s__cycle_%d"%[id,enemy.cycle_index])
		if original.rail!=null:
			var rail:=original.rail.duplicate(false) as WaveDefinition.Rail
			rail.attack_id=key
			rail.warning_at+=offset
			for other in wave.rails+_cycle_rails:
				var prior:Activation=activations.get(other.attack_id)
				if prior!=null and (prior.blocked or prior.resolved and not prior.committed):continue
				if rail.warning_at<other.ends_at()-RunState.TIME_EPSILON and other.warning_at<rail.ends_at()-RunState.TIME_EPSILON:
					repeat.blocked=true
			repeat.rail=rail
			_cycle_rails.append(rail)
			_cycle_rail_slots[rail]=wave.rails.size()*enemy.cycle_index+wave.rails.find(original.rail)
			_rail_projector_by_resource[rail]=_rail_projector_by_resource.get(original.rail)
		elif original.volley!=null:
			var event:=original.volley.duplicate(false) as WaveDefinition.CurveEvent
			event.attack_id=key
			event.warning_at+=offset
			repeat.volley=event
			repeat.escort_at=original.escort_at+offset
		else:continue
		activations[key]=repeat


func _prune_cycle_controllers()->void:
	for id in activations.keys():
		var activation:Activation=activations[id]
		if activation.repeated_cycle<=0 or not activation.resolved:continue
		var end:float=_wave_started_at+activation.rail.ends_at() if activation.rail!=null else activation.boundary+GravityCurve.DURATION
		if activation.committed and not _due(end):continue
		if activation.rail!=null:
			_cycle_rails.erase(activation.rail)
			_cycle_rail_slots.erase(activation.rail)
			_rail_projector_by_resource.erase(activation.rail)
		activations.erase(id)


func rail_contact_slot(rail:WaveDefinition.Rail)->int:
	if rail==null:return -1
	if _cycle_rail_slots.has(rail):return _cycle_rail_slots[rail]
	return _encounter.waves[wave_index].rails.find(rail)


## Only actual surviving independent hulls earn each monotonic wave-stage
## unlock. Returning is not a new arrival; it cannot reset this clock.
func _update_cyclic_pressure()->void:
	var oldest:LiveEnemy
	for actor in live_enemies:
		if actor.cyclic and actor.health>0 and not actor.withdrawing() and actor.first_cycle_completed_at>=0.0:
			if oldest==null or actor.first_cycle_completed_at<oldest.first_cycle_completed_at:oldest=actor
	if oldest==null:return
	var desired:=CyclicPressureProof.allowance(_time-oldest.first_cycle_completed_at+RunState.TIME_EPSILON)
	while cycle_pressure_allowance<desired:
		cycle_pressure_allowance+=1
		cyclic_pressure_unlocked.emit(wave_index,oldest.serial,cycle_pressure_allowance,_time)


func _step_curves() -> void:
	var curves := _encounter.waves[wave_index].curves
	if curves.any(func(event):return event.cadence_repeat):
		_step_independent_curves(curves)
		return
	while _next_curve < curves.size():
		var event := curves[_next_curve]
		if activations.has(event.attack_id):
			_next_curve += 1
			continue
		if not _due(_wave_started_at + event.warning_at):
			return
		var enabled := event.emitter.is_empty() or live_enemies.any(
				func(enemy: LiveEnemy) -> bool: return enemy.spawn.id == event.emitter)
		if enabled and warning_curve == null:
			warning_curve = GravityCurve.new(event.mirrored)
			warning_curve.visual_source_owner = event.emitter
			if event.physical_origin:
				var owner:=_member(event.emitter,_time)
				if owner!=null:
					warning_curve.origin=owner.position
					if event.mirrored:warning_curve.origin.x=GravityCurve.FIELD_WIDTH-warning_curve.origin.x
					warning_curve.emitter_id=event.emitter
		if not enabled:
			warning_curve = null
		if not _due(_wave_started_at + event.warning_at + event.lead):
			return
		if warning_curve != null:
			if event.physical_origin:
				var owner:=_member(event.emitter,_time)
				if owner==null or owner.position.distance_to(warning_curve.position_at(0))>0.001:
					warning_curve=null
				else:warning_curve.launched_at=_wave_started_at+event.warning_at+event.lead
			if warning_curve != null:
				var muzzle := warning_curve.position_at(0.0)
				var commit := _wave_started_at + event.warning_at + event.lead
				if event.physical_origin:
					var launcher := _member(event.emitter, _time)
					warning_curve.threat_source = ThreatSource.new(ThreatSource.Kind.ENEMY_MUZZLE, launcher.spawn.id, launcher.serial, muzzle, commit)
					var key:=StringName("curve_%d"%_next_curve)
					if not _support_permits(launcher,key,&"curve",commit):
						warning_curve=null
						_next_curve+=1
						continue
					curve_launched.emit(warning_curve)
					_support_commit(launcher,key,&"curve",commit,[],{"origin":muzzle,"emitter":launcher.spawn.id})
				else:
					var launcher_id := StringName("%s/%d/gravity_emitter/%d" % [_encounter.id, wave_index, _next_curve])
					warning_curve.threat_source = ThreatSource.new(ThreatSource.Kind.WORLD_FIXTURE, launcher_id, _next_curve, muzzle, commit)
					curve_launched.emit(warning_curve)
		warning_curve = null
		_next_curve += 1


func visible_curve_warnings()->Array[GravityCurve]:
	var result:Array[GravityCurve]=[]
	if not _pending_physical_curves.is_empty():
		for cue in _pending_physical_curves.values():result.append(cue)
	elif warning_curve!=null:result.append(warning_curve)
	for state in _cycle_curves:
		if state.cue!=null and not state.canceled:result.append(state.cue)
	return result

## Overlapping independent physical Lens cues. Each pending curve has
## a separate locked actual muzzle and complete warning before launch.
func _step_independent_curves(curves:Array[WaveDefinition.CurveEvent])->void:
	while _next_curve<curves.size():
		var event:=curves[_next_curve]
		if activations.has(event.attack_id):_next_curve+=1;continue
		if not _due(_wave_started_at+event.warning_at):break
		var owner:=_member(event.emitter,_time)
		if owner!=null or event.emitter.is_empty():
			var cue:=GravityCurve.new(event.mirrored)
			cue.visual_source_owner=event.emitter;cue.emitter_id=event.emitter
			if event.physical_origin and owner!=null:
				cue.origin=owner.position
				if event.mirrored:cue.origin.x=GravityCurve.FIELD_WIDTH-cue.origin.x
			_pending_physical_curves[_next_curve]=cue
		_next_curve+=1
	for index in _pending_physical_curves.keys():
		var event:=curves[index];var cue:GravityCurve=_pending_physical_curves[index]
		var owner:=_member(event.emitter,_time)
		if owner==null and not event.emitter.is_empty():
			_pending_physical_curves.erase(index)
			continue
		var commit:=_wave_started_at+event.warning_at+event.lead
		if not _due(commit):continue
		var muzzle:=cue.position_at(0)
		var key:=StringName("curve_%d"%index)
		if event.physical_origin:
			if owner!=null and owner.position.distance_to(muzzle)<=.001 and _support_permits(owner,key,&"curve",commit):
				cue.launched_at=commit
				cue.threat_source=ThreatSource.new(ThreatSource.Kind.ENEMY_MUZZLE,owner.spawn.id,owner.serial,muzzle,commit)
				curve_launched.emit(cue)
				_support_commit(owner,key,&"curve",commit,[],{"origin":muzzle,"emitter":owner.spawn.id})
		else:
			var projector:WorldProjector=_curve_projector_by_index.get(index)
			if projector!=null:
				cue.launched_at=commit
				cue.threat_source=ThreatSource.new(ThreatSource.Kind.WORLD_FIXTURE,projector.id,index,muzzle,commit)
				curve_launched.emit(cue)
		_pending_physical_curves.erase(index)
	warning_curve=_pending_physical_curves.values()[0] if not _pending_physical_curves.is_empty() else null


func repair_target(mender: LiveEnemy) -> LiveEnemy:
	for escort in live_enemies:
		if escort.spawn.id == mender.spawn.escort_id and escort.visibility >= 1.0 and escort.position.distance_to(mender.position) <= mender.spawn.repair_range:
			return escort
	return null


const Wellwright:=preload("res://combat/strategy/wellwright_pattern.gd")

func _resolve_wellwright(enemy:LiveEnemy)->void:
	if enemy.withdrawing() or enemy.returning() or enemy.visibility<1.0 or enemy.position.y<0.0:return
	if enemy.spawn.firing_rate_multiplier==2:
		_resolve_faster_wellwright(enemy)
		return
	if not enemy.lane_locked and _due(enemy.next_attack_at-Wellwright.WARNING):
		enemy.lane_locked=true;enemy.lane_origin=enemy.position
	if enemy.lane_locked and _due(enemy.next_attack_at):
		if enemy.position.distance_to(enemy.lane_origin)<=.01:
			var pulse:=Mine.new()
			pulse.field_pulse_index=enemy.lane_index
			pulse.spawn=enemy.spawn
			pulse.origin=Wellwright.lens(enemy.lane_origin,enemy.radius,enemy.lane_index)
			pulse.active_at=_time
			pulse.ends_at=_time+Wellwright.DURATION
			pulse.active=true
			pulse.deploying_enemy_id=enemy.spawn.id
			pulse.threat_source=ThreatSource.new(ThreatSource.Kind.ENEMY_MUZZLE,enemy.spawn.id,enemy.serial,pulse.origin,_time)
			mines.append(pulse)
		enemy.lane_locked=false
		enemy.lane_index+=1
		enemy.next_attack_at=enemy.next_attack_at+Wellwright.INTERVAL*enemy.spawn.firing_interval_scale if enemy.lane_index<Wellwright.COUNT else INF

## Independent visible cue record per real pulse, including the 0.1s
## overlap of consecutive full-duration tells. Death removes uncommitted
## cues with their physical owner; committed field pulses remain.
func _resolve_faster_wellwright(enemy:LiveEnemy)->void:
	var count:=Wellwright.count(2)
	while enemy.well_warning_index<count:
		var fire:=enemy.started_at+Wellwright.clock(enemy.spawn.attack_at_seconds,enemy.well_warning_index,2,enemy.spawn.firing_interval_scale)
		if not _due(fire-Wellwright.WARNING):break
		enemy.well_pending.append({"at":fire,"center":enemy.position,"index":Wellwright.phase(enemy.well_warning_index,2)})
		enemy.well_warning_index+=1
	while not enemy.well_pending.is_empty() and _due(enemy.well_pending[0].at):
		var cue:Dictionary=enemy.well_pending.pop_front()
		if enemy.position.distance_to(cue.center)<=.01:
			var pulse:=Mine.new()
			pulse.field_pulse_index=cue.index; pulse.spawn=enemy.spawn
			pulse.origin=Wellwright.lens(cue.center,enemy.radius,cue.index)
			pulse.active_at=_time;pulse.ends_at=_time+Wellwright.DURATION;pulse.active=true
			pulse.deploying_enemy_id=enemy.spawn.id
			pulse.threat_source=ThreatSource.new(ThreatSource.Kind.ENEMY_MUZZLE,enemy.spawn.id,enemy.serial,pulse.origin,_time)
			mines.append(pulse)
		enemy.lane_index+=1
	enemy.next_attack_at=enemy.started_at+Wellwright.clock(enemy.spawn.attack_at_seconds,enemy.lane_index,2,enemy.spawn.firing_interval_scale) if enemy.lane_index<count else INF

func resolve_specials() -> void:
	# Projectile damage for this step has already been applied.
	for enemy in live_enemies:
		if enemy.returning():continue
		if pending_pairs.has(enemy.spawn.id) and _due(enemy.next_attack_at):
			enemy.spent = true
			var children:Array=pending_pairs[enemy.spawn.id]
			var admitted:Array[StringName]=[]
			for child in children:admitted.append(child.id)
			if not _support_permits(enemy,&"call",&"call",_time):
				pending_pairs.erase(enemy.spawn.id);continue
			if enemy.spawn.convoy_deployment:
				var bay:=enemy.route.position_at(enemy.spawn.attack_at_seconds)
				if not enemy.position.is_equal_approx(bay):
					validation_errors.append("Convoy release origin changed")
					pending_pairs.erase(enemy.spawn.id);continue
				for child in children:
					var origin:=bay
					if enemy.definition.model_id==&"brood_carrier":
						var pattern:=preload("res://combat/strategy/brood_carrier_pattern.gd")
						origin=pattern.bay(bay,enemy.radius,enemy.spawn.reinforcement_ids.find(child.id))
					_committed_convoy_bays[child.id]={"serial":enemy.serial,"origin":origin}
				convoy_deployed.emit(enemy.spawn.id,enemy.serial,bay,admitted)
			var upcoming := _spawns.slice(_next_spawn)
			upcoming.append_array(children)
			upcoming.sort_custom(_spawn_before)
			_spawns = upcoming
			_next_spawn = 0
			pending_pairs.erase(enemy.spawn.id)
			_support_commit(enemy,&"call",&"call",_time,admitted,{"reserved_count":admitted.size()})
	for enemy in live_enemies:
		if enemy.returning():continue
		if enemy.definition.behavior==Enemy.Behavior.WELLWRIGHT:
			_resolve_wellwright(enemy)
			continue
		if enemy.definition.behavior in [Enemy.Behavior.MENDER, Enemy.Behavior.MINE_LAYER, Enemy.Behavior.BROADSIDE]:
			if not enemy.spent and enemy.warned_attack_at != enemy.next_attack_at and _due(enemy.next_attack_at - SPECIAL_WARNING):
				enemy.warned_attack_at = enemy.next_attack_at
				special_warning.emit(enemy.definition.behavior)
		if enemy.spent or not _due(enemy.next_attack_at):
			continue
		match enemy.definition.behavior:
			Enemy.Behavior.MENDER:
				enemy.spent = true
				var escort := repair_target(enemy)
				if escort and _support_permits(enemy,&"repair",&"repair",_time):
					var before:=escort.health
					var amount := floori(escort.max_health * enemy.spawn.repair_fraction)
					escort.health = mini(escort.max_health, escort.health + amount)
					_support_commit(enemy,&"repair",&"repair",_time,[escort.spawn.id],{"before":before,"after":escort.health,"bound":amount,"max_health":escort.max_health})
				elif escort==null:_support_skip(enemy,&"repair",&"repair",_time,&"recipient_absent")
			Enemy.Behavior.MINE_LAYER:
				var mine_slot:=enemy.lane_index
				enemy.lane_index+=1
				enemy.spent=enemy.lane_index>=enemy.spawn.firing_rate_multiplier
				var mine_action:=&"mine" if mine_slot==0 else &"mine_2"
				var deployed_at:=enemy.next_attack_at
				if not enemy.spent:enemy.next_attack_at=enemy.started_at+enemy.spawn.second_mine_clock()
				if not _support_permits(enemy,mine_action,&"mine",_time):continue
				var mine := Mine.new()
				mine.spawn = enemy.spawn
				mine.origin = enemy.position + Vector2.DOWN * (enemy.radius + 22)
				mine.active_at = deployed_at + enemy.spawn.mine_fuse
				mine.ends_at = mine.active_at + enemy.spawn.mine_duration
				mine.deploying_enemy_id = enemy.spawn.id
				var mine_id := StringName("%s/%d/mine/%s" % [_encounter.id, wave_index, enemy.spawn.id])
				if mine_slot>0:mine_id=StringName(String(mine_id)+"__rate2")
				if enemy.cycle_index>0:mine_id=StringName(String(mine_id)+"__cycle_%d"%enemy.cycle_index)
				mine.threat_source = ThreatSource.new(ThreatSource.Kind.MINE, mine_id, enemy.serial, mine.origin, deployed_at)
				mines.append(mine)
				_support_commit(enemy,mine_action,&"mine",_time,[],{"mine_id":mine_id,"origin":mine.origin,"active_at":mine.active_at,"ends_at":mine.ends_at})
	for index in range(mines.size()-1, -1, -1):
		var mine := mines[index]
		if _due(mine.ends_at):
			mines.remove_at(index)
		else:
			mine.active = _due(mine.active_at)


func defuse(from: Vector2, to: Vector2) -> bool:
	for mine in mines:
		if mine.contact_fraction(from, to) >= 0.0:
			remove_defused_mine(mine)
			return true
	return false


func remove_defused_mine(mine: Mine) -> void:
	if mines.has(mine) and not mine.active and mine.field_pulse_index<0:
		mines.erase(mine)
		if mine.spawn == null:
			return
		objective_fact.emit(_encounter.waves[wave_index].id, mine.spawn.id, &"mine_defused", -1, 0, &"")


func field_shield_active(enemy:LiveEnemy)->bool:
	if enemy.spawn.expert_defense_cycles>0:return not core_is_open(enemy)
	return not enemy.rail_panel_opened and enemy.spawn.field_shield_seconds>0.0 and _time<enemy.started_at+enemy.spawn.field_shield_seconds

func can_damage(enemy: LiveEnemy) -> bool:
	if enemy.returning() and not _field.has_point(enemy.position):return false
	# Explicit physical source actors cannot be destroyed from below while the
	# physical hull is still outside its visible field.
	if enemy.definition.model_id in [&"barge",&"wellwright",&"pylon",&"grappler",&"scout",&"dreadnought",&"broadside",&"bulwark"] and not _field.has_point(enemy.position):return false
	# Explicit variant only: completely off-field/hidden source cannot
	# create a danger cue the player cannot see.
	if enemy.volatile_selected and (enemy.withdrawing() or not _field.has_point(enemy.position)):return false
	return not field_shield_active(enemy) and enemy.visibility >= 1.0 and protecting_relay(enemy) == null and (enemy.definition.behavior != Enemy.Behavior.BASTION or core_is_open(enemy))


# Candidate-only actual hostile rail penetration of its declared small
# expendable panel. It is not a player kill and cannot create player
# score, reward, objective, adaptive pickup or mastery credit.
func damage_rail_panel(panel:LiveEnemy,source,amount:int)->bool:
	if panel not in live_enemies or panel.spawn.demo_rail_panel_for.is_empty() or source==null or source.authored_id!=panel.spawn.demo_rail_panel_for or panel.required or not panel.spawn.reward_id.is_empty() or panel.radius>15.0 or amount<=0:return false
	if not live_enemies.any(func(a):return a.serial==source.instance_serial and a.spawn.id==source.authored_id and a.spawn.demonstration_module==&"rail_capacitor"):return false
	# The paired panel's own field releases at the physical rear
	# contact of its exact source. Player fire cannot remove the
	# demonstration panel in the preceding tick.
	panel.rail_panel_opened=true
	if not can_damage(panel):return false
	panel.health=maxi(0,panel.health-amount)
	if panel.health==0:
		if _cyclic_flights:authored_panel_removed.emit(wave_index,panel.spawn.id,panel.serial)
		live_enemies.erase(panel)
	return true


func damage(enemy: LiveEnemy, amount: int) -> void:
	if not live_enemies.has(enemy) or amount<=0:return
	if not can_damage(enemy):
		if field_shield_active(enemy) and enemy.visibility>=1.0:enemy.field_shield_hit_at=_time
		return
	enemy.health = maxi(0, enemy.health - amount)
	authored_enemy_hit.emit(wave_index, enemy.spawn.id, enemy.serial)
	if enemy.definition.behavior == Enemy.Behavior.SCREEN_GUARD and enemy.plate_normal.is_zero_approx() and enemy.opening_index >= 0:
		objective_fact.emit(_encounter.waves[wave_index].id, enemy.spawn.id, &"opening_damage", enemy.serial, enemy.opening_index, &"")
	if enemy.health == 0:
		if _volatile_deaths!=null and enemy.volatile_selected:
			var record:Dictionary=_volatile_deaths.arm(enemy,_time)
			if not record.is_empty():volatile_armed.emit(record)
			else:validation_errors.append("Volatile lethal source disagrees with certified slot")
		if enemy.class_plan!=null:enemy.class_plan.interrupt(&"lethal_hit")
		if enemy.support_plan!=null:enemy.support_plan.interrupt(&"lethal_hit")
		for activation:Activation in activations.values():
			if activation.owner==enemy.spawn:activation.disabled_by_hit=true
		if enemy.definition.behavior == Enemy.Behavior.MENDER and not enemy.spent:
			objective_fact.emit(_encounter.waves[wave_index].id, enemy.spawn.id, &"before_repair", enemy.serial, 0, &"")
		if pending_pairs.has(enemy.spawn.id):
			objective_fact.emit(_encounter.waves[wave_index].id, enemy.spawn.id, &"before_call", enemy.serial, 0, &"")
		pending_pairs.erase(enemy.spawn.id)
		if _commander_orders!=null:_commander_orders.removed(enemy,_time,live_enemies)
		if _return_reserve!=null:_return_reserve.track_kill(enemy,_time)
		live_enemies.erase(enemy)
		_begin_group_withdrawal(enemy)
		enemy_defeated.emit(enemy.serial)
		authored_enemy_defeated.emit(wave_index, enemy.spawn.id, enemy.position)
		var previous_lethal:=_equipment_lethal_actor
		_equipment_lethal_actor=enemy
		var moved := sector_recovery(enemy.spawn.id)
		if physical_equipment_recovery and not moved.is_empty() and _equipment_recovery_allowed(moved.id,enemy.spawn.id,enemy.serial):
			recovery_capsule_spawned.emit(moved.id, moved.label, enemy.position, &"kill")
		# Compare the actual lethal hit against the authored first attack
		# boundary, not the next volley after a prior attack has fired.
		priority_defeated.emit(_encounter.waves[wave_index].id, enemy.spawn.id,
			enemy.cycle_index==0 and not _due(enemy.command_first_at if enemy.command_first_at>=0.0 else enemy.arrived_at + enemy.spawn.attack_at_seconds))

		if not enemy.spawn.reward_id.is_empty():
			_award_reward(enemy.spawn.reward_id, enemy.position, &"kill", enemy.spawn.id,enemy.serial)
		if strict_physical_rewards:
			var rewards: Array = physical_reward_plan.get(_encounter.waves[wave_index].id, {}).get(enemy.spawn.id, [])
			for reward_id: StringName in rewards:
				_award_reward(reward_id, enemy.position, &"kill", enemy.spawn.id,enemy.serial)
		_equipment_lethal_actor=previous_lethal



func _begin_group_withdrawal(coordinator: LiveEnemy) -> void:
	for sequence in sequences:
		var group := sequence.group
		if group.coordinator != coordinator.spawn.id or group.withdraw_on_coordinator_loss.is_empty():
			continue
		var count := 0
		for escort in live_enemies:
			if escort.spawn.id not in group.withdraw_on_coordinator_loss or escort.spawn.id not in group.escorts or escort.required or escort.cyclic or escort.withdrawing() or (escort.route.exits_on_completion and not group.finite_exit_withdrawal) or not escort.spawn.reward_id.is_empty() or escort.definition.behavior != Enemy.Behavior.TARGET:
				continue
			escort.withdraw_at = _time
			escort.withdraw_from = escort.position
			var side := _field.position.x - escort.definition.sprite_size if escort.position.x < _field.get_center().x else _field.end.x + escort.definition.sprite_size
			escort.withdraw_to = Vector2(side, maxf(0.0, escort.position.y - 100.0))
			count += 1
		sequence.pending = null
		if count > 0:
			withdrawal_notices.append({"position": coordinator.position, "until": _time + WITHDRAW_SECONDS, "count": count})
		if group.firing_rate_multiplier==1:break


func clear_blockers() -> Array[LiveEnemy]:
	return live_enemies.filter(func(enemy: LiveEnemy) -> bool: return not enemy.withdrawing())


## Only controls optional presentation. Never mutates the authored attack
## clock, geometry, or any previously emitted projectile.
static func intent_jammed(enemy: LiveEnemy, enemies: Array[LiveEnemy]) -> bool:
	if not enemy.spawn.jammed_intent: return false
	if enemy.spawn.jammer_source_id.is_empty(): return true
	return enemies.any(func(owner: LiveEnemy): return owner.spawn.id == enemy.spawn.jammer_source_id and owner.visibility >= 1.0 and not owner.withdrawing() and not owner.returning() and owner.health > 0)


static func active_jammer(owner: LiveEnemy, enemies: Array[LiveEnemy]) -> bool:
	return owner.visibility >= 1.0 and not owner.returning() and owner.health > 0 and enemies.any(func(enemy: LiveEnemy): return enemy.spawn.jammer_source_id == owner.spawn.id and enemy.spawn.jammed_intent)


# Physical plate belongs to this one ordinary, visible Bulwark. Neither
# the owner nor the ally is globally immune; a shot must actually meet it.
func bulwark_ally(owner:LiveEnemy)->LiveEnemy:
	if owner==null or owner.definition.behavior!=Enemy.Behavior.BULWARK or owner not in live_enemies or owner.health<=0 or owner.visibility<1.0 or owner.withdrawing() or owner.returning() or owner.spawn.protected_spawn_ids.size()!=1:return null
	var age:=_time-owner.started_at
	var begin:=owner.spawn.protection_starts_at_seconds
	if age<begin or age>=begin+owner.spawn.protection_seconds:return null
	var pattern:=preload("res://combat/strategy/bulwark_pattern.gd")
	for ally in live_enemies:
		if ally.spawn.id==owner.spawn.protected_spawn_ids[0] and ally.health>0 and ally.visibility>=1.0 and not ally.withdrawing() and pattern.covers(owner.position,owner.radius,ally.position,ally.radius):return ally
	return null


func protecting_relay(enemy: LiveEnemy) -> LiveEnemy:
	for relay in live_enemies:
		if relay.visibility < 1.0 or relay.returning() or relay.definition.behavior != Enemy.Behavior.RELAY or not (relay.spawn.protected_spawn_ids if relay.command_protected_ids.is_empty() else relay.command_protected_ids).has(enemy.spawn.id):
			continue
		var start := relay.started_at + relay.spawn.protection_starts_at_seconds
		if _due(start) and not _due(start + relay.spawn.protection_seconds):
			return relay
	return null


func core_is_open(enemy: LiveEnemy) -> bool:
	if enemy.spawn.expert_defense_cycles>0 and enemy.expert_defense_commits>=enemy.spawn.expert_defense_cycles:return true
	return not _due(enemy.core_open_until)


func terminal_scene() -> PackedScene:
	return _encounter.waves[wave_index].terminal_encounter if wave_index < _encounter.waves.size() else null


func has_ambushes() -> bool:
	return not _ambushes.is_empty()


## Presentation-only precommit cue for the one evidenced wide gantry rail.
## Never use this as a collision, budget, or activation authority. The
## ordinary current_rail() remains the only committed rail query.
func precommit_rail_width() -> WaveDefinition.Rail:
	if _strategy_manifest.is_empty() or _strategy_manifest.get("route") != "dead_colony" or not is_same(_strategy_manifest.get("encounter"), _encounter):
		return null
	if wave_index < 0 or wave_index >= _encounter.waves.size() or lab_packet_finished:
		return null
	var wave := _encounter.waves[wave_index]
	if wave.id != &"r19_gantry_rail":
		return null
	for rail in wave.rails:
		if rail.attack_id.is_empty() or not activations.has(rail.attack_id):
			continue
		var activation: Activation = activations[rail.attack_id]
		if activation.rail != rail or not activation.charging or activation.resolved or activation.committed or not _due(activation.start) or _due(activation.boundary):
			continue
		var owner := _member(activation.owner.id, _time)
		if owner == null or owner.health <= 0 or owner.visibility < 1.0 or not _field.has_point(owner.position) or owner.definition.behavior != Enemy.Behavior.RAIL_TENDER or not rail.owned_by(owner.spawn.controlled_attack_id):
			continue
		var projector := rail_projector(rail)
		if projector == null or projector not in world_projectors or projector.id.is_empty() or projector.kind != WorldProjector.Kind.RAIL or not _field.has_point(projector.muzzle) or not projector.muzzle.is_equal_approx(Vector2((rail.left + rail.right) * 0.5, 0.0)):
			continue
		return rail
	return null


func current_rail() -> WaveDefinition.Rail:
	if wave_index < _encounter.waves.size():
		for rail in _encounter.waves[wave_index].rails+_cycle_rails:
			if activations.has(rail.attack_id) and not activations[rail.attack_id].committed:
				continue
			if _due(_wave_started_at + rail.warning_at) and not _due(_wave_started_at + rail.ends_at()):
				return rail
	return null


func rail_active(rail: WaveDefinition.Rail) -> bool:
	return _due(_wave_started_at + rail.active_at())


func resolve_clear(terminal_destroyed := false) -> void:
	if lab_packet_finished or not validation_errors.is_empty() or wave_index >= _encounter.waves.size():
		return
	if terminal_scene() != null and not terminal_destroyed:
		return
	if _return_reserve!=null and _return_reserve.waiting_retreat(live_enemies):return
	if _cyclic_flights and live_enemies.any(func(enemy):return enemy.withdrawing()):return
	if not pending_pairs.is_empty() or _next_spawn < _spawns.size() or not clear_blockers().is_empty() or not mines.is_empty():
		return

	if _pending_authored_hazard():
		return
	if budget != null and not private_lab_terminal_only:
		if not terminal_destroyed and not _safe_boundary.call():
			return
		if not budget.settle(wave_index, terminal_destroyed):
			return
	if _existing_class_plans!=null:_existing_class_plans.close()
	if _support_role_plans!=null:_support_role_plans.close()
	if _commander_orders!=null:_commander_orders.close()
	# A cleared wave never carries disengaging actors into the next wave.
	# Already committed linked bolts are independent of these actors.
	live_enemies.clear()
	var cleared_index := wave_index
	var cleared_wave := _encounter.waves[cleared_index]
	if _lab_packet_index>=0 and cleared_index==_lab_packet_end:
		# No next wave and no terminal/campaign authorization. The ordinary
		# settlement above is the only debit recorded for this test.
		lab_packet_finished=true
		wave_cleared.emit(cleared_index)
		return
	wave_index += 1
	if wave_index < _encounter.waves.size():
		_begin_wave()
	wave_cleared.emit(cleared_index)
	if not cleared_wave.clear_reward_id.is_empty():
		if not strict_physical_rewards:
			_award_reward(cleared_wave.clear_reward_id, cleared_wave.clear_reward_position, &"clear", cleared_wave.id)
	wave_changed.emit(wave_index, _encounter.waves.size())


# Single source of truth for both clear and the presentation-only hint.
func _pending_authored_hazard() -> bool:
	if _cyclic_flights and not _due(_cycle_curve_tail_until):return true
	for activation:Activation in activations.values():
		if activation.repeated_cycle>0 and activation.committed:
			if activation.rail!=null and not _due(_wave_started_at+activation.rail.ends_at()):return true
			if activation.volley!=null and not _due(activation.boundary+GravityCurve.DURATION):return true
	if _volatile_deaths!=null and _volatile_deaths.blocks_clear():return true
	if belt.blocks_clear(_time):
		return true
	var wave := _encounter.waves[wave_index]
	if not _due(_wave_started_at + wave.minimum_survival_seconds):
		return true
	for event in wave.curves:
		var activation := activations.get(event.attack_id) as Activation
		if activation != null and activation.resolved and not activation.committed:
			continue
		if not _due(_wave_started_at + event.warning_at + event.lead + GravityCurve.DURATION):
			return true
	for rail in wave.rails:
		var activation := activations.get(rail.attack_id) as Activation
		if activation != null and activation.resolved and not activation.committed:
			continue
		if not _due(_wave_started_at + rail.ends_at()):
			return true
	return false


func visible_clear_hint() -> Dictionary:
	if not validation_errors.is_empty() or wave_index >= _encounter.waves.size() or terminal_scene() != null:
		return {}
	if not pending_pairs.is_empty() or _next_spawn < _spawns.size() or _pending_authored_hazard():
		return {}
	var blockers := clear_blockers()
	if blockers.size() == 1 and mines.is_empty():
		var carrier := blockers[0]
		if carrier.required and carrier.visibility >= 1.0:
			return {"kind": &"carrier", "position": carrier.position, "radius": carrier.radius}
	if blockers.is_empty() and mines.size() == 1:
		var mine := mines[0]
		return {"kind": &"active_mine" if mine.active else &"arming_mine", "position": mine.origin, "radius": Mine.RADIUS}
	return {}


func _park_zero_time_projectors() -> void:
	startup_projectors.clear()
	for index in _encounter.waves.size():
		var wave := _encounter.waves[index]
		for i in wave.curves.size():
			var event := wave.curves[i]
			if event.warning_at > 0.0 or event.physical_origin or not event.emitter.is_empty():
				continue
			if not event.attack_id.is_empty() and wave.spawns.any(func(spawn: Spawn) -> bool: return spawn.controlled_attack_id == event.attack_id):
				continue
			var anchor := GravityCurve.new(event.mirrored).position_at(0.0)
			if startup_projectors.any(func(projector: WorldProjector) -> bool: return projector.muzzle == anchor):
				continue
			var key := StringName("%s/%d/gravity_emitter/%d" % [_encounter.id, index, i])
			startup_projectors.append(WorldProjector.new(key, anchor, WorldProjector.Kind.CURVE))


func _set_world_projectors(wave: WaveDefinition) -> void:
	world_projectors.clear()
	_curve_projector_by_index.clear()
	_rail_projector_by_resource.clear()
	for i in wave.rails.size():
		var rail := wave.rails[i]
		if not rail.cadence_parent_id.is_empty():
			for earlier in i:
				var prior:=wave.rails[earlier]
				if prior.attack_id==rail.cadence_parent_id and _rail_projector_by_resource.has(prior):
					_rail_projector_by_resource[rail]=_rail_projector_by_resource[prior]
					break
			if _rail_projector_by_resource.has(rail):continue
		var key := StringName("%s/%d/rail_emitter/%d" % [_encounter.id, wave_index, i])
		var mouth := Vector2((rail.left + rail.right) * 0.5, 0)
		var projector := WorldProjector.new(key, mouth, WorldProjector.Kind.DEBRIS_HATCH if rail.debris_passage else WorldProjector.Kind.RAIL)
		world_projectors.append(projector)
		_rail_projector_by_resource[rail] = projector
	for i in wave.curves.size():
		var event := wave.curves[i]
		if event.physical_origin or activations.has(event.attack_id):
			continue
		# A repeated remotely controlled shot uses the exact existing
		# projector, not a second artwork or a displaced physical source.
		if event.cadence_repeat:
			for earlier in i:
				var prior:=wave.curves[earlier]
				if not prior.cadence_repeat and prior.emitter==event.emitter and prior.mirrored==event.mirrored and _curve_projector_by_index.has(earlier):
					_curve_projector_by_index[i]=_curve_projector_by_index[earlier]
					break
			if _curve_projector_by_index.has(i):continue
		var curve := GravityCurve.new(event.mirrored)
		var key := StringName("%s/%d/gravity_emitter/%d" % [_encounter.id, wave_index, i])
		var projector := WorldProjector.new(key, curve.position_at(0.0), WorldProjector.Kind.CURVE)
		world_projectors.append(projector)
		_curve_projector_by_index[i] = projector


func rail_projector(rail: WaveDefinition.Rail) -> WorldProjector:
	return _rail_projector_by_resource.get(rail)


func _begin_wave() -> void:
	cycle_pressure_allowance=CyclicPressureProof.BASE
	var wave := _encounter.waves[wave_index]
	if _return_reserve!=null:wave=_return_reserve.begin(wave,_time)
	if _existing_class_plans!=null:_existing_class_plans.begin(wave)
	if _support_role_plans!=null:_support_role_plans.begin(wave,_time)
	if _volatile_deaths!=null:_volatile_deaths.begin(wave)
	if _commander_orders!=null:_commander_orders.begin(wave,_time)
	if budget != null and not private_lab_terminal_only and not budget.commit(wave_index, wave.id):
		validation_errors.append("C21 packet commit disagrees with settled budget")
		return
	activations.clear()
	for spawn in wave.spawns:
		if spawn.controlled_attack_id.is_empty():
			continue
		var activation := Activation.new()
		activation.owner = spawn
		for rail in wave.rails:
			if rail.attack_id == spawn.controlled_attack_id:
				activation.rail = rail
				activation.start = _time + spawn.at_seconds + spawn.attack_at_seconds
				activation.boundary = _time + rail.warning_at
		for volley in wave.curves:
			if volley.attack_id == spawn.controlled_attack_id:
				activation.volley = volley
				for escort in wave.spawns:
					if escort.id == spawn.escort_id:
						activation.escort_at = _time + escort.at_seconds
						break
				activation.start = _time + volley.warning_at
				activation.boundary = activation.start + volley.lead
		activations[spawn.controlled_attack_id] = activation
		for rail in wave.rails:
			if rail.cadence_parent_id!=spawn.controlled_attack_id:continue
			var repeated_activation:=Activation.new();repeated_activation.owner=spawn;repeated_activation.rail=rail
			repeated_activation.start=_time+rail.warning_at-rail.cadence_charge_seconds
			repeated_activation.boundary=_time+rail.warning_at
			activations[rail.attack_id]=repeated_activation
		for volley in wave.curves:
			if not volley.cadence_repeat or volley.cadence_parent_id!=spawn.controlled_attack_id:continue
			var repeated_activation:=Activation.new();repeated_activation.owner=spawn;repeated_activation.volley=volley
			for escort in wave.spawns:
				if escort.id==spawn.escort_id:repeated_activation.escort_at=_time+escort.at_seconds;break
			repeated_activation.start=_time+volley.warning_at
			repeated_activation.boundary=repeated_activation.start+volley.lead
			activations[volley.attack_id]=repeated_activation
	_set_world_projectors(wave)
	sequences.clear()
	_next_curve = 0
	warning_curve = null
	_pending_physical_curves.clear()
	_cycle_curves.clear()
	_cycle_curve_tail_until=-INF
	_cycle_rails.clear()
	_cycle_rail_slots.clear()
	for group in wave.groups:
		if group.firing_rate_multiplier==2:
			var members:={}
			for actor in wave.spawns:members[actor.id]=actor
			var leader:Spawn=members[group.coordinator]
			var leader_end:=leader.at_seconds+(_catalog.routes[leader.route_id] as Route).travel_seconds
			for i in group.escorts.size():
				var actor:Spawn=members[group.escorts[i]]
				var end_at:=minf(leader_end,actor.at_seconds+(_catalog.routes[actor.route_id] as Route).travel_seconds)
				var held:=not group.finite_exit_withdrawal
				var clocks:Array[float]=[]
				if not held:clocks=group.clocks(i,end_at,2)
				if not held and clocks.is_empty():continue
				var sequence:=Sequence.new()
				sequence.group=group;sequence.index=i
				sequence.due=_time+(group.first_cue+i*group.lead if held else float(clocks[0])-group.lead)
				sequence.repeat_period=(float(group.escorts.size())*group.lead+group.rest)*.5
				sequence.last_fire=INF if held else _time+float(clocks.back())
				sequences.append(sequence)
		else:
			var sequence := Sequence.new()
			sequence.group = group
			sequence.due = _time + group.first_cue
			sequences.append(sequence)
	_wave_started_at = _time
	_next_wave_drop = 0
	_next_spawn = 0
	_clear = _catalog.clears[wave.clear_id] as Clear
	_ambushes.clear()
	for event in wave.ambushes:
		_ambushes[event.spawn_id] = event
	_spawns = wave.spawns.duplicate()
	belt.begin(wave, _time)
	for event in wave.escort_releases:
		_spawns.erase(belt.scene_spawns[event.escort_id])
	pending_pairs.clear()
	_committed_convoy_bays.clear()
	for owner in wave.spawns:
		if owner.reinforcement_ids.is_empty():
			continue
		var pair: Array[Spawn] = []
		for member in wave.spawns:
			if member.id in owner.reinforcement_ids:
				pair.append(member)
				_spawns.erase(member)
		pending_pairs[owner.id] = pair
	_spawns.sort_custom(_spawn_before)


func belt_member(id: StringName):
	return _member(id, _time)


func belt_route(id: StringName):
	return _catalog.routes[id]


func _release_belt_escort(spawn: Spawn) -> void:
	var upcoming := _spawns.slice(_next_spawn)
	upcoming.append(spawn)
	upcoming.sort_custom(_spawn_before)
	_spawns = upcoming
	_next_spawn = 0


func resolve_belt() -> void:
	if _support_role_plans==null:
		belt.resolve(_time,belt_member,_release_belt_escort)
		return
	var pending:Array[StringName]=[]
	for state in belt.tethers+belt.releases:
		if not state.resolved:pending.append(state.event.id)
	var permit:=func(owner:StringName,id:StringName,effect:StringName,time:float):return _support_permits(_member(owner,_time),id,effect,time)
	belt.resolve(_time,belt_member,_release_belt_escort,permit)
	for state in belt.tethers:
		if state.event.id not in pending or not state.resolved:continue
		var e=state.event
		var key:StringName=state.get("template_id",e.id)
		if state.committed:
			_support_commit(_member(e.owner_id,_time),key,&"tether",belt.wave_started+e.active_at(),[e.anchor_id],{"ends_at":belt.wave_started+e.ends_at(),"anchor":e.anchor_id})
		elif state.get("cycle",0)>0:
			var owner:=_member(e.owner_id,_time)
			if owner!=null and owner.cycle_index==state.cycle and _due(belt.wave_started+e.active_at()):
				_support_skip(owner,key,&"tether",belt.wave_started+e.active_at(),&"effect_canceled")
	for state in belt.releases:
		if state.event.id in pending and state.committed:
			var e=state.event
			_support_commit(_member(e.owner_id,_time),e.id,&"carry",belt.wave_started+e.release_at,[e.escort_id],{"origin":state.origin,"escort":e.escort_id})


func _spawn_before(a: Spawn, b: Spawn) -> bool:
	return a.at_seconds < b.at_seconds or (a.at_seconds == b.at_seconds and a.id < b.id)


func _due(seconds: float) -> bool:
	return _time + RunState.TIME_EPSILON >= seconds


func _award_reward(reward_id: StringName, position: Vector2, proof := &"timed", source := &"",serial:=-1) -> void:
	if strict_physical_rewards and (proof != &"kill" or source.is_empty()):
		return
	var reward := _catalog.rewards[reward_id] as Reward
	if reward.unlock_id.is_empty() or reward.drops_pickup_with_recovery:
		pickup_origin_context={"proof":proof,"source":source,"position":position}
		if strict_physical_rewards: pickup_origin_context.wave_id = _encounter.waves[wave_index].id
		pickup_spawned.emit(reward.kind, position)
		pickup_origin_context={}
	if not reward.unlock_id.is_empty():
		if not _equipment_recovery_allowed(reward.unlock_id,source,serial):return
		if physical_equipment_recovery:
			recovery_capsule_spawned.emit(reward.unlock_id,reward.unlock_name,position,proof)
		else:
			recovery_earned.emit(reward.unlock_id, reward.unlock_name)


func _member(id: StringName, time: float) -> LiveEnemy:
	for enemy in live_enemies:
		if enemy.withdrawing() or enemy.returning() or enemy.spawn.id != id or time + RunState.TIME_EPSILON < enemy.started_at:
			continue
		if enemy.route.exits_on_completion and time + RunState.TIME_EPSILON >= enemy.started_at + enemy.route.travel_seconds:
			continue
		return enemy
	return null


func resolve_groups() -> void:
	_step_groups(true)


func _step_groups(include_boundary: bool) -> void:
	for sequence in sequences:
		var group := sequence.group
		while sequence.due < _time - RunState.TIME_EPSILON or (include_boundary and _due(sequence.due)):
			if _member(group.coordinator, sequence.due) == null:
				sequence.pending = null
				break
			var id := group.escorts[sequence.index]
			var escort := _member(id, sequence.due)
			if sequence.resolving:
				var coordinator:=_member(group.coordinator,sequence.due)
				var key:=StringName("group_%s_%d"%[group.coordinator,sequence.index])
				if escort != null and escort == sequence.pending and _support_permits(coordinator,key,&"signal",sequence.due) and _support_permits(escort,key,&"formation",sequence.due):
					var origin := escort.route.position_at(sequence.due - escort.started_at)
					var muzzle := origin + Vector2.DOWN * escort.radius
					emitting_linked_source = ThreatSource.new(ThreatSource.Kind.ENEMY_MUZZLE, id, escort.serial, muzzle, sequence.due)
					linked_fired.emit(id, muzzle, sequence.due)
					var fact:={"emitter":id,"serial":escort.serial,"origin":muzzle}
					_support_commit(coordinator,key,&"signal",sequence.due,[id],fact)
					_support_commit(escort,key,&"formation",sequence.due,[group.coordinator],fact)
					emitting_linked_source = null
				elif escort==null or escort!=sequence.pending:_support_skip(coordinator,key,&"signal",sequence.due,&"recipient_absent")
				sequence.pending = null
				if group.firing_rate_multiplier==2:
					sequence.due+=sequence.repeat_period-group.lead
					if sequence.due+group.lead>sequence.last_fire+.000001:sequence.due=INF
				else:
					sequence.index = (sequence.index + 1) % group.escorts.size()
					if sequence.index == 0:
						sequence.due += group.rest
			else:
				sequence.pending = escort
				if escort != null:
					linked_announced.emit(id, sequence.due)
				sequence.due += group.lead
			sequence.resolving = not sequence.resolving


func cued_escort(sequence: Sequence) -> LiveEnemy:
	if sequence.pending != null and live_enemies.has(sequence.pending) and _member(sequence.group.coordinator, _time) != null:
		return sequence.pending
	return null
