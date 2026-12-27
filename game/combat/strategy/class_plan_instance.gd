extends RefCounted
## Actor-local finite plan state. S02 is a dormant contract; later class
## adapters must consume actual animation/effect sources, not create new ones
## from a timer signal alone.
const Plan := preload("res://combat/strategy/class_action_plan.gd")
const Director := preload("res://combat/wave_director.gd")
const Source := preload("res://combat/threat_source.gd")

signal phase_entered(event: Dictionary)
signal tell_started(event: Dictionary)
signal commit_window_opened(event: Dictionary)
signal committed(event: Dictionary)
signal canceled(event: Dictionary)
signal finished(event: Dictionary)

var _actor: Director.LiveEnemy
var _source_id: StringName
var _serial: int
var _cycle := 0
var _route: StringName
var _wave: StringName
var _branch: Dictionary
var _action_index := 0
var _phase := -1
var _remaining := 0
var _tick := -1
var _done := false
var _committed := false
var _skipped := false
var _records: Array[Dictionary] = []

static func bind(authoring: Plan, actor: Director.LiveEnemy, route: StringName, wave: StringName, members: Array, seed: Dictionary):
	if authoring == null or actor == null or actor.definition == null or actor.spawn == null or actor.serial < 0 or actor.health <= 0 or actor.definition.behavior != authoring.behavior:
		return null
	var admitted := authoring.admit(actor.spawn.id, members)
	if admitted.is_empty(): return null
	var index := Plan.select_index(seed,route,wave,actor.spawn.id,admitted.id,admitted.branches.size())
	if index < 0: return null
	var instance = load("res://combat/strategy/class_plan_instance.gd").new()
	instance._actor = actor
	instance._source_id = actor.spawn.id
	instance._serial = actor.serial
	instance._cycle = actor.cycle_index
	instance._route = route
	instance._wave = wave
	instance._branch = admitted.branches[index]
	return instance

func actor_serial() -> int: return _serial
func actor_id() -> StringName: return _source_id
func branch_id() -> StringName: return _branch.id
func is_finished() -> bool: return _done
func phase() -> StringName: return &"finished" if _done else (&"pending" if _phase < 0 else Plan.PHASES[_phase])
func current_action() -> Dictionary: return {} if _done else _branch.actions[_action_index]
func commitments() -> Array[Dictionary]: return _records.duplicate()

func _event(reason: StringName = &"") -> Dictionary:
	var action: Dictionary = _branch.actions[mini(_action_index, _branch.actions.size()-1)]
	var value := {"route":_route, "wave":_wave,"source":_source_id,"serial":_serial,"branch":_branch.id,"action":action.id,"effect":action.effect,"tell":action.tell,"phase":phase(),"tick":_tick,"reason":reason}
	if _cycle>0:value["cycle"]=_cycle
	value.make_read_only()
	return value

func _enter() -> void:
	_remaining = current_action().ticks[_phase]
	if Plan.PHASES[_phase] in [&"telegraph", &"commit"] and (_actor.visibility < 1.0 or _actor.withdrawing()):
		interrupt(&"not_visible")
		return
	phase_entered.emit(_event())
	if phase() == &"telegraph": tell_started.emit(_event())
	elif phase() == &"commit": commit_window_opened.emit(_event())

# One authoritative 60 Hz local tick per call, no player state is accepted.
# Reject skipped/repeated ticks rather than silently advancing an unpriced
# window. Caller owns the existing actor lifetime and finite route.
func tick(local_tick: int, live_actor: Director.LiveEnemy) -> bool:
	if _done: return false
	if live_actor != _actor or live_actor.serial != _serial or live_actor.spawn.id != _source_id or live_actor.cycle_index != _cycle or local_tick != _tick + 1:
		interrupt(&"invalid_actor_or_clock")
		return false
	_tick = local_tick
	if _actor.health <= 0 or _actor.withdrawing():
		interrupt(&"actor_removed")
		return false
	if _phase < 0:
		_phase = 0
		_enter()
	elif _remaining == 0:
		if phase() == &"commit" and not _committed and not _skipped:
			interrupt(&"unconfirmed_commit")
			return false
		_phase += 1
		if _phase == Plan.PHASES.size():
			_action_index += 1
			_committed = false
			_skipped = false
			if _action_index == _branch.actions.size():
				_done = true
				_actor = null
				finished.emit(_event())
				return true
			_phase = 0
		_enter()
	if _done: return false
	_remaining -= 1
	return true

# Commit only from matching real actor evidence, not merely from the
# scheduled commit window. The adapter owns geometry and actual effects.
# Snapshot primitive data so actor removal/source mutation cannot change it.
func confirm(action_id: StringName, source: Source) -> bool:
	if _done or _phase < 0 or phase() != &"commit" or _committed or source == null or not source.is_valid():
		return false
	if source.authored_id != _source_id or source.instance_serial != _serial or action_id != current_action().id or _actor.health <= 0 or _actor.visibility < 1.0 or _actor.withdrawing():
		return false
	# Only existing muzzle emission witnesses are authorized here. Other
	# class adapters must provide their own effect-specific accepted fact.
	if source.kind != Source.Kind.ENEMY_MUZZLE or current_action().effect not in [&"volley", &"heavy_lane", &"broadside"]:
		return false
	# Existing source ticks may be rounded at the actor's fractional authored
	# arrival. Only the current fixed step (within 1 tick) is acceptable.
	if absf(source.committed_at - (_actor.started_at + _tick / 60.0)) > 1.0 / 60.0 + 0.00001:
		return false
	var record := _event().duplicate()
	record["source_kind"] = source.kind
	record["launch_anchor"] = source.launch_anchor
	record["committed_at"] = source.committed_at
	record["tail_until_tick"] = _tick + int(current_action().tail_ticks)
	record.make_read_only()
	_records.append(record)
	_committed = true
	committed.emit(record)
	return true

# Cancellation only prevents future/uncommitted plan actions. Keep the
# immutable committed records for real effects already emitted by adapters.
# S02 provides an actual existing protection witness rather than a
# synthetic projectile for a non-attacking class. Further class adapters
# register their own accepted effect witness in S05.
func permits_existing_support(id:StringName,effect:StringName)->bool:
	return not _done and _phase>=0 and phase()==&"commit" and not _committed and not _skipped and current_action().id==id and current_action().effect==effect and _actor!=null and _actor.health>0 and _actor.visibility>=1.0 and not _actor.withdrawing()

func skip_existing_support(id:StringName,effect:StringName,reason:StringName)->bool:
	if not permits_existing_support(id,effect) or reason not in [&"recipient_absent",&"effect_canceled"]:return false
	_skipped=true
	canceled.emit(_event(reason))
	return true

# Called only by the explicit adapter after the actual authoritative
# existing support source has committed. This records facts, never emits
# additional effects, spawns rewards or modifies collision.
static func _valid_fact(value:Variant)->bool:
	if value is Dictionary:
		for key in value:
			if not Plan.valid_id(key) or not _valid_fact(value[key]):return false
		return true
	if value is Array:
		return value.all(func(item):return _valid_fact(item))
	if value is Vector2:return value.is_finite()
	if value is float:return is_finite(value)
	return value is int or value is bool or value is String or value is StringName

static func _freeze_fact(value:Variant)->Variant:
	if value is Dictionary:
		var out:Dictionary={}
		for key in value:out[key]=_freeze_fact(value[key])
		out.make_read_only()
		return out
	if value is Array:
		var out:Array=[]
		for item in value:out.append(_freeze_fact(item))
		out.make_read_only()
		return out
	return value

func confirm_existing_support(id:StringName,effect:StringName,owner:Director.LiveEnemy,at:float,recipients:Array,fact:Dictionary)->bool:
	if not permits_existing_support(id,effect) or owner!=_actor or effect not in [&"protect",&"repair",&"mine",&"rail",&"curve",&"guard",&"call",&"tether",&"carry",&"signal",&"formation"]:return false
	if not is_finite(at) or absf(at-(_actor.started_at+_tick/60.0))>1.0/60.0+0.00001:return false
	var seen:Array[StringName]=[]
	for member in recipients:
		if not Plan.valid_id(member) or StringName(member) not in current_action().recipients or StringName(member) in seen:return false
		seen.append(StringName(member))
	if effect in Plan.LOCAL_MEMBERS and seen.is_empty():return false
	if fact.is_empty() or not _valid_fact(fact):return false
	seen.make_read_only()
	var snapshot:Dictionary=_freeze_fact(fact)
	var record:=_event().duplicate()
	record["source_kind"]=&"existing_support_fact"
	record["recipients"]=seen
	record["launch_anchor"]=owner.position
	record["committed_at"]=at
	record["tail_until_tick"]=_tick+int(current_action().tail_ticks)
	record["fact"]=snapshot
	record.make_read_only()
	_records.append(record)
	_committed=true
	committed.emit(record)
	return true

func permits_muzzle(effect: StringName) -> bool:
	return not _done and _phase >= 0 and phase() == &"commit" and not _committed and current_action().effect == effect and _actor.health > 0 and _actor.visibility >= 1.0 and not _actor.withdrawing()

func permits_motion(effect: StringName) -> bool:
	return not _done and _phase >= 0 and phase() == &"commit" and _committed and current_action().effect == effect and _actor.health > 0 and _actor.visibility >= 1.0 and not _actor.withdrawing()

# Commit is the actual existing movement effect becoming active, not a
# synthetic collision. A real hit still depends on the existing swept test.
func confirm_motion(action_id: StringName, actor: Director.LiveEnemy, time: float) -> bool:
	if _done or _phase < 0 or phase() != &"commit" or _committed or actor != _actor or actor.health <= 0 or actor.visibility < 1.0 or actor.withdrawing():
		return false
	var effect: StringName = current_action().effect
	if action_id != current_action().id or effect not in [&"patrol",&"dive",&"sweep"] or absf(time-(actor.started_at+_tick/60.0)) > 1.0/60.0+0.00001:
		return false
	if actor.position.is_equal_approx(actor.previous_position) or not actor.position.is_equal_approx(actor.route.position_at(time-actor.started_at)):
		return false
	if effect == &"dive" and (time+0.00001 < actor.next_attack_at or time > actor.next_attack_at+actor.spawn.dive_seconds+0.00001):
		return false
	var record := _event().duplicate()
	record["source_kind"] = &"route_motion_fact"
	record["launch_anchor"] = actor.position
	record["committed_at"] = time
	record["tail_until_tick"] = _tick
	record.make_read_only()
	_records.append(record)
	_committed = true
	committed.emit(record)
	return true

func confirm_protection(action_id: StringName, director: Director) -> bool:
	if _done or _phase < 0 or phase() != &"commit" or _committed or director == null or current_action().id != action_id or current_action().effect != &"protect":
		return false
	if _actor not in director.live_enemies or _actor.visibility < 1.0 or _actor.withdrawing() or _actor.health <= 0:
		return false
	if director.wave_index < 0 or director.wave_index >= director._encounter.waves.size() or director._encounter.waves[director.wave_index].id != _wave or absf(director._time - (_actor.started_at + _tick / 60.0)) > 1.0 / 60.0 + 0.00001:
		return false
	var recipients: Array[StringName] = []
	for id in current_action().recipients:
		var matching := director.live_enemies.filter(func(e): return e.spawn.id == id and e.health > 0 and not e.withdrawing() and director.protecting_relay(e) == _actor)
		if matching.size() != 1: return false
		recipients.append(id)
	recipients.make_read_only()
	var record := _event().duplicate()
	record["source_kind"] = &"protection_fact"
	record["recipients"] = recipients
	record["launch_anchor"] = _actor.position
	record["committed_at"] = director._time
	record["tail_until_tick"] = _tick + int(current_action().tail_ticks)
	record.make_read_only()
	_records.append(record)
	_committed = true
	committed.emit(record)
	return true

func interrupt(reason: StringName) -> void:
	if _done: return
	var event := _event(reason)
	_done = true
	_actor = null
	canceled.emit(event)
	finished.emit(_event(reason))
