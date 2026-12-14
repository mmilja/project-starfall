extends SceneTree

const Contract := preload("res://combat/pressure/normal_qualification.gd")
const TrialLibrary := preload("res://combat/pressure/dead_colony_trial_library.gd")
const Reference := preload("res://combat/pressure/authored_reference.gd")
const Field := preload("res://combat/combat_field.gd")
const EVIDENCE_PATH := "docs/prototype/Completion-N02/Matched-pacing-traces.csv"
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr(message)


func measured_colony() -> Dictionary:
	# Source genuine committed N02 rows, not generated scores or guessed ranks.
	var repo := ProjectSettings.globalize_path("res://").path_join("..").simplify_path()
	var file := FileAccess.open(repo.path_join(EVIDENCE_PATH), FileAccess.READ)
	if file == null:
		check(false, "Missing N02 measured evidence CSV")
		return {}
	var header := file.get_csv_line()
	for key in ["shape", "mouse", "controlled", "mode", "complete", "salvage", "movement", "preboss_seconds", "max_quiet_seconds", "min_gap_margin_seconds"]:
		check(header.has(key), "Measured CSV field required: " + key)
	var stats := {}
	var cases := {}
	var layouts := {}
	var rows := 0
	while not file.eof_reached():
		var line := file.get_csv_line()
		if line.size() == 1 and line[0].is_empty(): continue
		if line.size() != header.size():
			check(false, "Measured CSV malformed row")
			continue
		var mode := line[header.find("mode")]
		var shape := line[header.find("shape")]
		var identity := [mode, shape, line[header.find("mouse")], line[header.find("controlled")]]
		check(mode in ["baseline", "early_furnace"] and not cases.has(identity), "Distinct paired observations")
		cases[identity] = true
		layouts[shape] = true
		var seconds := float(line[header.find("preboss_seconds")])
		var quiet := float(line[header.find("max_quiet_seconds")])
		var margin := float(line[header.find("min_gap_margin_seconds")])
		var entry: Dictionary = stats.get(mode, {"rows": 0, "clears_with_salvage": 0, "min_seconds": INF,
			"max_seconds": 0.0, "max_quiet": 0.0, "min_margin": INF})
		entry.rows += 1
		entry.clears_with_salvage += int(line[header.find("complete")] == "True" and line[header.find("salvage")] == "True"
			and line[header.find("movement")] == "True")
		entry.min_seconds = minf(entry.min_seconds, seconds)
		entry.max_seconds = maxf(entry.max_seconds, seconds)
		entry.max_quiet = maxf(entry.max_quiet, quiet)
		entry.min_margin = minf(entry.min_margin, margin)
		stats[mode] = entry
		rows += 1
	check(rows == 96 and layouts.size() == 12 and stats.size() == 2, "Pinned N02 96 measured rows across 12 layouts")
	for mode in stats:
		check(stats[mode].rows == 48 and stats[mode].clears_with_salvage == 48, "Actual complete observations with carrier")
		check(is_equal_approx(stats[mode].max_quiet, 17.983) and is_equal_approx(stats[mode].min_margin, 2.567), "Measured quiet hold and crossing margin")
	return {"route": "dead_colony", "scope": "internal_measured_hold", "evidence_file": EVIDENCE_PATH,
		"layouts": layouts.size(), "layout_ids": layouts.keys(), "rows": rows, "stats": stats, "human_evidence": false}


func _initialize() -> void:
	var colony := measured_colony()
	var expected := [[358, 102, 170], [266, 98, 156], [106, 51, 90], [235, 89, 170], [106, 39, 89], [93, 19, 62]]
	var tested := 0
	var assembled := 0
	for route in Contract.ROUTES:
		var row := Contract.inspect(route, colony if route == &"dead_colony" else {})
		check(row.ok, "Normal source report valid: " + String(route))
		if not row.ok:
			printerr(row.reason)
			continue
		check([row.total_q, row.x, row.y] == expected[tested], "C19 exact source quarter budgets still pinned")
		check(row.reserves.x_to_y_free_after_gate_q == row.y - row.x - row.reserves.x_q
			and row.reserves.y_to_boss_free_after_gate_q == row.total_q - row.y - row.reserves.y_q
			and row.reserves.pre_x_free_after_intro_q == row.x - row.reserves.intro_q, "Gate reservations never double count")
		check(not row.geometry_proven and not row.public_balance_selected and not row.public_ready
			and row.generator_admission == "NO_COMPLETE_APPROVED_LIBRARY" and not row.offline_assembly.runtime_role_parity_proven,
			"Source/assembly never promote to live or public proof")
		check(row.entry_profile.entry_tier == null and row.entry_profile.expected_finish_tier == null
			and row.entry_profile.adaptive_drop_profile == null, "No fabricated final entry, rank or loot values")
		check(row.packets[-1].kind == "terminal" and row.packets[-1].q == 0 and row.packets[-1].start_q == row.total_q,
			"Terminal separate from actual pre-boss debit")
		check(row.offline_assembly.ok == (route not in [&"crimson_nebula", &"the_hive"]), "Current exact offline acceptance/rejection baseline")
		if row.offline_assembly.ok:
			assembled += 1
			check(row.offline_assembly.receipt_count == row.packets.size() and row.offline_assembly.signature.length() == 64,
				"Offline exact source receipt replay identity")
		else:
			check(row.offline_assembly.reason == "Source needs terminal and packet-local reward timing"
				and not row.source_requires_terminal and row.global_timed_drops == 0, "Actual loaded terminal metadata rejected with precise reason")
		var again := Contract.inspect(route, colony if route == &"dead_colony" else {})
		check(row == again and row.is_read_only() and row.entry_profile.is_read_only(), "Deterministic immutable diagnostic report")
		if route == &"dead_colony":
			check(row.observation_status == "INTERNAL_MEASURED_HOLD" and row.observation.rows == 96,
				"Actual measured evidence attached only to observed route")
		else:
			check(row.observation_status == "UNMEASURED" and row.observation.is_empty(), "No borrowed live Core evidence")
		print("N03 route ", JSON.stringify(row))
		tested += 1
	check(tested == 6 and assembled == 4 and not Contract.inspect(&"derelict_belt").ok, "Six original Normal routes; optional Belt not a campaign sector")
	check(not Contract.inspect(&"orbital_defense", colony).ok, "Wrong-route observation rejected")
	var layouts := {}
	for i in 1024:
		var seed := "%016x" % i
		var shape := "/".join(TrialLibrary.select(seed))
		if layouts.has(shape): continue
		layouts[shape] = true
		var baseline := TrialLibrary.compile(seed)
		var earlier := TrialLibrary.compile(seed, true)
		check(baseline.ok and earlier.ok and baseline.total_q == 266 and earlier.total_q == 266
			and baseline.receipts[2].start_q == 98 and earlier.receipts[2].start_q == 98
			and baseline.receipts[4].start_q == 156 and earlier.receipts[4].start_q == 156,
			"Only measured named Colony variants reprice under same fixed gates")
	check(layouts.size() == 12 and colony.layout_ids.size() == 12, "Twelve named layouts, not approved full generator")
	for shape in colony.layout_ids:
		check(layouts.has(shape), "Measured layout exists in named trial library: " + shape)
	print("N03 qualification rows=", tested, " offline assemblies=", assembled, " observed Colony=96, named layouts=", layouts.size(), " failures=", failures)
	quit(failures)
