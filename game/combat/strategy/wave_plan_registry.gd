extends RefCounted
const Plan := preload("res://combat/strategy/class_action_plan.gd")
const Runtime := preload("res://combat/strategy/class_plan_instance.gd")
const Director := preload("res://combat/wave_director.gd")

var _route: StringName
var _wave: StringName
var _slots: Array = []
var _seed: Dictionary
var _instances := {}
var _spawns: Array[SpawnEvent] = []
var _closed := false

func _init(route: StringName, wave: WaveDefinition, seed: Dictionary) -> void:
	_route = route
	_wave = wave.id if wave != null else &""
	_seed = seed.duplicate(true)
	_seed.make_read_only()
	if wave != null:
		for spawn in wave.spawns:
			_slots.append(spawn.id)
			_spawns.append(spawn)

# Registry lives per authored wave, not per campaign or mode. A source
# serial cannot register twice, and unknown slots are not admitted.
func attach(plan: Plan, actor: Director.LiveEnemy):
	if _closed or actor == null or actor.spawn == null or actor.spawn not in _spawns or actor.spawn.id not in _slots or _instances.has(actor.serial):
		return null
	var instance = Runtime.bind(plan, actor, _route, _wave, _slots, _seed)
	if instance != null: _instances[actor.serial] = instance
	return instance

func get_instance(serial: int):
	return _instances.get(serial)

func close() -> void:
	_closed = true
	for instance in _instances.values(): instance.interrupt(&"wave_closed")
	# The owner may retain snapshots/physical tails from the old instance.
	# Nothing here deletes or mutates emitted projectiles.
	_instances.clear()
