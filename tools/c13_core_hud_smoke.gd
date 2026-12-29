extends "access_smoke.gd"
const Fixture := preload("res://combat/c13_core_hud_fixture.tscn")
const Sortie := preload("res://combat/sortie.gd")
const State := preload("res://combat/run_state.gd")
const PulseVisual := preload("res://art/vanguard/friendly_pulse_visual.gd")
const SpreaderVisual := preload("res://art/vanguard/friendly_spreader_visual.gd")
const WardenVisual := preload("res://art/vanguard/friendly_warden_visual.gd")
const FlareVisual := preload("res://art/vanguard/friendly_flare_visual.gd")
const ThreadbeamVisual := preload("res://art/vanguard/friendly_threadbeam_visual.gd")
const CrosslineVisual := preload("res://art/vanguard/friendly_crossline_visual.gd")
var scene: Sortie
var nav: Node
var store: Node

# Count real CanvasItem.draw events; don't substitute a private flag or
# infer rendering performance from the number of configure() calls.
func verify_status_dirty_draw() -> void:
	var strip := preload("res://ui/core_status_strip.gd").new()
	var emissions := [0]
	root.add_child(strip)
	strip.draw.connect(func(): emissions[0] += 1)
	strip.apply_scale(100)
	strip.configure(3,20,2,2,1,3,false)
	await process_frame; await process_frame
	var before: int = emissions[0]
	for frame in 240:
		strip.apply_scale(100)
		strip.configure(3,20,2,2,1,3,false)
		await process_frame
	check(emissions[0] == before,"Unchanged HUD state across 240 process frames makes no new draw requests")
	var states := [[4,20,2,2,1,3,false], [4,30,2,2,1,3,false], [4,30,1,2,1,3,false], [4,30,1,4,1,3,false], [4,30,1,4,2,3,false], [4,30,1,4,2,4,false], [4,30,1,4,2,4,true]]
	for state in states:
		before = emissions[0]
		strip.configure.callv(state)
		await process_frame; await process_frame
		check(emissions[0] == before + 1,"Actual change redraws once: " + str(state))
	before = emissions[0]
	strip.high_contrast = false
	strip.apply_scale(100)
	await process_frame; await process_frame
	check(emissions[0] == before + 1,"Direct contrast update through apply_scale redraws")
	before = emissions[0]
	strip.apply_scale(175)
	await process_frame; await process_frame
	check(emissions[0] == before + 1 and strip.custom_minimum_size == Vector2(385,49),"175 percent scale redraws and grows exact footprint")
	strip.queue_free()
	await process_frame

func verify() -> void:
	await verify_status_dirty_draw()
	var visual_rows := {}
	for rank in range(1,31):
		var row := PulseVisual.row(rank)
		visual_rows[str(row)] = true
		check(float(row[2]) <= 3.2 and float(row[1]) <= 28.0, "Pulse art stays within bounded cosmetic dimensions")
	check(visual_rows.size() == 30, "Every Pulse rank has an explicit different visual row")
	var spread_rows := {}
	for rank in range(1,31):
		var petal := SpreaderVisual.row(rank)
		spread_rows[str(petal)] = true
		check(float(petal[1]) <= 3.8 and float(petal[2]) <= 26, "Spreader art stays inside its cosmetic bounds")
	check(spread_rows.size() == 30, "All Spreader ranks have distinct authored petal proportions or ribs")
	var fan := Sortie.PulseCannon.new()
	fan.module_id = "plasma_spreader"
	fan._emit_profile_shot({"offset":0.0,"angle":0.2,"speed":480.0,"payload":2,"range":350.0,"split":120.0,"split_angle":0.1,"pierce":0}, Transform2D(0.0,Vector2(350,550)), 12)
	check(fan.pulses.size()==1 and fan.pulses[0].launch_tier==12 and fan.pulses[0].profile_payload==2 and fan.pulses[0].split_remaining==120.0,
		"Real Spreader emission retains launch rank and contact profile for purely cosmetic drawing")
	var warden_rows := {}
	for rank in range(1,31):
		var casing := WardenVisual.row(rank)
		warden_rows[str(casing)] = true
		check(float(casing[1]) <= 3.5 and float(casing[2]) <= 24, "Warden jacket stays narrow and bounded")
	check(warden_rows.size() == 30, "All Warden ranks have distinct authored casing rows")
	var warden := Sortie.PulseCannon.new()
	warden.module_id = "warden_plasma_cannon"
	warden._emit_profile_shot({"offset":0.0,"angle":0.0,"speed":800.0,"payload":15,"range":450.0,"split":-1.0,"split_angle":0.0,"pierce":1}, Transform2D(0.0,Vector2(350,550)), 20)
	check(warden.pulses.size()==1 and warden.pulses[0].launch_tier==20 and warden.pulses[0].profile_payload==15 and warden.pulses[0].profile_pierces==1,
		"Real Warden emission retains launch rank, payload and pierce for cosmetic drawing")
	var flare_rows := {}
	for rank in range(1,31):
		var shell := FlareVisual.row(rank)
		flare_rows[str(shell)] = true
		check(float(shell[1])<=4.0 and float(shell[2])<=26, "Flare shell is bounded")
	check(flare_rows.size()==30, "All Flare ranks have distinct authored casing rows")
	var flare := Sortie.PulseCannon.new()
	flare.module_id="flare_cannon"
	flare._emit_profile_shot({"offset":0.0,"angle":0.0,"speed":480.0,"payload":2,"range":450.0,"split":20.0,"split_angle":0.12,"pierce":0},Transform2D(0.0,Vector2(350,550)), 8)
	check(not flare.pulses.front().drawn_as_fork_child, "Actual launch is not marked as a child")
	Sortie.PulseCannon.ProjectileStream.advance_profiled(flare.pulses,0.06,Rect2(0,0,720,960),Callable())
	check(flare.pulses.size()==2 and flare.pulses.all(func(shot): return shot.drawn_as_fork_child and shot.launch_tier==8 and shot.profile_payload==2),
		"Only real post-split children use mint sparks and preserve launch rank/payload")
	var beam_rows := {}
	for rank in range(1,31):
		var filament := ThreadbeamVisual.row(rank)
		beam_rows[str(filament)] = true
		check(float(filament[1])<=3.7 and float(filament[2])<=3.7, "Threadbeam filament and contact ring stay bounded")
	check(beam_rows.size()==30, "All Threadbeam ranks have distinct authored filament rows")
	var crossline_rows := {}
	for rank in range(1,31):
		var shell := CrosslineVisual.row(rank)
		crossline_rows[str(shell)] = true
		check(float(shell[1])<=3.4 and float(shell[2])<=26, "Crossline shell is bounded")
	check(crossline_rows.size()==30, "All Crossline ranks have distinct authored slash rows")
	var cross := Sortie.PulseCannon.new()
	cross.module_id="crossline_cannon"
	var cross_muzzle:=Transform2D(0.0,Vector2(350,550))
	for angle: float in [-0.3,0.3,0.0]:
		cross._emit_profile_shot({"offset":0.0,"angle":angle,"speed":480.0,"payload":2,"range":450.0,"split":-1.0,"split_angle":0.0,"pierce":0},cross_muzzle,15)
	check(cross.pulses.size()==3 and cross.pulses.all(func(shot): return shot.launch_tier==15)
		and CrosslineVisual.side_for(cross.pulses[0].direction)==-1.0 and CrosslineVisual.side_for(cross.pulses[1].direction)==1.0
		and CrosslineVisual.side_for(cross.pulses[2].direction)==0.0,
		"Crossline art follows real emitted flank and center headings at the captured rank")
	root.size = Vector2i(540, 720)
	store = root.get_node("LocalProfile")
	store.save_path = "user://c13-remap-%d.save" % OS.get_process_id()
	var profile: Dictionary = store.fresh_profile()
	profile.settings = {"UI scale": 175, "High contrast": true, "Reduced flash": true,
		"Reduced shake": true, "Music": 0, "Effects": 0, "Warning Signals": 0}
	check(store.save_profile(profile) == OK, "Isolated muted 175% profile")
	root.get_node("Access").apply()
	var fixture := Fixture.instantiate() as Sortie
	for player in fixture.find_children("*", "AudioStreamPlayer", true, false):
		player.stream = null
	change_scene_to_node(fixture)
	await scene_changed
	scene = fixture
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	nav = scene.get_node("Navigation")
	var hint := scene.core_control_hint()
	check(scene.run.uses_core_rules() and "Left mouse" in hint and "Right mouse" in hint and "Space" in hint and "X" in hint,
		"Core control labels tell actual mouse and keyboard bindings")
	check(not scene.has_node("%Lives") and not scene.has_node("%ShieldStatus") and not scene._loadout_label.visible and scene._core_status.shield_cap == 3 and scene._core_status.shields == 0,
		"Core shows passive pips, not battery or lives")
	check(Rect2(Vector2.ZERO, root.get_visible_rect().size).encloses(scene._core_status.get_global_rect()), "Large HUD fits logical viewport")
	edge(MOUSE_BUTTON_LEFT, true)
	step()
	check(not scene._cannon.pulses.is_empty() and scene._cannon.pulses.all(func(shot): return shot.launch_tier==scene.run.primary_tier), "Real LMB fires primary with its actual captured launch rank")
	edge(MOUSE_BUTTON_LEFT, false)
	var ammo := scene.run.missile_charges
	tap(MOUSE_BUTTON_RIGHT)
	check(scene.run.missile_charges == ammo - 1 and scene._core_status.charges == ammo - 1, "Real RMB fires only secondary and updates its pips")
	tap(MOUSE_BUTTON_MIDDLE)
	check(scene.run.missile_charges == ammo - 1 and not scene.has_signal("shield_contact_resolved"), "Middle mouse and active shield do not fire in Core")
	key_event(KEY_SPACE, true)
	step(8)
	key_event(KEY_SPACE, false)
	check(scene._cannon.pulses.size() >= 3, "Space is a real primary alternate")
	key(KEY_X)
	check(scene.run.missile_charges == 0, "X is a real secondary alternate")

	var before := scene.internal_attempt_seed()
	scene.retry()
	scene._ship.set_physics_process(false)
	check(scene.internal_attempt_seed() != before, "Fresh gameplay Retry allocates a new loot seed")
	edge(MOUSE_BUTTON_RIGHT, true)
	var held_ammo := scene.run.missile_charges
	root.focus_exited.emit()
	root.focus_entered.emit()
	check(paused, "Focus loss pauses; focus gain does not resume or fire")
	nav._resume()
	edge(MOUSE_BUTTON_RIGHT, true)
	check(scene.run.missile_charges == held_ammo, "Held secondary cannot leak through focus/resume")
	edge(MOUSE_BUTTON_RIGHT, false)
	tap(MOUSE_BUTTON_RIGHT)
	check(scene.run.missile_charges == held_ammo - 1, "Fresh right press spends exactly one charge")

	nav._pause()
	nav._settings("Controls")
	await process_frame
	check(nav.find_child("BindingActiveShield", true, false) == null, "Core Controls has no active shield default")
	var secondary := nav.find_child("BindingSecondaryFire", true, false) as Button
	check(secondary != null and "Right mouse" in secondary.text, "Settings show effective Core control")
	nav._capture("primary_fire")
	tap(MOUSE_BUTTON_RIGHT)
	check("Already used by" in nav.message.text and not store.profile.settings.has("primary_fire"), "Real capture refuses Core right-click conflict without saving")
	nav._capture("secondary_fire")
	tap(MOUSE_BUTTON_XBUTTON1)
	check(store.profile.settings.get("secondary_fire", {}).get("mouse") == MOUSE_BUTTON_XBUTTON1 and "Mouse side button 1" in scene.core_control_hint(),
		"Captured remap persists and refreshes effective Core label")
	nav._set_value("Primary fire mode", "Toggle")
	nav._resume()
	scene.retry()
	scene._ship.set_physics_process(false)
	tap(MOUSE_BUTTON_LEFT)
	step()
	check(scene._cannon.fire_held(), "Quick real tap toggles primary on")
	root.focus_exited.emit()
	nav._resume()
	step()
	check(not scene._cannon.fire_held(), "Toggle never survives focus pause")
	var before_remap := scene.run.missile_charges
	tap(MOUSE_BUTTON_RIGHT)
	check(scene.run.missile_charges == before_remap, "Old default does not fire after explicit remap")
	tap(MOUSE_BUTTON_XBUTTON1)
	check(scene.run.missile_charges == before_remap - 1, "New side button fires secondary exactly once")

	scene._range._add_pickup(State.Pickup.SHIELD, scene._ship.position)
	step()
	check(scene._core_status.shields == 1 and "Shield +1" in scene.get_node("%PickupFact").text, "Physical pickup lights a visible passive pip")
	hit()
	check(scene.run.passive_shields == 0 and "Shield spent" in scene.get_node("%ContactFact").text, "First real hull contact absorbs and explains")
	step(34)
	hit()
	step(34)
	hit()
	check("Critical" in scene._loadout_label.text and "Tier 2 → 1" in scene.get_node("%ContactFact").text, "Visible critical message and accepted cause")
	step(34)
	hit()
	check(not scene.run.is_alive() and scene._defeat_menu.visible and scene.get_node("%RetryButton").text == "New variation"
		and scene.get_node("%RetryButton").has_focus() and not scene.get_node("%SaveRetry").visible, "Real fatal Results focus New variation, not Retry Save")
	check("Tier 3 peak · 1 at end" in scene._final_score.text and "Tier losses 2" in scene._final_score.text
		and "Shields spent 1" in scene._final_score.text and "Ship lost:" in scene._final_score.text and not "Score" in scene._final_score.text,
		"Results use real end/peak/absorption/contact data and no unimplemented grade")
	var id_primary := scene.control_action(&"primary_fire")
	var id_secondary := scene.control_action(&"secondary_fire")
	scene.queue_free()
	var deadline := Time.get_ticks_msec() + 350
	while Time.get_ticks_msec() < deadline:
		await process_frame
	check(not InputMap.has_action(id_primary) and not InputMap.has_action(id_secondary)
		and not InputMap.has_action(&"active_shield"), "Fixture teardown leaves no obsolete active shield action")
	if failures == 0:
		print("A05 Warden rank casing rows=30 actual launch retained")
		print("C13 Core HUD, real controls, capture, focus, Toggle and Results passed")
	quit(int(failures != 0))

func edge(button: MouseButton, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.position = root.get_final_transform() * Vector2(30, 600)
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func tap(button: MouseButton) -> void:
	edge(button, true)
	edge(button, false)

func step(count := 1) -> void:
	for _index in range(count):
		scene._physics_process(1.0 / 60.0)

func hit() -> void:
	scene._launch_terminal_bolt(scene._ship.position, Vector2.DOWN)
	step()
