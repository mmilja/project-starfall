extends Node
const Scope := preload("res://rc/private_scope.gd")
const Store := preload("res://profile/local_profile.gd")
const Route := preload("res://profile/campaign_route_contract.gd")
const Session := preload("res://profile/normal_campaign_session.gd")
var _store: Node
var _lab: Node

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
	if Scope.default_requested(): _store.set_meta("starfall_core_default",true)
	_store.set_meta("starfall_rc2_integrated",true)
	_store.set_meta("starfall_rc2_paced_expert",true)
	_store.set_meta("starfall_rc3_rank_carry",true)
	_store.set_meta("starfall_rc3_strategy",true)
	var result: Error = _store.load_core_default(false) if Scope.default_requested() else _store.load_profile()
	if result != OK or not Session.isolated(_store):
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
	if Scope.default_requested(): print("R40b CORE DEFAULT READY: production settings and campaign; no Legacy entry")
	if "--verify-rc7-l42-cyclic-entry" in OS.get_cmdline_user_args():
		await _verify_rc7_l42_cyclic_entry(title)
		return
	if "--verify-rc7-l41-entry" in OS.get_cmdline_user_args():
		await _verify_rc7_l41_entry(title)
		return
	if "--verify-private-rc" in OS.get_cmdline_user_args():
		await _verify(title)
		return
	get_tree().process_frame.connect(_offer_modes)
	# The entry marker above precedes the first normal frame. Certify the
	# subsequent idle title as well, without eagerly compiling its combat offer.
	await get_tree().process_frame
	await get_tree().process_frame
	if get_tree().current_scene == title and not ResourceLoader.has_cached("res://rc/mode_offer.gd"):
		print("RC7 TITLE FRAME READY: deferred combat offer")

# Candidate verifier enters through the real title, not a crafted scene or
# a fake profile. Packaging invokes it only with a fresh isolated data root.
func _verify_rc7_l41_entry(title:Node)->void:
	if not Scope.rc7_active() or Scope.campaign_pressure(_store)!=19 or load("res://rc/test_lab.gd").selected_calibration()!=19 or Session.unlocked(_store,Session.CHAIN[1]):
		_fail("RC7 L41 isolated entry/authority mismatch");return
	if not String(ProjectSettings.get_setting("application/config/version","")).begins_with("RC7-L41-"):
		_fail("RC7 L41 version mismatch");return
	title.options.get_node("Campaign").pressed.emit()
	await get_tree().process_frame
	title.options.get_node("StartNormalRouteQualification").pressed.emit()
	await get_tree().scene_changed
	var briefing:=get_tree().current_scene
	if briefing==null or briefing._normal_campaign==null or not briefing.options.has_node("LaunchLiveRoute"):
		_fail("RC7 campaign briefing missing");return
	briefing.options.get_node("LaunchLiveRoute").pressed.emit()
	await get_tree().scene_changed
	await get_tree().process_frame
	var sortie:=get_tree().current_scene
	if sortie==null or sortie._normal_campaign==null or not sortie._normal_campaign.is_rc2_candidate() or sortie.is_private_lab():
		_fail("RC7 real campaign sortie missing");return
	var base:Dictionary=sortie.private_rc2_manifest()
	var strategy:Dictionary=sortie.private_strategy_manifest()
	if base.get("pressure_revision",0)!=19 or not strategy.get("ok",false) or not sortie._normal_campaign.authorizes_strategy(strategy,sortie) or sortie._waves.budget==null or sortie._waves.budget._total_q!=strategy.total_q or not sortie._waves.validation_errors.is_empty():
		_fail("RC7 live campaign source receipt missing");return
	if sortie.run.primary_tier!=3 or sortie.run.passive_shields!=0 or sortie.field_name()!="Classic":
		_fail("RC7 L41 progression unexpectedly changed");return
	print("RC7 L41 exported real Normal entry revision=19 q=%d rank=3 Classic isolated=true"%strategy.total_q)
	get_tree().quit()

func _verify_rc7_l42_cyclic_entry(title:Node)->void:
	if not Scope.cyclic_active() or Scope.campaign_pressure(_store)!=20 or load("res://rc/test_lab.gd").selected_calibration()!=20 or Session.unlocked(_store,Session.CHAIN[1]):
		_fail("RC7 L42 cyclic isolated entry/authority mismatch");return
	if not String(ProjectSettings.get_setting("application/config/version","")).begins_with("RC7-L42-Cyclic-"):
		_fail("RC7 L42 cyclic version mismatch");return
	title.options.get_node("Campaign").pressed.emit()
	await get_tree().process_frame
	title.options.get_node("StartNormalRouteQualification").pressed.emit()
	await get_tree().scene_changed
	var briefing:=get_tree().current_scene
	if briefing==null or briefing._normal_campaign==null or not briefing.options.has_node("LaunchLiveRoute"):
		_fail("RC7 campaign briefing missing");return
	briefing.options.get_node("LaunchLiveRoute").pressed.emit()
	await get_tree().scene_changed
	await get_tree().process_frame
	var sortie:=get_tree().current_scene
	if sortie==null or sortie._normal_campaign==null or not sortie._normal_campaign.is_rc2_candidate() or sortie.is_private_lab():
		_fail("RC7 real campaign sortie missing");return
	var base:Dictionary=sortie.private_rc2_manifest()
	var strategy:Dictionary=sortie.private_strategy_manifest()
	if base.get("pressure_revision",0)!=20 or not strategy.get("ok",false) or not sortie._normal_campaign.authorizes_strategy(strategy,sortie) or sortie._waves.budget==null or sortie._waves.budget._total_q!=strategy.total_q or not sortie._waves.validation_errors.is_empty():
		_fail("RC7 live campaign source receipt missing");return
	if sortie.run.primary_tier!=3 or sortie.run.passive_shields!=0 or sortie.field_name()!="Classic":
		_fail("RC7 L42 cyclic progression unexpectedly changed");return
	if not sortie._waves._cyclic_flights or sortie._waves._cyclic_periods.is_empty():
		_fail("RC7 L42 missing actual cyclic source certificate");return
	var original_root:String=sortie._qualified_attempt.seed.root
	sortie.retry()
	await get_tree().process_frame
	if not sortie._waves._cyclic_flights or sortie._waves._cyclic_periods.is_empty() or sortie._qualified_attempt.seed.root==original_root or not sortie._waves.validation_errors.is_empty():
		_fail("RC7 L42 cyclic Retry did not admit another certified source");return
	print("RC7 L42 cyclic exported real Normal entry revision=20 q=%d rank=3 Classic isolated=true retry=true"%strategy.total_q)
	get_tree().quit()

func lab_store() -> Node:
	if not is_instance_valid(_lab):
		_lab = load("res://rc/test_lab.gd").fresh()
		_lab.set_meta("starfall_rc3_lab_strategy",true)
	return _lab

func open_test_lab() -> void:
	if not Scope.valid(): return
	get_tree().paused = false
	get_tree().change_scene_to_file("res://rc/test_lab_menu.tscn")

func return_to_extras() -> void:
	_store.set_meta("rc2_return_page","extras")
	_store.set_meta("rc2_return_focus","TestLab")
	Route.open_normal_title(get_tree(),_store)


func _offer_modes() -> void:
	var candidate := get_tree().current_scene
	# Sortie and every inherited Sortie are Node2D; title/Hangar are
	# CanvasLayer. The actual offer still performs the original Sortie
	# cast and live completion/record/identity checks.
	if not candidate is Node2D:
		return
	load("res://rc/mode_offer.gd").attach(candidate, _store)

func _capture_core_default(label: String) -> void:
	var folder := OS.get_environment("STARFALL_CORE_CAPTURES")
	if not Scope.default_requested() or folder.is_empty() or DisplayServer.get_name() == "headless":
		return
	DirAccess.make_dir_recursive_absolute(folder)
	await RenderingServer.frame_post_draw
	var frame := get_viewport().get_texture().get_image()
	if frame.is_empty() or frame.save_png(folder.path_join(label + ".png")) != OK:
		_fail("Core candidate capture failed: " + label)


func _r45_horizontal_layout_fits(menu: Node) -> bool:
	var frame: Rect2 = menu._menu_scroll.get_global_rect()
	var content: Rect2 = menu.options.get_global_rect()
	if content.position.x < frame.position.x - 1.0 or content.end.x > frame.end.x + 1.0:
		return false
	for child in menu.options.get_children():
		if child is Control and child.visible:
			var area: Rect2 = child.get_global_rect()
			if area.position.x < frame.position.x - 1.0 or area.end.x > frame.end.x + 1.0:
				return false
	return true


func _current_lab_compact_hud(scene: Node) -> bool:
	var status = scene._core_status
	return status!=null and status.is_visible_in_tree() and not scene._loadout_label.visible and status.tier==scene.run.primary_tier and status.tier_cap==scene.run.primary_tier_cap


func _verify_rc5_art(title: Node) -> bool:
	var Fittings:Script = load("res://combat/enemy_presentation.gd")
	var role_paths := {}
	for role in Fittings.PRIMARY_ROLE_KEYS+Fittings.SUPPORT_ROLE_KEYS+Fittings.NEW_MODEL_KEYS:
		var texture:Texture2D = Fittings.role_hull_by_key(role)
		if texture==null or role_paths.has(texture.resource_path): return false
		role_paths[texture.resource_path]=true
	var names := ["iron_warden","foundry_sentinel","veil_frigate","brood_regent","gravity_custodian","command_bastion","expert_orbital_command","expert_foundry_overseer","expert_veil_marshal","expert_hive_sovereign","expert_horizon_warden","expert_armada_admiral"]
	for key in names:
		var texture:=load("res://rc/art/flagships/"+key+".webp") as Texture2D
		if texture==null or texture.get_width()<32 or texture.get_height()<32: return false
	for key in ["Campaign","Settings","Extras"]:
		var button := title.options.get_node_or_null(key) as Button
		if button==null or button.icon==null or button.text.is_empty(): return false
	return role_paths.size()==24 and names.size()==12


func _verify(title: Node) -> void:
	if title.options.has_node("StartNormalCampaign") or title.options.has_node("BackToPublicTitle") or not title.options.has_node("Settings"):
		_fail("Incorrect private title entries")
		return
	var candidate_version:=String(ProjectSettings.get_setting("application/config/version",""))
	if not (candidate_version == "RC5" or candidate_version.begins_with("RC5-private-")) or not title.options.get_children().any(func(node):return node is Label and node.text.ends_with("Classic · "+candidate_version)):
		_fail("Current RC5 build identity is missing from actual title");return
	print("A22 actual visible RC5 title build label passed")
	if not _verify_rc5_art(title):
		_fail("RC5 visible art integration identity mismatch");return
	print("A22 actual title glyphs, 18 role hulls and 12 terminal hull assets verified")
	await _capture_core_default("title")
	var live := get_node("/root/LocalProfile")
	var initial: Dictionary = live.profile.settings.duplicate(true)
	for scale in [100, 125, 150, 175]:
		live.profile.settings["UI scale"] = scale
		title._private_open("title", "Campaign")
		await get_tree().process_frame
		if title.options.get_node("Campaign").text != "Campaign" or not title.options.get_node("Campaign").has_theme_stylebox_override("normal"):
			_fail("R45 title campaign is not the primary action")
			return
		if not title.options.get_node("Campaign").has_focus() or not title._menu_scroll.follow_focus or not _r45_horizontal_layout_fits(title):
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
		if not title.options.get_node("StartNormalRouteQualification").has_focus() or not _r45_horizontal_layout_fits(title) or title.options.get_node("ReplayDeadColony").disabled != (not Session.unlocked(_store, Session.CHAIN[1])):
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
	await _capture_core_default("settings")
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
	if not title.options.find_child("UIScale",true,false).has_focus() or live.profile.settings.get("UI scale") != 175 or not _r45_horizontal_layout_fits(title):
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
	var rank_preview := brief.options.find_child("PreviewWeaponTier",true,false) as SpinBox
	if rank_preview==null:
		_fail("R12 preview rank control missing")
		return
	rank_preview.value=30
	if preview.preview_tier!=30 or preview._fittings._core_rank_visual.model.tier!=30 or not preview._fittings._core_rank_visual.visible or brief._fit_draft!=original or _store.profile!=before:
		_fail("R12 actual T30 visual preview mutated equipment")
		return
	rank_preview.value=3
	print("R12 actual fitting tier control and preview-only authority passed")
	var compare := brief.options.find_child("CompareEquippedFit", true, false) as Button
	if compare == null or not compare.is_visible_in_tree() or compare.disabled:
		_fail("Fit comparison action missing or unavailable");return
	compare.pressed.emit()
	if not brief._private_fit_compare.visible or _store.profile != before:
		_fail("Fit comparison changed profile or did not display")
		return
	var fit_settings := brief.options.find_child("Settings", true, false) as Button
	if fit_settings == null or not fit_settings.is_visible_in_tree() or fit_settings.disabled:
		_fail("Fit settings action missing or unavailable");return
	fit_settings.pressed.emit()
	await get_tree().process_frame
	brief._menu(true)
	await get_tree().process_frame
	fit_settings = brief.options.find_child("Settings", true, false) as Button
	if fit_settings == null or not fit_settings.has_focus() or brief._fit_draft != original or _store.profile != before:
		_fail("Fit settings return lost draft or changed profile")
		return
	await _capture_core_default("hangar")
	print("R03 actual fitting preview six primaries and all secondary/utility art plus preserved draft passed")
	brief._fit_launch.pressed.emit()
	await get_tree().scene_changed
	var sortie := get_tree().current_scene
	if sortie == null or sortie._normal_campaign == null or not sortie._normal_campaign._hardening_pacing or not sortie._normal_campaign.is_rc2_candidate() or sortie.private_rc2_manifest().get("total_q")!=656 or not sortie.private_strategy_manifest().get("ok",false) or sortie.run.primary_tier != 3 or sortie.run.primary_tier_cap != 20 or sortie.run.passive_shields != 0 or sortie.run.passive_shield_cap != 3 or sortie.field_name() != "Classic":
		_fail("Actual first sortie rules mismatch")
		return
	await _capture_core_default("sortie")
	var State := preload("res://combat/run_state.gd")
	var before_run: Dictionary = _store.profile.duplicate(true)
	sortie.set_physics_process(false)
	sortie._ship.set_physics_process(false)
	var ship_at: Vector2 = sortie._ship.position
	sortie._range.add_adaptive_offer(&"r05_verify_weapon",ship_at,0)
	sortie._range._add_pickup(State.Pickup.SHIELD,ship_at)
	sortie._range.advance_pickups(0.01,sortie.field_rect,ship_at,ship_at)
	if sortie.run.primary_tier != 4 or sortie.run.passive_shields != 1 or sortie._core_status.tier != 4 or sortie._core_status.tier_cap != 20 or sortie._core_status.shields != 1 or sortie._core_status.shield_cap != 3 or "Wave" in sortie._wave_label.text or sortie.has_node("%Lives"):
		_fail("Private HUD physical pickup fact mismatch")
		return
	for serial in range(1,6):
		sortie.run.advance(3.0)
		sortie.run.queue_core_contact(State.ContactSource.BOLT,serial,StringName("r05:%d"%serial),&"Test contact")
		sortie.run.settle_core_contacts()
		if serial == 1 and (sortie.run.passive_shields != 0 or sortie.run.primary_tier != 4):
			_fail("Private HUD shield absorb mismatch")
			return
		if serial == 2 and (sortie.run.primary_tier != 3 or sortie._core_status.tier != 3):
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
	if not scroll.follow_focus or sortie.has_node("%Lives"):
		_fail("Private results scale/recovery scroll mismatch")
		return
	var advance := sortie.get_node("%NextSector") as Button
	var save_again := sortie.get_node("%SaveRetry") as Button
	var primary_row := advance.get_parent()
	if primary_row.name != "ResultsPrimaryAction" or primary_row != save_again.get_parent() or primary_row == sortie._retry_button.get_parent() or not advance.pressed.has_connections() or not save_again.pressed.has_connections() or advance.visible or save_again.visible:
		_fail("Result primary action row, authority callbacks or defeat visibility changed")
		return
	print("Q20 result primary action row preserves Continue and Retry save callbacks")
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
	print("R01 actual private Core entry Tier3 cap20 shield3 Classic return failures=0")
	var practice_before: Dictionary = _store.profile.duplicate(true)
	returned.options.get_node("Extras").pressed.emit()
	await get_tree().process_frame
	returned.options.get_node("OptionalCorePractice").pressed.emit()
	await get_tree().scene_changed
	var practice_brief := get_tree().current_scene
	practice_brief.options.get_node("LearnRulesInPractice").pressed.emit()
	await get_tree().scene_changed
	var practice := get_tree().current_scene
	await get_tree().process_frame
	var coach := practice.get_node("PracticeCoach")
	practice.set_physics_process(false)
	practice._ship.set_physics_process(false)
	var straight_y: float = practice._ship.position.y
	var center_x: float = practice._ship.position.x
	Input.action_press(&"steer_left")
	for i in 30:
		practice._ship._physics_process(1.0/60.0)
		practice._physics_process(1.0/60.0)
	Input.action_release(&"steer_left")
	var flank_x: float = practice._ship.position.x
	for i in 4: practice._ship._physics_process(1.0/60.0)
	if flank_x >= center_x - 100 or practice._ship.position.x != flank_x or practice._ship.position.y != straight_y or not coach.proof.has(&"moved"):
		_fail("Practice keyboard movement not flat or release drift")
		return
	var motion := InputEventMouseMotion.new()
	motion.position = get_tree().root.get_final_transform() * Vector2(360,500)
	motion.relative = Vector2.RIGHT
	motion.screen_relative = Vector2.RIGHT
	get_tree().root.push_input(motion)
	for i in 50:
		practice._ship._physics_process(1.0/60.0)
		practice._physics_process(1.0/60.0)
	if absf(practice._ship.position.x-360)>2 or practice._ship.position.y != straight_y:
		_fail("Practice mouse movement not flat")
		return
	# Reach the shield lesson using the same real primary and secondary actions.
	Input.action_press(practice.control_action(&"primary_fire"))
	for i in 200:
		if coach.proof.has(&"primary_contacts"): break
		if coach._stationary_hit:
			for enemy in practice._waves.live_enemies:
				if enemy.spawn.id == &"moving_drone":
					motion.position = get_tree().root.get_final_transform() * Vector2(enemy.position.x,500)
					get_tree().root.push_input(motion)
		practice._ship._physics_process(1.0/60.0)
		practice._physics_process(1.0/60.0)
	Input.action_release(practice.control_action(&"primary_fire"))
	for down in [true, false]:
		var secondary_press := InputEventAction.new()
		secondary_press.action = practice.control_action(&"secondary_fire")
		secondary_press.pressed = down
		get_tree().root.push_input(secondary_press)
	practice._physics_process(1.0/60.0)
	motion.position = get_tree().root.get_final_transform() * Vector2(360,500)
	get_tree().root.push_input(motion)
	var Coach:Script = load("res://combat/core_practice_coach.gd")
	for i in 160:
		if coach._emitter.charging: break
		practice._ship._physics_process(1.0/60.0)
		practice._physics_process(1.0/60.0)
	if coach.lesson != Coach.Lesson.ABSORB or practice.run.passive_shields != 1 or not coach._emitter.charging or not practice._bolts.is_empty():
		_fail("Training emitter did not visibly announce after actual shield collection")
		return
	var emission: Vector2 = coach._shot_origin
	var witnessed := false
	for i in 160:
		practice._physics_process(1.0/60.0)
		if not practice._bolts.is_empty() and not witnessed:
			witnessed = practice._bolts[0].position.distance_to(emission) < 20.0
		if coach.lesson == Coach.Lesson.RANK_LOSS: break
	if not witnessed or coach.lesson != Coach.Lesson.RANK_LOSS or practice.run.passive_shields != 0 or practice.run.primary_tier != 3 or _store.profile != practice_before:
		_fail("Visible training emitter actual origin/shield/no-bank mismatch")
		return
	var practice_nav := practice.get_node("Navigation")
	practice_nav._pause()
	var practice_back: Array[Node] = practice_nav.options.find_children("*", "Button", true, false).filter(
		func(b: Button) -> bool: return b.text == "Back to practice briefing")
	if practice_back.size() != 1:
		_fail("Practice pause return missing")
		return
	practice_back[0].pressed.emit()
	await get_tree().scene_changed
	get_tree().current_scene.options.get_node("SkipPractice").pressed.emit()
	await get_tree().scene_changed
	returned = get_tree().current_scene
	if not returned.options.has_node("OptionalCorePractice") or not returned.options.get_node("OptionalCorePractice").has_focus() or _store.profile != practice_before:
		_fail("Practice did not return to Extras without bank")
		return
	print("R06 flat keyboard and mouse practice, visible emitter actual shield shot and Extras return passed")
	returned.options.get_node("TestLab").pressed.emit()
	await get_tree().scene_changed
	var lab_before: Dictionary = lab_store().profile.duplicate(true)
	var real_before: Dictionary = _store.profile.duplicate(true)
	if lab_store().save_profile(lab_before) != ERR_UNAUTHORIZED or FileAccess.file_exists(lab_store().save_path) or Session.from_title(lab_store(),Session.CHAIN[0],true) != null or not lab_store().profile.get("normal_campaign_unlocks",{}).is_empty():
		_fail("Lab save or entitlement guard unavailable")
		return
	var lab_menu := get_tree().current_scene
	if lab_menu.page.is_ancestor_of(lab_menu.launch) or not lab_menu.launch.has_theme_stylebox_override("normal"):
		_fail("R45 Lab actions must remain outside the scrolling form")
		return
	for index in range(load("res://rc/test_lab.gd").DISPLAY_MODES.size()):
		if lab_menu.mode.get_item_text(index) != load("res://rc/test_lab.gd").DISPLAY_MODES[index] or lab_menu.mode.get_item_metadata(index) != load("res://rc/test_lab.gd").DISPLAY_MODES[index]:
			_fail("R45 Lab mode display or dispatch metadata drift")
			return
	var viewport_rect := get_viewport().get_visible_rect()
	if not viewport_rect.grow(1.0).encloses(lab_menu.launch.get_global_rect()):
		_fail("R45 Lab action is clipped outside viewport")
		return
	print("R45 primary action, fixed Lab footer and four mode IDs passed")
	print("R45 actual menu horizontal layout and fixed footer bounds passed")
	var tested := 0
	for mode_index in range(4):
		for route_index in range(6):
			var menu := get_tree().current_scene
			menu.mode.select(mode_index);menu.mode.item_selected.emit(mode_index)
			menu.sector.select(route_index);menu.sector.item_selected.emit(route_index)
			var rank := 30 if mode_index in [1,3] else 20
			menu.rank.value=rank
			menu.boss.button_pressed=false
			menu.launch.pressed.emit()
			if menu.status.text.begins_with("Unavailable"):
				_fail("Lab mount rejected %d/%d"%[mode_index,route_index]);return
			await get_tree().scene_changed
			var test_scene := get_tree().current_scene
			if not test_scene.is_private_lab() or test_scene.private_rc2_manifest().is_empty() or test_scene.sector_id != Session.CHAIN[route_index] or test_scene.run.primary_tier != rank or test_scene.run.primary_tier_cap != (30 if mode_index in [1,3] else 20) or (mode_index>=2 and test_scene.full_bullet_manifest().is_empty()) or (mode_index in [1,3] and test_scene.private_rc2_manifest().recipe!="r38_expert") or (mode_index==3 and test_scene.full_bullet_manifest().version!=2) or test_scene._waves.budget==null or not test_scene.private_strategy_manifest().get("ok",false) or test_scene._waves.budget._total_q!=test_scene.private_strategy_manifest().total_q or not test_scene._waves.validation_errors.is_empty():
				_fail("Actual Test Lab entry mismatch mode/route %d/%d" % [mode_index,route_index])
				return
			test_scene.set_physics_process(false);test_scene._ship.set_physics_process(false)
			for i in 12: test_scene._physics_process(1.0/60.0)
			if not _current_lab_compact_hud(test_scene):
				_fail("Current full Lab HUD differs in mode/route %d/%d"%[mode_index,route_index]);return
			if mode_index == 0 and Scope.default_requested() and not OS.get_environment("STARFALL_CORE_CAPTURES").is_empty() and DisplayServer.get_name()!="headless":
				# Capture real visible strategic actors, not an empty launch frame.
				# The isolated Lab is already paused and never receives player fire.
				for tick in 480:
					if test_scene._waves.live_enemies.any(func(enemy):return enemy.visibility>=1.0):break
					test_scene._physics_process(1.0/60.0)
				if not test_scene._waves.live_enemies.any(func(enemy):return enemy.visibility>=1.0):
					_fail("No visible actual strategy actor for capture: "+Session.CHAIN[route_index]);return
				await _capture_core_default("sector-%s"%Session.CHAIN[route_index])
				print("S20 actual visible sector capture ",Session.CHAIN[route_index])
			var receipt: String = test_scene.qualification_attempt().receipt
			test_scene.retry()
			test_scene.set_physics_process(false);test_scene._ship.set_physics_process(false)
			if test_scene.qualification_attempt().receipt == receipt or test_scene.run.primary_tier != rank or not test_scene.leave_normal_campaign():
				_fail("Lab fresh retry or return mismatch")
				return
			await get_tree().scene_changed
			tested += 1
			print("R37 full Lab entry ",mode_index,"/",route_index)
	for mode_index in range(4):
		for route_index in range(6):
			var menu := get_tree().current_scene
			menu.mode.select(mode_index);menu.mode.item_selected.emit(mode_index)
			menu.sector.select(route_index);menu.sector.item_selected.emit(route_index)
			menu.rank.value=30 if mode_index in [1,3] else 20;menu.boss.button_pressed=true
			menu.launch.pressed.emit()
			if menu.status.text.begins_with("Unavailable"):
				_fail("Lab mount rejected %d/%d"%[mode_index,route_index]);return
			await get_tree().scene_changed
			var test_scene:=get_tree().current_scene
			test_scene.set_physics_process(false);test_scene._ship.set_physics_process(false)
			for i in 180:
				test_scene._physics_process(1.0/60.0)
				if test_scene._terminal != null: break
			if test_scene._terminal != null:
				if not _current_lab_compact_hud(test_scene):
					_fail("Current boss-only HUD differs in mode/route %d/%d"%[mode_index,route_index]);return
				test_scene._show_damage_feedback()
				var salvage_parts: Dictionary = test_scene._terminal.salvage_names()
				if not salvage_parts.is_empty():
					var intact := 0
					for part in salvage_parts:
						intact += int(test_scene._terminal.hp[part] > 0)
					var status := test_scene.get_node("%SalvageStatus") as Label
					if status.text != "Salvage %d/%d intact" % [intact, salvage_parts.size()] or status.tooltip_text.is_empty():
						_fail("Compact boss salvage HUD lost actual part state")
						return
				if " specialization " in test_scene._loadout_label.text:
					_fail("Core combat HUD must use concise secondary path text")
					return
			if mode_index in [0,1] and test_scene._terminal!=null:
				await _capture_core_default("boss-%d-%s"%[mode_index,Session.CHAIN[route_index]])
			if not test_scene.is_private_lab() or test_scene._terminal==null or (mode_index in [0,2] and not test_scene._terminal.rc2_redesign) or not test_scene._waves.private_lab_terminal_only or not test_scene.leave_normal_campaign():
				_fail("Actual boss-only Lab entry missing %d/%d" % [mode_index,route_index])
				return
			await get_tree().scene_changed
	# Actual boss-only Warden, genuine primary fire and real terminal result.
	var menu := get_tree().current_scene
	menu.mode.select(0);menu.mode.item_selected.emit(0)
	menu.sector.select(0);menu.sector.item_selected.emit(0)
	menu.rank.value=20;menu.boss.button_pressed=true
	menu.launch.pressed.emit()
	await get_tree().scene_changed
	var boss_scene := get_tree().current_scene
	boss_scene.set_physics_process(false);boss_scene._ship.set_physics_process(false)
	if not boss_scene._waves.private_lab_terminal_only:
		_fail("Boss-only private mode not active")
		return
	var fire: StringName = boss_scene.control_action(&"primary_fire")
	Input.action_press(fire)
	var Warden:Script=load("res://combat/iron_warden.gd")
	for i in 2100:
		var goal:=360.0
		var terminal= boss_scene._terminal
		if terminal!=null:
			goal=terminal.target_center(0).x
			if terminal.beat in [Warden.Beat.PLASMA_WARNING,Warden.Beat.SWEEP] and terminal.hp[Warden.Part.PLASMA]>0:goal=640.0
			elif terminal.beat in [Warden.Beat.MISSILE_WARNING,Warden.Beat.VOLLEY] and absf(goal-terminal.missile_lane)<70:goal=clampf(terminal.missile_lane+110.0,72.0,648.0)
		Input.action_release(&"steer_left");Input.action_release(&"steer_right")
		if boss_scene._ship.position.x<goal-4:Input.action_press(&"steer_right")
		elif boss_scene._ship.position.x>goal+4:Input.action_press(&"steer_left")
		boss_scene._ship._physics_process(1.0/60.0)
		boss_scene._physics_process(1.0/60.0)
		if boss_scene._terminal != null and boss_scene._terminal.outcome == 2:
			boss_scene._terminal.confirm_salvage(boss_scene._terminal.survivors[0])
		if boss_scene._defeat_menu.visible: break
	Input.action_release(fire);Input.action_release(&"steer_left");Input.action_release(&"steer_right")
	if boss_scene._terminal==null or not boss_scene._terminal.core_destroyed() or not ("Test clear" in boss_scene.get_node("%ResultTitle").text) or boss_scene._victory_saved or boss_scene.get_node("%SaveRetry").visible or _store.profile != real_before or lab_store().profile != lab_before or not boss_scene.leave_normal_campaign():
		_fail("Actual Test Lab boss clear or nonbanking guard failed")
		return
	await get_tree().scene_changed
	menu = get_tree().current_scene
	menu.rank.value=1;menu.boss.button_pressed=false
	menu.launch.pressed.emit()
	await get_tree().scene_changed
	var fatal_scene := get_tree().current_scene
	fatal_scene.set_physics_process(false);fatal_scene._ship.set_physics_process(false)
	fatal_scene.run.advance(0.1)
	fatal_scene.run.queue_core_contact(State.ContactSource.BOLT,1,&"lab-fatal",&"Lab test contact")
	fatal_scene.run.settle_core_contacts()
	if fatal_scene.run.is_alive() or fatal_scene._victory_saved or _store.profile != real_before or lab_store().profile != lab_before or not fatal_scene.leave_normal_campaign():
		_fail("Lab fatal boundary mutated progress")
		return
	await get_tree().scene_changed
	returned=get_tree().current_scene
	if tested!=24:
		_fail("Four-mode full Lab matrix incomplete");return
	# All 13 historical route selections are a subset of the 24 current ones.
	print("R07 boss-only actual 13 terminal entries and fatal no bank passed")
	print("R07 Test Lab actual 13 routes, fresh retry, boss clear and zero bank passed")
	print("R32 actual integrated private entry and thirteen expanded Lab routes passed")
	print("R46c actual 24 boss routes compact salvage and secondary readout passed")
	print("R37 actual four modes 24 full routes and 24 bosses zero bank passed")
	print("R38 actual final paced Expert and Expert Bullet Lab source verified")
	print("S19a actual strategic default and 24 current Lab sources, 24 bosses zero bank passed")
	returned.queue_free()
	await get_tree().process_frame
	get_tree().quit(0)

func _fail(reason: String) -> void:
	printerr(reason)
	get_tree().quit(1)

func _exit_tree() -> void:
	if is_instance_valid(_lab): _lab.free()
	if is_instance_valid(_store):
		_store.free()
