extends SceneTree

const Terminal := preload("res://combat/terminal_encounter.gd")
const Sortie := preload("res://combat/sortie.gd")
const Fixture := preload("res://combat/c02_passive_shield_fixture.tscn")
const SeedFixture := preload("res://combat/c05_attempt_seed_fixture.tscn")
const Warden := preload("res://combat/warden_encounter.tscn")
const Store := preload("res://profile/local_profile.gd")
const Outcome := preload("res://profile/core_outcome.gd")
const GOOD := "user://c16-probe/profile.save"
const BLOCKED := "user://c16-probe/unwritable/profile.save"
const STEP := 1.0 / 60.0
var failures := 0

func _initialize() -> void:
	verify.call_deferred()

func check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		printerr(label)

func add_warden(scene: Sortie, fatal: bool, destroy_salvage := false) -> Terminal:
	var boss := Warden.instantiate() as Terminal
	boss.ship = scene._ship
	boss.run = scene.run
	for audio in boss.find_children("*", "AudioStreamPlayer", true, false):
		audio.stream = null
	scene.add_child(boss)
	boss.set_physics_process(false)
	scene._terminal = boss
	boss.salvage_confirmed.connect(scene._show_victory)
	if destroy_salvage:
		for part in boss.salvage_ids():
			boss.damage_part(part, boss.hp[part])
	boss.damage_part(0, boss.hp[0])
	if fatal:
		scene.run.primary_tier = 1
		scene._launch_terminal_bolt(scene._ship.position, Vector2.DOWN)
	scene._physics_process(STEP)
	return boss

func collect_carrier(scene: Sortie) -> void:
	var now := 0.0
	for i in 2000:
		now += STEP
		scene._waves.advance(now)
		for enemy in scene._waves.live_enemies.duplicate():
			if enemy.spawn.id == &"rook_carrier" or scene._waves.wave_index == 0:
				scene._waves.damage(enemy, enemy.health)
		scene._waves.resolve_clear()
		if scene.run.pending_unlocks.has(&"plasma_spreader"):
			return

func verify() -> void:
	DirAccess.make_dir_recursive_absolute("user://c16-probe")
	for file in [GOOD, GOOD + ".bak"]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
	var store := Store.new()
	store.save_path = GOOD
	check(store.load_profile() == OK, "Isolated old-format profile")
	var no_rewards: Dictionary[StringName, String] = {}
	var historical := store.profile.duplicate(true)
	historical.sector_records["orbital_defense"] = {"wide_best_score":1700}
	historical.owned_styles.append("ceramic_patrol")
	check(store.save_profile(historical) == OK and store.bank_victory("orbital_defense",no_rewards,1700,{},false,-1,"","Wide")==ERR_INVALID_DATA,"Read historical Wide fixture but reject new Wide banks")
	var baseline := store.profile.duplicate(true)
	check(store._valid_core_goal("dead_colony_remix", {"id": "disarmed", "version": 1})
		and not store._valid_core_goal("dead_colony_remix", {"id": "disarmed", "version": 2})
		and not store._valid_core_goal("event_horizon_remix", {"id": "return_path", "version": 1}),
		"Versioned compatible proof only; Legacy reflection never silently converts")
	var scene := Fixture.instantiate() as Sortie
	for audio in scene.find_children("*", "AudioStreamPlayer", true, false):
		audio.stream = null
	scene.configure_core_record_probe(store)
	root.add_child(scene)
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	check(not scene._core_record_probe_context.is_empty(), "Guarded C16 probe enabled")
	collect_carrier(scene)
	check(scene.run.pending_unlocks.has(&"plasma_spreader"), "Actual marked Rook awards pending gear")
	var boss := add_warden(scene, true)
	check(boss.outcome == Terminal.Outcome.DEFEAT and scene._core_record_probe_snapshot.is_empty() and store.profile == baseline
		and scene.run.pending_unlocks.is_empty(), "Actual fatal same-step Warden destruction discards pending carrier")
	scene.retry()
	scene._ship.set_physics_process(false)
	collect_carrier(scene)
	check(scene.run.pending_unlocks.has(&"plasma_spreader") and not store.profile.owned_modules.has("plasma_spreader"),
		"Actual marked Rook awards pending gear, not ownership")
	store.save_path = BLOCKED
	boss = add_warden(scene, false)
	check(boss.outcome == Terminal.Outcome.OFFER and store.profile == baseline and boss.survivors.size() >= 2,
		"Real intact Warden survivor offer does not save before choosing")
	var chosen: int = boss.survivors[0]
	var other: int = boss.survivors[1]
	var selected := String(boss.salvage_ids()[chosen])
	var unselected := String(boss.salvage_ids()[other])
	var button := boss.results.get_child(1) as Button
	button.pressed.emit()
	check(boss.confirmed_id == StringName(selected) and scene.get_node("%SaveRetry").visible and store.profile == baseline,
		"One actual survivor chosen; failed write leaves pending and profile unchanged")
	var frozen := scene._core_record_probe_snapshot
	check(frozen.is_read_only() and frozen.gear.is_read_only() and frozen.rewards.is_read_only() and frozen.score == null,
		"Snapshot immutable and no score invented before C21 binding")
	scene._visual_gear = {"primary": "threadbeam", "secondary": "missile_burst", "utility": "standard_shield"}
	scene.run.record_recovery(&"threadbeam", "Threadbeam", true)
	boss.confirm_salvage(other)
	scene.retry()
	check(scene._core_record_probe_snapshot == frozen and boss.confirmed_id == StringName(selected),
		"Results Retry cannot discard pending save or change frozen salvage")
	store.save_path = GOOD
	scene.get_node("%SaveRetry").pressed.emit()
	check(scene._victory_saved and not scene.get_node("%SaveRetry").visible and store.core_revision() == 1
		and selected in store.profile.owned_modules and "plasma_spreader" in store.profile.owned_modules
		and unselected not in store.profile.owned_modules and "threadbeam" not in store.profile.owned_modules,
		"Actual Retry Save writes same frozen chosen reward and carrier once")
	check(store.profile.core_records.recent[0].gear.primary == "pulse_cannon" and store.profile.sector_records == baseline.sector_records
		and store.route_best("orbital_defense", "Wide") == 1700 and store.route_best("orbital_defense") == -1,
		"Frozen launch gear and Legacy Wide record survive without fabricated Classic best")
	check(store.bank_core_outcome(frozen) == OK and store.core_revision() == 1, "Duplicate receipt is idempotent")
	var malformed := frozen.duplicate(true)
	malformed.receipt = "malformed"
	malformed.make_read_only()
	check(store.bank_core_outcome(malformed) == ERR_INVALID_DATA, "Reject malformed snapshot")
	var cold := Store.new()
	cold.save_path = GOOD
	check(cold.load_profile() == OK and cold.profile == store.profile and cold.bank_core_outcome(frozen) == OK,
		"Cold reopen recovers both isolated Core and old Legacy records; duplicate safe")
	cold.free()
	for i in 9:
		scene.retry()
		scene._ship.set_physics_process(false)
		boss = add_warden(scene, false, true)
		check(boss.outcome == Terminal.Outcome.VICTORY and scene._victory_saved
			and scene._core_record_probe_snapshot.salvage.is_empty(), "Real clear with all parts lost saves no salvage")
	check(store.core_revision() == 10 and store.profile.core_records.recent.size() == Outcome.RECENT_LIMIT
		and store.bank_core_outcome(frozen) == ERR_INVALID_DATA, "Bounded recent summaries reject evicted stale snapshots")
	for entry in store.profile.core_records.recent:
		check(not entry.has("primary_tier") and not entry.has("hp"), "No permanent power or health field")
	scene.queue_free()
	await process_frame
	var debug_scene := SeedFixture.instantiate() as Sortie
	for audio in debug_scene.find_children("*", "AudioStreamPlayer", true, false):
		audio.stream = null
	debug_scene.configure_core_record_probe(store)
	root.add_child(debug_scene)
	debug_scene.set_physics_process(false)
	debug_scene._ship.set_physics_process(false)
	var exact := debug_scene.internal_attempt_seed()
	check(not exact.is_empty() and debug_scene.reproduce_internal_attempt(exact)
		and debug_scene._core_record_probe_context.is_empty(), "An actual exact debug replay cannot allocate a banking receipt")
	debug_scene._ship.set_physics_process(false)
	var debug_boss := add_warden(debug_scene, false, true)
	check(debug_boss.outcome == Terminal.Outcome.VICTORY and store.core_revision() == 10,
		"Winning a reproduced debug attempt never publishes or advances the original route record")
	debug_scene.queue_free()
	await process_frame
	store.free()
	if failures == 0:
		print("C16 Core outcome verified: actual carrier, Warden selection, atomic Retry Save, bounded receipt and cold Legacy compatibility")
	quit(0 if failures == 0 else 1)
