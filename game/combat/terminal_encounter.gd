extends Node2D

const UIScale := preload("res://ui/ui_scale.gd")
var field_rect := preload("res://combat/combat_field.gd").CLASSIC

const Vanguard = preload("res://prototype/vanguard.gd")
const RunState = preload("res://combat/run_state.gd")
const ThreatSource := preload("res://combat/threat_source.gd")
var emitting_bolt_source: ThreatSource

signal bolt_launched(origin: Vector2, direction: Vector2)

func emit_sourced_bolt(origin: Vector2, direction: Vector2, hardpoint: StringName, kind: ThreatSource.Kind = ThreatSource.Kind.TERMINAL_HARDPOINT) -> void:
	var boss_key: String = get_script().resource_path.get_file().get_basename()
	var key := StringName("%s/%s" % [boss_key, hardpoint])
	# One terminal per sortie. This key is local to the physical terminal family.
	emitting_bolt_source = ThreatSource.new(kind, key, 0, origin, run.elapsed_time)
	bolt_launched.emit(origin, direction)
	emitting_bolt_source = null
signal curve_launched(curve: SortieCurve)
const SortieCurve = preload("res://combat/encounters/gravity_curve.gd")
func emit_sourced_curve(curve: SortieCurve, hardpoint: StringName, kind: ThreatSource.Kind = ThreatSource.Kind.TERMINAL_HARDPOINT) -> void:
	var boss_key: String = get_script().resource_path.get_file().get_basename()
	curve.threat_source = ThreatSource.new(kind, StringName("%s/%s" % [boss_key, hardpoint]), 0, curve.position_at(0.0), run.elapsed_time)
	curve_launched.emit(curve)

signal salvage_confirmed
enum Outcome { FIGHTING, DEFEAT, OFFER, VICTORY }

var run := RunState.new()
var outcome := Outcome.FIGHTING
var final_hp: Array
var survivors: Array[int] = []
var _offered_salvage:Array[int]=[]
var _demo_salvage_director:RefCounted
var confirmed_module := ""
var confirmed_id: StringName = &""
@onready var results: VBoxContainer = get_node_or_null("Results")


var ship: Vanguard
var hp: Array
var contacts := 0
# Explicit authenticated stress candidate only; never accelerates phase time.
var firing_rate_multiplier:=1
var firing_interval_scale:=1.0
var core_threat_sources := false
# Explicit private RC2 redesign only. Historic source, public and standalone
# fixtures keep their original art, target centers and collision behavior.
var rc2_redesign := false
var rc2_old_centers:Array[Vector2]=[]

func capture_rc2_pose()->void:
	if not rc2_redesign:return
	rc2_old_centers.clear()
	for part in hp.size():rc2_old_centers.append(target_center(part))

func threat_visual() -> Dictionary:
	var visual: Dictionary = get_node("/root/LocalProfile").profile.settings.duplicate() if is_inside_tree() else {}
	visual["Core threat sources"] = core_threat_sources
	return visual


func core_destroyed() -> bool:
	return hp[0] == 0


func advance_pattern(_delta: float) -> void:
	pass


## Only explicit terminal pressure candidates expose a real active rail.
func active_pressure_rail()->Resource:
	return null


func pressure_rail_serial()->int:
	return 0


func target_center(_part: int) -> Vector2:
	return Vector2.ZERO


func target_radius(_part: int) -> float:
	return 0


func exposed(_part: int) -> bool:
	return false


func salvage_names() -> Dictionary:
	return {}


func salvage_ids() -> Dictionary:
	return {}


func part_name(part: int) -> String:
	return salvage_names()[part]


func hit_target(start: Vector2, end: Vector2, damage := 1) -> bool:
	var contact := first_contact(start, end)
	if contact.x < 0:
		return false
	damage_part(int(contact.x), damage)
	return true


func first_contact(start: Vector2, end: Vector2) -> Vector2:
	var nearest := INF
	var target := -1
	for part in hp.size():
		if not exposed(part):
			continue
		var center:=target_center(part)
		var radius:=target_radius(part)
		# Current Core stationary bosses must accept an already-overlapping
		# projectile when an exposed part opens, like the moving solver.
		# Preserve historical standalone/old-export contact semantics.
		var fraction:=0.0 if core_threat_sources and start.distance_squared_to(center)<=radius*radius and OS.has_feature("starfall_rc7_l42_cyclic") else Geometry2D.segment_intersects_circle(start,end,center,radius)
		if fraction >= 0 and fraction < nearest:
			nearest = fraction
			target = part
	return Vector2(target, nearest)


## Projectiles may override relative swept contact for a moving terminal.
func first_moving_contact(start:Vector2,end:Vector2,t0:=0.0,t1:=1.0)->Vector2:
	if not rc2_redesign or rc2_old_centers.size()!=hp.size():return first_contact(start,end)
	var nearest:=INF;var target:=-1
	for part in hp.size():
		if not exposed(part):continue
		var center:=target_center(part)
		var old:=rc2_old_centers[part].lerp(center,t0)
		var current:=rc2_old_centers[part].lerp(center,t1)
		var a:=start-old;var b:=end-current
		var radius:=target_radius(part)
		var fraction:=0.0 if a.length_squared()<=radius*radius else Geometry2D.segment_intersects_circle(a,b,Vector2.ZERO,radius)
		if fraction>=0 and fraction<nearest:nearest=fraction;target=part
	return Vector2(target,nearest)


func previous_contact_center(part:int,prior:Vector2)->Vector2:
	return rc2_old_centers[part] if rc2_redesign and part<rc2_old_centers.size() else prior


signal actual_part_damage(part: int, destroyed: bool)


func damage_part(target: int, damage: int) -> void:
	var prior: int = hp[target]
	hp[target] = maxi(0, prior - damage)
	if hp[target] < prior:
		actual_part_damage.emit(target, hp[target] == 0)


## Only the explicitly reconstructed private Lab or exact admitted
## current live campaign source can filter intact terminal salvage.
## Physical survivor facts remain separate from eligible offered parts.
func configure_demo_salvage_gate(director:RefCounted,store:Node,authority:RefCounted=null,scene:Node=null)->bool:
	if outcome!=Outcome.FIGHTING or _demo_salvage_director!=null or director==null or not director.terminal_demo_bound(store,scene_file_path,authority,scene,self):return false
	_demo_salvage_director=director
	return true

func has_demo_salvage_gate()->bool:return _demo_salvage_director!=null

func resolve_step() -> void:
	if outcome != Outcome.FIGHTING:
		return
	if run.allows_terminal_victory(core_destroyed()):
		final_hp = hp.duplicate()
		final_hp.make_read_only()
		for part: int in salvage_names():
			if final_hp[part] > 0:
				survivors.append(part)
		survivors.make_read_only()
		for part in survivors:
			if _demo_salvage_director==null or _demo_salvage_director.terminal_demo_eligible(salvage_ids()[part],scene_file_path):_offered_salvage.append(part)
		_offered_salvage.make_read_only()
		outcome = Outcome.VICTORY if _offered_salvage.is_empty() else Outcome.OFFER
	elif not run.is_alive():
		outcome = Outcome.DEFEAT
	else:
		return

	ship.set_physics_process(false)
	ship.set_process_input(false)
	results.show()
	var title: Label = $Results/Title
	if outcome == Outcome.DEFEAT:
		title.text = "Defeat"
	elif _offered_salvage.is_empty():
		title.text = "Victory — all subsystems destroyed. No salvage." if survivors.is_empty() else "Victory — no demonstrated salvage."
	else:
		title.text = "Victory — confirm one salvage module"
		for part in _offered_salvage:
			var choice := Button.new()
			choice.text = salvage_names()[part]
			choice.pressed.connect(confirm_salvage.bind(part))
			results.add_child(choice)
		get_node("/root/Access").require_fresh_confirm()
		(results.get_child(1) as Button).grab_focus()


func apply_ui_scale(percent: int) -> void:
	if not is_instance_valid(results):
		return
	UIScale.apply(results, percent, 22)
	var label := results.get_node_or_null("Title") as Label
	if label:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func confirm_salvage(part: int) -> void:
	if outcome != Outcome.OFFER or not _offered_salvage.has(part) or not survivors.has(part):
		return
	if _demo_salvage_director!=null and not _demo_salvage_director.consume_terminal_demo(salvage_ids()[part],scene_file_path,part):return
	outcome = Outcome.VICTORY
	confirmed_module = salvage_names()[part]
	confirmed_id = salvage_ids()[part]
	run.record_recovery(confirmed_id, confirmed_module, true)
	$Results/Title.text = "Victory — salvage selected: " + confirmed_module
	for child in results.get_children():
		if child is Button:
			child.hide()
	salvage_confirmed.emit()
