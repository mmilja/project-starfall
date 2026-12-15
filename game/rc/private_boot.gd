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
	if title == null or not title.options.has_node("StartNormalRouteQualification"):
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
	title.options.get_node("Settings").pressed.emit()
	title._settings("Controls")
	if title.options.find_child("BindingActiveShield", true, false) != null or not InputMap.action_get_events(&"secondary_fire").any(func(event): return event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT):
		_fail("Incorrect private controls")
		return
	title._menu()
	await get_tree().process_frame
	title.options.get_node("StartNormalRouteQualification").pressed.emit()
	await get_tree().scene_changed
	var brief := get_tree().current_scene
	if brief == null or brief._normal_campaign == null or not brief._normal_campaign.is_live_qualification() or not brief._normal_campaign._hardening_pacing:
		_fail("Incorrect private briefing")
		return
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
	if returned == null or not returned.options.has_node("StartNormalRouteQualification"):
		_fail("Did not return to private title")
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
