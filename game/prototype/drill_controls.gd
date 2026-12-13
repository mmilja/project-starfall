extends CanvasLayer

const UIScale := preload("res://ui/ui_scale.gd")

const FlightPath = preload("res://prototype/flight_path.gd")
const PracticeRange = preload("res://prototype/practice_range.gd")
const Vanguard = preload("res://prototype/vanguard.gd")
const PROFILE_NAMES := ["Flat", "Shallow", "Deep"]
const RESULT_HEADERS := ["Beat", "Left", "Center", "Right", "Contacts"]

@export var drill: PracticeRange
@export var ship: Vanguard

@onready var _pause_button: Button = %PauseButton
@onready var _timer: Label = %Timer
@onready var _menu: Control = %Menu
@onready var _title: Label = %Title
@onready var _summary: Label = %Summary
@onready var _results: RichTextLabel = %Results
@onready var _profile: OptionButton = %Profile
@onready var _hitboxes: CheckButton = %Hitboxes
@onready var _restart_button: Button = %RestartButton
@onready var _resume_button: Button = %ResumeButton

var _completed := false
var _owns_pause := false
var _window_focused := false


func _ready() -> void:
	var percent: int = get_node("/root/LocalProfile").profile.settings.get("UI scale", 100)
	UIScale.apply($Hud, percent, 21)
	if percent > 100:
		_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_results.add_theme_font_size_override("normal_font_size", roundi(18 * percent / 100.0))
		_results.add_theme_font_size_override("bold_font_size", roundi(18 * percent / 100.0))
		_results.add_theme_constant_override("table_h_separation", 6)
		_results.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for name_text in PROFILE_NAMES:
		_profile.add_item(name_text)
	_profile.select(ship.flight_profile)
	_profile.item_selected.connect(_change_profile)
	_hitboxes.toggled.connect(_set_hitboxes)
	_pause_button.pressed.connect(_pause_trial)
	_restart_button.pressed.connect(_restart_trial)
	_resume_button.pressed.connect(_resume_trial)
	%CombatButton.pressed.connect(_start_combat)
	%HangarButton.pressed.connect(func(): get_node("/root/LaunchContext").open_hangar("res://prototype/arena.tscn"))
	%TitleButton.pressed.connect(func(): get_tree().change_scene_to_file("res://ui/title.tscn"))
	drill.trial_finished.connect(_show_results)
	var window := get_window()
	_window_focused = window.has_focus()
	window.focus_entered.connect(_on_focus_entered)
	window.focus_exited.connect(_on_focus_exited)


func _exit_tree() -> void:
	if _owns_pause:
		get_tree().paused = false


func _process(_delta: float) -> void:
	_timer.text = "%.1f s" % drill.elapsed_time


func _on_focus_entered() -> void:
	_window_focused = true


func _on_focus_exited() -> void:
	if _window_focused:
		_window_focused = false
		_pause_if_unfocused.call_deferred()


func _pause_if_unfocused() -> void:
	# Window managers can deliver loss and gain in the same event batch.
	if not _window_focused:
		_pause_trial()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"drill_pause"):
		if not _completed:
			if _menu.visible:
				_resume_trial()
			else:
				_pause_trial()
	elif event.is_action_pressed(&"drill_restart"):
		_restart_trial()
	elif event.is_action_pressed(&"drill_hitboxes"):
		_hitboxes.button_pressed = not _hitboxes.button_pressed
	else:
		return
	get_viewport().set_input_as_handled()


func _pause_trial() -> void:
	if _menu.visible or get_tree().paused:
		return
	_title.text = "Paused"
	_summary.hide()
	_results.hide()
	_resume_button.show()
	_open_menu()
	_resume_button.grab_focus()


func _open_menu() -> void:
	drill.require_fresh_fire()
	ship.clear_mouse_target()
	_owns_pause = true
	get_tree().paused = true
	_pause_button.hide()
	_menu.show()


func _resume_trial() -> void:
	drill.require_fresh_fire()
	_close_menu()


func _change_profile(_index: int) -> void:
	_restart_trial()


func _start_combat() -> void:
	get_node("/root/LaunchContext").launch(preload("res://profile/sector_catalog.gd").DEFAULT_ID)


func _restart_trial() -> void:
	drill.restart(_profile.selected as FlightPath.Profile)
	_completed = false
	_close_menu()


func _close_menu() -> void:
	_menu.hide()
	_pause_button.show()
	if _owns_pause:
		_owns_pause = false
		get_tree().paused = false


func _set_hitboxes(enabled: bool) -> void:
	drill.show_hitboxes = enabled


func _show_results() -> void:
	_completed = true
	_title.text = "Drill results"
	var large: bool = get_node("/root/LocalProfile").profile.settings.get("UI scale", 100) > 125
	var table := PackedStringArray(["[table=5]"])
	for heading in RESULT_HEADERS:
		table.append("[cell][b]%s[/b][/cell]" % heading)

	var hits := 0
	var contacts := 0
	var target_count := 0
	for index in range(drill.beat_results.size()):
		var result := drill.beat_results[index]
		table.append("[cell]%s[/cell]" % PracticeRange.BEAT_NAMES[index])
		for target in range(PracticeRange.TARGET_CENTERS.size()):
			table.append("[cell]%s[/cell]" % _target_outcome(result, target))
		table.append("[cell]%d[/cell]" % result.contact_count())
		hits += result.hit_count()
		contacts += result.contact_count()
		target_count += result.target_times.size()
	table.append("[/table]")

	_summary.text = "%s  ·  %s  ·  %.2f s\nHits %d / %d    Contacts %d" % [
		PROFILE_NAMES[ship.flight_profile], _steering_summary(), drill.elapsed_time,
		hits, target_count, contacts,
	]
	if large:
		var lines := PackedStringArray()
		for index in drill.beat_results.size():
			var result := drill.beat_results[index]
			var values := PackedStringArray()
			for target in PracticeRange.TARGET_CENTERS.size():
				values.append(RESULT_HEADERS[target + 1] + " " + _target_outcome(result, target))
			lines.append("%s: %s · Contacts %d" % [PracticeRange.BEAT_NAMES[index], ", ".join(values), result.contact_count()])
		_results.text = "\n".join(lines)
	else:
		_results.text = "".join(table)
	_summary.show()
	_results.show()
	_resume_button.hide()
	_open_menu()
	_restart_button.grab_focus()


func _target_outcome(result: PracticeRange.BeatResult, target: int) -> String:
	if target >= result.target_times.size():
		return "–"
	var time := result.target_times[target]
	return "%.2f s" % time if time >= 0.0 else "Miss"


func _steering_summary() -> String:
	if ship.used_keyboard and ship.used_mouse:
		return "Keyboard and mouse"
	if ship.used_keyboard:
		return "Keyboard steering"
	if ship.used_mouse:
		return "Mouse steering"
	return "No steering used"
