extends "access_smoke.gd"

const Fixture := preload("res://combat/c12_classic_field_fixture.tscn")
const Sortie := preload("res://combat/sortie.gd")
const Fields := preload("res://combat/combat_field.gd")
const Layouts := preload("res://combat/encounters/wide_layouts.gd")
const Trials := preload("res://combat/trial_catalog.gd")

var native: bool
var display: Node
var store: Node
var scene: Sortie

func verify() -> void:
	display = root.get_node("DisplayRuntime")
	native = display.available()
	if not native and "--require-native" in OS.get_cmdline_user_args():
		check(false, "C12 native display backend required for this run")
		quit(1)
		return
	store = root.get_node("LocalProfile")
	store.save_path = "user://c12-test-%d.save" % OS.get_process_id()
	var profile: Dictionary = store.fresh_profile()
	profile.settings["Playfield"] = "Wide"
	profile.settings["UI scale"] = 175
	profile.settings["Reduced flash"] = true
	profile.sector_records["orbital_defense"] = {"best_score": 1200, "wide_best_score": 4300}
	profile["trial_records"] = {Trials.HOLD: {"Wide": {Trials.LOANER: 1490}}}
	check(store.save_profile(profile) == OK and store.load_profile() == OK, "Save/reopen actual Legacy settings and records at maximum scale")
	var saved: Dictionary = store.profile.duplicate(true)
	root.get_node("Access").apply()
	var context := root.get_node("LaunchContext")
	check(context.field_for("orbital_defense") == "Wide" and context.trial_field(Trials.HOLD) == "Wide", "Wide preference continues to drive the Legacy sector and trial routes")
	check(store.route_best("orbital_defense", "Classic") == 1200 and store.route_best("orbital_defense", "Wide") == 4300
		and store.trial_best(Trials.HOLD, "Wide", Trials.LOANER) == 1490, "Historic Classic/Wide and trial bests remain readable and distinct")
	if native:
		if not await begin_windowed():
			quit(1)
			return
	else:
		root.size = Vector2i(540, 720)
	await load_fixture(false)
	check(scene.field_rect == Fields.CLASSIC and scene.run.uses_core_rules() and scene._adaptive_pickup != null, "Internal Classic uses Core even with saved Wide selection")
	var authored: PackedVector2Array = scene.encounter.routes[0].points.duplicate()
	await verify_geometry("fitting native client" if native else "logical minimum 540×720", authored, 155.0)
	verify_keyboard()
	if native:
		await verify_native(authored, saved)
	else:
		root.size = Vector2i(1280, 720)
		await process_frame
		check(root.get_final_transform().origin.x > 0, "Landscape presentation letterboxes instead of cropping")
		await verify_geometry("simulated landscape client", authored, 565.0)
		print("C12 graphical backend unavailable; logical client size/input mapping only")
	check(store.profile == saved, "Core fixture and unconfirmed display changes do not migrate or overwrite settings")
	await load_fixture(true)
	check(scene.field_rect == Fields.WIDE and not scene.run.uses_core_rules() and scene._adaptive_pickup == null
		and root.content_scale_size == Vector2i(Fields.WIDE.size), "An explicitly authored Wide fixture stays Legacy, without Core drops")
	context.launch("orbital_defense")
	await scene_changed
	scene = current_scene as Sortie
	check(scene.field_name() == "Wide" and not scene.run.uses_core_rules(), "Actual Legacy launch retains Wide untouched")
	await stop_audio(scene)
	context.launch_trial(Trials.HOLD, Trials.LOANER, "Wide")
	await scene_changed
	scene = current_scene as Sortie
	check(scene.field_name() == "Wide" and not scene.run.uses_core_rules() and scene.trial_snapshot().field == "Wide", "Actual Legacy trial launch retains its selected Wide")
	check(store.load_profile() == OK and store.profile == saved and store.route_best("orbital_defense", "Wide") == 4300, "Cold read preserves both records and prior preferences")
	await stop_audio(scene)
	scene.queue_free()
	await process_frame
	var deadline := Time.get_ticks_msec() + 350
	while Time.get_ticks_msec() < deadline:
		await process_frame
	if failures == 0:
		print("C12 internal Classic layout, display framing and Legacy preservation passed (native=", native, ")")
	quit(int(failures != 0))

func stop_audio(sortie: Sortie) -> void:
	var players := sortie.find_children("*", "AudioStreamPlayer", true, false)
	for player in players:
		player.stop()
	await process_frame
	OS.delay_msec(75)
	await process_frame
	for player in players:
		player.stream = null


func load_fixture(wide: bool) -> void:
	var fixture := Fixture.instantiate() as Sortie
	if wide:
		fixture.field_rect = Fields.WIDE
		fixture.encounter = Layouts.authored("orbital_defense", fixture.encounter)
	for player in fixture.find_children("*", "AudioStreamPlayer", true, false):
		player.stream = null
	change_scene_to_node(fixture)
	await scene_changed
	scene = fixture
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)

func verify_geometry(label: String, authored: PackedVector2Array, target_x: float) -> void:
	check(scene.field_rect == Rect2(0, 0, 720, 960) and root.get_visible_rect().size == Vector2(720, 960)
		and scene.encounter.routes[0].points == authored and scene._field_camera == null, label + ": no geometry or camera migration")
	check(scene._ship.position.y == 864.0 and is_zero_approx(scene._ship.rotation), label + ": plain Classic steering axis")
	var viewport := Rect2(Vector2.ZERO, root.get_visible_rect().size)
	check(viewport.encloses(scene._loadout_label.get_global_rect()) and viewport.encloses(scene.get_node("%RouteName").get_global_rect()),
		label + ": 175% fixture labels stay within visible logical client")
	var motion := InputEventMouseMotion.new()
	motion.position = root.get_final_transform() * Vector2(target_x, 500)
	motion.relative = Vector2.RIGHT
	motion.screen_relative = Vector2.RIGHT
	root.push_input(motion)
	for _tick in 55:
		scene._ship._physics_process(1.0 / 60.0)
	check(absf(scene._ship.position.x - target_x) <= 0.5 and scene._ship.used_mouse and scene._ship.position.y == 864.0,
		label + ": real viewport input reaches the authored x on the flat axis")
	await process_frame

func verify_keyboard() -> void:
	scene._ship.reset_to_center()
	check(scene._ship.position == Vector2(360, 864), "Classic center remains original")
	for direction in [[KEY_A, 72.0], [KEY_D, 648.0]]:
		key_event(direction[0], true)
		for _tick in 75:
			scene._ship._physics_process(1.0 / 60.0)
		key_event(direction[0], false)
		check(is_equal_approx(scene._ship.position.x, direction[1]) and scene._ship.position.y == 864.0
			and scene._ship.used_keyboard, "Keyboard clamps at the corresponding Classic inset")

func begin_windowed() -> bool:
	await process_frame
	var baseline: Dictionary = display.default_config()
	var nominal := Vector2i(540, 720)
	# WindowManager work area excludes taskbar and window chrome. On the
	# Windows CI 1024×728 usable area, the nominal client cannot restore.
	# Establish a verified fitting baseline without persisting user settings.
	if nominal in display.presets(baseline.screen):
		baseline.window_size = nominal
	baseline.vsync = display.effective().vsync
	baseline.frame_cap = Engine.max_fps
	var applied: bool = await display._apply(baseline)
	var actual: Dictionary = display.effective()
	var valid: bool = applied and actual.mode == "Windowed" and actual.screen == baseline.screen and root.size == baseline.window_size
	check(valid, "Actual native fitting window client")
	print("C12 native display inventory: ", display.displays(), " requested=", baseline.window_size,
		" actual=", root.size, " nominal_supported=", baseline.window_size == nominal)
	return valid


func verify_native(authored: PackedVector2Array, saved: Dictionary) -> void:
	check(display.effective().mode == "Windowed" and not root.unresizable, "Actual windowed resize remains enabled")
	var initial: Dictionary = display.effective()
	for mode in ["Borderless Fullscreen", "Fullscreen"]:
		var request := initial.duplicate(true)
		request.mode = mode
		var began: bool = await display.begin(request)
		check(began, "Native display can enter " + mode)
		if not began:
			continue
		check(display.effective().mode == mode and root.size == DisplayServer.screen_get_size(root.current_screen), "Actual native desktop size/mode: " + mode)
		await verify_geometry(mode, authored, 565.0)
		await display.revert()
		var restored: Dictionary = display.effective()
		check(restored.mode == initial.mode and restored.screen == initial.screen
			and restored.vsync == initial.vsync and restored.frame_cap == initial.frame_cap
			and root.size == initial.window_size and store.profile == saved,
			"Native revert restores measured fitting window without changing profile: " + mode)
	var bigger := Vector2i(1280, 720)
	if bigger in display.presets(root.current_screen):
		var request := initial.duplicate(true)
		request.window_size = bigger
		var began: bool = await display.begin(request)
		check(began, "Native larger client can be previewed")
		if began:
			check(root.size == bigger, "Resized actual native client")
			await verify_geometry("larger actual window", authored, 155.0)
			await display.revert()
	else:
		print("C12 larger window not supported by this native work area")
