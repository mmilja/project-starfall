extends "rc7_lazy_flagship_art_probe.gd"
## Optional matched cold-title and actual mounted terminal diagnostic. Original
## geometry, gameplay and persistence remain independently verified in both arms.
const COMPONENT_ROUTES := ["orbital_defense", "dead_colony"]
const COMPONENT_PATHS := [
	["res://art/orbital/sprites/boss/plasma_cannon.png", "res://art/orbital/sprites/boss/mount_wreck.svg"],
	["res://art/dead_colony/closed.svg", "res://art/dead_colony/controller.svg", "res://art/dead_colony/coil.svg", "res://art/dead_colony/chassis.svg", "res://art/dead_colony/open.svg"],
]

func component_cache() -> Array[String]:
	var paths: Array[String] = []
	for group in COMPONENT_PATHS:
		for path in group:
			if ResourceLoader.has_cached(path): paths.append(path)
	return paths

func component_references(terminal: Node, route_index: int, baseline: bool) -> Array:
	if baseline:
		var script: Script = terminal.get_script().get_base_script() if route_index == 0 else terminal.get_script()
		var constants: Dictionary = script.get_script_constant_map()
		if route_index == 0: return [constants.get("PLASMA_MOUNT"), constants.get("WRECK")]
		# Three original parts are constants. Chassis and open art are eager
		# inline preloads instead; inspect their identical resident resources.
		var parts: Array = constants.get("PART_ART", []).duplicate()
		for path in COMPONENT_PATHS[route_index].slice(3): parts.append(ResourceLoader.get_cached_ref(path))
		return parts
	if route_index == 0: return [terminal.get("_legacy_plasma_mount"), terminal.get("_legacy_mount_wreck")]
	var parts: Array = terminal.get("_legacy_part_art").duplicate()
	parts.append(terminal.get("_legacy_chassis")); parts.append(terminal.get("_legacy_open"))
	return parts

# Fixed simulation frames may finish faster than the Dummy mixer consumes its
# playback-stop queue. Retire only already-observed scene audio before freeing
# its owning tree; do not alter any recorded phase or gameplay assertion.
func drain_finished_scene_audio(owner: Node) -> void:
	var players := owner.find_children("*", "AudioStreamPlayer", true, false)
	for player in players:
		(player as AudioStreamPlayer).stop()
	await frames(3)
	OS.delay_msec(75)
	await frames(2)
	for player in players:
		(player as AudioStreamPlayer).stream = null
	players.clear()

func measure() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or args[0] not in COMPONENT_ROUTES or not Scope.cyclic_active(): quit(2); return
	var baseline := args.has("--baseline")
	var legacy := args.has("--legacy")
	var route: String = args[0]
	var index := COMPONENT_ROUTES.find(route)
	var all_paths: Array = COMPONENT_PATHS[0] + COMPONENT_PATHS[1]
	root.size = Vector2i(720,960)
	var store: Node = Store.new(); store.save_path = Scope.campaign_path()
	for k in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]: store.set_meta(k,true)
	var fixture := OS.get_environment("PERF_FIXTURE")
	var fixture_sha := FileAccess.get_sha256(fixture)
	store.profile = store._read_valid(fixture)
	if not check(fixture_sha == "183aeaf6c3b7c8edd3bbfd0b718fa1324ca622dfab71092e4c4d51277fc5a25b" and not store.profile.is_empty(), "Pinned generated profile"): quit(1); return
	var live: Node = root.get_node("LocalProfile")
	var campaign_before: Dictionary = store.profile.duplicate(true)
	var settings_before: Dictionary = live.profile.duplicate(true)
	Route.open_normal_title(self,store); await scene_changed; await frames(120)
	check(current_scene != null and current_scene.scene_file_path == "res://ui/title.tscn", "Actual normal title")
	var before_counts := counters()
	var at_title := component_cache()
	check(at_title == (all_paths if baseline else []), "Exact cold title component residency")
	var before_disk := disk(live)
	var lab_api: Script = load("res://rc/test_lab.gd")
	var fit: Script = load("res://profile/core_fit_contract.gd")
	var seed_api: Script = load("res://combat/core_attempt_seed.gd")
	var pacing: Script = load("res://combat/pressure/hardening_pacing.gd")
	var lab: Node = lab_api.fresh()
	var lab_profile: Dictionary = lab.profile.duplicate(true)
	var lab_disk := disk(live,lab)
	var scene: Node = lab_api.mount(lab,"Normal",route,8,fit.current_draft(lab),true) if legacy else lab_api.mount_current(lab,"Normal",route,8,fit.current_draft(lab),true)
	if not check(scene != null, "Actual current/historical Normal boss-only Lab entry"): quit(1); return
	var seed: Dictionary = seed_api.derive("%032x"%31231,seed_api.NORMAL)
	scene._normal_campaign._diagnostic_seed = seed
	if not check(change_scene_to_node(scene) == OK, "Actual entered terminal practice"): quit(1); return
	await scene_changed
	var at_entry := component_cache()
	check(at_entry == (all_paths if baseline else []), "No component art before actual mount")
	check(scene.is_private_lab() and scene._waves.private_lab_terminal_only and scene._waves.validation_errors.is_empty() and String(scene.sector_id) == route and scene.run.primary_tier == 8, "Authentic nonbanking correct encounter and rank")
	var src_before := source(scene,pacing)
	check(not src_before.seed.is_empty() and not src_before.terminal_scene.is_empty(), "Authentic source and terminal receipt")
	var deadline := Time.get_ticks_msec()+30000
	while not is_instance_valid(scene._terminal) and Time.get_ticks_msec()<deadline: await process_frame
	if not check(is_instance_valid(scene._terminal), "Naturally reached mounted terminal"): quit(1); return
	var terminal: Node = scene._terminal
	var mounted_at: float = scene.run.elapsed_time
	var at_mount := component_cache()
	check(at_mount == (all_paths if baseline else COMPONENT_PATHS[index]), "Only actual terminal acquires the original component textures")
	check(terminal.rc2_redesign != legacy and terminal.is_visible_in_tree() and terminal.scene_file_path == src_before.terminal_scene, "Actual current/historical visual branch")
	var texture_rows: Array[Dictionary] = []
	var references := component_references(terminal,index,baseline)
	check(references.size() == COMPONENT_PATHS[index].size(), "All original resources used by branch retained")
	for i in mini(references.size(),COMPONENT_PATHS[index].size()):
		var texture := references[i] as Texture2D
		var path: String = COMPONENT_PATHS[index][i]
		var facts := texture_facts(texture)
		check(facts.get("path") == path and is_same(texture,ResourceLoader.get_cached_ref(path)) and int(facts.get("bytes",0)) > 0 and not String(facts.get("rgba_sha256", "")).is_empty(), "Exact mounted original texture " + path)
		texture_rows.append(facts)
	references.clear()
	var states: Array[Dictionary] = []
	for offset in [0.0,3.2,6.3]:
		while scene.run.is_alive() and is_instance_valid(terminal) and scene.run.elapsed_time < mounted_at + offset - 0.00001 and Time.get_ticks_msec() < deadline: await process_frame
		if not check(is_instance_valid(terminal) and scene.run.is_alive(), "Naturally reached live phase %s" % offset): quit(1); return
		states.append({"clock":scene.run.elapsed_time,"terminal":geometry(terminal),"rank":scene.run.primary_tier,"shield":scene.run.passive_shields,"contacts":scene.run.core_unshielded_contacts})
	var src_after := source(scene,pacing)
	check(src_after.seed == src_before.seed and src_after.encounter_signature == src_before.encounter_signature and src_after.source == src_before.source and src_after.total_q == src_before.total_q and src_after.terminal_scene == src_before.terminal_scene and scene._waves.validation_errors.is_empty(), "Original live source and admission identity preserved")
	# Capture render output if actually graphical; the local headless arm
	# instead compares original imported data. Never claim rendered pixels there.
	var pixels: Dictionary = {}
	if DisplayServer.get_name() != "headless":
		paused = true
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		pixels = {"size":str(image.get_size()),"rgba_sha256":image.get_data().hex_encode().sha256_text()}
		check(not image.is_empty(),"Actual native-style captured full frame")
		paused = false
	var scene_ref: WeakRef = weakref(scene); var terminal_ref: WeakRef = weakref(terminal)
	paused = true
	await drain_finished_scene_audio(scene)
	paused = false
	terminal=null; scene=null
	Route.open_normal_title(self,store); await scene_changed; await frames(120)
	var after_counts := counters()
	var returned := component_cache()
	check(not is_instance_valid(scene_ref.get_ref()) and not is_instance_valid(terminal_ref.get_ref()), "Real retired terminal and sortie")
	check(returned == (all_paths if baseline else []), "Departed legacy component art no longer held at title")
	check(store.profile == campaign_before and live.profile == settings_before and lab.profile == lab_profile and FileAccess.get_sha256(fixture) == fixture_sha and disk(live) == before_disk and disk(live,lab) == lab_disk, "Exact generated and isolated live/campaign/Lab profile and save bytes unchanged")
	print("C02 COMPONENT RESULT ",JSON.stringify({"route":route,"legacy":legacy,"baseline":baseline,"headless":DisplayServer.get_name()=="headless","title_cache":at_title,"title_counts":before_counts,"entry_cache":at_entry,"mount_cache":at_mount,"returned_cache":returned,"return_counts":after_counts,"mount_at":mounted_at,"textures":texture_rows,"source_before":src_before,"source_after":src_after,"states":states,"pixels":pixels,"checks":checks,"failures":failures}))
	var title_ref: WeakRef = weakref(current_scene)
	await drain_finished_scene_audio(current_scene)
	current_scene.queue_free(); await frames(2); lab.free(); store.free(); await frames(2)
	var retired: bool = title_ref.get_ref() == null and scene_ref.get_ref() == null and terminal_ref.get_ref() == null
	if not retired:
		push_error("C02 component diagnostic teardown failed to retire real scene tree")
		failures += 1
	print("C02 COMPONENT TEARDOWN retired=",retired)
	print("C02 COMPONENT checks=",checks," failures=",failures)
	quit(int(failures>0))
