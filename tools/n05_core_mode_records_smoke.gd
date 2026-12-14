extends "n04_normal_campaign_smoke.gd"

const Records := preload("res://profile/core_mode_records.gd")
const AUTH := "user://c16-probe/n05-auth.save"
const OLD := "user://c16-probe/n05-legacy-v2.save"
const N04_OLD := "user://c16-probe/n05-n04-old.save"
const DAMAGED := "user://c16-probe/n05-damaged.save"


func write_raw(path: String, value: Variant) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	check(file != null, "Isolated migration test file opens")
	if file != null:
		check(file.store_var(value), "Raw migration fixture written")
		file.close()


func verify() -> void:
	var live := root.get_node("LocalProfile")
	var untouched: Dictionary = live.profile.duplicate(true)
	var store := fresh(AUTH)
	var migrated := fresh(OLD)
	var old: Dictionary = migrated.fresh_profile()
	old.version = 2
	for key in ["remix_records", "completed_objectives", "appearance_choices", "preset_slots"]:
		old.erase(key)
	for i in Session.CHAIN.size():
		old.sector_records[Session.CHAIN[i]] = {"best_score": 100 + i}
	old.owned_modules.append("reflection_lens")
	old.equipment.utility = "reflection_lens"
	old.settings = {"Reduced flash": true, "UI scale": 100}
	write_raw(OLD, old)
	check(migrated.load_profile() == OK and migrated.profile.version == migrated.VERSION and migrated.campaign_complete() and migrated.profile.equipment.utility == "reflection_lens" and migrated.profile.settings.get("Reduced flash", false), "Actual v2 cold migration retains Legacy completes, gear and accessibility")
	check(not migrated.profile.has(Records.KEY) and not migrated.profile.has(Session.PROGRESS_KEY) and not Records.publicly_eligible(migrated.profile) and not Records.live_candidate_completed(migrated.profile), "Legacy complete cannot infer Normal witness or public mode access")
	var old_bests: Dictionary = migrated.profile.sector_records.duplicate(true)
	# Six *separate* standalone origins with actual terminal victories. They
	# remain standalone even though all historical original routes are open.
	var distinct := {}
	for i in Session.CHAIN.size():
		Route.open_normal_title(self, migrated)
		await scene_changed
		var route: String = Session.CHAIN[i]
		var button: Button = current_scene.options.get_node(("Standalone " + migrated.catalog.sectors[route].display_name).to_pascal_case())
		check(not button.disabled, "Historical route still available as standalone: " + route)
		button.pressed.emit()
		await scene_changed
		var session: Session = current_scene._normal_campaign
		var origin := session.origin()
		check(origin.kind == "standalone" and not distinct.has(origin.id), "Independent standalone origin")
		distinct[origin.id] = true
		var scene := await launch()
		var terminal := actual_terminal(scene)
		check(terminal.outcome == Terminal.Outcome.VICTORY and scene._victory_saved, "Actual standalone terminal bank: " + route)
		var part: Dictionary = migrated.profile[Records.KEY]
		var record: Dictionary = part.modes.normal.standalone[route]
		check(record.origin_id == origin.id and record.receipt == scene.normal_campaign_attempt().receipt and record.score == scene._core_record_probe_snapshot.score and record.origin_kind == "standalone", "Standalone latest record is real route outcome, not a seed best")
		check(part.modes.normal.campaign.is_empty() and part.access_prefix_evidence.is_empty() and part.internal_completion.is_empty() and part.modes.expert.is_empty() and part.modes.bullet_hell.is_empty() and not migrated.profile.has(Session.PROGRESS_KEY), "No campaign entitlement, witness or future mode after standalone clear")
		scene.get_node("%SectorSelect").pressed.emit()
		await scene_changed
	check(distinct.size() == 6 and migrated.profile[Records.KEY].modes.normal.standalone.size() == 6 and migrated.profile.sector_records == old_bests and not Records.publicly_eligible(migrated.profile) and not Records.live_candidate_completed(migrated.profile), "Six disconnected real clears cannot produce Normal completion")
	var cold := Store.new()
	cold.save_path = OLD
	check(cold.load_profile() == OK and cold.profile[Records.KEY] == migrated.profile[Records.KEY] and cold.profile.sector_records == old_bests and cold.profile.settings.get("Reduced flash", false), "Migrated standalone and Legacy maps reopen without cross-over or setting loss")
	cold.free()
	# Actual S1-origin campaign: one session, six exact banked real terminals.
	Route.open_normal_title(self, store)
	await scene_changed
	current_scene.options.get_node("StartNormalCampaign").pressed.emit()
	await scene_changed
	var auth: Session = current_scene._normal_campaign
	var origin := auth.origin()
	var receipts: Array = []
	var scene: Sortie
	for i in Session.CHAIN.size():
		var route: String = Session.CHAIN[i]
		check(current_scene._core_campaign_route == route and current_scene._normal_campaign == auth, "Same authentic ordered briefing: " + route)
		scene = await launch()
		var attempt := scene.normal_campaign_attempt()
		check(attempt.origin == origin, "Active attempt retains immutable origin")
		if i == 1:
			var before: Dictionary = store.profile.duplicate(true)
			var death := actual_terminal(scene, true)
			check(death.outcome == Terminal.Outcome.DEFEAT and store.profile == before, "Actual S2 defeat changes no persistent provenance")
			scene.get_node("%RetryButton").pressed.emit()
			await quiet(scene)
			check(scene.normal_campaign_attempt().receipt != attempt.receipt and scene.normal_campaign_attempt().origin == origin, "Real Retry rotates receipt but not origin")
			attempt = scene.normal_campaign_attempt()
		if i == Session.CHAIN.size() - 1:
			var before: Dictionary = store.profile.duplicate(true)
			store.save_path = BLOCKED
			var final := actual_terminal(scene)
			var pending := scene._core_record_probe_snapshot
			check(final.outcome == Terminal.Outcome.VICTORY and not scene._victory_saved and scene.get_node("%SaveRetry").visible and store.profile == before and store.profile[Records.KEY].internal_completion.is_empty(), "Failed final actual terminal bank publishes no witness, award or revision")
			scene.retry()
			check(is_same(scene._core_record_probe_snapshot, pending) and scene.normal_campaign_attempt().receipt == attempt.receipt, "Failed final save freezes exact receipt and context")
			store.save_path = AUTH
			scene.get_node("%SaveRetry").pressed.emit()
			check(scene._victory_saved and is_same(scene._core_record_probe_snapshot, pending), "Retry Save commits exact terminal receipt")
		else:
			var boss := actual_terminal(scene)
			check(boss.outcome == Terminal.Outcome.VICTORY and scene._victory_saved, "Actual authenticated terminal bank: " + route)
		receipts.append(attempt.receipt)
		var sidecar: Dictionary = store.profile[Records.KEY]
		check(sidecar.modes.normal.campaign[route].receipt == attempt.receipt and sidecar.modes.normal.campaign[route].origin_id == origin.id and sidecar.access_prefix_evidence.size() == i + 1 and store.profile[Session.PROGRESS_KEY].cleared_prefix == i + 1, "One atomic route result, entitlement and ordered evidence")
		check(sidecar.modes.normal.standalone.is_empty() and sidecar.modes.expert.is_empty() and sidecar.modes.bullet_hell.is_empty(), "No other partition changed")
		if i < Session.CHAIN.size() - 1:
			check(sidecar.internal_completion.is_empty() and not Records.publicly_eligible(store.profile), "No completion before sixth bank")
			if i == 0:
				# An extra S1 victory updates the latest partition record but
				# cannot count as a second route in the ordered origin.
				scene.get_node("%RetryButton").pressed.emit()
				await quiet(scene)
				var replay := scene.normal_campaign_attempt()
				check(replay.origin == origin and replay.receipt != attempt.receipt, "Replay uses fresh actual receipt in same origin")
				var second_win := actual_terminal(scene)
				var r: Dictionary = store.profile[Records.KEY]
				check(second_win.outcome == Terminal.Outcome.VICTORY and scene._victory_saved and r.modes.normal.campaign[route].receipt == replay.receipt and r.access_prefix_evidence.size() == 1 and r.access_prefix_evidence[0].receipt == attempt.receipt, "Repeated S1 win updates latest but cannot consume another ordered slot")
			scene.get_node("%NextSector").pressed.emit()
			await scene_changed
	var witness: Dictionary = store.profile[Records.KEY].internal_completion
	var expert:=preload("res://profile/expert_foundation_session.gd")
	var fit_contract:=preload("res://profile/core_fit_contract.gd")
	var expert_fit:=fit_contract.inspect(store,fit_contract.ROUTE,fit_contract.current_draft(store),true)
	check(expert_fit.ok and expert.from_completed_normal(store,auth,expert_fit.fit)==null,"Actual six terminal probes cannot authorize the private Expert foundation")

	check(witness.public_eligible == false and witness.qualification == Session.RECORD_CLASS and witness.origin_id == origin.id and witness.ordered_receipts.size() == 6 and not Records.publicly_eligible(store.profile) and not Records.live_candidate_completed(store.profile), "Exactly one internal full-origin witness, never eligible for public Expert or Bullet Hell")
	for i in receipts.size():
		check(witness.ordered_receipts[i].receipt == receipts[i] and witness.ordered_receipts[i].route == Session.CHAIN[i] and witness.ordered_receipts[i].origin_id == origin.id, "Exact ordered real receipt " + str(i))
	check(store.profile.core_records.size() == 5 and store.profile.core_records.recent[-1].size() == 10 and not store.profile.has("normal_completion_certificate"), "No C16 schema mutation or publicly eligible completion certificate")
	var rev: int = store.core_revision()
	var exact: Dictionary = store.profile.duplicate(true)
	check(store.bank_core_outcome(scene._core_record_probe_snapshot, auth) == OK and store.core_revision() == rev and store.profile == exact, "Idempotent repeated exact final bank does not mutate witness or revision")
	check(migrated.bank_core_outcome(scene._core_record_probe_snapshot, auth) == ERR_INVALID_DATA, "Foreign-store current campaign receipt rejected")
	# Validating profile shape is not cryptographic proof. These ordinary
	# malformed/disconnected alternatives fail closed, and no local witness
	# can ever make the public eligibility helper true in v1.
	for mutation in ["public", "order", "origin", "duplicate", "future_mode", "cross_rule", "score", "wrong_receipt", "extra_public_key"]:
		var bad: Dictionary = exact.duplicate(true)
		var w: Dictionary = bad[Records.KEY].internal_completion
		match mutation:
			"public": w.public_eligible = true
			"order":
				var first: Dictionary = w.ordered_receipts[0]
				w.ordered_receipts[0] = w.ordered_receipts[1]
				w.ordered_receipts[1] = first
			"origin": w.ordered_receipts[3].origin_id = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
			"duplicate": w.ordered_receipts[3].receipt = w.ordered_receipts[0].receipt
			"future_mode": bad[Records.KEY].modes.expert["campaign"] = {"final_armada": true}
			"cross_rule": w.ordered_receipts[2].rule = "Legacy"
			"score": bad[Records.KEY].modes.normal.campaign[Session.CHAIN[5]].score = 999
			"wrong_receipt": bad[Records.KEY].modes.normal.campaign[Session.CHAIN[5]].receipt = "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
			"extra_public_key": bad.normal_completion_certificate = w
		check(store.save_profile(bad) == ERR_INVALID_DATA and store.profile == exact and not Records.publicly_eligible(bad), "Reject manufactured/contradictory record: " + mutation)
	# The C16 recent FIFO is eight rows. Later actual standalone banks may
	# expire old campaign receipts; they must never erase the fixed witness,
	# contaminate a campaign partition, or turn the internal proof public.
	scene.get_node("%SectorSelect").pressed.emit()
	await scene_changed
	for i in [1, 2, 3]:
		var route: String = Session.CHAIN[i]
		current_scene.options.get_node(("Standalone " + store.catalog.sectors[route].display_name).to_pascal_case()).pressed.emit()
		await scene_changed
		scene = await launch()
		var standalone_win := actual_terminal(scene)
		check(standalone_win.outcome == Terminal.Outcome.VICTORY and scene._victory_saved and store.profile[Records.KEY].internal_completion == witness, "Later standalone actual bank leaves prior witness intact")
		scene.get_node("%SectorSelect").pressed.emit()
		await scene_changed
	check(store.profile.core_records.recent.size() == 8 and store.profile.core_records.recent[0].revision > witness.ordered_receipts[0].revision and store.profile[Records.KEY].modes.normal.standalone.size() == 3 and store.profile[Records.KEY].modes.normal.campaign.size() == 6 and not Records.publicly_eligible(store.profile), "Bounded recent eviction preserves distinct ordered proof and sparse partitions")
	exact = store.profile.duplicate(true)
	# Older N04-only profile retains its earned entitlement without promoting
	# its old outcome flags to a witness on reopening.
	var old_n04 := fresh(N04_OLD)
	var prior: Dictionary = exact.duplicate(true)
	prior.erase(Records.KEY)
	check(old_n04.save_profile(prior) == OK, "Optional N05 sidecar absent in valid N04 schema")
	check(old_n04.load_profile() == OK and Session.unlocked(old_n04, Session.CHAIN[5]) and not old_n04.profile.has(Records.KEY) and not Records.publicly_eligible(old_n04.profile), "Old earned unlocks stay open but no witness inferred from map")
	old_n04.free()
	# Rotate a successful fully validated witness into backup, then corrupt the
	# primary; cold recovery must use the previous intact candidate unchanged.
	var revised: Dictionary = exact.duplicate(true)
	revised.settings["Reduced flash"] = true
	check(store.save_profile(revised) == OK, "Save complete current profile and rotate valid witness backup")
	write_raw(AUTH, {"broken": true})
	cold = Store.new()
	cold.save_path = AUTH
	check(cold.load_profile() == OK and cold.profile == exact and cold.profile[Records.KEY].internal_completion == witness and not cold.recovery_required, "Actual corrupt primary recovers complete validated backup")
	check(cold.save_profile(revised) == OK and cold.load_profile() == OK and cold.profile == revised, "Recovery publishes valid primary without replacing good backup with corruption")
	cold.free()
	var damaged := fresh(DAMAGED)
	write_raw(DAMAGED, {"broken": true})
	write_raw(DAMAGED + ".bak", {"broken_backup": true})
	var failing := Store.new()
	failing.save_path = DAMAGED
	check(failing.load_profile() == ERR_FILE_CORRUPT and failing.recovery_required and failing.save_profile(failing.profile) == ERR_FILE_CORRUPT and not failing.profile.has(Records.KEY), "Two corrupt files remain protected, no invented completion or auto overwrite")
	failing.free()
	damaged.free()
	check(live.profile == untouched, "Actual default live profile never changed")
	current_scene.queue_free()
	await process_frame
	store.free()
	migrated.free()
	if failures == 0:
		print("N05 records verified: six ordered actual terminals, six disconnected standalone, atomic final Retry Save, migration and corrupt recovery; public eligibility false")
	quit(int(failures > 0))
