extends "c22_colony_trial_smoke.gd"

## Reuses the exact C22 pilot/pressure proxy. Attribution subdivides a quiet
## interval when its wave or next pending source changes, preserving total.
var early_furnace := false
var gaps: Array[Dictionary] = []
var segment := {}

func make_trial(seed: String):
	var scene = super.make_trial(seed)
	scene.core_manifest_trial_early_furnace = early_furnace
	return scene


func flush_segment() -> void:
	if not segment.is_empty():
		gaps.append(segment)
		segment = {}

func observe_pressure(scene, wave: int, age: float, threat_count: int, tick: int) -> void:
	if threat_count != 0:
		flush_segment()
		return
	var director = scene._waves
	var pending := "none"
	var due := -1.0
	if director._next_spawn < director._spawns.size():
		var next = director._spawns[director._next_spawn]
		pending = String(next.id)
		due = next.at_seconds
	var actual_wave := String(scene.encounter.waves[wave].id)
	if not segment.is_empty() and (segment.wave != actual_wave or segment.pending != pending):
		flush_segment()
	if segment.is_empty():
		segment = {"wave": actual_wave, "pending": pending, "pending_at": due,
			"start_tick": tick, "end_tick": tick, "start_age": snappedf(age, .001),
			"end_age": snappedf(age, .001), "live_start": director.live_enemies.size(),
			"live_end": director.live_enemies.size(), "ticks": 0}
	segment.end_tick = tick
	segment.end_age = snappedf(age, .001)
	segment.live_end = director.live_enemies.size()
	segment.ticks += 1

func measured(seed: String, mouse: bool, controlled: bool) -> Dictionary:
	gaps.clear()
	segment = {}
	var result := await fly(seed, mouse, controlled)
	flush_segment()
	var notable: Array[Dictionary] = []
	var runs: Array[Dictionary] = []
	for gap in gaps:
		if gap.ticks >= 180:
			notable.append(gap)
		if runs.is_empty() or runs[-1].end_tick + 1 != gap.start_tick:
			runs.append({"start_tick": gap.start_tick, "end_tick": gap.end_tick,
				"ticks": gap.ticks, "segments": [gap]})
		else:
			runs[-1].end_tick = gap.end_tick
			runs[-1].ticks += gap.ticks
			runs[-1].segments.append(gap)
	var longest := 0
	var long_runs: Array[Dictionary] = []
	for run in runs:
		longest = maxi(longest, run.ticks)
		if run.ticks >= 180: long_runs.append(run)
	expect(longest == roundi(result.quiet / STEP), "Contiguous interval attribution matches original C22 quiet proxy")
	result["gaps"] = notable
	result["quiet_runs"] = long_runs
	return result

func inspect_candidate(seeds: Dictionary) -> void:
	for shape in seeds:
		var control := Library.compile(seeds[shape])
		var candidate := Library.compile(seeds[shape], true)
		expect(control.ok and candidate.ok, "Both actual catalog prices valid for " + shape)
		if not control.ok or not candidate.ok:
			printerr(candidate.get("reason", "source invalid"))
			continue
		expect(candidate.total_q == 266 and candidate.receipts[2].start_q == 98
			and candidate.receipts[4].start_q == 156 and candidate.receipts[2].variant == "broken_conveyor"
			and candidate.receipts[4].variant == "relay_gantry" and candidate.receipts[-1].variant == "foundry_sentinel",
			"Identical exact thresholds and gates: " + shape)
		for i in range(control.receipts.size()):
			expect(control.receipts[i].debit_q == candidate.receipts[i].debit_q
				and control.receipts[i].start_q == candidate.receipts[i].start_q, "Unchanged packet cost accounting")
		var original: WaveDefinition = control.encounter.waves[5]
		var shifted: WaveDefinition = candidate.encounter.waves[5]
		expect(original.spawns[0].at_seconds == shifted.spawns[0].at_seconds and original.spawns[1].at_seconds == 20.0
			and shifted.spawns[1].at_seconds == 8.0 and original.rails[0].warning_at == 17.5 and shifted.rails[0].warning_at == 5.5,
			"Only paired rail warning and Wraith spawn shifted by 12s")
		expect(original.rails[0].warning_seconds == shifted.rails[0].warning_seconds
			and original.rails[0].active_seconds == shifted.rails[0].active_seconds and original.rails[0].escape_x == shifted.rails[0].escape_x
			and original.rails[0].left == shifted.rails[0].left and original.rails[0].right == shifted.rails[0].right
			and original.spawns[1].route_id == shifted.spawns[1].route_id and original.spawns[1].enemy_id == shifted.spawns[1].enemy_id
			and original.clear_reward_id == shifted.clear_reward_id and original.clear_reward_position == shifted.clear_reward_position,
			"Identical relative warning, real pass route, geometry and clear reward")
		expect(candidate.encounter.clear_conditions[1].required_carriers == control.encounter.clear_conditions[1].required_carriers
			and candidate.encounter.waves[-1].terminal_encounter == control.encounter.waves[-1].terminal_encounter,
			"Actual required carrier and terminal unchanged")
	expect(Binding.COLONY.waves[5].spawns[1].at_seconds == 20.0 and Binding.COLONY.waves[5].rails[0].warning_at == 17.5,
		"Original authored source stays unchanged")

func safe_crossing(trace: Dictionary) -> bool:
	if trace.crossings.size() != 5 or trace.margin <= .25:
		return false
	for rail in trace.crossings.values():
		if not rail.arrived or rail.sweeps <= 0 or rail.contacts_before != rail.contacts_after:
			return false
	return true

func furnace_gap(trace: Dictionary) -> float:
	var result := 0.0
	for gap in trace.gaps:
		if gap.wave.begins_with("p05_furnace_approach"):
			result = maxf(result, gap.ticks * STEP)
	return result

func go() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	store.profile = store.fresh_profile()
	node_added.connect(func(node: Node) -> void:
		if node is AudioStreamPlayer:
			node.stream = null)
	var cases := named_seeds()
	inspect_library(cases)
	inspect_candidate(cases)
	var rows := 0
	var candidate_clears := 0
	var safe_candidate := 0
	var quiet_improved := 0
	var furnace_improved := 0
	var baseline_max_quiet := 0.0
	var candidate_max_quiet := 0.0
	var baseline_max_furnace := 0.0
	var candidate_max_furnace := 0.0
	var min_candidate_margin := INF
	for shape in cases:
		for mouse in [false, true]:
			for controlled in [false, true]:
				early_furnace = false
				var baseline := await measured(cases[shape], mouse, controlled)
				early_furnace = true
				var trial := await measured(cases[shape], mouse, controlled)
				expect(baseline.complete and baseline.salvage and baseline.movement and safe_crossing(baseline), "Existing C22 baseline viable")
				for item in [{"mode": "baseline", "trace": baseline}, {"mode": "early_furnace", "trace": trial}]:
					print("N02 trace ", JSON.stringify({"shape": shape, "mouse": mouse, "controlled": controlled,
						"mode": item.mode, "trace": item.trace}))
					rows += 1
				if trial.complete and trial.salvage and trial.movement: candidate_clears += 1
				if safe_crossing(trial): safe_candidate += 1
				if trial.quiet < baseline.quiet: quiet_improved += 1
				if furnace_gap(trial) < furnace_gap(baseline): furnace_improved += 1
				baseline_max_quiet = maxf(baseline_max_quiet, baseline.quiet)
				candidate_max_quiet = maxf(candidate_max_quiet, trial.quiet)
				baseline_max_furnace = maxf(baseline_max_furnace, furnace_gap(baseline))
				candidate_max_furnace = maxf(candidate_max_furnace, furnace_gap(trial))
				min_candidate_margin = minf(min_candidate_margin, trial.margin)
	var held := candidate_clears != 48 or safe_candidate != 48 or candidate_max_quiet > 3.0
	expect(rows == 96 and candidate_clears == 48 and safe_candidate == 48 and furnace_improved == 48
		and quiet_improved == 0 and is_equal_approx(baseline_max_quiet, 1079 * STEP)
		and is_equal_approx(candidate_max_quiet, baseline_max_quiet)
		and is_equal_approx(baseline_max_furnace - candidate_max_furnace, 12.0) and held,
		"Measured local Furnace improvement and remaining full-route hold remain reproducible")
	print("N02 decision ", JSON.stringify({"rows": rows, "candidate_clears": candidate_clears, "safe_candidate": safe_candidate,
		"quiet_improved": quiet_improved, "furnace_improved": furnace_improved,
		"baseline_max_quiet": snappedf(baseline_max_quiet, .001), "candidate_max_quiet": snappedf(candidate_max_quiet, .001),
		"baseline_max_furnace": snappedf(baseline_max_furnace, .001), "candidate_max_furnace": snappedf(candidate_max_furnace, .001),
		"min_candidate_margin": snappedf(min_candidate_margin, .001), "hold": held}))
	print("N02 measured pacing rows=", rows, " failures=", failures)
	quit(failures)
