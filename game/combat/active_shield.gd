extends RefCounted

const RunState = preload("res://combat/run_state.gd")
const ACTION := &"active_shield"
const RADIUS := 26.0
const REFLECTION_SECONDS := 0.120
const HOLD_DRAIN_PER_SECOND := RunState.MAX_SHIELD_ENERGY / 2.0
const ABSORPTION_COST := 12.0
const RECHARGE_DELAY := 1.0
const RECHARGE_PER_SECOND := 25.0

# Provisional utility tuning for combat playtests.
const LENS_REFLECTION_SECONDS := 0.180
const LENS_HOLD_SECONDS := 1.5
const CORE_HOLD_SECONDS := 3.0
const CORE_RECHARGE_DELAY := 1.5

const FLUX_REFUND := 8.0
const FLUX_RECHARGE_DELAY := 1.5
const FLUX_CUE_SECONDS := 0.28

enum Mode { OFF, REFLECT, ABSORB }

const COIL_ABSORB_DRAIN := 15.0
var aims_returns := false
const VECTOR_REFLECTION_SECONDS := 0.080
var return_multiplier := 1
var _extra_absorb_drain := 0.0
var absorption_cost := ABSORPTION_COST
var _reflection_seconds := REFLECTION_SECONDS
var _hold_drain := HOLD_DRAIN_PER_SECOND
var _recharge_delay := RECHARGE_DELAY
var _run: RunState
var flux_equipped := false
var _refund_earned := false
var _refund_cue_until := 0.0
var _held := false
var _armed := false
var _reflect_until := 0.0
var _recharge_at := 0.0
var trial_rule := "Current"


func _init(run: RunState) -> void:
	_run = run


func equip(utility: String) -> void:
	flux_equipped = utility == "flux_regulator"
	return_multiplier = 2 if utility == "induction_coil" else 1
	_extra_absorb_drain = COIL_ABSORB_DRAIN if utility == "induction_coil" else 0.0
	absorption_cost = 18.0 if utility == "induction_coil" else ABSORPTION_COST
	_reflection_seconds = LENS_REFLECTION_SECONDS if utility == "reflection_lens" else REFLECTION_SECONDS
	aims_returns = utility == "vector_lens"
	if aims_returns:
		_reflection_seconds = VECTOR_REFLECTION_SECONDS
	_recharge_delay = CORE_RECHARGE_DELAY if utility == "warden_shield_core" else RECHARGE_DELAY
	_run.shield_capacity = RunState.MAX_SHIELD_ENERGY * (0.8 if utility == "quick_charge_cell" else 1.0)
	_run.set_shield_energy(_run.shield_energy)
	if utility == "quick_charge_cell":
		_recharge_delay = RECHARGE_DELAY * 0.65
	if flux_equipped:
		_recharge_delay = FLUX_RECHARGE_DELAY
	match utility:
		"reflection_lens":
			_hold_drain = RunState.MAX_SHIELD_ENERGY / LENS_HOLD_SECONDS
		"warden_shield_core":
			_hold_drain = RunState.MAX_SHIELD_ENERGY / CORE_HOLD_SECONDS
		_:
			_hold_drain = HOLD_DRAIN_PER_SECOND


func reset(held: bool) -> void:
	_refund_earned = false
	_refund_cue_until = 0.0
	_held = held
	_armed = false
	_reflect_until = 0.0
	_recharge_at = 0.0


func set_held(held: bool) -> void:
	if _held == held:
		return
	_held = held
	if _held:
		_refund_earned = false
		_armed = _run.shield_energy > 0.0
		_reflect_until = _run.elapsed_time + _reflection_seconds
	else:
		if _refund_earned and _armed:
			_run.set_shield_energy(_run.shield_energy + FLUX_REFUND)
			_refund_cue_until = _run.elapsed_time + FLUX_CUE_SECONDS
		_refund_earned = false
		_recharge_at = _run.elapsed_time + _recharge_delay


func advance(delta: float) -> void:
	if trial_rule != "Current":
		return
	if _armed:
		var step_start := _run.elapsed_time - delta
		var active_time := delta if _held else clampf(_reflect_until - step_start, 0.0, delta)
		if active_time > 0.0:
			var absorb_time := clampf(_run.elapsed_time - _reflect_until, 0.0, active_time) if _held else 0.0
			_spend(active_time * _hold_drain + absorb_time * _extra_absorb_drain)

	if not _held:
		var recharge_time := clampf(_run.elapsed_time - _recharge_at, 0.0, delta)
		if recharge_time > 0.0:
			_run.set_shield_energy(_run.shield_energy + recharge_time * RECHARGE_PER_SECOND)


func mode() -> Mode:
	if trial_rule == "None" or _run.lives == 0 or not _armed or _run.shield_energy <= 0.0:
		return Mode.OFF
	if _run.elapsed_time + RunState.TIME_EPSILON < _reflect_until:
		return Mode.REFLECT
	return Mode.ABSORB if _held else Mode.OFF


func intercept() -> Mode:
	var current := mode()
	if trial_rule == "One hit" and current != Mode.OFF:
		_spend(_run.shield_energy)
		return current
	if current == Mode.REFLECT and _held and flux_equipped:
		_refund_earned = true
	elif current == Mode.ABSORB:
		_spend(absorption_cost)
	return current


func refund_cue_active() -> bool:
	return _run.elapsed_time < _refund_cue_until


func recharge_ready() -> bool:
	return trial_rule == "Current" and not _held and _run.elapsed_time >= _recharge_at


func needs_release() -> bool:
	return _held and not _armed


func _spend(energy: float) -> void:
	var remaining := _run.shield_energy - energy
	_run.set_shield_energy(remaining if remaining > RunState.TIME_EPSILON else 0.0)
	if _run.shield_energy == 0.0:
		_armed = false
