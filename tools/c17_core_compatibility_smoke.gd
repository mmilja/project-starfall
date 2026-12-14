extends "o01_trial_snapshot_smoke.gd"

const Sortie := preload("res://combat/sortie.gd")
const CoreScene := preload("res://combat/c02_passive_shield_fixture.tscn")
const BaseScene := preload("res://combat/sortie.tscn")
const Compat := preload("res://combat/core_compatibility.gd")
const State := preload("res://combat/run_state.gd")
const Terminal := preload("res://combat/terminal_encounter.gd")
const Warden := preload("res://combat/warden_encounter.tscn")
const SavedStore := preload("res://profile/local_profile.gd")
const HorizonRemix := preload("res://combat/encounters/event_horizon_remix.tres")
const ProbePath := "user://c16-probe/c17.save"


func mount(next: Sortie) -> void:
	scene = next
	for audio in scene.find_children("*", "AudioStreamPlayer", true, false):
		audio.stream = null
	root.add_child(scene)
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)


func hit(shielded: bool) -> void:
	if shielded:
		scene._range._add_pickup(State.Pickup.SHIELD, scene._ship.position)
		scene._physics_process(STEP)
	scene._launch_terminal_bolt(scene._ship.position, Vector2.DOWN)
	scene._physics_process(STEP)


func verify() -> void:
	var profile := root.get_node("LocalProfile")
	var untouched: Dictionary = profile.profile.duplicate(true)
	var legacy_return := BaseScene.instantiate() as Sortie
	var forbidden_return := BaseScene.instantiate() as Sortie
	for fixture in [legacy_return, forbidden_return]:
		fixture.sector_id = "event_horizon_remix"
		fixture.encounter = HorizonRemix
	forbidden_return.core_survival_fixture = true
	forbidden_return.fixture_results = true
	check(legacy_return.select_objective("return_path") and not forbidden_return.select_objective("return_path"),
		"Actual Return Path definition remains selectable only in Legacy")
	for fixture in [legacy_return, forbidden_return]:
		mount(fixture)
		scene.queue_free()
		await process_frame
	check(Compat.requires_legacy_reflect("prism_veil") and Compat.requires_legacy_reflect(Trials.RETURN)
		and Compat.utility_role("reflection_lens") == &"legacy_only_pending_review"
		and Compat.utility_role("standard_shield") == &"neutral_no_active_shield"
		and Compat.utility_role("engine_accelerator") == &"movement_only", "Explicit internal dispositions do not mutate stable IDs")
	for absorbed in [true, false]:
		var probe := CoreScene.instantiate() as Sortie
		var candidate_store := SavedStore.new()
		DirAccess.make_dir_recursive_absolute("user://c16-probe")
		for path in [ProbePath, ProbePath + ".bak"]:
			if FileAccess.file_exists(path):
				DirAccess.remove_absolute(path)
		candidate_store.save_path = ProbePath
		check(candidate_store.load_profile() == OK, "Isolated candidate store")
		probe.configure_core_record_probe(candidate_store)
		mount(probe)
		hit(absorbed)
		scene._launch_terminal_bolt(scene._ship.position, Vector2.DOWN)
		scene._physics_process(STEP)
		check(scene.run.core_unshielded_contacts == (0 if absorbed else 1), "Actual absorbed vs unabsorbed contact; grace ignored")
		var boss := Warden.instantiate() as Terminal
		boss.ship = scene._ship
		boss.run = scene.run
		for audio in boss.find_children("*", "AudioStreamPlayer", true, false):
			audio.stream = null
		scene.add_child(boss)
		boss.set_physics_process(false)
		scene._terminal = boss
		boss.salvage_confirmed.connect(scene._show_victory)
		boss.damage_part(0, boss.hp[0])
		scene._physics_process(STEP)
		check(boss.outcome == Terminal.Outcome.OFFER and Compat.saffron(boss, "orbital_defense").is_empty(), "Saffron not earned before real salvage choice")
		boss.confirm_salvage(boss.survivors[0])
		check(scene._victory_saved and (Compat.SAFFRON in candidate_store.profile.owned_styles) == absorbed
			and (candidate_store.profile.core_records.goals.has("orbital_defense")) == absorbed
			and not "prism_veil" in candidate_store.profile.owned_styles, "Only actual clean Core Orbital victory earns Saffron, never Prism")
		check(Compat.saffron(boss, "orbital_defense_remix").is_empty(), "No remix Saffron award")
		scene.queue_free()
		await process_frame
		candidate_store.free()
	for mode in ["absorbed", "unshielded"]:
		var thread := BaseScene.instantiate() as Sortie
		var snapshot := Trials.snapshot(profile, Trials.THREAD, Trials.LOANER, "Classic", Trials.CURRENT)
		check(thread.capture_core_thread_probe(snapshot, Trials.encounter_for(Trials.THREAD)), "Actual authored Thread comparison launch")
		mount(thread)
		check(scene.run.uses_core_rules() and scene.run.passive_shields == 0 and not scene.trial_won(), "No starting shield or premature goal")
		hit(mode == "absorbed")
		var saw_mine := false
		var saw_side := false
		for i in 1800:
			if scene.trial_finished() or not scene.run.is_alive():
				break
			var aim := 150.0
			var fire := false
			if scene.run.elapsed_time < 4.0:
				saw_mine = saw_mine or not scene._waves.mines.is_empty()
				saw_side = saw_side or not scene._bolts.is_empty()
			else:
				for id in [&"spore", &"gap_broadside"]:
					var enemy = scene._waves.belt_member(id)
					if enemy != null:
						aim = enemy.position.x
						fire = true
						break
			if fire and absf(aim - scene._ship.position.x) < 8:
				Input.action_press("primary_fire")
			else:
				Input.action_release("primary_fire")
			steer(scene._ship, aim, mode == "absorbed")
			scene._physics_process(STEP)
		Input.action_release("primary_fire")
		check(scene.trial_finished() and scene.run.is_alive() and saw_mine and saw_side
			and scene.trial_won() == (mode == "absorbed") and scene.run.core_unshielded_contacts == (0 if mode == "absorbed" else 1),
			"Actual authored mine and volley clear; tier damage defeats Thread v2 even while alive")
		scene.retry()
		check(scene.run.core_unshielded_contacts == 0 and scene.run.passive_shields == 0, "Retry resets Core goal ledger")
		scene.queue_free()
		await process_frame
	for core in [false, true]:
		var fixed := CoreScene.instantiate() as Sortie
		fixed.core_survival_fixture = core
		fixed.encounter = fixed.encounter.duplicate_deep(Resource.DEEP_DUPLICATE_ALL)
		for wave in fixed.encounter.waves:
			if wave.id == &"offset_passes":
				fixed.encounter.waves = [wave]
				break
		fixed.encounter.requires_terminal = false
		mount(fixed)
		if not core:
			scene.run.set_shield_energy(25)
		scene._waves.advance(1.0)
		var rook = scene._waves.belt_member(&"shield_rook")
		check(rook != null, "Authored shield-bearing Rook exists")
		if rook != null:
			scene._waves.damage(rook, rook.health)
			var at := Vector2.ZERO
			for item in scene._range._pickups:
				if item.kind == State.Pickup.SHIELD:
					at = item.position
			check(at != Vector2.ZERO and scene.run.passive_shields == 0, "Authored Rook launch is not an immediate grant")
			scene._range.advance_pickups(STEP, scene.field_rect, at, at)
			check((scene.run.passive_shields == 1 and scene.run.shield_energy == 0.0) if core else
				(scene.run.passive_shields == 0 and scene.run.shield_energy > 25.0), "Same authored pickup becomes one finite charge only under Core")
		scene.queue_free()
		await process_frame
	check(profile.profile == untouched, "No campaign ownership, preset, legacy mastery or Trial record changed in live profile")
	if failures == 0:
		print("C17 compatibility verified: Core Saffron and actual Thread v2, Legacy reflect separation, authored finite shield pickup")
	quit(int(failures > 0))
