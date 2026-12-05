extends Node2D

const Vanguard = preload("res://prototype/vanguard.gd")
const PulseCannon = preload("res://shared/pulse_cannon.gd")
const ProjectileStream = preload("res://shared/projectile_stream.gd")
const RunState = preload("res://combat/run_state.gd")
const WeaponRange = preload("res://combat/weapon_range.gd")
const ActiveShield = preload("res://combat/active_shield.gd")
const WaveDirector = preload("res://combat/wave_director.gd")
const Encounter = preload("res://combat/encounters/combat_encounter.gd")
const EnemyThreats = preload("res://combat/enemy_threats.gd")
const DRILL_SCENE := "res://prototype/arena.tscn"
const SECONDARY_FIRE := &"secondary_fire"
const MISSILE_ANGLES := [-6.0, 0.0, 6.0]
const MISSILE_SPEED := 680.0
const MISSILE_DAMAGE := 3
const MISSILE_COLOR := Color("f6d489")

const FIRST_BURST_TIME := 0.6
const BURST_INTERVAL := 1.0
const WARNING_SECONDS := 0.3
const BOLT_X_OFFSETS := [-9.0, 9.0]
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
const HEAVY_RADIUS := 13.0
const HEAVY_COLOR := Color("ef99fa")
const INVULNERABLE_TINT := Color("9dc3ff")


class HostileBolt:
	var position: Vector2
	var velocity: Vector2
	var radius: float
	var shieldable: bool

	func _init(origin: Vector2, motion: Vector2, size: float, can_be_shielded: bool) -> void:
		position = origin
		velocity = motion
		radius = size
		shieldable = can_be_shielded


var run := RunState.new()
@export var encounter: Encounter
@export var fixture_hazards := false

@onready var _ship: Vanguard = %Vanguard
@onready var _muzzle: Marker2D = %Vanguard/Muzzle
@onready var _lives_label: Label = %Lives
@onready var _wave_label: Label = %WaveStatus
@onready var _loadout_label: Label = %Loadout
@onready var _recovery_label: Label = %Recovery
@onready var _shield_status: Label = %ShieldStatus
@onready var _invulnerability_label: Label = %Invulnerable
@onready var _defeat_menu: Control = %DefeatMenu
@onready var _final_score: Label = %FinalScore
@onready var _return_button: Button = %ReturnButton
@onready var _retry_button: Button = %RetryButton

var _cannon := PulseCannon.new()
var _waves: WaveDirector
var _range: WeaponRange
var _shield := ActiveShield.new(run)
var _threats := EnemyThreats.new()
var _missiles: Array[ProjectileStream.Shot] = []
var _reflected: Array[ProjectileStream.Shot] = []
var _secondary_held := false
var _bolts: Array[HostileBolt] = []
var _previous_ship_position: Vector2
var _next_burst_at := FIRST_BURST_TIME
var _heavy_launched := false


func _ready() -> void:
	_waves = WaveDirector.new(encounter)
	_range = WeaponRange.new(run, _waves)
	_return_button.pressed.connect(_return_to_drill)
	if not _waves.validation_errors.is_empty():
		for error in _waves.validation_errors:
			push_error(error)
		_wave_label.text = "Encounter unavailable"
		set_physics_process(false)
		set_process_unhandled_input(false)
		_ship.set_physics_process(false)
		_ship.set_process_input(false)
		return

	run.lives_changed.connect(_show_lives)
	run.loadout_changed.connect(_show_loadout)
	run.defeated.connect(_show_defeat)
	_waves.enemy_defeated.connect(run.record_enemy_kill)
	_waves.wave_cleared.connect(run.record_wave_clear)
	_waves.wave_changed.connect(_show_wave)
	_waves.recovery_earned.connect(run.record_recovery)
	_threats.lane_fired.connect(_launch_lane)
	_threats.dive_contact.connect(run.try_take_hit)
	%DefeatReturnButton.pressed.connect(_return_to_drill)
	_retry_button.pressed.connect(retry)
	retry()


func retry() -> void:
	_bolts.clear()
	_cannon.reset()
	_cannon.require_fresh_fire()
	_range.reset()
	_missiles.clear()
	_reflected.clear()
	_shield.reset(Input.is_action_pressed(ActiveShield.ACTION))
	_secondary_held = Input.is_action_pressed(SECONDARY_FIRE)
	_next_burst_at = FIRST_BURST_TIME
	_heavy_launched = false
	_ship.prepare_trial(_ship.flight_profile)
	_ship.reset_to_center()
	_ship.set_physics_process(true)
	_ship.set_process_input(true)
	_previous_ship_position = to_local(_ship.global_position)
	run.reset()
	_waves.reset()
	_show_damage_feedback()
	_show_shield_feedback()
	_defeat_menu.hide()
	_return_button.show()
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"drill_restart"):
		retry()
	elif event.is_action_pressed(SECONDARY_FIRE):
		if not _secondary_held and run.try_spend_missile():
			_launch_missiles()
		_secondary_held = true
	elif event.is_action_released(SECONDARY_FIRE):
		_secondary_held = Input.is_action_pressed(SECONDARY_FIRE)
	elif event.is_action(ActiveShield.ACTION):
		_shield.set_held(Input.is_action_pressed(ActiveShield.ACTION))
	else:
		return
	get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	if run.lives == 0:
		return

	_shield.set_held(Input.is_action_pressed(ActiveShield.ACTION))
	run.advance(delta)
	_shield.advance(delta)
	_waves.advance(run.elapsed_time)
	if not Input.is_action_pressed(SECONDARY_FIRE):
		_secondary_held = false
	var bounds := get_viewport_rect().grow(WeaponRange.PICKUP_RADIUS)
	var ship_position := to_local(_ship.global_position)
	var muzzle := global_transform.affine_inverse() * _muzzle.global_transform
	_cannon.advance(delta, muzzle, bounds, _range.hit_target.bind(1), run.primary_tier)
	ProjectileStream.advance(_missiles, MISSILE_SPEED * delta, bounds, _range.hit_target.bind(MISSILE_DAMAGE))
	ProjectileStream.advance(_reflected, BOLT_SPEED * delta, bounds, _range.hit_target.bind(REFLECT_DAMAGE))
	_waves.resolve_clear()
	_advance_bolts(delta, bounds, ship_position)
	if run.lives > 0:
		_range.advance_pickups(delta, bounds, _previous_ship_position, ship_position)
		if fixture_hazards:
			_launch_due_bolts()
		else:
			_threats.advance(_waves.live_enemies, run.elapsed_time, _previous_ship_position, ship_position)
	_previous_ship_position = ship_position
	_show_damage_feedback()
	_show_shield_feedback()
	queue_redraw()


func _launch_missiles() -> void:
	var muzzle := global_transform.affine_inverse() * _muzzle.global_transform
	var forward := -muzzle.y.normalized()
	for angle in MISSILE_ANGLES:
		var direction := forward.rotated(deg_to_rad(angle))
		_missiles.append(ProjectileStream.Shot.new(muzzle.origin, direction))


func _launch_due_bolts() -> void:
	var time := run.elapsed_time + RunState.TIME_EPSILON
	if time >= _next_burst_at:
		_launch_lane(BURST_ORIGIN)
		_next_burst_at += BURST_INTERVAL
	if not _heavy_launched and time >= HEAVY_LAUNCH_TIME:
		_bolts.append(HostileBolt.new(HEAVY_ORIGIN, Vector2.DOWN * HEAVY_SPEED, HEAVY_RADIUS, false))
		_heavy_launched = true


func _launch_lane(at: Vector2) -> void:
	if run.lives > 0:
		for offset in BOLT_X_OFFSETS:
			var origin := at + Vector2(offset, 0.0)
			_bolts.append(HostileBolt.new(origin, Vector2.DOWN * BOLT_SPEED, BOLT_RADIUS, true))


func _advance_bolts(delta: float, bounds: Rect2, ship_position: Vector2) -> void:
	for index in range(_bolts.size() - 1, -1, -1):
		var bolt := _bolts[index]
		var next_position := bolt.position + bolt.velocity * delta
		var from := bolt.position - _previous_ship_position
		var to := next_position - ship_position
		if bolt.shieldable and _shield.mode() != ActiveShield.Mode.OFF:
			var fraction := _shield_contact_fraction(from, to, ActiveShield.RADIUS + bolt.radius)
			if fraction >= 0.0:
				if _shield.intercept() == ActiveShield.Mode.REFLECT:
					var contact := bolt.position.lerp(next_position, fraction)
					_reflected.append(ProjectileStream.Shot.new(contact, -bolt.velocity.normalized()))
				_bolts.remove_at(index)
				continue

		var hit_radius := Vanguard.CONTACT_RADIUS + bolt.radius
		var closest := Geometry2D.get_closest_point_to_segment(Vector2.ZERO, from, to)
		if closest.length_squared() <= hit_radius * hit_radius:
			_bolts.remove_at(index)
			run.try_take_hit()
			if run.lives == 0:
				break
		elif not bounds.has_point(next_position):
			_bolts.remove_at(index)
		else:
			bolt.position = next_position


func _shield_contact_fraction(from: Vector2, to: Vector2, radius: float) -> float:
	if from.length_squared() <= radius * radius:
		return 0.0
	return Geometry2D.segment_intersects_circle(from, to, Vector2.ZERO, radius)


func _show_lives(remaining: int) -> void:
	_lives_label.text = "Lives %d / %d" % [remaining, RunState.STARTING_LIVES]


func _show_wave(index: int, total: int) -> void:
	if not fixture_hazards:
		_bolts.clear()
	if index < total:
		_wave_label.text = "Wave %d / %d" % [index + 1, total]
	else:
		_wave_label.text = "Fixture cleared" if fixture_hazards else "Opening waves cleared"


func _show_loadout() -> void:
	_loadout_label.text = "Pulse tier %d / %d    Missiles %d / %d\nShield %d%%    Score %d" % [
		run.primary_tier, RunState.MAX_PRIMARY_TIER, run.missile_charges, RunState.MAX_MISSILE_CHARGES,
		roundi(run.shield_energy), run.score,
	]
	_recovery_label.visible = not run.pending_unlocks.is_empty()
	_recovery_label.text = "Pending recovery\n" + "\n".join(run.pending_unlocks.values())


func _show_damage_feedback() -> void:
	var invulnerable := run.invulnerability_remaining > 0.0
	_ship.modulate = INVULNERABLE_TINT if invulnerable else Color.WHITE
	_invulnerability_label.visible = invulnerable


func _show_shield_feedback() -> void:
	match _shield.mode():
		ActiveShield.Mode.REFLECT:
			_shield_status.text = "Reflecting"
			_shield_status.modulate = REFLECT_COLOR
		ActiveShield.Mode.ABSORB:
			_shield_status.text = "Absorbing"
			_shield_status.modulate = SHIELD_COLOR
		_:
			if _shield.needs_release():
				_shield_status.text = "Release shield"
			else:
				_shield_status.text = "Shield depleted" if run.shield_energy <= 0.0 else ""
			_shield_status.modulate = Color.WHITE
	_shield_status.visible = run.lives > 0 and not _shield_status.text.is_empty()


func _show_defeat() -> void:
	_shield.reset(Input.is_action_pressed(ActiveShield.ACTION))
	_ship.clear_mouse_target()
	_ship.set_physics_process(false)
	_ship.set_process_input(false)
	_return_button.hide()
	_final_score.text = "Score %d" % run.score
	_defeat_menu.show()
	_retry_button.grab_focus()


func _return_to_drill() -> void:
	get_tree().change_scene_to_file(DRILL_SCENE)


func _draw() -> void:
	if run.lives > 0 and fixture_hazards and run.elapsed_time >= _next_burst_at - WARNING_SECONDS:
		var width: float = 2.0 * (BOLT_X_OFFSETS.back() + BOLT_RADIUS)
		var lane := Rect2(BURST_ORIGIN.x - width * 0.5, BURST_ORIGIN.y,
				width, get_viewport_rect().size.y - BURST_ORIGIN.y)
		draw_rect(lane, Color(BOLT_COLOR, 0.16))
		draw_rect(lane.grow(-1.0), BOLT_COLOR, false, 2.0)
	if run.lives > 0 and fixture_hazards and not _heavy_launched and run.elapsed_time >= HEAVY_LAUNCH_TIME - HEAVY_WARNING_SECONDS:
		_draw_heavy_warning()
	if run.lives > 0 and not fixture_hazards:
		_threats.draw(self, _waves.live_enemies, run.elapsed_time, get_viewport_rect().end.y)
	var shield_mode := _shield.mode()
	if shield_mode != ActiveShield.Mode.OFF:
		var color := REFLECT_COLOR if shield_mode == ActiveShield.Mode.REFLECT else SHIELD_COLOR
		var center := to_local(_ship.global_position)
		draw_circle(center, ActiveShield.RADIUS, Color(color, 0.14), true, -1.0, true)
		draw_circle(center, ActiveShield.RADIUS, color, false, 2.5, true)
	_range.draw(self)
	_cannon.draw(self)
	for missile in _missiles:
		draw_line(missile.position - missile.direction * 16.0, missile.position, MISSILE_COLOR, 4.0, true)
	for shot in _reflected:
		draw_line(shot.position - shot.direction * 11.0, shot.position, REFLECT_COLOR, 4.0, true)
	for bolt in _bolts:
		if bolt.shieldable:
			draw_circle(bolt.position, bolt.radius, BOLT_COLOR, true, -1.0, true)
		else:
			var edge := bolt.radius
			draw_colored_polygon(PackedVector2Array([
				bolt.position + Vector2.UP * edge, bolt.position + Vector2.RIGHT * edge,
				bolt.position + Vector2.DOWN * edge, bolt.position + Vector2.LEFT * edge,
			]), HEAVY_COLOR)


func _draw_heavy_warning() -> void:
	var left := HEAVY_ORIGIN.x - HEAVY_RADIUS
	var right := HEAVY_ORIGIN.x + HEAVY_RADIUS
	var limit := get_viewport_rect().end.y
	for x in [left, right]:
		draw_dashed_line(Vector2(x, HEAVY_ORIGIN.y), Vector2(x, limit), HEAVY_COLOR, 2.0, 9.0, true, true)
	draw_string(ThemeDB.fallback_font, HEAVY_ORIGIN + Vector2(-85, -12),
			"Unblockable", HORIZONTAL_ALIGNMENT_CENTER, 170, 20, HEAVY_COLOR)
