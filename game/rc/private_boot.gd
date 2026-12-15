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
	title._settings("Controls")
	if title.options.find_child("BindingActiveShield", true, false) != null or not InputMap.action_get_events(&"secondary_fire").any(func(event): return event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT):
		_fail("Incorrect private controls")
		return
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
