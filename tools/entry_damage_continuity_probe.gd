extends "measured_cycle14_crossline_fitting_probe.gd"
## Source-bound, nonbanking Test Lab diagnostic.
const TraceRange := preload("entry_damage_trace_range.gd")
const PRIMARIES := [
	"pulse_cannon", "crossline_cannon", "plasma_spreader",
	"warden_plasma_cannon", "flare_cannon", "threadbeam",
]
var phase_aim := false

func primary_target_x(scene: Sortie, center: Vector2) -> float:
	if not phase_aim:
		return super.primary_target_x(scene, center)
	var cannon := scene._cannon
	var tier := scene.run.primary_tier
	var muzzle: Vector2 = (scene.global_transform.affine_inverse() * scene._muzzle.global_transform).origin
	var side := cannon.next_side
	var index := cannon._profile_index
	# Aim for the first feasible launch after the 18-tick delay.
	# Held cadence projects the alternating side and profile index without
	# modifying the shot stream. Tier changes can invalidate the forecast.
	var spacing := .125 if tier <= 3 else float(cannon.DeepProfiles.Crossline.INTERVALS.get(tier, .125))
	var launches := maxi(0, ceili((.3 - maxf(0.0, cannon._cooldown)) / spacing))
	if launches % 2 != 0:
		side *= -1
	var angle := side * deg_to_rad(6.0 + 3.0 * clampi(tier, 1, 3))
	if tier > 3 and cannon.DeepProfiles.Crossline.INTERVALS.has(tier):
		var events := cannon.DeepProfiles.Crossline.volley(tier, index + launches + 1, false, side)
		if not events.is_empty():
			angle = events[0].angle
	return clampf(center.x - 6.0 * side - maxf(0.0, muzzle.y - center.y) * tan(angle), LEFT, RIGHT)

func install_trace(scene: Sortie) -> TraceRange:
	var original := scene._range
	var trace := TraceRange.new(scene.run, scene._waves)
	# This fresh fixture has not advanced. Preserve configured utility, pickup
	# state and the range's UI listeners when installing the observer.
	scene._waves.pickup_spawned.disconnect(original._add_pickup)
	scene._waves.recovery_capsule_spawned.disconnect(original._spawn_capsule)
	scene._waves.authored_enemy_defeated.disconnect(original._defeat_visual)
	for property in original.get_property_list():
		if property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and property.name not in ["_run", "_director"]:
			trace.set(property.name, original.get(property.name))
	for signal_name in ["equipment_collected", "adaptive_offer_removed"]:
		for connection in original.get_signal_connection_list(signal_name):
			trace.connect(signal_name, connection.callable, connection.flags)
	scene._range = trace
	return trace

func observe_decision(scene: Sortie, tick: int, winner: int, selected: int, aim: float,
		override: String, requested: float, command: Dictionary, decisions: Array, trace: TraceRange) -> void:
	var visible: Array[int] = []
	for actor in scene._waves.live_enemies:
		if diagnostic_targetable(scene, actor):
			visible.append(actor.serial)
	decisions.append({
		"tick": tick, "winner": winner, "selected": selected, "targetable": visible,
		"aim": aim, "override": override, "requested": requested, "ship_x": scene._ship.position.x,
		"applied_x": command.get("target"), "applied_fire": command.get("fire", false),
		"applied_secondary": command.get("secondary", false),
	})
	if command.is_empty():
		trace.applied = {}
	else:
		trace.applied = decisions[tick - 18].duplicate()
		trace.applied.decision_tick = tick - 18

func available_arms() -> Array:
	var arms := PRIMARIES.duplicate()
	arms.insert(2, "persistent")
	if option("--phase-aim", "no") == "yes":
		arms.insert(3, "phase")
	return arms

func fitted_primary(arm: String) -> String:
	return "crossline_cannon" if arm in ["persistent", "phase"] else arm

func configure_arm(arm: String, _context: Dictionary) -> void:
	diagnostic_persist_target = arm in ["persistent", "phase"]
	phase_aim = arm == "phase"

func extra_trace() -> Dictionary:
	return {}

func verify() -> void:
	root.size = Vector2i(720, 960)
	node_added.connect(func(node: Node): if node is AudioStreamPlayer: node.stream = null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"), true)
	var arg := option("--cohort", "")
	if not Scope.editor_requested() or not ReactionBuffer.new(18).check_contract() or not arg.is_valid_int() or int(arg) not in range(6):
		quit(1)
		return
	var cohort := int(arg)
	var context: Dictionary = CONTEXTS[cohort / 3]
	var mode: String = MODES[cohort % 3]
	var rank: int = Carry.NORMAL_BASE[NormalSession.CHAIN.find(context.route)]
	var spec := ELab.choose(mode, context.route, context.root, StringName(context.packet), 20)
	if spec.is_empty():
		printerr("Unavailable actual packet")
		quit(1)
		return
	var lab := Lab.fresh()
	lab.set_meta("starfall_rc3_lab_strategy", true)
	var before: Dictionary = lab.profile.duplicate(true)
	var live := root.get_node("LocalProfile")
	var live_before: Dictionary = live.profile.duplicate(true)
	var arms := available_arms()
	var selected_arm := option("--arm", "")
	if not selected_arm.is_empty():
		if selected_arm not in arms:
			printerr("Unknown diagnostic arm")
			quit(1)
			return
		arms = [selected_arm]
	var certificate := {}
	for arm in arms:
		var fit: Dictionary = FITS[0].duplicate()
		fit.primary = fitted_primary(arm)
		configure_arm(arm, context)
		var scene := Lab.mount_encounter_spec(lab, rank, use_fit(lab, fit), spec) as Sortie
		if scene == null:
			printerr("Unavailable stock fitting: ", arm)
			quit(1)
			return
		prep(scene)
		await process_frame
		var director := scene._waves
		var cert := director.certify_cyclic_lab_packet(lab)
		if not cert.get("ok", false) or not ELab.matches(scene.private_strategy_manifest(), spec) or scene.run.primary_tier != rank:
			printerr("Unmatched packet or entry rank")
			quit(1)
			return
		if certificate.is_empty():
			certificate = cert
		check(certificate == cert, "Matched packet certificate")
		check(scene._cannon.module_id == fit.primary and scene._secondary == fit.secondary and scene.selected_core_fit().gear.utility == fit.utility, "Stock admitted fitting")
		var trace := install_trace(scene)
		var decisions: Array[Dictionary] = []
		var actors: Array[Dictionary] = []
		var hits: Array[Dictionary] = []
		var kills: Array[Dictionary] = []
		var pickups: Array[Dictionary] = []
		var player_hits: Array[Dictionary] = []
		var live_shots := {}
		var initial := scene.run.pickup_values()
		var entered := func(_wave: int, actor):
			actors.append({"step": scene.run._core_step, "serial": actor.serial, "id": String(actor.spawn.id), "hp": actor.health})
		var hit := func(_wave: int, id: StringName, serial: int):
			for actor in director.live_enemies:
				if actor.serial == serial:
					hits.append({"step": scene.run._core_step, "serial": serial, "id": String(id), "hp": actor.health})
					break
		var defeated := func(serial: int): kills.append({"step": scene.run._core_step, "serial": serial})
		var pickup := func(kind: int, old: Dictionary, new: Dictionary):
			pickups.append({"step": scene.run._core_step, "kind": kind, "before": old, "after": new})
		var player_hit := func(event): player_hits.append(event.duplicate())
		var fired := func():
			trace.muzzle = (scene.global_transform.affine_inverse() * scene._muzzle.global_transform).origin
			for shot in scene._cannon.pulses:
				trace.observe_shot(shot, shot.position)
		director.enemy_entered.connect(entered)
		director.authored_enemy_hit.connect(hit)
		director.enemy_defeated.connect(defeated)
		scene.run.pickup_applied.connect(pickup)
		scene.run.core_damage_accepted.connect(player_hit)
		scene._cannon.fired.connect(fired)
		var sample := func(s: Sortie, _tick: int):
			live_shots.clear()
			for shot in s._cannon.pulses:
				live_shots[trace.observe_shot(shot, shot.position)] = true
		diagnostic_target_observer = observe_decision.bind(decisions, trace)
		roster_geometry_aim = true
		var row := flight(scene, "threat", 0, 18, sample, 180 * 60)
		diagnostic_target_observer = Callable()
		director.enemy_entered.disconnect(entered)
		director.authored_enemy_hit.disconnect(hit)
		director.enemy_defeated.disconnect(defeated)
		scene.run.pickup_applied.disconnect(pickup)
		scene.run.core_damage_accepted.disconnect(player_hit)
		scene._cannon.fired.disconnect(fired)
		check(not scene._victory_saved and lab.profile == before and live.profile == live_before and not FileAccess.file_exists(lab.save_path), "Nonbanking flight")
		check(row.error.is_empty() and row.accepted_enemy_hit_events == hits.size(), "Actual HP receipts reconciled")
		row.merge({
			"cohort": cohort, "arm": arm, "fit": fit, "mode": mode, "route": context.route,
			"root": context.root, "packet": context.packet, "rank": rank, "pressure_revision": 20,
			"source_signature": spec.signature, "base_signature": spec.base_signature, "packet_receipt": spec.row,
			"certificate_hash": JSON.stringify(cert).sha256_text(), "seed": spec.seed,
			"stage": "clear" if row.clear else ("censored" if row.alive else "defeat"),
			"decisions": decisions, "actors": actors, "hp_events": hits, "kills_by_serial": kills,
			"initial": initial, "final": scene.run.pickup_values(), "pickups": pickups, "player_hits": player_hits,
			"shots": trace.launches, "impacts": trace.contacts, "segment_ends": trace.segment_ends,
			"live_shots": live_shots.keys(), "budget_events": director.budget.events(),
		}, true)
		row.merge(extra_trace())
		print("DAMAGE_TRACE " + JSON.stringify(row))
		await close_scene(scene)
	lab.free()
	print("DAMAGE_TRACE_COMPLETE cohort=%d rows=%d failures=%d" % [cohort, arms.size(), failures])
	quit(int(failures > 0))
