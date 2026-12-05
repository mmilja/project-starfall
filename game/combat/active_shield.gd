extends RefCounted

const RunState = preload("res://combat/run_state.gd")
const ACTION := &"active_shield"
const RADIUS := 26.0
const REFLECTION_SECONDS := 0.120
const HOLD_DRAIN_PER_SECOND := RunState.MAX_SHIELD_ENERGY / 2.0
const ABSORPTION_COST := 12.0
const RECHARGE_DELAY := 1.0
const RECHARGE_PER_SECOND := 25.0

enum Mode { OFF, REFLECT, ABSORB }

var _run: RunState
var _held := false
var _armed := false
var _reflect_until := 0.0
var _recharge_at := 0.0


func _init(run: RunState) -> void:
	_run = run


func reset(held: bool) -> void:
	_held = held
	_armed = false
	_reflect_until = 0.0
	_recharge_at = 0.0


func set_held(held: bool) -> void:
	if _held == held:
		return
	_held = held
	if _held:
		_armed = _run.shield_energy > 0.0
		_reflect_until = _run.elapsed_time + REFLECTION_SECONDS
	else:
		_recharge_at = _run.elapsed_time + RECHARGE_DELAY


func advance(delta: float) -> void:
	if _armed:
		var step_start := _run.elapsed_time - delta
		var active_time := delta if _held else clampf(_reflect_until - step_start, 0.0, delta)
		if active_time > 0.0:
			_spend(active_time * HOLD_DRAIN_PER_SECOND)

	if not _held:
		var recharge_time := clampf(_run.elapsed_time - _recharge_at, 0.0, delta)
		if recharge_time > 0.0:
			_run.set_shield_energy(_run.shield_energy + recharge_time * RECHARGE_PER_SECOND)


func mode() -> Mode:
	if _run.lives == 0 or not _armed or _run.shield_energy <= 0.0:
		return Mode.OFF
	if _run.elapsed_time + RunState.TIME_EPSILON < _reflect_until:
		return Mode.REFLECT
	return Mode.ABSORB if _held else Mode.OFF


func intercept() -> Mode:
	var current := mode()
	if current == Mode.ABSORB:
		_spend(ABSORPTION_COST)
	return current


func needs_release() -> bool:
	return _held and not _armed


func _spend(energy: float) -> void:
	var remaining := _run.shield_energy - energy
	_run.set_shield_energy(remaining if remaining > RunState.TIME_EPSILON else 0.0)
	if _run.shield_energy == 0.0:
		_armed = false
