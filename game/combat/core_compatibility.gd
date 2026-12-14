extends RefCounted

const State := preload("res://combat/run_state.gd")
const Terminal := preload("res://combat/terminal_encounter.gd")
const Modules := preload("res://profile/module_catalog.gd")
const ORBITAL := "orbital_defense"
const SAFFRON := "saffron_guard"
const THREAD := "thread_the_gap"
const NO_UNSHIELDED_VERSION := 2

## Internal candidate disposition only. No profile mapping or replacement.
static func utility_role(id: String) -> StringName:
	if id == "standard_shield":
		return &"neutral_no_active_shield"
	if id == "engine_accelerator":
		return &"movement_only"
	if id in Modules.SLOT_MODULES.utility:
		return &"legacy_only_pending_review"
	return &"unknown"

static func requires_legacy_reflect(goal: String) -> bool:
	return goal in ["prism_veil", "return_fire", "return_path"]

static func thread_met(state: State, cleared: bool) -> bool:
	return cleared and state.is_alive() and state.uses_core_rules() and state.core_unshielded_contacts == 0

static func saffron(terminal: Terminal, route: String) -> Dictionary:
	if route != ORBITAL or terminal.outcome != Terminal.Outcome.VICTORY or not terminal.run.allows_terminal_victory(terminal.core_destroyed()) or not thread_met(terminal.run, true):
		return {}
	return {"id": SAFFRON, "version": NO_UNSHIELDED_VERSION}
