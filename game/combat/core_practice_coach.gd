extends Node
## Training orchestration only. All movement, attacks, damage and pickup
## collection are performed by the same live Sortie components as play.
const State := preload("res://combat/run_state.gd")
const UI := preload("res://ui/ui_scale.gd")
const VERSION := 1
const RAIL_IDLE := 100000.0
const MARKERS := [155.0, 565.0]
enum Lesson { STEER, AIM, SECONDARY, SHIELD, ABSORB, RANK_LOSS, RECOVER, RAIL, COMPLETE }

var lesson := Lesson.STEER
var proof: Dictionary = {}
var _sortie: Node
var _panel: PanelContainer
var _readout: VBoxContainer
var _prompt_layout_pending:=false
const Console := preload("res://rc/console_theme.gd")
const CombatConsole := preload("res://rc/combat_console_skin.gd")
var _lesson_icon: TextureRect
var _label: Label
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
var _emitter: Emitter
var _shot_at := -1.0
var _shot_origin := Vector2.ZERO
var _shot_lesson := -1
var _emitter_until := -1.0

func _ready() -> void:
	_sortie = get_parent()
	process_mode = Node.PROCESS_MODE_ALWAYS
	var hud := _sortie.get_node("Overlay/Hud")
	_panel = PanelContainer.new()
	_panel.position = Vector2(26, 132)
	_panel.custom_minimum_size.x = 668
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_panel)
	if PrivateScope.cyclic_active():
		_readout=hud.get_node("Readout") as VBoxContainer
		_readout.sort_children.connect(_queue_prompt_layout)
		_panel.minimum_size_changed.connect(_queue_prompt_layout)
	_label = Label.new()
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var prompt := HBoxContainer.new()
	prompt.mouse_filter=Control.MOUSE_FILTER_IGNORE
	prompt.add_theme_constant_override("separation",10)
	_panel.add_child(prompt)
	_lesson_icon=TextureRect.new()
	_lesson_icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	_lesson_icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_lesson_icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
	prompt.add_child(_lesson_icon)
	_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	prompt.add_child(_label)
	_emitter = Emitter.new()
	_emitter.name = "PracticeEmitter"
	_sortie.add_child.call_deferred(_emitter)
	_apply_scale()

func refresh_presentation() -> void:
	_apply_scale()
	_show()

func _apply_scale() -> void:
	var scale: int = get_node("/root/LocalProfile").profile.settings.get("UI scale", 100)
	UI.apply(_panel, scale, 18)
	_lesson_icon.custom_minimum_size=Vector2.ONE*roundi(20*scale/100.0)
	if PrivateScope.valid():
		Console.apply(_panel,scale)
		CombatConsole.paint_local_theme(_panel)
	if PrivateScope.cyclic_active():_queue_prompt_layout()

# Current HUD feedback rows appear and disappear between lessons. Anchor
# below measured, visible content after its VBox layout, not a fixed y.
func _queue_prompt_layout()->void:
	if _prompt_layout_pending or not is_instance_valid(_readout):return
	_prompt_layout_pending=true
	_position_prompt.call_deferred()

func _position_prompt()->void:
	_prompt_layout_pending=false
	if not is_instance_valid(_panel) or not is_instance_valid(_readout):return
	var hud:=_panel.get_parent() as Control
	var y:=132.0
	for child in _readout.get_children():
		if child is Control and child.is_visible_in_tree():
			y=maxf(y,child.get_global_rect().end.y-hud.get_global_rect().position.y+8.0)
	if not is_equal_approx(_panel.position.y,y):_panel.position.y=y
	var wanted_height:=_panel.get_combined_minimum_size().y
	if not is_equal_approx(_panel.size.y,wanted_height):_panel.size.y=wanted_height

func _process(_delta: float) -> void:
	_panel.visible = not get_tree().paused and not _sortie._defeat_menu.visible
	if is_instance_valid(_emitter):
		_emitter.lane_markers = _panel.visible and lesson == Lesson.STEER
		_emitter.age = _sortie.run.elapsed_time
		_emitter.reduced_flash = get_node("/root/LocalProfile").profile.settings.get("Reduced flash", false)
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
	if is_instance_valid(_emitter):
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
			elif _ammo_before == 0:
				_offer(State.Pickup.MISSILE)
		Lesson.SHIELD, Lesson.RECOVER:
			_offer(State.Pickup.SHIELD if lesson == Lesson.SHIELD else State.Pickup.WEAPON)
		Lesson.ABSORB:
			if _sortie.run.passive_shields == 0:
				_offer(State.Pickup.SHIELD)
			else:
				_schedule_shot()
		Lesson.RANK_LOSS:
			_schedule_shot()
		Lesson.RAIL:
			var rail = _rail()
			if rail.warning_at == RAIL_IDLE:
				rail.warning_at = _sortie.run.elapsed_time + 0.7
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
					_rail_seen = false
					_rail_clear = true
					rail.warning_at = _sortie.run.elapsed_time + 2.0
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
	_shot_next = _sortie.run.elapsed_time + 0.8
	match lesson:
		Lesson.SECONDARY:
			_ammo_before = _sortie.run.missile_charges
		Lesson.SHIELD:
			_offer(State.Pickup.SHIELD)
		Lesson.RECOVER:
			_offer(State.Pickup.WEAPON)
		Lesson.COMPLETE:
			_remember("completed")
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

func _schedule_shot() -> void:
	var age: float = _sortie.run.elapsed_time
	if age < _shot_next or not _sortie._bolts.is_empty() or _shot_at >= 0.0 or not is_instance_valid(_emitter):
		return
	if _sortie.run.primary_tier == 1 and _sortie.run.passive_shields == 0:
		return
	_shot_next = age + 2.4
	_shot_origin = Vector2(_sortie._ship.position.x, 460)
	_shot_at = age + 0.6
	_shot_lesson = lesson
	_emitter.origin = _shot_origin
	_emitter.active = true
	_emitter.charging = true
	_emitter.update_visual()

func blocks_primary(from: Vector2, to: Vector2) -> bool:
	if not is_instance_valid(_emitter) or not _emitter.active:
		return false
	var center := _emitter.origin - Vector2(0, 15)
	var edge := Geometry2D.segment_intersects_circle(from, to, center, Emitter.SHIELD_RADIUS)
	if edge < 0.0 and from.distance_squared_to(center) > Emitter.SHIELD_RADIUS * Emitter.SHIELD_RADIUS:
		return false
	_emitter.blocked_at = from.lerp(to, maxf(0.0, edge))
	_emitter.blocked_until = _sortie.run.elapsed_time + 0.18
	return true

func _clear_emitter() -> void:
	_shot_at = -1.0
	_shot_lesson = -1
	_emitter_until = -1.0
	if is_instance_valid(_emitter):
		_emitter.active = lesson in [Lesson.ABSORB, Lesson.RANK_LOSS]
		if _emitter.active:
			_emitter.origin = Vector2(_sortie._ship.position.x, 460)
		_emitter.charging = false
		_emitter.update_visual()


func _show() -> void:
	var icons := ["steer","aim","ammo","shield","shield","rank","rank","rail","confirm"]
	_lesson_icon.texture=Console.glyph(icons[lesson])
	var access := get_node("/root/Access")
	match lesson:
		Lesson.STEER:
			if PrivateScope.cyclic_active():
				var left:String=access.binding_label(&"steer_left",true)
				var right:String=access.binding_label(&"steer_right",true)
				if access.steering_inputs_overlap():
					_label.text="Shared steering inputs cancel. Move the mouse or assign distinct controls in Settings → Controls."
				elif left=="Unbound" or right=="Unbound":
					_label.text="Move the mouse to a marker. Assign held steering controls in Settings → Controls."
				else:
					_label.text = "Reach a marker. Mouse or keys: %s · %s." % [left,right]
			else:
				_label.text = "Fly to either marker. Move the mouse or use %s / %s." % [access.binding_label(&"steer_left"), access.binding_label(&"steer_right")]
		Lesson.AIM:
			var binding:String=access.binding_label(_sortie.control_action(&"primary_fire"))
			if PrivateScope.cyclic_active() and InputMap.action_get_events(_sortie.control_action(&"primary_fire")).is_empty():
				_label.text = "Primary weapon is unbound. Pause, then Settings → Controls to assign it."
			elif PrivateScope.cyclic_active():
				if _sortie._cannon.toggle_mode_enabled():
					_label.text = "Press %s to start / stop firing; hit both drones."%binding
				else:
					var held_binding:String=access.binding_label(_sortie.control_action(&"primary_fire"),true)
					_label.text = "Primary Hold needs a held key or button. Pause, then Settings → Controls to select Toggle or assign one." if held_binding=="Unbound" else "Hold %s to hit both drones."%held_binding
			else:_label.text = "Hit both drones: " + binding + "."
		Lesson.SECONDARY:
			if PrivateScope.cyclic_active() and InputMap.action_get_events(_sortie.control_action(&"secondary_fire")).is_empty():
				_label.text = "Secondary weapon is unbound. Pause, then Settings → Controls to assign it."
			else:
				_label.text = "Fire your secondary: " + access.binding_label(_sortie.control_action(&"secondary_fire")) + "."
		Lesson.SHIELD:
			_label.text = "Fly into the falling shield."
		Lesson.ABSORB:
			_label.text = "Let a shot hit your shield." if PrivateScope.cyclic_active() else "Let a practice shot hit your shield."
		Lesson.RANK_LOSS:
			_label.text = "Take one hit to lose a tier." if PrivateScope.cyclic_active() else "Let a shot hit the ship. Notice the lost tier."
		Lesson.RECOVER:
			_label.text = "Collect the falling upgrade to regain a tier."
		Lesson.RAIL:
			_label.text = "Try the open lane again." if _rail_failed else "Watch the charging rail. Move into the gap."
		Lesson.COMPLETE:
			_label.text = "Practice complete. Pause with %s to leave or restart."%access.binding_label(&"drill_pause") if PrivateScope.cyclic_active() else "Practice complete. Pause to leave or restart."
