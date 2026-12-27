extends RefCounted
const Plan := preload("res://combat/strategy/class_action_plan.gd")
const Runtime := preload("res://combat/strategy/class_plan_instance.gd")
const Director := preload("res://combat/wave_director.gd")

var _route: StringName
var _wave: StringName
var _slots: Array = []
var _seed: Dictionary
var _instances := {}
var _bindings := {}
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
	if instance != null:
		_instances[actor.serial] = instance
		_bindings[actor.serial] = {"actor":weakref(actor),"plan":plan,"cycle":actor.cycle_index}
	return instance

## Restart an admitted plan only for the same living actor after its next
## physical return. This is not a second arrival or a new source receipt.
func restart(plan:Plan,actor:Director.LiveEnemy):
	if _closed or actor==null or not actor.cyclic or actor.returning() or actor.withdrawing() or actor.health<=0:return null
	var binding:Dictionary=_bindings.get(actor.serial,{})
	var previous=_instances.get(actor.serial)
	if binding.is_empty() or binding.actor.get_ref()!=actor or binding.plan!=plan or actor.cycle_index!=binding.cycle+1 or previous==null or not previous.is_finished():return null
	var instance=Runtime.bind(plan,actor,_route,_wave,_slots,_seed)
	if instance!=null:
		_instances[actor.serial]=instance
		binding.cycle=actor.cycle_index
	return instance

func get_instance(serial: int):
	return _instances.get(serial)

func close() -> void:
	_closed = true
	for instance in _instances.values(): instance.interrupt(&"wave_closed")
	# The owner may retain snapshots/physical tails from the old instance.
	# Nothing here deletes or mutates emitted projectiles.
	_instances.clear()
	_bindings.clear()
