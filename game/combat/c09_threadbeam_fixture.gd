extends "res://combat/sortie.gd"

## Only this private Core fixture can use the proposed Threadbeam ladder.
func retry() -> void:
	_threadbeam_profile_enabled = false
	super.retry()
	if not fixture_results or not run.uses_core_rules() or not _launch_snapshot.is_empty() or not _trial_snapshot.is_empty():
		return
	var comparison_gear := _visual_gear.duplicate(true)
	comparison_gear.primary = ThreadbeamProfile.MODULE
	comparison_gear.make_read_only()
	_visual_gear = comparison_gear
	_cannon.module_id = comparison_gear.primary
	_threadbeam_profile_enabled = true
	_cannon.deep_profile_enabled = false
	run.primary_tier_cap = ThreadbeamProfile.MAX_TIER
	_show_loadout()
