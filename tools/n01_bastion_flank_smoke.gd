extends "c11_bastion_core_smoke.gd"

## N01 measures a geometry-only first-opening alternative. A failed candidate's
## balance verdict is evidence, not a harness failure or public selection.
const RANKS := [1, 8, 10]
const PROBES := [276.0, 300.0, 324.0, 360.0]

func flank_trace(mouse: bool, strategy: String, lane := 360.0) -> Dictionary:
	var contacts: Array[Dictionary] = []
	var on_core := func(event: Dictionary): contacts.append(event)
	scene.run.core_damage_accepted.connect(on_core)
	for _i in 220:
		if scene._terminal != null:
			break
		step(360.0, false, mouse)
	var boss := scene._terminal as Bastion
	if boss == null:
		check(false, "N01 actual terminal required")
		scene.run.core_damage_accepted.disconnect(on_core)
		return {"won": false}
	check(boss._first_flank_comparison and boss.hp == [24, 3, 3, 3]
		and boss.target_center(0) == Bastion.CENTERS[0] and boss.ambush_exit() == Vector2(300, 485)
		and is_inf(boss._first_window_end), "Only first exposed core position changes; normal schedule/HP/bolt origin")
	var entry_tier := scene.run.primary_tier
	var entry_shields := scene.run.passive_shields
	var attacks: Array[String] = []
	var ambush_origins: Array[float] = []
	var on_bolt := func(origin: Vector2, _direction: Vector2):
		attacks.append(Bastion.NAMES[boss.cycle])
		if boss._completed_cycles == 0:
			ambush_origins.append(origin.x)
	var on_curve := func(_curve): attacks.append(Bastion.NAMES[boss.cycle])
	boss.bolt_launched.connect(on_bolt)
	boss.curve_launched.connect(on_curve)
	var core_damage := {}
	var previous_hp := [int(boss.hp[0])]
	var on_damage := func(part: int, _destroyed: bool):
		if part == 0:
			var window := boss._completed_cycles
			core_damage[window] = int(core_damage.get(window, 0)) + int(previous_hp[0]) - int(boss.hp[0])
			previous_hp[0] = boss.hp[0]
	boss.actual_part_damage.connect(on_damage)
	var first_open := -1
	var opened_windows := 0
	var previous_open := false
	var crossed_after_bolt := false
	var crossing_distance := 0.0
	var previous_x := float(scene._ship.position.x)
	var tick := -1
	for i in 2700:
		tick = i
		var open := boss.exposed(0)
		var flank_active := open and boss._completed_cycles == 0
		check(boss.target_center(0) == (Vector2(300, 338) if flank_active else Bastion.CENTERS[0])
			and boss.target_radius(0) == 24.0, "Drawn/physical core target moves only in first open window")
		for part in range(1, 4):
			check(boss.target_center(part) == Bastion.CENTERS[part] and boss.target_radius(part) == 18.0, "Existing part geometry unchanged")
		if open and not previous_open:
			if first_open < 0: first_open = i
			opened_windows += 1
		var aim := 360.0
		var firing := open
		if strategy == "follow" and boss._completed_cycles == 0:
			# Wait for the actual emitted bolt to pass the ship or leave the playfield,
			# not an assumed timer. An interrupted emitter is a separate observed case.
			var lane_threat := scene._bolts.any(func(bolt):
				return is_equal_approx(bolt.position.x, 300.0) and bolt.position.y <= scene._ship.position.y + 32.0)
			if not ambush_origins.is_empty() and not lane_threat:
				aim = 300.0
				crossed_after_bolt = true
			elif boss.hp[1] == 0:
				aim = 300.0
		elif strategy == "edge":
			aim = lane
			firing = true # ordinary prefire, including sealed core/surviving parts
		elif strategy == "commit" and boss._completed_cycles == 0:
			aim = 300.0 # forced real Ambush contact, protected only by actual S2 pickups
		step(aim, firing, mouse)
		crossing_distance += absf(float(scene._ship.position.x) - previous_x)
		previous_x = float(scene._ship.position.x)
		previous_open = open
		if not scene.run.is_alive() or boss.outcome != Terminal.Outcome.FIGHTING:
			break
	boss.actual_part_damage.disconnect(on_damage)
	boss.bolt_launched.disconnect(on_bolt)
	boss.curve_launched.disconnect(on_curve)
	scene.run.core_damage_accepted.disconnect(on_core)
	release()
	var won := boss.outcome in [Terminal.Outcome.OFFER, Terminal.Outcome.VICTORY]
	var damage_sum := 0
	for value in core_damage.values(): damage_sum += int(value)
	check(damage_sum == 24 - boss.hp[0] and (not won or damage_sum == 24), "Actual core damage by opening reconciles with HP")
	check(scene.run.missile_charges == 0 and scene.run.primary_tier <= entry_tier
		and scene.run.passive_shields <= entry_shields, "No introduced ammo, tier, shield or refill")
	check(ambush_origins.all(func(x): return x == 300.0), "Actual existing first bolt origin unchanged")
	return {"won": won, "at": tick, "first_open": first_open, "opening_count": opened_windows,
		"core_damage": core_damage, "parts": boss.hp.slice(1, 4), "attack_families": attacks,
		"ambush_origins": ambush_origins, "contacts": contacts, "crossed_after_bolt": crossed_after_bolt,
		"entry_tier": entry_tier, "end_tier": scene.run.primary_tier,
		"shield_start": entry_shields, "shield_end": scene.run.passive_shields,
		"distance": snappedf(crossing_distance, 0.1)}

func control(mouse: bool, gear: String, rank: int, narrow: bool) -> Dictionary:
	scene.first_flank_window = false
	prepare(gear, true, narrow, rank, 0, true)
	var trace := boss_trace(mouse)
	check(trace.won and trace.contacts.is_empty() and trace.open_damage.reduce(func(total, dealt): return total + dealt, 0) == 24,
		"Existing matched controls remain viable and reconcile real damage")
	return trace

func candidate(mouse: bool, gear: String, rank: int, strategy: String, lane := 360.0, shields := 0) -> Dictionary:
	scene.first_flank_window = true
	prepare(gear, true, false, rank, shields, true)
	return flank_trace(mouse, strategy, lane)

func safe(trace: Dictionary) -> bool:
	return trace.won and trace.contacts.is_empty()

func emit_row(gear: String, rank: int, mouse: bool, mode: String, lane: float, trace: Dictionary) -> void:
	print("N01 trace ", JSON.stringify({"gear": gear, "rank": rank, "mouse": mouse, "mode": mode, "lane": lane, "trace": trace}))

func verify() -> void:
	root.size = Vector2i(720, 960)
	pilot = Pilot.new()
	scene = Fixture.instantiate() as Case
	var store := root.get_node("LocalProfile")
	var profile_before: Dictionary = store.profile.duplicate(true)
	root.add_child(scene)
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	var rows := 0
	var no_safe := 0
	var spreader_tax := 0
	var static_pulse_bypass := 0
	var high_gain_holds := 0
	var controlled_absorptions := 0
	for gear in ["pulse_cannon", "plasma_spreader"]:
		for mouse in [false, true]:
			var best_by_rank := {}
			for rank in RANKS:
				var baseline := control(mouse, gear, rank, false)
				emit_row(gear, rank, mouse, "baseline", 360, baseline)
				rows += 1
				var short_first := control(mouse, gear, rank, true)
				emit_row(gear, rank, mouse, "short_rejected", 360, short_first)
				rows += 1
				var alternatives: Array[Dictionary] = []
				for strategy in ["center", "follow"]:
					var trace := candidate(mouse, gear, rank, strategy)
					emit_row(gear, rank, mouse, strategy, 360, trace)
					rows += 1
					if safe(trace): alternatives.append(trace)
				for lane in PROBES:
					var trace := candidate(mouse, gear, rank, "edge", lane)
					emit_row(gear, rank, mouse, "edge_prefire", lane, trace)
					rows += 1
					if safe(trace):
						alternatives.append(trace)
						if gear == "pulse_cannon" and rank >= 8 and trace.opening_count == 1:
							static_pulse_bypass += 1
				if alternatives.is_empty():
					no_safe += 1
					continue
				alternatives.sort_custom(func(a, b): return a.at < b.at)
				var best: Dictionary = alternatives[0]
				best_by_rank[rank] = best
				if gear == "plasma_spreader" and best.opening_count > baseline.open_damage.size():
					spreader_tax += 1
			if best_by_rank.has(8) and best_by_rank.has(10):
				var t8: Dictionary = best_by_rank[8]
				var t10: Dictionary = best_by_rank[10]
				if t10.opening_count >= t8.opening_count and float(t10.at) > float(t8.at) * 0.9:
					high_gain_holds += 1
			var stack := candidate(mouse, gear, 8, "commit", 300, 2)
			emit_row(gear, 8, mouse, "S2_commit", 300, stack)
			rows += 1
			if not stack.contacts.is_empty() and stack.contacts[0].absorbed:
				controlled_absorptions += 1
			check(not stack.contacts.is_empty() and stack.contacts[0].absorbed, "Existing Ambush contact spends physical shield")
	# Explicit negative guard: ordinary Core must never activate the opt-in geometry comparison.
	scene.first_flank_window = false
	prepare("pulse_cannon", true, false, 8, 0, true)
	for _i in 220:
		if scene._terminal != null: break
		step(360, false, false)
	check(scene.run.uses_core_rules() and scene._terminal is Bastion and not scene._terminal._first_flank_comparison, "Ordinary Core never activates an unselected flank candidate")
	check(store.profile == profile_before, "No profile or settings changes from N01 fixture")
	for player: AudioStreamPlayer in scene.find_children("*", "AudioStreamPlayer", true, false): player.stop()
	scene.queue_free()
	await process_frame
	pilot.free()
	var held := no_safe > 0 or spreader_tax > 0 or static_pulse_bypass > 0 or high_gain_holds > 0
	check(rows == 100 and no_safe == 0 and spreader_tax == 0 and static_pulse_bypass == 8
		and high_gain_holds == 4 and controlled_absorptions == 4 and held,
		"Measured N01 hold and complete matched probe outcomes must remain reproducible")
	print("N01 decision ", JSON.stringify({"rows": rows, "no_safe": no_safe, "spreader_extra_opening": spreader_tax,
		"stationary_high_pulse_bypass": static_pulse_bypass, "high_gain_hold": high_gain_holds,
		"S2_actual_absorptions": controlled_absorptions, "hold": held}))
	print("N01 matched flank experiment rows=", rows, " failures=", failures)
	quit(int(failures > 0))
