extends Node
## Training orchestration only. All movement, attacks, damage and pickup
## collection are performed by the same live Sortie components as play.
const State := preload("res://combat/run_state.gd")
const UI := preload("res://ui/ui_scale.gd")
const BRIEFING := "res://ui/c14_practice_briefing.tscn"
const VERSION := 1
const RAIL_IDLE := 100000.0
const MARKERS := [155.0, 565.0]
enum Lesson { STEER, AIM, SECONDARY, SHIELD, ABSORB, RANK_LOSS, RECOVER, RAIL, COMPLETE }

var lesson := Lesson.STEER
var proof: Dictionary = {}
var skipped := false
var _sortie: Node
var _panel: PanelContainer
var _label: Label
var _action: Button
var _skip: Button
var _markers: Label
var _shot_next := 0.0
var _rail_seen := false
var _rail_clear := true
var _rail_failed := false
var _stationary_hit := false
var _moving_hit := false
var _ammo_before := 0
var _connected := false
const PrivateScope := preload("res://rc/private_scope.gd")
const Emitter := preload("res://rc/practice_emitter.gd")
var _emitter: Node2D
var _shot_at := -1.0
var _shot_origin := Vector2.ZERO
var _shot_lesson := -1
var _emitter_until := -1.0

func _ready() -> void:
	_sortie = get_parent()
	process_mode = Node.PROCESS_MODE_ALWAYS
	var hud := _sortie.get_node("Overlay/Hud")
	_panel = PanelContainer.new()
	_panel.position = Vector2(26, 515)
	_panel.size.x = 668
	hud.add_child(_panel)
	var column := VBoxContainer.new()
	_panel.add_child(column)
	_label = Label.new()
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_label)
	var actions: Control = column
	if PrivateScope.valid():
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 10)
		column.add_child(flow)
		actions = flow
	_emitter = Emitter.new()
	_emitter.name = "PracticeEmitter"
	_sortie.add_child.call_deferred(_emitter)
	_action = _button(actions, "", _demonstrate)
	_skip = _button(actions, "Skip this lesson", skip_lesson)
	_button(actions, "Back to briefing", back)
	_markers = Label.new()
	_markers.position = Vector2(105, 894)
	_markers.text = "Lane marker                                    Lane marker"
	hud.add_child(_markers)
	_apply_scale()

func _button(parent: Control, label: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = label
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func refresh_presentation() -> void:
	_apply_scale()
	_show()

func _apply_scale() -> void:
	var scale: int = get_node("/root/LocalProfile").profile.settings.get("UI scale", 100)
	UI.apply(_panel, scale, 18)
	UI.apply(_markers, scale, 16)
	if PrivateScope.valid():
		preload("res://rc/console_theme.gd").apply(_panel,scale)
		_panel.position = Vector2(26, 570 if scale >= 150 else 620)

func _process(_delta: float) -> void:
	_panel.visible = not get_tree().paused and not _sortie._defeat_menu.visible
	_markers.visible = not PrivateScope.valid() and _panel.visible and lesson == Lesson.STEER
	if is_instance_valid(_emitter):
		_emitter.lane_markers = PrivateScope.valid() and _panel.visible and lesson == Lesson.STEER
		if _shot_at < 0 and _emitter_until < 0:
			_emitter.active = _panel.visible and lesson in [Lesson.ABSORB, Lesson.RANK_LOSS]
			_emitter.origin = Vector2(_sortie._ship.position.x, 460) if PrivateScope.valid() else _sortie._ship.position - Vector2(0, 145)
		_emitter.update_visual()

func restart() -> void:
	if not _connected:
		_sortie.run.pickup_applied.connect(_picked_up)
		_sortie.run.core_damage_accepted.connect(_contact)
		_sortie._range.primary_enemy_damage.connect(_primary_hit)
		_connected = true
	_rail().warning_at = RAIL_IDLE
	lesson = Lesson.STEER
	proof.clear()
	skipped = false
	_stationary_hit = false
	_moving_hit = false
	_shot_next = 0.0
	_clear_emitter()
	_rail_seen = false
	_rail_clear = true
	_rail_failed = false
	_apply_scale()
	_show()

func _rail():
	return _sortie.encounter.waves[0].rails[0]

func observe_step() -> void:
	if not _sortie.run.is_alive():
		return
	if PrivateScope.valid() and is_instance_valid(_emitter):
		if _shot_at >= 0.0 and _sortie.run.elapsed_time >= _shot_at:
			if lesson == _shot_lesson:
				_sortie._launch_practice_bolt(_shot_origin, _shot_at)
				_emitter.charging = false
				_emitter_until = _sortie.run.elapsed_time + 0.7
			_shot_at = -1.0
		if _shot_at < 0 and _emitter_until >= 0.0 and _sortie.run.elapsed_time >= _emitter_until:
			_clear_emitter()
	match lesson:
		Lesson.STEER:
			for x: float in MARKERS:
				if absf(_sortie._ship.position.x - x) <= 23.0:
					_advance(&"moved")
					break
		Lesson.AIM:
			if _stationary_hit and _moving_hit:
				_advance(&"primary_contacts")
		Lesson.SECONDARY:
			if _sortie.run.missile_charges < _ammo_before:
				_advance(&"secondary_spent")
		Lesson.RAIL:
			var rail = _rail()
			if rail.warning_at == RAIL_IDLE or _rail_failed:
				return
			var age: float = _sortie.run.elapsed_time
			if _sortie._waves.current_rail() == rail and _sortie._waves.rail_active(rail):
				_rail_seen = true
				_rail_clear = _rail_clear and _sortie._ship.position.x + _sortie.Vanguard.CONTACT_RADIUS < rail.left
			elif age >= rail.ends_at():
				if _rail_seen and _rail_clear:
					_advance(&"rail_safe")
				else:
					_rail_failed = true
					_show()

func _primary_hit(id: StringName) -> void:
	_stationary_hit = _stationary_hit or id == &"still_drone"
	_moving_hit = _moving_hit or id == &"moving_drone"

func _picked_up(kind: int, before: Dictionary, after: Dictionary) -> void:
	if lesson == Lesson.SHIELD and kind == State.Pickup.SHIELD and after.shield > before.shield:
		_advance(&"shield_pickup")
	elif lesson == Lesson.ABSORB and kind == State.Pickup.SHIELD and after.shield > before.shield:
		_show()
	elif lesson == Lesson.SECONDARY and kind == State.Pickup.MISSILE and after.missiles > before.missiles:
		_ammo_before = after.missiles
		_show()
	elif lesson == Lesson.RECOVER and kind == State.Pickup.WEAPON and after.primary > before.primary:
		_advance(&"tier_recovered")

func _contact(event: Dictionary) -> void:
	if lesson == Lesson.ABSORB and event.absorbed and event.before == event.after:
		_advance(&"shield_absorbed")
	elif lesson == Lesson.RANK_LOSS and not event.absorbed and not event.fatal and event.after < event.before:
		_advance(&"tier_lost")

func _advance(fact: StringName) -> void:
	if not fact.is_empty():
		proof[fact] = true
	lesson = (lesson + 1) as Lesson
	_clear_emitter()
	match lesson:
		Lesson.SECONDARY:
			_ammo_before = _sortie.run.missile_charges
		Lesson.SHIELD:
			_offer(State.Pickup.SHIELD)
		Lesson.RECOVER:
			_offer(State.Pickup.WEAPON)
		Lesson.COMPLETE:
			_remember("skipped" if skipped else "completed")
	_show()

func _remember(status: String) -> void:
	var context := get_node("/root/LaunchContext")
	var previous: Dictionary = context.get_meta(&"core_practice_seen", {})
	if previous.get("version") == VERSION and previous.get("status") == "completed":
		return
	context.set_meta(&"core_practice_seen", {"version": VERSION, "status": status})

func _offer(kind: int) -> void:
	for pickup in _sortie._range._pickups:
		if pickup.kind == kind:
			return
	_sortie._range._add_pickup(kind, Vector2(360, 760))

func _demonstrate() -> void:
	if get_tree().paused:
		return
	get_node("/root/Access").require_fresh_confirm()
	_sortie._refresh_fire_mode()
	match lesson:
		Lesson.SECONDARY: _offer(State.Pickup.MISSILE)
		Lesson.SHIELD: _offer(State.Pickup.SHIELD)
		Lesson.RECOVER: _offer(State.Pickup.WEAPON)
		Lesson.ABSORB, Lesson.RANK_LOSS:
			if lesson == Lesson.ABSORB and _sortie.run.passive_shields == 0:
				_offer(State.Pickup.SHIELD)
				return
			# One deliberate, dodgeable live shot; cannot make T1 failure mandatory.
			if _sortie.run.elapsed_time < _shot_next or not _sortie._bolts.is_empty() or _shot_at >= 0.0:
				return
			if _sortie.run.primary_tier == 1 and _sortie.run.passive_shields == 0:
				return
			_shot_next = _sortie.run.elapsed_time + 1.0
			if PrivateScope.valid() and is_instance_valid(_emitter):
				_shot_origin = Vector2(_sortie._ship.position.x, 460)
				_shot_at = _sortie.run.elapsed_time + 0.6
				_shot_lesson = lesson
				_emitter.origin = _shot_origin
				_emitter.active = true
				_emitter.charging = true
				_emitter.update_visual()
			else:
				var muzzle: Vector2 = _sortie._ship.position - Vector2(0, 145)
				if is_instance_valid(_emitter):
					_emitter.origin = muzzle
					_emitter.active = true
					_emitter.update_visual()
					_emitter_until = _sortie.run.elapsed_time + 0.7
				_sortie._launch_practice_bolt(muzzle, _sortie.run.elapsed_time)
		Lesson.RAIL:
			if _rail().warning_at == RAIL_IDLE:
				_rail().warning_at = _sortie.run.elapsed_time + 0.05
				_show()
			elif _rail_failed:
				_sortie.retry()
		Lesson.COMPLETE: _sortie.retry()

func _clear_emitter() -> void:
	_shot_at = -1.0
	_shot_lesson = -1
	_emitter_until = -1.0
	if is_instance_valid(_emitter):
		_emitter.active = false
		_emitter.charging = false
		_emitter.update_visual()


func skip_lesson() -> void:
	if lesson == Lesson.COMPLETE or get_tree().paused:
		return
	_clear_emitter()
	if lesson in [Lesson.ABSORB, Lesson.RANK_LOSS]:
		_sortie._bolts.clear()
	if lesson in [Lesson.SECONDARY, Lesson.SHIELD, Lesson.ABSORB, Lesson.RECOVER]:
		# Do not leave a dispensable practice item in an unrelated lesson.
		_sortie._range._pickups.clear()
	if lesson == Lesson.RAIL and _rail().warning_at != RAIL_IDLE and not _rail_failed:
		_rail().warning_at = RAIL_IDLE
	skipped = true
	get_node("/root/Access").require_fresh_confirm()
	_sortie._refresh_fire_mode()
	_advance(&"")

func back() -> void:
	get_node("/root/Access").require_fresh_confirm()
	get_tree().paused = false
	get_tree().change_scene_to_file(BRIEFING)

func _show() -> void:
	var access := get_node("/root/Access")
	_action.hide()
	_skip.visible = lesson != Lesson.COMPLETE
	match lesson:
		Lesson.STEER:
			_label.text = "Steer to either lane marker: %s / %s, or move the mouse." % [access.binding_label(&"steer_left"), access.binding_label(&"steer_right")]
		Lesson.AIM:
			_label.text = "Hit both training drones with primary fire: " + access.binding_label(_sortie.control_action(&"primary_fire")) + "."
		Lesson.SECONDARY:
			_label.text = "Try one secondary charge: " + access.binding_label(_sortie.control_action(&"secondary_fire")) + "."
			_action.text = "Offer practice ammo"
			_action.visible = _sortie.run.missile_charges == 0
		Lesson.SHIELD:
			_label.text = "Collect the shield at center. No button required."
			_action.text = "Offer shield again"
			_action.show()
		Lesson.ABSORB:
			_label.text = "Optional: let the shielded training emitter's marked shot spend your shield, or dodge." if PrivateScope.valid() else "Optional: let one marked practice shot spend your shield, or dodge and skip."
			_action.text = "Offer practice shield" if _sortie.run.passive_shields == 0 else "Send one practice shot"
			_action.show()
		Lesson.RANK_LOSS:
			_label.text = "Unshielded contact loses one tier. At Tier 1 the next hit ends the sortie. Try one marked shot or skip." if PrivateScope.valid() else "Optional: without a shield, a hit drops a tier. At Tier 1, the next unshielded hit ends a sortie."
			_action.text = "Send one practice shot"
			_action.show()
		Lesson.RECOVER:
			_label.text = "Collect the weapon upgrade at center for +1. In a real Core sortie, eligible drops are more likely when you are behind and rarer when ahead."
			_action.text = "Offer upgrade again"
			_action.show()
		Lesson.RAIL:
			_label.text = "When ready, read the rail warning and move into the marked left safe gap."
			_action.text = "Start warning"
			_action.visible = _rail().warning_at == RAIL_IDLE
			if _rail_failed:
				_label.text = "The rail touched your lane. Review the gap or restart practice."
				_action.text = "Practice again"
				_action.show()
		Lesson.COMPLETE:
			_label.text = "Practice finished. Nothing carries into combat. Return to the briefing or repeat."
			_action.text = "Practice again"
			_action.show()
