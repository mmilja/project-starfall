extends RefCounted
## Explicit pre-authorized actor slots for an existing finite source.
## No implicit opt-in of other sources, classes or current modes.
const Factory := preload("res://combat/strategy/existing_role_plan.gd")
const Plan := preload("res://combat/strategy/class_action_plan.gd")
const Registry := preload("res://combat/strategy/wave_plan_registry.gd")
const Director := preload("res://combat/wave_director.gd")
const Catalog := preload("res://combat/encounters/encounter_catalog.gd")
const Seed := preload("res://combat/core_attempt_seed.gd")

var _plans := {}
var _route: StringName
var _seed: Dictionary
var _active: Registry
var _wave: StringName
var valid := false
var events: Array[Dictionary] = []

func _init(encounter: CombatEncounter, route: StringName, seed: Dictionary, selected: Dictionary) -> void:
	if not Plan.valid_id(route) or Seed.reproduce(seed).is_empty() or selected.is_empty():return
	_route=route
	_seed=seed.duplicate(true)
	_seed.make_read_only()
	var catalog:=Catalog.new(encounter)
	if not catalog.errors.is_empty():return
	for wave_id in selected:
		var matches:=encounter.waves.filter(func(w):return w.id==wave_id)
		if matches.size()!=1 or not selected[wave_id] is Array or selected[wave_id].is_empty():return
		var wave: WaveDefinition=matches[0]
		var clear: WaveClear=catalog.clears[wave.clear_id]
		var by_id:={}
		for id in selected[wave_id]:
			var actors:=wave.spawns.filter(func(s):return s.id==id)
			if actors.size()!=1 or by_id.has(id) or id in clear.required_carriers or wave.ambushes.any(func(a):return a.spawn_id==id) or wave.groups.any(func(g):return g.coordinator==id or id in g.escorts):return
			var actor: SpawnEvent=actors[0]
			var plan:=Factory.compile(actor,catalog.enemies[actor.enemy_id],catalog.routes[actor.route_id])
			if plan==null:return
			by_id[id]=plan
		_plans[wave.id]=by_id
	valid=true

func begin(wave: WaveDefinition) -> void:
	close()
	_wave=wave.id
	_active=Registry.new(_route,wave,_seed)

func attach(actor: Director.LiveEnemy) -> void:
	var plan: Plan=_plans.get(_wave,{}).get(actor.spawn.id)
	if plan==null:return
	actor.class_plan=_active.restart(plan,actor) if actor.cycle_index>0 else _active.attach(plan,actor)
	actor.class_plan_selected=true
	if actor.class_plan==null:return
	actor.class_plan.phase_entered.connect(func(e):events.append(e))
	actor.class_plan.committed.connect(func(e):events.append(e))
	actor.class_plan.canceled.connect(func(e):events.append(e))

func advance_actor(actor: Director.LiveEnemy,time:float) -> void:
	var instance=actor.class_plan
	if instance==null or instance.is_finished():return
	var tick:=roundi((time-actor.started_at)*60.0)
	# Actor may first arrive on the next fixed tick. Never skip a plan
	# decision; only catch up initial tick 0 (no physical effect then).
	if instance._tick==-1 and tick==1:instance.tick(0,actor)
	if tick!=instance._tick:instance.tick(tick,actor)
	if not instance.is_finished() and instance.phase()==&"commit" and instance.current_action().effect in [&"patrol",&"dive",&"sweep"]:
		instance.confirm_motion(instance.current_action().id,actor,time)

func close() -> void:
	if _active!=null:_active.close()
	_active=null
