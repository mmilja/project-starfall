extends SceneTree

const Route := preload("res://profile/campaign_route_contract.gd")
const Session := preload("res://profile/normal_campaign_session.gd")
const Store := preload("res://profile/local_profile.gd")
const Sortie := preload("res://combat/sortie.gd")
const Terminal := preload("res://combat/terminal_encounter.gd")
const Run := preload("res://combat/run_state.gd")
const Seed := preload("res://combat/core_attempt_seed.gd")
const A := "user://c16-probe/n04-auth.save"
const B := "user://c16-probe/n04-standalone.save"
const BLOCKED := "user://c16-probe/unwritable-n04/n04.save"
var failures := 0


func _initialize() -> void:
	verify.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr(label)


func fresh(path: String) -> Node:
	var store := Store.new()
	DirAccess.make_dir_recursive_absolute("user://c16-probe")
	for file in [path, path + ".bak"]:
		if FileAccess.file_exists(file): DirAccess.remove_absolute(file)
	store.save_path = path
	check(store.load_profile() == OK, "Isolated file initialized: " + path)
	return store


func quiet(scene: Sortie) -> void:
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	for audio in scene.find_children("*", "AudioStreamPlayer", true, false):
		audio.stop()
	await process_frame
	OS.delay_msec(30)
	await process_frame
	for audio in scene.find_children("*", "AudioStreamPlayer", true, false):
		audio.stream = null


func actual_terminal(scene: Sortie, fatal := false, desired := "") -> Terminal:
	# C18-style real terminal arbitration probe, not a full-route balance run.
	# Use the actual sector's terminal PackedScene, never substitute Warden.
	var source: CombatEncounter = scene.encounter
	var boss := source.waves[-1].terminal_encounter.instantiate() as Terminal
	boss.ship = scene._ship
	boss.run = scene.run
	for audio in boss.find_children("*", "AudioStreamPlayer", true, false):
		audio.stream = null
	scene.add_child(boss)
	boss.set_physics_process(false)
	scene._terminal = boss
	boss.salvage_confirmed.connect(scene._show_victory)
	boss.damage_part(0, boss.hp[0])
	if fatal:
		scene.run.primary_tier = 1
		scene.run.passive_shields = 0
		scene.run.invulnerability_remaining = 0.0
		scene._launch_terminal_bolt(scene._ship.position, Vector2.DOWN)
	scene._physics_process(1.0 / 60.0)
	if not fatal and boss.outcome == Terminal.Outcome.OFFER:
		var chosen := boss.survivors[0]
		for part in boss.survivors:
			if String(boss.salvage_ids()[part]) == desired: chosen = part
		boss.confirm_salvage(chosen)
	return boss


func launch() -> Sortie:
	var briefing := current_scene
	var button: Button = briefing.options.get_node("LaunchCoreFixture")
	check(not button.disabled, "Actual selected route launch permitted")
	button.pressed.emit()
	await scene_changed
	var scene := current_scene as Sortie
	await quiet(scene)
	return scene


func secondary_input(scene: Sortie, mouse: bool) -> void:
	var event: InputEvent
	if mouse:
		var button := InputEventMouseButton.new()
		button.button_index = MOUSE_BUTTON_RIGHT
		button.pressed = true
		event = button
	else:
		var key := InputEventKey.new()
		key.physical_keycode = KEY_X
		key.pressed = true
		event = key
	scene._unhandled_input(event)
	event.pressed = false
	scene._unhandled_input(event)


func verify() -> void:
	var live := root.get_node("LocalProfile")
	var untouched: Dictionary = live.profile.duplicate(true)
	var store := fresh(A)
	var standalone := fresh(B)
	check(Session.from_title(live, Session.CHAIN[0], true) == null, "Cannot configure public live store")
	check(Session.from_title(store, Session.CHAIN[1], true) == null and Session.from_title(store, Session.CHAIN[1], false) == null, "Cannot begin authenticated chain at S2 or select locked standalone")
	Route.open_normal_title(self, store)
	await scene_changed
	var title := current_scene
	check(title.options.get_node("StandaloneDeadColony").disabled, "S2 locked on fresh guarded title")
	title.options.get_node("StartNormalCampaign").pressed.emit()
	await scene_changed
	var briefing := current_scene
	var auth: Session = briefing._normal_campaign
	var origin := auth.origin()
	check(origin.kind == "campaign" and origin.start_route == Session.CHAIN[0] and origin.is_read_only() and not auth.can_brief(store, Session.CHAIN[2]), "Title starts one immutable S1 origin; direct S3 denied")
	var scene := await launch()
	var first := scene.normal_campaign_attempt()
	check(first.is_read_only() and first.origin == origin and first.entry.recovery.is_read_only() and first.entry.recovery.expected_finish_tier == null and first.entry.recovery.adaptive_drop_profile == null, "Frozen candidate entry contract has no guessed final calibration")
	check(scene.run.uses_core_rules() and scene.run.primary_tier == 3 and scene.run.passive_shields == 0 and scene.run.missile_charges == 2 and first.seed.enemy != first.seed.loot and Seed.reproduce(first.seed) == first.seed, "Actual S1 Core reset and independent reproducible seed domains")
	check(scene._core_bindings != null and not scene.reproduce_internal_attempt(scene.internal_attempt_seed()), "Real Core controls; public-style Retry cannot reuse diagnostic seed")
	var boss := actual_terminal(scene, false, "warden_missile_rack")
	check(boss.outcome == Terminal.Outcome.VICTORY and boss.confirmed_id == &"warden_missile_rack" and scene._victory_saved and Session.unlocked(store, Session.CHAIN[1]) and not Session.unlocked(store, Session.CHAIN[2]), "Actual S1 bank grants only immediate S2 and ownership")
	var snapshot := scene._core_record_probe_snapshot
	var copy := snapshot.duplicate(true)
	copy.make_read_only()
	check(store.bank_core_outcome(copy, auth) == ERR_INVALID_DATA, "Copied terminal summary cannot authorize unlock")
	var revision: int = store.core_revision()
	check(store.bank_core_outcome(snapshot, auth) == OK and store.core_revision() == revision, "Exact accepted terminal receipt is idempotent")
	check(auth.next_route(store) == Session.CHAIN[1] and not auth.continue_to(store, Session.CHAIN[2]), "Only exact immediate successor is allowed")
	var chosen: Dictionary = store.profile.duplicate(true)
	chosen.equipment.secondary = "warden_missile_rack"
	check(store.save_profile(chosen) == OK, "Equip genuinely owned salvage for following route")
	scene._core_compare_button.pressed.emit()
	await scene_changed
	var hangar := current_scene
	check(hangar.get_node("Content/Comparison").text.contains("owned") and not hangar.get_node("Content/Launch").visible and hangar.get_node("Content/ContinueNormalCampaign").visible, "Read-only salvage comparison retains accepted next briefing without forced replay")
	hangar.get_node("Content/ContinueNormalCampaign").pressed.emit()
	await scene_changed
	briefing = current_scene
	check(briefing._core_campaign_route == Session.CHAIN[1] and briefing._normal_campaign == auth and auth.attempt().is_empty(), "Continue opens real S2 briefing with unchanged origin; no auto-launch")
	scene = await launch()
	var second := scene.normal_campaign_attempt()
	check(second.origin == origin and second.entry.gear.secondary == "warden_missile_rack" and second.entry.recovery.id != first.entry.recovery.id and scene.run.missile_charges == 1 and scene.run.passive_shields == 0, "S2 entry distinct profile identity and owned gear, no power carried")
	# Spend the stock and obtain a real passive shield before a deliberate fatal
	# terminal collision. Retry must restore launch-specific stock, not current
	# profile or transient power state.
	secondary_input(scene, false)
	check(scene.run.missile_charges == 0, "Actual bound keyboard secondary consumes selected stock")
	scene.run.collect_pickup(Run.Pickup.SHIELD)
	check(scene.run.passive_shields == 1, "Actual passive pickup changes only temporary state")
	var settings_edit: Dictionary = store.profile.duplicate(true)
	settings_edit.equipment.secondary = "missile_burst"
	check(store.save_profile(settings_edit) == OK, "Edit saved loadout separately while attempt remains frozen")
	boss = actual_terminal(scene, true)
	check(boss.outcome == Terminal.Outcome.DEFEAT and not scene.run.is_alive() and not Session.unlocked(store, Session.CHAIN[2]) and auth.next_route(store).is_empty(), "Actual fatal S2 contact does not advance")
	scene.get_node("%RetryButton").pressed.emit()
	await quiet(scene)
	var retried := scene.normal_campaign_attempt()
	check(retried.origin == origin and retried.route == second.route and retried.entry == second.entry and retried.seed.root != second.seed.root and retried.seed.enemy != second.seed.enemy and retried.seed.loot != second.seed.loot, "Retry rotates actual attempt and both seed domains; retains origin, route and launch")
	check(scene.run.is_alive() and scene.run.primary_tier == 3 and scene.run.passive_shields == 0 and scene.run.missile_charges == 1 and scene._visual_gear.secondary == "warden_missile_rack" and scene.run.pending_unlocks.is_empty(), "Retry reset uses frozen loadout, no inherited rank, shield, charge or recovery")
	secondary_input(scene, true)
	check(scene.run.missile_charges == 0, "Actual bound right-click secondary consumes reset stock")
	store.save_path = BLOCKED
	boss = actual_terminal(scene, false, "induction_coil")
	var pending := scene._core_record_probe_snapshot
	check(boss.outcome == Terminal.Outcome.VICTORY and boss.confirmed_id == &"induction_coil" and not scene._victory_saved and scene.get_node("%SaveRetry").visible and not scene.get_node("%NextSector").visible and not Session.unlocked(store, Session.CHAIN[2]) and not "induction_coil" in store.profile.owned_modules, "Failed real Foundry bank leaves entitlement, ownership and result pending")
	scene.get_node("%NextSector").pressed.emit()
	check(current_scene == scene and auth.next_route(store).is_empty(), "Hidden Continue callback also refuses unbanked next")
	scene.retry()
	check(scene.normal_campaign_attempt() == retried and is_same(scene._core_record_probe_snapshot, pending), "Retry cannot destroy frozen failed-save receipt")
	store.save_path = A
	scene.get_node("%SaveRetry").pressed.emit()
	check(scene._victory_saved and is_same(scene._core_record_probe_snapshot, pending) and Session.unlocked(store, Session.CHAIN[2]) and store.profile[Session.PROGRESS_KEY].cleared_prefix == 2 and "induction_coil" in store.profile.owned_modules, "Retry Save uses same actual receipt; bank grants exactly S3 and salvage once")
	var forged_profile: Dictionary = store.profile.duplicate(true)
	forged_profile[Session.PROGRESS_KEY].cleared_prefix = 4
	check(store.save_profile(forged_profile) == ERR_INVALID_DATA and store.profile[Session.PROGRESS_KEY].cleared_prefix == 2, "Profile schema rejects overclaim beyond accepted prefix records")
	var stale := pending.duplicate()
	stale.receipt = second.receipt
	stale.make_read_only()
	check(store.bank_core_outcome(stale, auth) == ERR_INVALID_DATA, "Stale pre-Retry receipt rejected")
	scene.get_node("%SectorSelect").pressed.emit()
	await scene_changed
	check(not auth.active_for(store, Session.CHAIN[1]) and not auth.continue_to(store, Session.CHAIN[2]), "Actual return to title abandons old origin")
	var cold := Store.new()
	cold.save_path = A
	check(cold.load_profile() == OK and Session.unlocked(cold, Session.CHAIN[2]) and not Session.unlocked(cold, Session.CHAIN[3]) and cold.profile.equipment.secondary == "missile_burst" and cold.profile[Session.PROGRESS_KEY].cleared_prefix == 2, "Cold reopen preserves only earned entitlement and current equipped ownership")
	cold.free()
	# A genuine existing historical S1 record allows S2 standalone with no
	# authenticated Core origin or S3 entitlement. Full actual Foundry outcome
	# may bank its salvage/record but cannot mint S3.
	var hist: Dictionary = standalone.profile.duplicate(true)
	hist.sector_records[Session.CHAIN[0]] = {"best_score": 100}
	check(standalone.save_profile(hist) == OK and Session.unlocked(standalone, Session.CHAIN[1]), "Historical access remains standalone eligible")
	Route.open_normal_title(self, standalone)
	await scene_changed
	title = current_scene
	title.options.get_node("StandaloneDeadColony").pressed.emit()
	await scene_changed
	var independent: Session = current_scene._normal_campaign
	check(independent.origin().kind == "standalone" and independent.origin().start_route == Session.CHAIN[1] and independent.origin().id != origin.id, "Standalone has fresh distinct origin")
	scene = await launch()
	boss = actual_terminal(scene, false, "induction_coil")
	check(scene._victory_saved and standalone.profile.core_records.routes.has(Session.CHAIN[1]) and "induction_coil" in standalone.profile.owned_modules and not Session.unlocked(standalone, Session.CHAIN[2]) and not scene.get_node("%NextSector").visible and not standalone.profile.has(Session.PROGRESS_KEY), "Standalone S2 earns record/salvage, cannot unlock S3")
	scene.get_node("%NextSector").pressed.emit()
	check(current_scene == scene and independent.next_route(standalone).is_empty(), "Standalone locked callback refuses S3")
	scene.get_node("%SectorSelect").pressed.emit()
	await scene_changed
	cold = Store.new()
	cold.save_path = B
	check(cold.load_profile() == OK and cold.profile.sector_records.has(Session.CHAIN[0]) and cold.profile.core_records.routes.has(Session.CHAIN[1]) and not Session.unlocked(cold, Session.CHAIN[2]), "Disconnected Core clear never becomes entitlement at cold load")
	cold.free()
	# Authenticated store A has S3 unlocked; standalone S2 may continue there
	# without becoming an authentic chain or gaining the formerly locked S4.
	Route.open_normal_title(self, store)
	await scene_changed
	current_scene.options.get_node("StandaloneDeadColony").pressed.emit()
	await scene_changed
	independent = current_scene._normal_campaign
	var standalone_origin := independent.origin()
	scene = await launch()
	boss = actual_terminal(scene)
	check(scene._victory_saved and scene.get_node("%NextSector").visible, "Standalone S2 may Continue already unlocked S3")
	scene.get_node("%NextSector").pressed.emit()
	await scene_changed
	check(current_scene._core_campaign_route == Session.CHAIN[2] and current_scene._normal_campaign.origin() == standalone_origin, "Continue keeps standalone origin, never upgrades it")
	scene = await launch()
	boss = actual_terminal(scene)
	check(scene._victory_saved and not Session.unlocked(store, Session.CHAIN[3]) and not scene.get_node("%NextSector").visible and store.profile[Session.PROGRESS_KEY].cleared_prefix == 2, "Standalone S3 victory does not unlock S4")
	# Re-enter from the actual title and walk a fresh authenticated origin
	# through all six real terminal outcomes. N05 will add the certificate;
	# this only verifies contiguous handoff and the final boundary.
	scene.get_node("%SectorSelect").pressed.emit()
	await scene_changed
	current_scene.options.get_node("StartNormalCampaign").pressed.emit()
	await scene_changed
	var full: Session = current_scene._normal_campaign
	var full_origin := full.origin()
	check(full_origin.id != origin.id and full_origin.start_route == Session.CHAIN[0], "Fresh campaign start never reconstructs an earlier active origin")
	for index in Session.CHAIN.size():
		check(current_scene._core_campaign_route == Session.CHAIN[index] and current_scene._normal_campaign == full, "Exact contiguous briefing at index " + str(index))
		scene = await launch()
		check(scene.normal_campaign_attempt().origin == full_origin and scene.normal_campaign_attempt().entry.recovery.id.begins_with(Session.CHAIN[index]), "Same origin with separate next route profile")
		boss = actual_terminal(scene)
		check(scene._victory_saved, "Actual sector terminal commits: " + Session.CHAIN[index])
		if index < Session.CHAIN.size() - 1:
			check(scene.get_node("%NextSector").visible and full.next_route(store) == Session.CHAIN[index + 1], "Exact next route after actual bank")
			scene.get_node("%NextSector").pressed.emit()
			await scene_changed
		else:
			check(not scene.get_node("%NextSector").visible and full.next_route(store).is_empty() and not full.continue_to(store, ""), "Final route never creates S7")
	check(store.profile[Session.PROGRESS_KEY].cleared_prefix == 6 and not store.profile.has("normal_completion_certificate"), "Full guarded terminal chain banks six entitlements; no N05 completion certificate invented")
	check(live.profile == untouched, "Actual default live profile untouched")
	current_scene.queue_free()
	await process_frame
	store.free()
	standalone.free()
	if failures == 0:
		print("N04 authentic campaign origin verified: title, six contiguous terminals, actual Retry/Retry Save, standalone continuation and frozen entry")
	quit(int(failures > 0))
