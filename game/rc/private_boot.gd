extends Node
const Scope := preload("res://rc/private_scope.gd")
const Store := preload("res://profile/local_profile.gd")
const Route := preload("res://profile/campaign_route_contract.gd")
const Session := preload("res://profile/normal_campaign_session.gd")
const Offer := preload("res://rc/mode_offer.gd")
var _store: Node

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_start.call_deferred()

func _start() -> void:
	if not Scope.valid():
		get_tree().quit(2)
		return
	var live := get_node("/root/LocalProfile")
	if live.save_path != Scope.settings_path() or live.recovery_required:
		printerr("Private settings path unavailable. Refusing ordinary data.")
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(Scope.campaign_path().get_base_dir())
	_store = Store.new()
	_store.save_path = Scope.campaign_path()
	_store.set_meta("starfall_hardened_pacing", true)
	_store.set_meta("starfall_private_rc", true)
	if _store.load_profile() != OK or not Session.isolated(_store):
		printerr("Private campaign profile unavailable. No progress overwritten.")
		get_tree().quit(1)
		return
	Route.open_normal_title(get_tree(), _store)
	await get_tree().scene_changed
	var title := get_tree().current_scene
	if title == null or not title.options.has_node("Campaign"):
		printerr("Private RC title not available.")
		get_tree().quit(1)
		return
	print("R01 PRIVATE CORE READY: isolated settings and campaign; live Core entry")
	if "--verify-private-rc" in OS.get_cmdline_user_args():
		await _verify(title)
		return
	get_tree().process_frame.connect(_offer_modes)

func _offer_modes() -> void:
	Offer.attach(get_tree().current_scene, _store)

func _verify(title: Node) -> void:
	if title.options.has_node("StartNormalCampaign") or title.options.has_node("BackToPublicTitle") or not title.options.has_node("Settings"):
		_fail("Incorrect private title entries")
		return
	var live := get_node("/root/LocalProfile")
	var initial: Dictionary = live.profile.settings.duplicate(true)
	for scale in [100, 125, 150, 175]:
		live.profile.settings["UI scale"] = scale
		title._private_open("title", "Campaign")
		await get_tree().process_frame
		if not title.options.get_node("Campaign").has_focus() or not title._menu_scroll.follow_focus:
			_fail("Private title focus/scroll failed")
			return
		title.options.get_node("Extras").pressed.emit()
		await get_tree().process_frame
		if not title.options.has_node("OptionalCorePractice"):
			_fail("Extras routes missing")
			return
		title.options.get_node("Back").pressed.emit()
		await get_tree().process_frame
		if not title.options.get_node("Extras").has_focus():
			_fail("Extras Back focus failed")
			return
		title.options.get_node("Campaign").pressed.emit()
		await get_tree().process_frame
		if not title.options.get_node("StartNormalRouteQualification").has_focus() or title.options.get_node("ReplayDeadColony").disabled != (not Session.unlocked(_store, Session.CHAIN[1])):
			_fail("Campaign focus or unlock mismatch")
			return
		title.options.get_node("Back").pressed.emit()
		await get_tree().process_frame
		if not title.options.get_node("Campaign").has_focus():
			_fail("Campaign Back focus failed")
			return
	live.profile.settings = initial
	title._private_open("title", "Settings")
	title.options.get_node("Settings").pressed.emit()
	var tabs := title.options.get_node("OptionsPages") as Control
	if tabs.get_child_count() != 4 or tabs.has_node("OptionsPagePlayfield"):
		_fail("Private settings page list mismatch")
		return
	if title.display.available():
		var pre_display: Dictionary = live.profile.settings.duplicate(true)
		var cap := title.options.find_child("DisplayFrameCap",true,false) as OptionButton
		if cap == null:
			_fail("Native display controls missing")
			return
		var choice := (cap.selected + 1) % cap.item_count
		cap.select(choice)
		cap.item_selected.emit(choice)
		title.options.find_child("ApplyDisplay",true,false).pressed.emit()
		var until := Time.get_ticks_msec() + 7000
		while not title.display.previewing and Time.get_ticks_msec() < until: await get_tree().process_frame
		if not title.display.previewing:
			_fail("Private native display preview failed")
			return
		await get_tree().process_frame
		title.options.get_node("Revert").pressed.emit()
		until = Time.get_ticks_msec() + 7000
		while (title.display.previewing or title.display.busy) and Time.get_ticks_msec() < until: await get_tree().process_frame
		if title.display.previewing or title.display.busy or live.profile.settings != pre_display:
			_fail("Private native display revert persisted a change")
			return
		print("R04 native display preview and revert passed")
	else:
		print("R04 headless display unavailable, native verification separate")
	title._settings("Audio")
	var effects := title.options.find_child("Effects",true,false) as HSlider
	var warning := title.options.find_child("WarningSignals",true,false) as HSlider
	if effects == null or warning == null:
		_fail("Private audio sliders missing")
		return
	effects.value = 40
	warning.value = 75
	if live.profile.settings.get("Effects") != 40 or live.profile.settings.get("Warning Signals") != 75 or live.load_profile() != OK or live.profile.settings.get("Warning Signals") != 75:
		_fail("Private audio settings persistence/independence")
		return
	title._settings("Accessibility")
	var ui_scale := title.options.find_child("UIScale",true,false) as OptionButton
	ui_scale.select(3);ui_scale.item_selected.emit(3)
	await get_tree().process_frame
	if not title.options.find_child("UIScale",true,false).has_focus() or live.profile.settings.get("UI scale") != 175:
		_fail("Private UI scale focus or save")
		return
	if not get_node("/root/Access").save(initial):
		_fail("Restore private verification settings failed")
		return
	title._settings("Controls")
	if title.options.find_child("BindingActiveShield", true, false) != null or not InputMap.action_get_events(&"secondary_fire").any(func(event): return event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT):
		_fail("Incorrect private controls")
		return
	var binding := title.options.find_child("BindingSecondaryFire",true,false) as Button
	if binding == null or not ("Right mouse" in binding.text):
		_fail("Private secondary binding label")
		return
	binding.pressed.emit()
	var rebind := InputEventKey.new()
	rebind.physical_keycode = KEY_Z
	rebind.pressed = true
	Input.parse_input_event(rebind)
	await get_tree().process_frame
	if live.profile.settings.get("secondary_fire",{}).get("key") != KEY_Z:
		_fail("Private secondary rebound key not saved")
		return
	rebind.pressed = false
	Input.parse_input_event(rebind)
	await get_tree().process_frame
	if not get_node("/root/Access").save(initial):
		_fail("Restore control settings failed")
		return
	print("R04 settings four pages, private rebind, audio persistence, scale focus passed")
	title._menu(true)
	await get_tree().process_frame
	if not title.options.get_node("Settings").has_focus():
		_fail("Settings Back focus failed")
		return
	title.options.get_node("Campaign").pressed.emit()
	await get_tree().process_frame
	if title.options.get_node("ReplayDeadColony").disabled != (not Session.unlocked(_store, Session.CHAIN[1])):
		_fail("Campaign replay availability mismatch")
		return
	print("R02 console pages and scale/focus 100-175 passed")
	title.options.get_node("StartNormalRouteQualification").pressed.emit()
	await get_tree().scene_changed
	var brief := get_tree().current_scene
	if brief == null or brief._normal_campaign == null or not brief._normal_campaign.is_live_qualification() or not brief._normal_campaign._hardening_pacing:
		_fail("Incorrect private briefing")
		return
	var fit_contract := preload("res://profile/core_fit_contract.gd")
	var before: Dictionary = _store.profile.duplicate(true)
	var original: Dictionary = brief._fit_draft.duplicate(true)
	var preview: Control = brief._private_fit_preview
	var primary := brief.options.find_child("FitPrimary", true, false) as OptionButton
	if preview == null or primary == null or primary.item_count != 6:
		_fail("Private fit preview or catalog unavailable")
		return
	for i in primary.item_count:
		if primary.is_item_disabled(i) != (primary.get_item_metadata(i) not in _store.profile.owned_modules):
			_fail("Locked fitting choice mismatch")
			return
	brief._fit_secondary_path.select(1)
	brief._fit_secondary_path.item_selected.emit(1)
	brief._fit_utility_path.select(2)
	brief._fit_utility_path.item_selected.emit(2)
	if brief._fit_draft.secondary_path != "A" or brief._fit_draft.utility_path != "B" or not fit_contract.inspect(_store, Session.CHAIN[0], brief._fit_draft, true).ok:
		_fail("Selected owned paths not admitted")
		return
	brief._fit_secondary_path.select(0)
	brief._fit_secondary_path.item_selected.emit(0)
	brief._fit_utility_path.select(0)
	brief._fit_utility_path.item_selected.emit(0)
	for id in fit_contract.Modules.SLOT_MODULES.primary:
		var sample := original.duplicate(true)
		sample.gear.primary = id
		preview.set_draft(sample)
		if not preview._valid or preview._fittings._gear.primary != id:
			_fail("Fitted primary art mismatch " + id)
			return
	for slot in ["secondary", "utility"]:
		for id in fit_contract.Modules.SLOT_MODULES[slot]:
			var sample := original.duplicate(true)
			sample.gear[slot] = id
			preview.set_draft(sample)
			if not preview._valid or preview._fittings._gear[slot] != id:
				_fail("Fitted slot art mismatch " + id)
				return
	preview.set_draft(original)
	var compare := brief.options.get_node("CompareEquippedFit") as Button
	compare.pressed.emit()
	if not brief._private_fit_compare.visible or _store.profile != before:
		_fail("Fit comparison changed profile or did not display")
		return
	brief.options.get_node("Settings").pressed.emit()
	await get_tree().process_frame
	brief._menu(true)
	await get_tree().process_frame
	if brief._fit_draft != original or not brief.options.get_node("Settings").has_focus() or _store.profile != before:
		_fail("Fit settings return lost draft or changed profile")
		return
	print("R03 actual fitting preview six primaries and all secondary/utility art plus preserved draft passed")
	brief._fit_launch.pressed.emit()
	await get_tree().scene_changed
	var sortie := get_tree().current_scene
	if sortie == null or sortie._normal_campaign == null or not sortie._normal_campaign._hardening_pacing or sortie.run.primary_tier != 3 or sortie.run.primary_tier_cap != 10 or sortie.run.passive_shields != 0 or sortie.run.passive_shield_cap != 3 or sortie.field_name() != "Classic":
		_fail("Actual first sortie rules mismatch")
		return
	var State := preload("res://combat/run_state.gd")
	var before_run: Dictionary = _store.profile.duplicate(true)
	sortie.set_physics_process(false)
	sortie._ship.set_physics_process(false)
	var ship_at: Vector2 = sortie._ship.position
	sortie._range.add_adaptive_offer(&"r05_verify_weapon",ship_at,0)
	sortie._range._add_pickup(State.Pickup.SHIELD,ship_at)
	sortie._range.advance_pickups(0.01,sortie.field_rect,ship_at,ship_at)
	if sortie.run.primary_tier != 4 or sortie.run.passive_shields != 1 or not ("Tier 4/10" in sortie._loadout_label.text) or not ("Shield 1/3" in sortie._loadout_label.text) or sortie._lives_label.visible:
		_fail("Private HUD physical pickup fact mismatch")
		return
	for serial in range(1,6):
		sortie.run.advance(3.0)
		sortie.run.queue_core_contact(State.ContactSource.BOLT,serial,StringName("r05:%d"%serial),&"Test contact")
		sortie.run.settle_core_contacts()
		if serial == 1 and (sortie.run.passive_shields != 0 or sortie.run.primary_tier != 4):
			_fail("Private HUD shield absorb mismatch")
			return
		if serial == 2 and (sortie.run.primary_tier != 3 or not ("Tier 3/10" in sortie._loadout_label.text)):
			_fail("Private HUD tier loss fact mismatch")
			return
		if serial == 4 and not ("Critical" in sortie._loadout_label.text):
			_fail("Private HUD critical warning missing")
			return
	if sortie.run.is_alive() or not sortie._defeat_menu.visible or not ("Ship lost" in sortie._final_score.text) or _store.profile != before_run:
		_fail("Private defeat HUD or unbanked progress mismatch")
		return
	live.profile.settings["UI scale"] = 175
	sortie.apply_ui_scale()
	var scroll := sortie.get_node("Overlay/Hud/DefeatMenu/Center/Panel/PrivateResultScroll") as ScrollContainer
	if not scroll.follow_focus or sortie._lives_label.visible:
		_fail("Private results scale/recovery scroll mismatch")
		return
	live.profile.settings = initial
	print("R05 actual collected pickups, shield absorb, tier loss, fatal and compact HUD passed")
	if not sortie.leave_normal_campaign():
		_fail("Private return failed")
		return
	await get_tree().scene_changed
	var returned := get_tree().current_scene
	if returned == null or not returned.options.has_node("StartNormalRouteQualification") or not returned.options.get_node("StartNormalRouteQualification").has_focus():
		_fail("Did not return to private Campaign page and opener")
		return
	returned.options.get_node("Back").pressed.emit()
	await get_tree().process_frame
	if not returned.options.get_node("Campaign").has_focus():
		_fail("Campaign title return failed")
		return
	print("R01 actual private Core entry Tier3 cap10 shield3 Classic return failures=0")
	returned.queue_free()
	await get_tree().process_frame
	get_tree().quit(0)

func _fail(reason: String) -> void:
	printerr(reason)
	get_tree().quit(1)

func _exit_tree() -> void:
	if is_instance_valid(_store):
		_store.free()
