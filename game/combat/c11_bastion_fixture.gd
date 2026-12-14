extends "res://combat/sortie.gd"

const Bastion := preload("res://combat/command_bastion.gd")
const FIRST_WINDOW_CANDIDATE_END := 4.15

var comparison_primary := "pulse_cannon"
var short_first_window := false
var first_flank_window := false


func retry() -> void:
	super.retry()
	if not fixture_results or not _launch_snapshot.is_empty() or not _trial_snapshot.is_empty():
		return
	if not _cannon.DeepProfiles.supported(comparison_primary):
		return
	var comparison_gear := _visual_gear.duplicate(true)
	comparison_gear.primary = comparison_primary
	comparison_gear.make_read_only()
	_visual_gear = comparison_gear
	_cannon.module_id = comparison_primary
	_cannon.deep_profile_enabled = true
	run.primary_tier_cap = _cannon.DeepProfiles.MAX_TIER
	_show_loadout()


func _physics_process(delta: float) -> void:
	var previous := _terminal
	super._physics_process(delta)
	if fixture_results and _terminal != previous and _terminal is Bastion:
		if short_first_window:
			_terminal.compare_short_first_opening(FIRST_WINDOW_CANDIDATE_END)
		elif first_flank_window and comparison_primary in ["pulse_cannon", "plasma_spreader"] and run.missile_charges == 0:
			_terminal.compare_first_flank_opening()
