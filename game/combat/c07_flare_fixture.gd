extends "res://combat/sortie.gd"

## Dedicated comparison loaner. Never enters the sector/trial launch catalog
## or persists equipment, records, rank, or capability to a player profile.
func retry() -> void:
	_cannon.flare_profile_enabled = false
	super.retry()
	if not fixture_results or not run.uses_core_rules() or not _launch_snapshot.is_empty() or not _trial_snapshot.is_empty():
		return
	var comparison_gear := _visual_gear.duplicate(true)
	comparison_gear.primary = _cannon.DeepProfiles.Flare.MODULE
	comparison_gear.make_read_only()
	_visual_gear = comparison_gear
	_cannon.module_id = comparison_gear.primary
	_cannon.flare_profile_enabled = true
	_cannon.deep_profile_enabled = true
	run.primary_tier_cap = _cannon.DeepProfiles.MAX_TIER
	_show_loadout()
