extends CanvasLayer

const UIScale := preload("res://ui/ui_scale.gd")
const Preview := preload("res://ui/rail_visual_preview.gd")

@export var selector := false
@export var trial_selector := false
@onready var context := get_node("/root/LaunchContext")
@export var combat := false
@export var internal_cohesive_briefing := false
var _cohesive_loaner := "pulse_cannon"
var _cohesive_probe_store: Node
const COHESIVE_BRIEFING := "res://ui/c24_cohesive_briefing.tscn"
const COHESIVE_SORTIE := "res://combat/c24_cohesive_fixture.tscn"
@export var internal_practice_briefing := false
var panel := ColorRect.new()
var options := VBoxContainer.new()
var message := Label.new()
var capture := ""
var settings_open := false
var settings_page := "Display"
var opener: Button
var _menu_scroll: ScrollContainer
var _menu_center: CenterContainer
var _scale_percent := 100
@onready var display := get_node("/root/DisplayRuntime")
var display_draft: Dictionary = {}
var display_sizes: OptionButton
var display_countdown: Label
var display_effective: Label


const CoreCampaign := preload("res://profile/campaign_route_contract.gd")
const NormalCampaign := preload("res://profile/normal_campaign_session.gd")
const CoreFit := preload("res://profile/core_fit_contract.gd")
var _normal_title_store: Node
const RCConsole := preload("res://rc/console_theme.gd")
var _private_page := "title"
var _private_focus := "Campaign"
var _normal_campaign: NormalCampaign
var _core_campaign_store: Node
var _core_campaign_route := ""
var _core_campaign_target := ""
var _fit_draft := {}
var _fit_source := -1
var _fit_secondary_path: OptionButton
var _fit_utility_path: OptionButton
var _fit_status: Label
var _fit_launch: Button
var _private_fit_preview: Control
var _private_preview_tier := 3
var _private_fit_detail: Label
var _private_fit_compare: Label
var _compare_open := false
const RCFitPreview := preload("res://rc/fit_preview.gd")


## Explicit off-tree fixture injection; no title navigation enables this.
func configure_core_campaign_probe(store: Node, route: String, session: NormalCampaign = null) -> void:
	if not is_inside_tree() and selector and NormalCampaign.isolated(store) and route in CoreCampaign.CHAIN and (session == null or session.can_brief(store, route)):
		_core_campaign_store = store
		_core_campaign_route = route
		_normal_campaign = session


func configure_normal_campaign_title(store: Node) -> void:
	if not is_inside_tree() and not selector and not trial_selector and not combat and NormalCampaign.isolated(store):
		_normal_title_store = store
		if bool(store.get_meta("starfall_private_rc", false)) and store.has_meta("rc2_return_page"):
			_private_page = String(store.get_meta("rc2_return_page"))
			_private_focus = String(store.get_meta("rc2_return_focus", ""))
			store.remove_meta("rc2_return_page")
			store.remove_meta("rc2_return_focus")


func _normal_title(focus_settings := false) -> void:
	_clear()
	var store := _normal_title_store
	if bool(store.get_meta("starfall_private_rc", false)):
		if focus_settings:
			_private_page = "title"
			_private_focus = "Settings"
		_private_rc_title(store)
		return
	_heading("Normal campaign · internal qualification")
	var start := _button("Start Normal campaign", func():
		var session := NormalCampaign.from_title(store, NormalCampaign.CHAIN[0], true)
		if session != null:
			CoreCampaign.open_briefing(get_tree(), store, NormalCampaign.CHAIN[0], session))
	_button("Start Normal route qualification", func():
		var session := NormalCampaign.from_title(store, CoreFit.ROUTE, true, false, true,"",false,{},bool(store.get_meta("starfall_hardened_pacing",false)))
		if session != null:
			CoreCampaign.open_briefing(get_tree(), store, CoreFit.ROUTE, session))
	for candidate: String in [CoreFit.ROUTE, CoreFit.COLONY, CoreFit.CRIMSON, CoreFit.HIVE, CoreFit.HORIZON, CoreFit.ARMADA]:
		var route := candidate
		var named := _button("Standalone " + store.catalog.sectors[route].display_name + " route qualification", func():
			var session := NormalCampaign.from_title(store, route, false, false, true,"",false,{},bool(store.get_meta("starfall_hardened_pacing",false)))
			if session != null: CoreCampaign.open_briefing(get_tree(), store, route, session))
		named.disabled = not NormalCampaign.unlocked(store, route)
	_button("Optional Core practice", func():
		if NormalCampaign.isolated(store):
			context.set_meta(&"c25r_practice_return_store", store)
			_go("res://ui/c14_practice_briefing.tscn"))
	_button("Orbital equipment qualification", func():
		var session := NormalCampaign.from_title(store, CoreFit.ROUTE, false, true)
		if session != null:
			CoreCampaign.open_briefing(get_tree(), store, CoreFit.ROUTE, session))
	for route: String in NormalCampaign.CHAIN:
		var entry: Dictionary = store.catalog.sectors[route]
		var standalone := _button("Standalone " + entry.display_name, func():
			var session := NormalCampaign.from_title(store, route, false)
			if session != null:
				CoreCampaign.open_briefing(get_tree(), store, route, session))
		standalone.disabled = not NormalCampaign.unlocked(store, route)
	_button("Back to public title", _go.bind(context.TITLE))
	get_node("/root/Access").require_fresh_confirm()
	start.grab_focus()


func _is_private_title() -> bool:
	return _normal_title_store != null and bool(_normal_title_store.get_meta("starfall_private_rc", false))


func _is_private_fit() -> bool:
	return selector and _core_campaign_store != null and _normal_campaign != null and _normal_campaign.is_live_qualification() and bool(_core_campaign_store.get_meta("starfall_private_rc", false))


func _private_open(page: String, focus := "") -> void:
	_private_page = page
	_private_focus = focus
	_normal_title()


func _private_text(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", roundi(size * _scale_percent / 100.0))
	label.add_theme_color_override("font_color", color)
	options.add_child(label)
	return label


func _private_action(label: String, detail: String, callback: Callable, name_override := "") -> Button:
	var button := _button(label, callback)
	button.custom_minimum_size.y = roundi(48 * _scale_percent / 100.0)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	if not name_override.is_empty(): button.name = name_override
	if not detail.is_empty(): _private_text(detail, 16, RCConsole.MUTED)
	return button


func _private_rc_title(store: Node) -> void:
	var first: Button
	if _private_page == "campaign":
		_private_text("CAMPAIGN", 32, RCConsole.CYAN)
		_private_text("Normal · Flight route", 20, RCConsole.TEXT)
		first = _private_action("Start Normal campaign", "Start at Orbital Defense. Clear sectors in order to unlock the next.", func():
			var session := NormalCampaign.from_title(store, CoreFit.ROUTE, true, false, true, "", false, {}, true)
			if session != null:
				store.set_meta("rc2_return_page", "campaign")
				store.set_meta("rc2_return_focus", "StartNormalRouteQualification")
				CoreCampaign.open_briefing(get_tree(), store, CoreFit.ROUTE, session), "StartNormalRouteQualification")
		_private_text("Sector replay", 22, RCConsole.TEXT)
		_private_text("Replay unlocked sectors; a standalone run cannot unlock a new sector.", 16, RCConsole.MUTED)
		var index := 0
		for candidate: String in NormalCampaign.CHAIN:
			var route := candidate
			index += 1
			var available := NormalCampaign.unlocked(store, route)
			var cleared: bool = int(store.profile.get(NormalCampaign.PROGRESS_KEY, {}).get("cleared_prefix", 0)) >= index
			var status := "Cleared · Replay" if cleared else ("Unlocked · Replay" if available else "Locked")
			var button := _private_action("%02d  %s  ·  %s" % [index, store.catalog.sectors[route].display_name, status], "", func():
				var session := NormalCampaign.from_title(store, route, false, false, true, "", false, {}, true)
				if session != null:
					store.set_meta("rc2_return_page", "campaign")
					store.set_meta("rc2_return_focus", "Replay" + route.to_pascal_case())
					CoreCampaign.open_briefing(get_tree(), store, route, session), "Replay" + route.to_pascal_case())
			button.disabled = not available
		var mode_records := preload("res://profile/core_mode_records.gd")
		var qualified: bool = mode_records.private_live_candidate_completed(store)
		_private_text("Expert and Bullet Hell", 22, RCConsole.TEXT)
		_private_text("Unlocked by your complete Normal campaign." if qualified else "Locked until a full Normal campaign clear.", 16, RCConsole.MUTED)
		var expert:=_private_action("Start Expert campaign", "Six expanded sectors, higher temporary ranks and new bosses.", func():
			preload("res://profile/expert_journey.gd").open_saved_campaign(self,store,options.get_node("ExpertCampaign")), "ExpertCampaign")
		expert.disabled=not qualified
		var full:=preload("res://rc/private_scope.gd").integrated_store(store)
		var full_records:=preload("res://profile/full_bullet_records.gd")
		var bullet:=_private_action("Start Bullet Hell", "Six Normal-length sectors with denser concurrent threats." if full else "Separate high-pressure Final Armada candidate.", func():
			if full:preload("res://profile/full_bullet_journey.gd").open_saved_campaign(self,store,"bullet_campaign",options.get_node("BulletHellCampaign"))
			else:preload("res://profile/bullet_hell_journey.gd").open_saved_campaign(self,store,options.get_node("BulletHellCampaign")), "BulletHellCampaign")
		bullet.disabled=not qualified
		if full:
			var eb_ready:bool=not full_records.parent_witness(store,"expert_bullet_campaign").is_empty()
			var expert_bullet:=_private_action("Start Expert Bullet Hell", "Expert-length sectors and bosses; unlock after a full Expert clear.", func():
				preload("res://profile/full_bullet_journey.gd").open_saved_campaign(self,store,"expert_bullet_campaign",options.get_node("ExpertBulletHellCampaign")), "ExpertBulletHellCampaign")
			expert_bullet.disabled=not eb_ready
			for mode_id in full_records.MODES:
				var replay_mode:String=mode_id
				if not full_records.unlocked(store,replay_mode,NormalCampaign.CHAIN[0]):continue
				var mode_label:="Expert Bullet Hell" if replay_mode=="expert_bullet_campaign" else "Bullet Hell"
				_private_text(mode_label+" replay",20,RCConsole.TEXT)
				for route_id: String in NormalCampaign.CHAIN:
					var replay_route:=route_id
					var name: String = replay_mode.to_pascal_case()+"Replay"+replay_route.to_pascal_case()
					_private_action("Replay "+mode_label+" "+store.catalog.sectors[replay_route].display_name,"",func():
						preload("res://profile/full_bullet_journey.gd").open_saved_replay(self,store,replay_mode,replay_route,options.get_node(name)),name)
		var expert_records:=preload("res://profile/expert_campaign_records.gd")
		if qualified and expert_records.unlocked(store,NormalCampaign.CHAIN[0]):
			_private_text("Expert replay", 20, RCConsole.TEXT)
			for route_id: String in NormalCampaign.CHAIN:
				var replay_route:=route_id
				var label: String = "ExpertReplay" + replay_route.to_pascal_case()
				_private_action("Replay Expert " + store.catalog.sectors[replay_route].display_name, "", func():
					preload("res://profile/expert_journey.gd").open_saved_replay(self,store,replay_route,options.get_node(label)), label)
		_private_action("Back", "", _private_open.bind("title", "Campaign"), "Back")
	elif _private_page == "extras":
		_private_text("EXTRAS", 32, RCConsole.CYAN)
		first = _private_action("Learn to Fly", "Practise steering, firing, passive shields and tier recovery. No campaign progress changes.", func():
			context.set_meta(&"c25r_practice_return_store", store)
			store.set_meta("rc2_return_page", "extras")
			store.set_meta("rc2_return_focus", "OptionalCorePractice")
			_go("res://ui/c14_practice_briefing.tscn"), "OptionalCorePractice")
		_private_action("Test Lab", "Try any sector or boss in all four modes with temporary equipment. No unlocks.", func():
			get_node("/root/PrivateCoreBoot").open_test_lab(), "TestLab")
		_private_action("Back", "", _private_open.bind("title", "Extras"), "Back")
	else:
		_private_text("STARFALL", 52, RCConsole.TEXT)
		_private_text("FLIGHT CONTROL  /  CORE", 19, RCConsole.CYAN)
		_private_text("Private playtest · Classic · " + String(ProjectSettings.get_setting("application/config/version", "Editor")), 16, RCConsole.MUTED)
		var space := Control.new()
		space.custom_minimum_size.y = roundi(28 * _scale_percent / 100.0)
		options.add_child(space)
		first = _private_action("Campaign", "Fly the six-sector campaign, unlock routes and fit your ship.", _private_open.bind("campaign"), "Campaign")
		first.add_theme_stylebox_override("normal", RCConsole.box(Color("1c5260"), RCConsole.CYAN, 2))
		_private_action("Settings", "Display, controls, accessibility and audio.", _settings, "Settings")
		_private_action("Extras", "Practise your flight skills away from campaign progress.", _private_open.bind("extras"), "Extras")
		_private_action("Exit", "", func(): get_tree().quit(), "ExitGame")
	get_node("/root/Access").require_fresh_confirm()
	var requested := options.get_node_or_null(_private_focus) as Button
	(requested if requested != null and not requested.disabled else first).grab_focus()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	display.preview_finished.connect(_display_finished)
	layer = 5
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.color = Color("131d29")
	if _is_private_title() or _is_private_fit(): RCConsole.backdrop(panel)
	_menu_center = CenterContainer.new()
	panel.add_child(_menu_center)
	_menu_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu_scroll = ScrollContainer.new()
	_menu_scroll.follow_focus = true
	_menu_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(_menu_scroll)
	_menu_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu_scroll.offset_left = 28
	_menu_scroll.offset_right = -28
	_menu_scroll.offset_top = 18
	_menu_scroll.offset_bottom = -18
	_menu_scroll.hide()
	_menu_center.add_child(options)
	options.custom_minimum_size.x = 420
	options.add_theme_constant_override("separation", 8)
	if combat:
		get_window().focus_exited.connect(_focus_lost)
		opener = Button.new()
		add_child(opener)
		opener.position = Vector2(572, 70)
		opener.text = "Pause"
		opener.focus_mode = Control.FOCUS_NONE
		opener.pressed.connect(_pause)
		apply_pause_scale()
		panel.hide()
	elif trial_selector:
		_trial_menu()
	elif selector:
		_sector_menu()
	else:
		_menu()


func apply_pause_scale() -> void:
	if not is_instance_valid(opener):
		return
	var percent: int = get_node("/root/LocalProfile").profile.settings.get("UI scale", 100)
	UIScale.apply(opener, percent)
	opener.position.x = get_viewport().get_visible_rect().size.x - maxf(148, 105 * percent / 100.0)
	opener.position.y = 70


func _physics_process(_delta: float) -> void:
	if is_instance_valid(display_countdown) and display.previewing:
		display_countdown.text = "Revert in %d seconds" % display.remaining_seconds()
	if is_instance_valid(display_effective) and settings_open and settings_page == "Display":
		display_effective.text = display.effective_label()
	if combat:
		opener.visible = not panel.visible and _can_pause()


func _can_pause() -> bool:
	var sortie := get_parent()
	return not sortie._defeat_menu.visible and (sortie._terminal == null or sortie._terminal.outcome == 0)


func _focus_lost() -> void:
	if not panel.visible and _can_pause():
		get_parent()._ship.clear_mouse_target()
		_pause()


func _pause() -> void:
	if not _can_pause():
		return
	get_parent()._ship.clear_mouse_target()
	get_tree().paused = true
	panel.show()
	opener.hide()
	_menu()


func _resume() -> void:
	get_parent()._ship.clear_mouse_target()
	panel.hide()
	get_tree().paused = false
	get_parent()._refresh_fire_mode()
	if get_parent().is_core_practice():
		get_parent().get_node("PracticeCoach").refresh_presentation()


func _go(path: String) -> void:
	get_tree().paused = false
	if _normal_campaign != null:
		_normal_campaign.abandon()
		CoreCampaign.open_normal_title(get_tree(), _core_campaign_store)
		return
	if combat and get_parent().has_method("leave_normal_campaign") and get_parent().leave_normal_campaign():
		return
	get_tree().change_scene_to_file(path)


func _clear() -> void:
	_scale_percent = get_node("/root/LocalProfile").profile.settings.get("UI scale", 100)
	var private := _is_private_title() or _is_private_fit() or preload("res://rc/private_scope.gd").valid()
	var scroll := _scale_percent > 100 or private
	var target: Control = _menu_scroll if scroll else _menu_center
	_menu_scroll.visible = scroll
	_menu_center.visible = not scroll
	if options.get_parent() != target:
		options.reparent(target)
	options.size_flags_horizontal = Control.SIZE_EXPAND_FILL if scroll else Control.SIZE_SHRINK_CENTER
	options.custom_minimum_size.x = 0 if scroll else 420
	UIScale.apply(options, _scale_percent)
	if private:
		RCConsole.apply(options, _scale_percent)
		options.add_theme_constant_override("separation", 12)
	capture = ""
	display_countdown = null
	display_effective = null
	for child in options.get_children():
		options.remove_child(child)
		if child != message:
			child.queue_free()
	message.text = ""


func _button(label: String, callback: Callable, parent: Control = null) -> Button:
	var item := Button.new()
	item.name = label.to_pascal_case().validate_node_name()
	item.text = label
	(options if parent == null else parent).add_child(item)
	if _scale_percent > 100:
		UIScale.wrap_text(item, 570)
	item.pressed.connect(callback)
	return item


func _heading(label: String) -> void:
	var heading := Label.new()
	heading.text = label
	heading.add_theme_font_size_override("font_size", roundi(32 * _scale_percent / 100.0))
	options.add_child(heading)


func _sector_menu() -> void:
	if _core_campaign_store != null:
		_core_campaign_briefing()
		return
	_clear()
	_heading("Sector select")
	var store := get_node("/root/LocalProfile")
	var entry: Dictionary = store.catalog.sectors[context.sector_id]
	var remix: bool = store.catalog.is_remix(entry.id)
	var source: String = entry.prerequisites[0] if remix else entry.id
	var records: Dictionary = store.profile.remix_records if remix else store.profile.sector_records
	var available: bool = context.available(entry.id)
	_heading(entry.display_name)
	var briefing := Label.new()
	briefing.name = "Briefing"
	briefing.text = "%s\n%s  ·  %s\nPersonal best   %s" % [entry.briefing,
			"Available" if available else "Locked",
			"Completed" if records.has(entry.id) else "Incomplete",
			str(store.route_best(entry.id, context.field_for(entry.id))) if store.route_best(entry.id, context.field_for(entry.id)) >= 0 else "—"]
	if entry.id == store.catalog.DEAD_COLONY.id and "engine_accelerator" in store.profile.owned_modules:
		var gear: Dictionary = store.resolved_equipment(store.profile)
		var state := "fitted" if gear.utility == "engine_accelerator" else "available in Hangar"
		briefing.text += "\nEngine Accelerator (%s, optional utility):\n%s\nSteer into the gap to avoid the rail." % [state, store.Modules.ACCELERATOR_EFFECT]
	if entry.id == store.catalog.DEAD_COLONY.id:
		briefing.text += "\nOptional Derelict Belt: " + ("available" if context.available(store.catalog.BELT.id) else "bank a Dead Colony victory to open.")
	if entry.id == store.catalog.BELT.id:
		briefing.text += "\nAnchor Shot • " + ("Owned" if "anchor_shot" in store.profile.owned_modules else "Preserve and confirm the winch") + "\nBelt Salvager livery • " + ("Owned" if store.has_livery(store.profile, store.BELT_LIVERY) else "First banked clear")
	# Preserve the existing L03 original Dead Colony optional Accelerator line.
	var access := get_node("/root/Access")
	briefing.text += "\nFire: %s · Secondary: %s\nShield: %s" % [
		access.binding_label(&"primary_fire") + (" (Toggle)" if store.profile.settings.get("Primary fire mode", "Hold") == "Toggle" else ""), access.binding_label(&"secondary_fire"), access.binding_label(&"active_shield")]
	briefing.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	options.add_child(briefing)
	briefing.text += "\nPlayfield: " + context.field_for(entry.id)
	if context.WideLayouts.available(entry.id):
		_button("Switch to " + ("Classic" if context.field_for(entry.id) == "Wide" else "Wide"), func():
			context.choose_field(entry.id, "Classic" if context.field_for(entry.id) == "Wide" else "Wide")
			_sector_menu())
	else:
		briefing.text += " (Wide not verified for this route)"
	for route: Dictionary in [store.catalog.CRIMSON_REMIX, store.catalog.HIVE_REMIX, store.catalog.DEAD_COLONY_REMIX, store.catalog.HORIZON_REMIX, store.catalog.ORBITAL_REMIX, store.catalog.ARMADA_REMIX]:
		if source == route.prerequisites[0]:
			var quick_charge_pair: bool = route.id in [store.catalog.CRIMSON_REMIX.id, store.catalog.HIVE_REMIX.id]
			if not quick_charge_pair and not context.available(route.id):
				briefing.text += "\nRemix opens with a banked original clear."
				continue
			var other: String = source if remix else route.id
			_button("Choose Original" if remix else "Choose Remix", _select_sector.bind(other))
			if remix:
				var reward: String = route.carrier
				briefing.text += "\n%s • %s" % [
						reward.capitalize(), "Owned" if reward in store.profile.owned_modules else "Carrier recovery"]
				if quick_charge_pair:
					briefing.text += "   |   Quick-Charge Cell • %s" % ("Owned" if "quick_charge_cell" in store.profile.owned_modules else "Clear both remixes")
			else:
				briefing.text += "\nRemix opens with a banked original clear."
	for id: String in store.catalog.sectors:
		if id != source and not store.catalog.is_remix(id) and not store.catalog.sectors[id].get("internal_only", false) and (id != store.catalog.BELT.id or context.available(id)):
			_button(store.catalog.sectors[id].display_name, _select_sector.bind(id))
	if not available:
		briefing.text += "\nClear %s to unlock." % store.catalog.sectors[entry.prerequisites[0]].display_name
	var launch := _button("Launch sortie", context.launch.bind(entry.id))
	launch.disabled = not available
	if available and remix:
		var rule: Dictionary = preload("res://combat/objective_rules.gd").BY_ROUTE[entry.id]
		briefing.text += "\n%s • %s\n%s" % [rule.label,
				"Completed" if rule.id in store.profile.completed_objectives else "Incomplete", rule.goal]
		_button("Launch with " + str(rule.label), func():
			if context.select_objective(entry.id, rule.id):
				context.launch(entry.id))
	var hangar := _button("Hangar", context.open_hangar.bind(context.SELECTOR))
	_button("Back to title", _go.bind(context.TITLE))
	# Append the new route without changing the existing Launch → Hangar keyboard path.
	_button("Loadout Trials", _go.bind(context.TRIAL_SELECTOR))
	get_node("/root/Access").require_fresh_confirm()
	(launch if available else hangar).grab_focus()


func _core_campaign_briefing() -> void:
	if _normal_campaign != null and (_normal_campaign.is_fit_qualification() or _normal_campaign.is_live_qualification()):
		if _normal_campaign.is_live_qualification() and not _normal_campaign.live_route_supported(_core_campaign_route):
			_clear()
			_heading(_core_campaign_store.catalog.sectors[_core_campaign_route].display_name + " · live qualification pending")
			message.text = "The previous actual candidate clear has been banked. This next route's live director and entry profile must be qualified before launch. No mixed authored-terminal workaround."
			message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			options.add_child(message)
			_button("Back to title", _go.bind(context.TITLE)).grab_focus()
		else:
			_normal_fit_briefing()
		return
	_clear()
	var store := _core_campaign_store
	var route := _core_campaign_route
	var entry: Dictionary = store.catalog.sectors[route]
	var available := CoreCampaign.available(store, route) if _normal_campaign == null else _normal_campaign.can_brief(store, route)
	_heading(entry.display_name + " · Core campaign fixture")
	message.text = entry.briefing + "\n" + ("Available" if available else "Locked")
	if _normal_campaign != null:
		message.text += "\n" + ("Normal campaign · contiguous origin" if _normal_campaign.origin().kind == "campaign" else "Standalone · cannot unlock new sectors")
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	options.add_child(message)
	if route == "dead_colony" and "engine_accelerator" in store.profile.owned_modules:
		message.text += "\nOptional Engine Accelerator: more steering speed, still use the rail gap."
	if _normal_campaign == null and route == "dead_colony" and CoreCampaign.available(store, store.catalog.BELT.id):
		message.text += "\nDerelict Belt available in Legacy; no clear required here."
	for id in store.catalog.sectors:
		if _normal_campaign == null and store.catalog.is_remix(id) and store.catalog.sectors[id].prerequisites == [route] and CoreCampaign.available(store, id):
			message.text += "\nOriginal clear enables the optional Legacy Remix in this comparison."
	var targets := CoreCampaign.opportunities(entry)
	var choices := OptionButton.new()
	choices.name = "RecoveryTarget"
	choices.add_item("No recovery target")
	choices.set_item_metadata(0, "")
	for id: String in targets:
		if id not in store.profile.owned_modules:
			choices.add_item(id.capitalize() + CoreCampaign.role_note(id))
			choices.set_item_metadata(choices.item_count - 1, id)
	options.add_child(choices)
	var detail := Label.new()
	detail.name = "RecoveryCondition"
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	options.add_child(detail)
	choices.item_selected.connect(func(index: int):
		_core_campaign_target = choices.get_item_metadata(index)
		detail.text = targets.get(_core_campaign_target, {}).get("condition", "") + "\nOptional; not a guaranteed recovery."
	)
	var launch := _button("Launch Core fixture", func():
		if _normal_campaign != null and not _normal_campaign.can_brief(store, route):
			return
		if _normal_campaign == null and not CoreCampaign.available(store, route):
			return
		var fixture := (load(CoreCampaign.BASE_SORTIE) as PackedScene).instantiate()
		fixture.sector_id = route
		fixture.encounter = entry.encounter
		fixture.internal_route_label = entry.display_name + " · Core campaign fixture"
		if not fixture.configure_core_campaign_sortie(store, _core_campaign_target, targets, _normal_campaign):
			fixture.free()
			return
		get_tree().change_scene_to_node(fixture))
	launch.disabled = not available
	var back := _button("Back to title", _go.bind(context.TITLE))
	get_node("/root/Access").require_fresh_confirm()
	(launch if available else back).grab_focus()


func _normal_fit_briefing() -> void:
	if _is_private_fit():
		_private_fit_briefing()
		return
	_clear()
	var store := _core_campaign_store
	var live_route := _normal_campaign.is_live_qualification()
	_heading(store.catalog.sectors[_core_campaign_route].display_name + " · live Normal route candidate" if live_route else "Orbital · selected Core fitting qualification")
	message.text = "Use owned equipment or a saved preset. Select each path explicitly. Only this named authored proof library is admitted; no public mode or automatic fit substitution."
	if live_route:
		if _core_campaign_route == CoreFit.ROUTE:
			message.text += "\nSeeded Wraith approach, fixed Relay Formation and Center Flanks gates, actual adaptive recovery. Entry/finish candidate T3/T8, not final balance."
		else:
			message.text += "\nSeeded Salvage, Loading and Furnace composition; fixed Broken Conveyor and Relay Gantry gates. Derived entry/finish candidate T6/T8 and paired pacing candidate; not final balance."
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	options.add_child(message)
	var carried := _normal_campaign.carried_fit_draft()
	if _fit_draft.is_empty():
		if not carried.is_empty():
			_fit_source = -2
			_fit_draft = carried.duplicate(true)
		else:
			_fit_draft = CoreFit.current_draft(store)
	var source := OptionButton.new()
	source.name = "FitSource"
	source.add_item("Current equipped gear")
	source.set_item_metadata(0, -1)
	if not carried.is_empty():
		source.add_item("Previous selected owned fit")
		source.set_item_metadata(1, -2)
		if _fit_source == -2: source.select(1)
	for index in store.profile.preset_slots.size():
		var preset: Variant = store.profile.preset_slots[index]
		if preset == null: continue
		source.add_item("Preset: " + preset.name)
		source.set_item_metadata(source.item_count - 1, index)
		if index == _fit_source: source.select(source.item_count - 1)
	options.add_child(source)
	source.item_selected.connect(func(index: int):
		_fit_source = source.get_item_metadata(index)
		_fit_draft = _normal_campaign.carried_fit_draft() if _fit_source == -2 else (CoreFit.current_draft(store) if _fit_source == -1 else CoreFit.preset_draft(store, _fit_source))
		_normal_fit_briefing.call_deferred())
	for key: String in ["primary", "secondary", "utility"]:
		var slot := key
		_heading(slot.capitalize())
		var picker := OptionButton.new()
		picker.name = "Fit" + slot.capitalize()
		for id in CoreFit.Modules.SLOT_MODULES[slot]:
			if id not in store.profile.owned_modules: continue
			picker.add_item(String(id).capitalize())
			picker.set_item_metadata(picker.item_count - 1, id)
			if id == _fit_draft.gear[slot]: picker.select(picker.item_count - 1)
		var current: String = _fit_draft.gear[slot]
		if current not in CoreFit.Modules.SLOT_MODULES[slot] or current not in store.profile.owned_modules:
			picker.add_item(current.capitalize() + " (unavailable)")
			picker.set_item_metadata(picker.item_count - 1, current)
			picker.select(picker.item_count - 1)
		options.add_child(picker)
		picker.item_selected.connect(func(index: int):
			_fit_draft.gear[slot] = picker.get_item_metadata(index)
			_refresh_fit())
	_heading("Secondary path")
	_fit_secondary_path = OptionButton.new()
	_fit_secondary_path.name = "FitSecondaryPath"
	options.add_child(_fit_secondary_path)
	_heading("Utility path")
	_fit_utility_path = OptionButton.new()
	_fit_utility_path.name = "FitUtilityPath"
	options.add_child(_fit_utility_path)
	for path in CoreFit.PATHS:
		for picker in [_fit_secondary_path, _fit_utility_path]:
			picker.add_item(path)
			picker.set_item_metadata(picker.item_count - 1, path)
	_fit_secondary_path.select(CoreFit.PATHS.find(_fit_draft.secondary_path))
	_fit_utility_path.select(CoreFit.PATHS.find(_fit_draft.utility_path))
	_fit_secondary_path.item_selected.connect(func(index: int):
		_fit_draft.secondary_path = _fit_secondary_path.get_item_metadata(index)
		_refresh_fit())
	_fit_utility_path.item_selected.connect(func(index: int):
		_fit_draft.utility_path = _fit_utility_path.get_item_metadata(index)
		_refresh_fit())
	_fit_status = Label.new()
	_fit_status.name = "FitStatus"
	_fit_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	options.add_child(_fit_status)
	_fit_launch = _button("Launch live route" if live_route else "Launch selected fit", func():
		if not _normal_campaign.can_brief(store, _core_campaign_route): return
		var selected := CoreFit.inspect(store, _core_campaign_route, _fit_draft, live_route)
		if not selected.ok:
			_refresh_fit()
			return
		var packed := CoreFit.scene_for(selected.fit)
		if packed == null: return
		var fixture := packed.instantiate()
		fixture.sector_id = _core_campaign_route
		fixture.encounter = store.catalog.sectors[_core_campaign_route].encounter
		fixture.internal_route_label = store.catalog.sectors[_core_campaign_route].display_name + " · live Normal route candidate" if live_route else "Orbital · selected Core fitting qualification"
		if not fixture.configure_core_campaign_sortie(store, "", {}, _normal_campaign, selected.fit):
			fixture.free()
			return
		get_tree().change_scene_to_node(fixture))
	_button("Back to title", _go.bind(context.TITLE))
	_refresh_fit()
	get_node("/root/Access").require_fresh_confirm()
	source.grab_focus()


func _private_fit_heading(parent: Control, text: String) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", roundi(20 * _scale_percent / 100.0))
	label.add_theme_color_override("font_color", RCConsole.CYAN)
	parent.add_child(label)


func _private_fit_briefing() -> void:
	_clear()
	settings_open = false
	var store := _core_campaign_store
	_private_text(store.catalog.sectors[_core_campaign_route].display_name, 32, RCConsole.TEXT)
	_private_text("NORMAL  /  SHIP FITTING  /  CLASSIC", 17, RCConsole.CYAN)
	_private_text(store.catalog.sectors[_core_campaign_route].briefing, 16, RCConsole.MUTED)
	if _normal_campaign.origin().kind == "standalone":
		_private_text("Standalone replay · no new sector unlocks", 16, RCConsole.AMBER)
	var carried := _normal_campaign.carried_fit_draft()
	if _fit_draft.is_empty():
		if not carried.is_empty():
			_fit_source = -2
			_fit_draft = carried.duplicate(true)
		else: _fit_draft = CoreFit.current_draft(store)
	var arrangement: BoxContainer = HBoxContainer.new() if _scale_percent == 100 else VBoxContainer.new()
	arrangement.add_theme_constant_override("separation", 14)
	options.add_child(arrangement)
	var visual := VBoxContainer.new()
	visual.custom_minimum_size.x = 240 if _scale_percent == 100 else 0
	visual.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arrangement.add_child(visual)
	_private_fit_heading(visual, "Fitted ship")
	_private_fit_preview = RCFitPreview.new()
	_private_fit_preview.name = "FitPreview"
	visual.add_child(_private_fit_preview)
	var preview_rank := SpinBox.new()
	preview_rank.name="PreviewWeaponTier"
	preview_rank.min_value=1
	preview_rank.max_value=15
	preview_rank.step=1
	preview_rank.value=_private_preview_tier
	visual.add_child(preview_rank)
	_display_label(visual,"Preview only · T11–15 Expert")
	var preview_feature:=_display_label(visual,"")
	_private_fit_preview.tier_preview_changed.connect(func(feature:String):preview_feature.text=feature)
	# Show the same installed rank art used by the live Core sortie.
	_private_fit_preview.set_preview_tier(_private_preview_tier)
	preview_rank.value_changed.connect(func(value:float):
		_private_preview_tier=int(value)
		_private_fit_preview.set_preview_tier(_private_preview_tier))
	_display_label(visual, "Representative firing pattern · dashed = delayed · not to scale")
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arrangement.add_child(rows)
	_private_fit_heading(rows, "Equipment")
	var source := OptionButton.new()
	source.name = "FitSource"
	source.fit_to_longest_item = false
	source.add_item("Current equipped gear")
	source.set_item_metadata(0,-1)
	if not carried.is_empty():
		source.add_item("Previous selected fit")
		source.set_item_metadata(1,-2)
		if _fit_source == -2: source.select(1)
	for index in store.profile.preset_slots.size():
		var preset: Variant = store.profile.preset_slots[index]
		if preset == null: continue
		source.add_item("Preset: " + preset.name)
		source.set_item_metadata(source.item_count - 1,index)
		if index == _fit_source: source.select(source.item_count - 1)
	rows.add_child(source)
	source.item_selected.connect(func(index: int):
		_fit_source = source.get_item_metadata(index)
		_fit_draft = _normal_campaign.carried_fit_draft() if _fit_source == -2 else (CoreFit.current_draft(store) if _fit_source == -1 else CoreFit.preset_draft(store, _fit_source))
		_private_fit_briefing.call_deferred())
	for key: String in ["primary", "secondary", "utility"]:
		var slot := key
		_private_fit_heading(rows, slot.capitalize())
		var picker := OptionButton.new()
		picker.name = "Fit" + slot.capitalize()
		picker.fit_to_longest_item = false
		for id in CoreFit.Modules.SLOT_MODULES[slot]:
			var owned: bool = id in store.profile.owned_modules
			picker.add_item(String(id).capitalize() + ("" if owned else " · locked"))
			picker.set_item_metadata(picker.item_count - 1,id)
			picker.set_item_disabled(picker.item_count - 1,not owned)
			if id == _fit_draft.gear[slot]: picker.select(picker.item_count - 1)
		if _fit_draft.gear[slot] not in CoreFit.Modules.SLOT_MODULES[slot]:
			picker.add_item("Unavailable saved module")
			picker.set_item_metadata(picker.item_count - 1, _fit_draft.gear[slot])
			picker.set_item_disabled(picker.item_count - 1,true)
			picker.select(picker.item_count - 1)
		rows.add_child(picker)
		picker.item_selected.connect(func(index: int):
			if picker.is_item_disabled(index): return
			_fit_draft.gear[slot] = picker.get_item_metadata(index)
			_refresh_fit())
	_private_fit_heading(rows, "Secondary path")
	_fit_secondary_path = OptionButton.new()
	_fit_secondary_path.name = "FitSecondaryPath"
	_fit_secondary_path.fit_to_longest_item = false
	rows.add_child(_fit_secondary_path)
	_private_fit_heading(rows, "Utility path")
	_fit_utility_path = OptionButton.new()
	_fit_utility_path.name = "FitUtilityPath"
	_fit_utility_path.fit_to_longest_item = false
	rows.add_child(_fit_utility_path)
	for path in CoreFit.PATHS:
		for picker in [_fit_secondary_path,_fit_utility_path]:
			picker.add_item(path)
			picker.set_item_metadata(picker.item_count-1,path)
	_fit_secondary_path.select(CoreFit.PATHS.find(_fit_draft.secondary_path))
	_fit_utility_path.select(CoreFit.PATHS.find(_fit_draft.utility_path))
	_fit_secondary_path.item_selected.connect(func(index: int):
		_fit_draft.secondary_path = _fit_secondary_path.get_item_metadata(index)
		_refresh_fit())
	_fit_utility_path.item_selected.connect(func(index: int):
		_fit_draft.utility_path = _fit_utility_path.get_item_metadata(index)
		_refresh_fit())
	_private_fit_detail = _private_text("", 17, RCConsole.TEXT)
	_private_fit_detail.name = "FitDetails"
	_button("Compare equipped fit", func():
		_compare_open = not _compare_open
		_refresh_fit())
	_private_fit_compare = _private_text("", 16, RCConsole.MUTED)
	_private_fit_compare.name = "FitComparison"
	_fit_status = _private_text("", 17, RCConsole.AMBER)
	_fit_status.name = "FitStatus"
	_fit_launch = _private_action("Launch sortie", "", func():
		if not _normal_campaign.can_brief(store, _core_campaign_route): return
		var selected := CoreFit.inspect(store, _core_campaign_route, _fit_draft, true)
		if not selected.ok:
			_refresh_fit()
			return
		var packed := CoreFit.scene_for(selected.fit)
		if packed == null: return
		var fixture := packed.instantiate()
		fixture.sector_id = _core_campaign_route
		fixture.encounter = store.catalog.sectors[_core_campaign_route].encounter
		fixture.internal_route_label = store.catalog.sectors[_core_campaign_route].display_name
		if not fixture.configure_core_campaign_sortie(store, "", {}, _normal_campaign, selected.fit):
			fixture.free()
			return
		get_tree().change_scene_to_node(fixture), "LaunchLiveRoute")
	_button("Settings", _settings)
	_button("Back to Campaign", _go.bind(context.TITLE))
	_refresh_fit()
	get_node("/root/Access").require_fresh_confirm()
	source.grab_focus()


func _private_fit_details() -> void:
	if not is_instance_valid(_private_fit_preview) or not is_instance_valid(_private_fit_detail): return
	var gear: Dictionary = _fit_draft.gear
	_private_fit_preview.set_draft(_fit_draft)
	var module := CoreFit.Modules
	var lines: PackedStringArray = []
	for slot in ["primary", "secondary"]:
		var id: String = gear[slot]
		lines.append(id.capitalize() + ": " + module.EFFECTS.get(id, "Unavailable") + " " + module.TRADE_OFFS.get(id, ""))
	var utility: String = gear.utility
	var ul: Array = CoreFit.UTILITY_LABELS.get(utility, ["Unavailable", "Unavailable"])
	var path: String = _fit_draft.utility_path
	lines.append("Utility · " + utility.capitalize() + ": " + (("Faster steering; passive shield pickups only." if utility == "engine_accelerator" else "Baseline rig; passive shield pickups only.") if path == "Stock" else String(ul[0 if path == "A" else 1])))
	lines.append("Paths · Secondary " + _fit_draft.secondary_path + " / Utility " + path)
	_private_fit_detail.text = "\n".join(lines)
	_private_fit_compare.visible = _compare_open
	if _compare_open:
		var old: Dictionary = CoreFit.current_draft(_core_campaign_store)
		var changes: PackedStringArray = []
		for slot in ["primary", "secondary", "utility"]:
			changes.append(slot.capitalize() + ": " + String(old.gear[slot]).capitalize() + " → " + String(gear[slot]).capitalize())
		_private_fit_compare.text = "\n".join(changes)


func _refresh_fit() -> void:
	if not is_instance_valid(_fit_status) or not is_instance_valid(_fit_launch): return
	var secondary_labels: Array = CoreFit.SECONDARY_LABELS.get(_fit_draft.gear.secondary, ["Unavailable", "Unavailable"])
	var utility_labels: Array = CoreFit.UTILITY_LABELS.get(_fit_draft.gear.utility, ["Unavailable", "Unavailable"])
	for i in [1, 2]:
		_fit_secondary_path.set_item_text(i, CoreFit.PATHS[i] + " · " + secondary_labels[i - 1])
		_fit_utility_path.set_item_text(i, CoreFit.PATHS[i] + " · " + utility_labels[i - 1])
	var selected := CoreFit.inspect(_core_campaign_store, _core_campaign_route, _fit_draft, _normal_campaign.is_live_qualification())
	_fit_status.text = selected.reason + "\nAppearance: " + String(_fit_draft.style).capitalize()
	if _is_private_fit():
		_fit_status.text = "Ready to launch · " + String(_fit_draft.style).capitalize() if selected.ok else selected.reason
		_private_fit_details()
	_fit_launch.disabled = not selected.ok or not _normal_campaign.can_brief(_core_campaign_store, _core_campaign_route)


func _trial_menu() -> void:
	_clear()
	_heading("Loadout Trials")
	var store := get_node("/root/LocalProfile")
	var trials = context.Trials
	var id: String = context.trial_id
	var entry: Dictionary = trials.TRIALS[id]
	_heading(entry.name)
	var first_choice: Button
	for other in trials.PUBLIC_IDS:
		if other != id:
			var choice := _button(trials.TRIALS[other].name, func():
				context.trial_id = other
				_trial_menu())
			if first_choice == null:
				first_choice = choice
	var briefing := Label.new()
	briefing.name = "TrialBriefing"
	briefing.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var field: String = context.trial_field(id)
	var owned: Dictionary = store.resolved_equipment(store.profile)
	var loaner: Dictionary = entry.loaner
	var lines := PackedStringArray([entry.goal, "Playfield: " + field, "Loaner gear is temporary; the saved build never changes."])
	for category in [trials.LOANER, trials.OWNED]:
		var gear: Dictionary = loaner if category == trials.LOANER else owned
		var best: int = store.trial_best(id, field, category)
		lines.append("%s · Best %s" % [category, str(best) if best >= 0 else "—"])
		lines.append("%s / %s / %s" % [gear.primary.capitalize(), gear.secondary.capitalize(), gear.utility.capitalize()])
		if category == trials.LOANER:
			for slot in ["primary", "secondary", "utility"]:
				var module: String = gear[slot]
				if module != owned[slot]:
					lines.append("%s: %s %s" % [module.capitalize(), store.Modules.EFFECTS[module], store.Modules.TRADE_OFFS[module]])
	briefing.text = "\n".join(lines)
	briefing.custom_minimum_size.x = 0 if _scale_percent > 100 else 540
	options.add_child(briefing)
	_button("Switch to " + ("Wide" if field == "Classic" else "Classic"), func():
		context.choose_trial_field(id, "Wide" if field == "Classic" else "Classic")
		_trial_menu())
	var launch := _button("Launch loaner", context.launch_trial.bind(id, trials.LOANER, field))
	_button("Launch owned", context.launch_trial.bind(id, trials.OWNED, field))
	_button("Compare in Hangar", context.open_trial_hangar.bind(id))
	_button("Back to sector select", _go.bind(context.SELECTOR))
	_button("Back to title", _go.bind(context.TITLE))
	(first_choice if _scale_percent > 100 else launch).grab_focus()


func _select_sector(id: String) -> void:
	context.sector_id = id
	_sector_menu()


func _core_controls_active() -> bool:
	return combat and not get_parent().core_control_hint().is_empty()


func _controls_action(action: StringName) -> StringName:
	return get_parent().control_action(action) if _core_controls_active() else action


func configure_cohesive_probe(store: Node) -> void:
	if not is_inside_tree() and internal_cohesive_briefing and store != null and not store.is_inside_tree() and store.save_path.begins_with("user://c16-probe/"):
		_cohesive_probe_store = store


func _cohesive_briefing(focus_settings: bool) -> void:
	_heading("Dead Colony · Core qualification")
	_display_label(options, "Classic field. Shield pickups are passive. At Tier 1, an unshielded hit ends the sortie. Each retry draws the flanks and loot again; fixed gates stay.")
	_display_label(options, "Temporary primary loaners. No ownership changes. Rail Capacitor: defeat the marked carrier. Induction Coil: leave the Foundry coil intact and select it.")
	var choices := OptionButton.new()
	choices.name = "CorePrimaryLoaner"
	for id: String in (load("res://combat/sortie.gd") as GDScript).CORE_PILOT_PRIMARIES:
		choices.add_item(id.capitalize())
		choices.set_item_metadata(choices.item_count - 1, id)
		if id == _cohesive_loaner:
			choices.select(choices.item_count - 1)
	options.add_child(choices)
	choices.item_selected.connect(func(index: int): _cohesive_loaner = choices.get_item_metadata(index))
	var launch := _button("Launch Core pilot", func():
		var fixture := (load(COHESIVE_SORTIE) as PackedScene).instantiate()
		fixture.core_cohesive_loaner = _cohesive_loaner
		if _cohesive_probe_store != null:
			fixture.configure_core_record_probe(_cohesive_probe_store)
		get_node("/root/Access").require_fresh_confirm()
		get_tree().change_scene_to_node(fixture))
	_button("Optional flight practice", func():
		context.set_meta(&"c24_practice_return", true)
		_go("res://ui/c14_practice_briefing.tscn"))
	var settings := _button("Settings", _settings)
	_button("Back to title", _go.bind(context.TITLE))
	(settings if focus_settings else launch).grab_focus()


func _leave_practice() -> void:
	if context.has_meta(&"c25r_practice_return_store"):
		var store: Variant = context.get_meta(&"c25r_practice_return_store")
		context.remove_meta(&"c25r_practice_return_store")
		if is_instance_valid(store) and NormalCampaign.isolated(store):
			CoreCampaign.open_normal_title(get_tree(), store)
			return
	var pilot: bool = bool(context.get_meta(&"c24_practice_return", false))
	if pilot:
		context.remove_meta(&"c24_practice_return")
	_go(COHESIVE_BRIEFING if pilot else context.TITLE)


func _practice_briefing(focus_settings: bool) -> void:
	_heading("Learn to Fly" if preload("res://rc/private_scope.gd").valid() else "Learn to fly · internal")
	_display_label(options, "Optional. Practise with loaner Pulse Cannon and Missile Burst. No gear, score, or progress carries out of practice.")
	_display_label(options, "Shield pickups absorb hits automatically. Unshielded hits reduce weapon tier. At Tier 1, the next unshielded hit ends the sortie.")
	var learn := _button("Learn rules in practice", func():
		get_node("/root/Access").require_fresh_confirm()
		_go("res://combat/c14_practice_fixture.tscn"))
	_button("Skip practice", func():
		var seen: Dictionary = context.get_meta(&"core_practice_seen", {})
		if seen.get("status") != "completed":
			context.set_meta(&"core_practice_seen", {"version": 1, "status": "skipped"})
		_leave_practice())
	var settings := _button("Settings", _settings)
	_button("Back", _leave_practice)
	(settings if focus_settings else learn).grab_focus()


func _menu(focus_settings := false) -> void:
	_clear()
	settings_open = false
	if _normal_title_store != null:
		_normal_title(focus_settings)
		return
	if _is_private_fit():
		_private_fit_briefing()
		if focus_settings: options.get_node("Settings").grab_focus()
		return
	if internal_practice_briefing:
		_practice_briefing(focus_settings)
		return
	if internal_cohesive_briefing:
		_cohesive_briefing(focus_settings)
		return
	_heading("Sortie paused" if combat else "Project Starfall")
	if combat:
		_button("Resume", _resume).grab_focus()
		var access := get_node("/root/Access")
		var resume_hint := Label.new()
		resume_hint.text = "Resume / pause: " + access.binding_label(&"drill_pause")
		if _core_controls_active():
			resume_hint.text += "\n" + get_parent().core_control_hint()
			resume_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		options.add_child(resume_hint)
	else:
		if get_node("/root/LocalProfile").recovery_required:
			var notice := Label.new()
			notice.name = "RecoveryNotice"
			notice.text = "Save could not be loaded. Starter gear is active.\nProgress cannot be saved this session.\nRestore a readable profile from backup, then restart."
			options.add_child(notice)
		_button("Combat run", _go.bind(context.SELECTOR)).grab_focus()
		_button("Hangar", context.open_hangar.bind(context.TITLE))
		_button("Movement drill", _go.bind("res://prototype/arena.tscn"))
	var settings := _button("Settings", _settings)
	if not combat:
		_button("Loadout Trials", _go.bind(context.TRIAL_SELECTOR))
	if focus_settings:
		settings.grab_focus()
	if combat:
		var sortie := get_parent()
		if sortie.has_method("trial_snapshot") and not sortie.trial_snapshot().is_empty() and sortie.trial_snapshot().id != context.Trials.COMPARISON:
			_button("Leave trial for Loadout Trials", _go.bind(context.TRIAL_SELECTOR))
		if sortie.is_core_practice():
			_button("Back to practice briefing", _go.bind("res://ui/c14_practice_briefing.tscn"))
		elif sortie.is_core_cohesive_pilot():
			_button("Back to Core briefing", _go.bind(COHESIVE_BRIEFING))
		elif preload("res://rc/private_scope.gd").valid() and sortie.private_core_ui():
			_button("Return to Campaign", _go.bind(context.TITLE))
		else:
			_button("Leave sortie for sector select", _go.bind(context.SELECTOR))
			_button("Leave sortie for title", _go.bind("res://ui/title.tscn"))


func _settings(page: String = "", focus_name: String = "") -> void:
	if preload("res://rc/private_scope.gd").valid():
		_private_settings(page, focus_name)
		return
	_clear()
	settings_open = true
	if page != "":
		settings_page = page
	_heading("Options")
	var access := get_node("/root/Access")
	access.require_fresh_confirm()
	if display.previewing:
		_display_confirmation()
		return
	if display.busy and settings_page == "Display":
		var waiting := Label.new()
		waiting.text = "Applying display settings…"
		options.add_child(waiting)
		return
	var values: Dictionary = access.Preferences.sanitized(get_node("/root/LocalProfile").profile.settings)
	var tabs := HFlowContainer.new()
	tabs.name = "OptionsPages"
	options.add_child(tabs)
	for name_text: String in access.Preferences.PAGES:
		var tab := _button(name_text, _settings.bind(name_text), tabs)
		tab.name = "OptionsPage" + name_text
		tab.toggle_mode = true
		tab.button_pressed = name_text == settings_page

	var scroll := ScrollContainer.new()
	scroll.name = "OptionsScroll"
	scroll.custom_minimum_size = Vector2(0, 380 if _scale_percent == 100 else 520)
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	options.add_child(scroll)
	var body := VBoxContainer.new()
	body.name = "PageContent"
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(body)
	if settings_page in ["Controls", "Accessibility", "Audio"]:
		var apply_note := Label.new()
		apply_note.text = "Changes apply immediately after saving."
		apply_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(apply_note)

	match settings_page:
		"Display":
			_display_page(body)
		"Playfield":
			var field := Label.new()
			field.text = "%s playfield · applies on next sortie." % values.get("Playfield", access.Preferences.DEFAULTS["Playfield"])
			field.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			field.text += " Wide is offered only on verified routes; other routes use Classic."
			body.add_child(field)
			var choice := OptionButton.new()
			choice.name = "PlayfieldChoice"
			body.add_child(choice)
			choice.add_item("Classic")
			choice.add_item("Wide")
			choice.select(1 if values.get("Playfield", "Classic") == "Wide" else 0)
			choice.item_selected.connect(func(index: int):
				if _set_value("Playfield", choice.get_item_text(index)):
					context.clear_field_choices()
					field.text = choice.get_item_text(index) + " playfield · applies on next sortie. Wide is offered only on verified routes; other routes use Classic."
				else:
					choice.select(1 if get_node("/root/LocalProfile").profile.settings.get("Playfield", "Classic") == "Wide" else 0))
		"Accessibility":
			for key in ["Reduced flash", "Reduced shake", "High contrast", "Warning outlines", "Background Motion"]:
				var toggle := CheckButton.new()
				toggle.text = key
				body.add_child(toggle)
				toggle.button_pressed = values.get(key, access.Preferences.DEFAULTS[key])
				toggle.toggled.connect(func(on: bool):
					if not _set_value(key, on):
						toggle.set_pressed_no_signal(not on))
			var scale_label := Label.new()
			scale_label.text = "UI and HUD scale"
			body.add_child(scale_label)
			var scale_choice := OptionButton.new()
			scale_choice.name = "UIScale"
			body.add_child(scale_choice)
			for percent in [100, 125, 150, 175]:
				scale_choice.add_item("%d%%" % percent, percent)
			scale_choice.select([100, 125, 150, 175].find(values.get("UI scale", 100)))
			scale_choice.item_selected.connect(func(index: int):
				if _set_value("UI scale", scale_choice.get_item_id(index)):
					_settings("Accessibility", "UIScale")
					if combat:
						get_parent().apply_ui_scale()
						apply_pause_scale()
				else:
					scale_choice.select([100, 125, 150, 175].find(get_node("/root/LocalProfile").profile.settings.get("UI scale", 100))))
			var brightness := HSlider.new()
			brightness.name = "BackgroundBrightness"
			var brightness_label := Label.new()
			body.add_child(brightness_label)
			body.add_child(brightness)
			brightness.min_value = 20
			brightness.max_value = 100
			brightness.value = values.get("Background Brightness", 100)
			brightness_label.text = "Background brightness %d%%" % brightness.value
			brightness.value_changed.connect(func(level: float):
				if not _set_value("Background Brightness", level):
					brightness.set_value_no_signal(get_node("/root/LocalProfile").profile.settings.get("Background Brightness", 100))
				brightness_label.text = "Background brightness %d%%" % brightness.value)
			_display_choice(body, "Gameplay effects", "GameplayEffects", ["Standard", "Low"], values.get("Gameplay Effects", "Standard")).item_selected.connect(func(index: int):
				if not _set_value("Gameplay Effects", ["Standard", "Low"][index]):
					_settings("Accessibility", "GameplayEffects"))
			_add_warning_preview(body, values)
		"Audio":
			for bus in access.BUSES:
				var label := Label.new()
				body.add_child(label)
				var slider := HSlider.new()
				body.add_child(slider)
				slider.value = access.Preferences.effective(values, bus)
				label.text = "%s volume   %d%%" % [bus, slider.value]
				slider.value_changed.connect(func(level: float):
					if not _set_value(bus, level):
						slider.set_value_no_signal(access.Preferences.effective(get_node("/root/LocalProfile").profile.settings, bus))
					label.text = "%s volume   %d%%" % [bus, slider.value])
		"Controls":
			var mode := _display_choice(body, "Primary fire mode", "PrimaryFireMode", ["Hold", "Toggle"], values.get("Primary fire mode", "Hold"))
			mode.item_selected.connect(func(index: int):
				if not _set_value("Primary fire mode", mode.get_item_text(index)):
					mode.select(1 if get_node("/root/LocalProfile").profile.settings.get("Primary fire mode", "Hold") == "Toggle" else 0))
			_display_label(body, "Hold: fire while pressed. Toggle: press once to fire, again to stop. Pause and Retry always stop firing.")
			var core_controls := _core_controls_active()
			if core_controls:
				_display_label(body, get_parent().core_control_hint())
			for action in access.ACTIONS:
				if (core_controls or preload("res://rc/private_scope.gd").valid()) and action == "active_shield":
					continue
				var binding := _button("%s    %s" % [action.capitalize(), access.binding_label(_controls_action(action))], _capture.bind(action), body)
				binding.name = "Binding" + action.to_pascal_case()
	var reset_label := "Restore default bindings" if settings_page == "Controls" else "Restore %s defaults" % settings_page
	var reset := _button(reset_label, _restore)
	reset.disabled = settings_page == "Display" and not display.available()
	_button("Back", _menu.bind(true))
	options.add_child(message)
	var focus := body.find_child(focus_name, true, false) as Control if not focus_name.is_empty() else null
	if focus == null:
		focus = tabs.get_node("OptionsPage" + settings_page) as Control
	focus.grab_focus()


func _setting_row(parent: Control, title: String, help: String, widget: Control) -> void:
	var card := PanelContainer.new()
	parent.add_child(card)
	var row: BoxContainer = HBoxContainer.new() if _scale_percent <= 125 else VBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	card.add_child(row)
	var label_box := VBoxContainer.new()
	label_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _scale_percent <= 125: label_box.custom_minimum_size.x = 230
	row.add_child(label_box)
	var label := _display_label(label_box, title)
	label.add_theme_color_override("font_color", RCConsole.TEXT)
	if not help.is_empty():
		var hint := _display_label(label_box, help)
		hint.add_theme_font_size_override("font_size", roundi(14 * _scale_percent / 100.0))
		hint.add_theme_color_override("font_color", RCConsole.MUTED)
	widget.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	widget.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if widget is OptionButton: widget.fit_to_longest_item = false
	if widget is Button: widget.custom_minimum_size.y = roundi(40 * _scale_percent / 100.0)
	row.add_child(widget)


func _setting_toggle(parent: Control, key: String, help: String, values: Dictionary) -> void:
	var toggle := CheckButton.new()
	toggle.name = key.to_pascal_case()
	toggle.button_pressed = values.get(key, false)
	toggle.text = "On" if toggle.button_pressed else "Off"
	_setting_row(parent, key, help, toggle)
	toggle.toggled.connect(func(on: bool):
		if not _set_value(key, on): toggle.set_pressed_no_signal(not on)
		toggle.text = "On" if toggle.button_pressed else "Off")


func _setting_slider(parent: Control, key: String, help: String, value: float, minimum := 0.0) -> void:
	var controls := VBoxContainer.new()
	var readout := Label.new()
	readout.text = "%d%%" % roundi(value)
	controls.add_child(readout)
	var slider := HSlider.new()
	slider.name = key.to_pascal_case()
	slider.min_value = minimum
	slider.max_value = 100.0
	slider.value = value
	slider.custom_minimum_size = Vector2(120, 30)
	controls.add_child(slider)
	_setting_row(parent, key, help, controls)
	slider.value_changed.connect(func(level: float):
		if not _set_value(key, level):
			var preferences = get_node("/root/Access").Preferences
			slider.set_value_no_signal(preferences.effective(get_node("/root/LocalProfile").profile.settings,key))
		readout.text = "%d%%" % roundi(slider.value))


func _private_settings(page: String, focus_name: String) -> void:
	_clear()
	settings_open = true
	var pages := ["Display", "Controls", "Accessibility", "Audio"]
	if page in pages: settings_page = page
	if settings_page not in pages: settings_page = "Display"
	_heading("Settings")
	var access := get_node("/root/Access")
	access.require_fresh_confirm()
	if display.previewing:
		_display_confirmation()
		return
	if display.busy and settings_page == "Display":
		_private_text("Applying display settings…", 17, RCConsole.MUTED)
		return
	var values: Dictionary = access.Preferences.sanitized(get_node("/root/LocalProfile").profile.settings)
	var tabs := HFlowContainer.new()
	tabs.name = "OptionsPages"
	tabs.add_theme_constant_override("h_separation", 8)
	options.add_child(tabs)
	for name_text: String in pages:
		var tab := _button(name_text, _settings.bind(name_text), tabs)
		tab.name = "OptionsPage" + name_text
		tab.toggle_mode = true
		tab.button_pressed = name_text == settings_page
	var body := VBoxContainer.new()
	body.name = "PageContent"
	body.add_theme_constant_override("separation", 9)
	options.add_child(body)
	match settings_page:
		"Display":
			_display_page(body)
		"Controls":
			var mode := _display_choice(body, "Primary firing", "PrimaryFireMode", ["Hold", "Toggle"], values.get("Primary fire mode", "Hold"))
			mode.item_selected.connect(func(index: int):
				if not _set_value("Primary fire mode", mode.get_item_text(index)):
					mode.select(1 if get_node("/root/LocalProfile").profile.settings.get("Primary fire mode", "Hold") == "Toggle" else 0))
			_display_label(body, "Hold to fire, or press once to toggle. Pause and Retry stop firing. Shields absorb hits automatically.")
			var names := {"steer_left":"Move left", "steer_right":"Move right", "primary_fire":"Primary weapon", "secondary_fire":"Secondary weapon", "drill_pause":"Pause / Resume"}
			for action: String in names:
				var binding := Button.new()
				binding.name = "Binding" + action.to_pascal_case()
				binding.text = access.binding_label(_controls_action(action))
				binding.pressed.connect(_capture.bind(action))
				_setting_row(body, names[action], "Click to rebind.", binding)
		"Accessibility":
			var descriptions := {"Reduced flash":"Reduce impact and weapon flashes.", "Reduced shake":"Reduce combat camera movement.", "High contrast":"Emphasize enemy and hazard boundaries.", "Warning outlines":"Show extra attack boundary lines.", "Background Motion":"Allow background scrolling and movement."}
			for key: String in descriptions:
				var flags := values.duplicate()
				flags[key] = values.get(key, access.Preferences.DEFAULTS[key])
				_setting_toggle(body, key, descriptions[key], flags)
			var scale := _display_choice(body, "UI and HUD scale", "UIScale", ["100%", "125%", "150%", "175%"], "%d%%" % values.get("UI scale",100))
			scale.item_selected.connect(func(index: int):
				if _set_value("UI scale", [100,125,150,175][index]):
					_settings("Accessibility", "UIScale")
					if combat:
						get_parent().apply_ui_scale()
						apply_pause_scale()
				else: _settings("Accessibility", "UIScale"))
			_setting_slider(body,"Background Brightness","Dim scenery without hiding threats.",values.get("Background Brightness",100),20.0)
			_display_choice(body,"Gameplay effects","GameplayEffects",["Standard","Low"],values.get("Gameplay Effects","Standard")).item_selected.connect(func(index: int):
				if not _set_value("Gameplay Effects",["Standard","Low"][index]): _settings("Accessibility","GameplayEffects"))
			var sample := VBoxContainer.new()
			var preview := _button("Preview warning appearance", func(): sample.visible = not sample.visible, body)
			preview.name = "WarningSampleToggle"
			body.add_child(sample)
			_add_warning_preview(sample,values)
			sample.hide()
		"Audio":
			var help := {"Music":"Soundtrack volume.","Effects":"Weapons, hits and pickups.","Warning Signals":"Attack and danger cues; independent of effects."}
			for bus: String in access.BUSES:
				_setting_slider(body,bus,help.get(bus,""),access.Preferences.effective(values,bus))
	var reset := _button("Restore " + settings_page + " defaults",_restore)
	reset.disabled = settings_page == "Display" and not display.available()
	_button("Back",_menu.bind(true))
	options.add_child(message)
	var focus := body.find_child(focus_name,true,false) as Control if not focus_name.is_empty() else null
	if focus == null: focus = tabs.get_node("OptionsPage" + settings_page) as Control
	focus.grab_focus()


func _add_warning_preview(body: Control, values: Dictionary) -> void:
	_display_label(body, "Rail warning preview · sample only (does not change your settings)")
	var preview := Preview.new()
	preview.name = "RailPreview"
	preview.visual = values.duplicate(true)
	body.add_child(preview)
	for key in ["High contrast", "Warning outlines"]:
		var toggle := CheckButton.new()
		toggle.text = "Preview " + key.to_lower()
		toggle.button_pressed = values.get(key, false)
		body.add_child(toggle)
		toggle.toggled.connect(func(on: bool):
			preview.visual[key] = on
			preview.queue_redraw())
	var sample := HSlider.new()
	sample.name = "PreviewBrightness"
	sample.min_value = 20
	sample.max_value = 100
	sample.value = values.get("Background Brightness", 100)
	body.add_child(sample)
	sample.value_changed.connect(func(level: float):
		preview.visual["Background Brightness"] = level
		preview.queue_redraw())


func _display_label(parent: Control, content: String) -> Label:
	var label := Label.new()
	label.text = content
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label


func _display_choice(parent: Control, title: String, node_name: String, choices: Array, selected: Variant) -> OptionButton:
	var private := preload("res://rc/private_scope.gd").valid() and settings_open
	if not private: _display_label(parent, title)
	var item := OptionButton.new()
	item.name = node_name
	for value in choices:
		var caption := str(value)
		if value is Vector2i:
			caption = "%d × %d" % [value.x, value.y]
		if node_name == "DisplayFrameCap" and value == 0:
			caption = "Unlimited"
		item.add_item(caption)
		item.set_item_metadata(item.item_count - 1, value)
		if value == selected:
			item.select(item.item_count - 1)
	if private: _setting_row(parent, title, "", item)
	else: parent.add_child(item)
	return item


func _display_page(body: Control) -> void:
	display_effective = _display_label(body, display.effective_label())
	display_effective.name = "DisplayEffective"
	if not display.message.is_empty():
		_display_label(body, display.message)
	if not display.available():
		return
	display_draft = display.effective()
	var mode := _display_choice(body, "Window mode", "DisplayMode", display.Policy.MODES, display_draft.mode)
	var screens := OptionButton.new()
	screens.name = "DisplayScreen"
	var private := preload("res://rc/private_scope.gd").valid()
	if not private: _display_label(body, "Display")
	for entry in display.displays():
		screens.add_item("Display %d · %d × %d" % [entry.index + 1, entry.rect.size.x, entry.rect.size.y])
		screens.set_item_metadata(screens.item_count - 1, entry)
		if entry.index == display_draft.screen:
			screens.select(screens.item_count - 1)
	if private: _setting_row(body, "Monitor", "Choose attached display.", screens)
	else: body.add_child(screens)
	if not private: _display_label(body, "Window size / supported fullscreen resolution")
	display_sizes = OptionButton.new()
	display_sizes.name = "DisplaySize"
	if private: _setting_row(body, "Window size", "Fullscreen uses desktop resolution.", display_sizes)
	else: body.add_child(display_sizes)
	mode.item_selected.connect(func(index: int):
		display_draft.mode = mode.get_item_metadata(index)
		display_draft.has_position = false
		_refresh_display_sizes())
	screens.item_selected.connect(func(index: int):
		var entry: Dictionary = screens.get_item_metadata(index)
		display_draft.screen = entry.index
		display_draft.screen_rect = entry.rect
		display_draft.has_position = false
		_refresh_display_sizes())
	display_sizes.item_selected.connect(func(index: int):
		if display_draft.mode == "Windowed":
			display_draft.window_size = display_sizes.get_item_metadata(index)
			display_draft.has_position = false)
	_refresh_display_sizes()
	var sync := CheckButton.new()
	sync.name = "DisplayVSync"
	sync.text = "VSync"
	sync.button_pressed = display_draft.vsync
	sync.toggled.connect(func(on: bool): display_draft.vsync = on)
	if private: _setting_row(body, "Vertical sync", "Reduce screen tearing.", sync)
	else: body.add_child(sync)
	var cap := _display_choice(body, "Frame limit", "DisplayFrameCap", display.Policy.CAPS, display_draft.frame_cap)
	cap.item_selected.connect(func(index: int): display_draft.frame_cap = cap.get_item_metadata(index))
	_display_label(body, "Windowed can be resized. Fullscreen uses the selected display's current desktop resolution. Apply to preview; only Keep saves.")
	var apply_button := _button("Apply display settings", func(): _apply_display(display_draft.duplicate(true)), body)
	apply_button.name = "ApplyDisplay"


func _refresh_display_sizes() -> void:
	display_sizes.clear()
	var entry: Dictionary = {}
	for screen in display.displays():
		if screen.index == display_draft.screen:
			entry = screen
			break
	if entry.is_empty():
		display_sizes.disabled = true
		return
	if display_draft.mode != "Windowed":
		display_sizes.add_item("%d × %d (desktop)" % [entry.rect.size.x, entry.rect.size.y])
		display_sizes.select(0)
		display_sizes.disabled = true
		return
	display_sizes.disabled = false
	var choices: Array = display.presets(display_draft.screen)
	# Retain a dragged custom window size if it still fits this display.
	var actual: Vector2i = display_draft.window_size
	if display.Policy.fits(entry.work, actual, display._chrome) and actual not in choices:
		choices.push_front(actual)
	if choices.is_empty():
		var safe: Vector2i = display.Policy.safe_client_size(entry.work, display._chrome)
		if safe != Vector2i.ZERO:
			choices.append(safe)
	for value: Vector2i in choices:
		display_sizes.add_item("%d × %d" % [value.x, value.y])
		display_sizes.set_item_metadata(display_sizes.item_count - 1, value)
	if not choices.is_empty():
		var selected: int = choices.find(actual)
		if selected < 0:
			selected = 0
		display_sizes.select(selected)
		display_draft.window_size = choices[selected]
	else:
		display_sizes.disabled = true


func _apply_display(candidate: Dictionary) -> void:
	if not display.available() or display.busy or display.previewing:
		return
	# Disable old controls immediately; the asynchronous OS transition may
	# take several frames and must not let the player leave the paused menu.
	_clear()
	_heading("Options")
	_display_label(options, "Applying display settings…")
	await display.begin(candidate)
	_settings("Display")


func _display_confirmation() -> void:
	_display_label(options, display.effective_label())
	_display_label(options, "Keep these display settings?")
	display_countdown = _display_label(options, "Revert in %d seconds" % display.remaining_seconds())
	display_countdown.name = "DisplayCountdown"
	_button("Keep Display Settings", display.keep)
	_button("Revert", display.revert).grab_focus()


func _display_finished() -> void:
	if settings_open and settings_page == "Display":
		_settings("Display")


func _capture(action: String) -> void:
	capture = action
	message.text = "Press a key or mouse button. Escape cancels."


func _restore() -> void:
	if settings_page == "Display":
		_apply_display(display.default_config())
		return
	if get_node("/root/Access").reset_page(settings_page):
		if settings_page == "Playfield":
			context.clear_field_choices()
		if settings_page == "Controls" and _core_controls_active():
			get_parent()._refresh_fire_mode()
		if settings_page == "Accessibility" and combat:
			get_parent().apply_ui_scale()
			apply_pause_scale()
		_settings(settings_page)
	else:
		message.text = "Save failed. Try again."

func _set_value(key: String, value: Variant) -> bool:
	var values: Dictionary = get_node("/root/LocalProfile").profile.settings.duplicate()
	values[key] = value
	if get_node("/root/Access").save(values):
		return true
	message.text = "Save failed. Try again."
	return false


func _input(event: InputEvent) -> void:
	if settings_open and (display.previewing or display.busy):
		if event is InputEventKey and event.pressed and not event.is_echo() and (event.keycode == KEY_ESCAPE or event.physical_keycode == KEY_ESCAPE):
			get_viewport().set_input_as_handled()
			if display.previewing:
				display.revert()
		elif event.is_action("drill_pause"):
			get_viewport().set_input_as_handled()
		return
	if capture != "":
		if not (event is InputEventKey or event is InputEventMouseButton):
			return
		get_viewport().set_input_as_handled()
		if not event.is_pressed() or event.is_echo():
			return
		if event is InputEventKey and (event.keycode == KEY_ESCAPE or event.physical_keycode == KEY_ESCAPE):
			capture = ""
			message.text = ""
			return
		var core_controls := _core_controls_active()
		for action in get_node("/root/Access").ACTIONS:
			if action != capture and (not core_controls or action != "active_shield") and event.is_action(_controls_action(action)):
				message.text = "Already used by %s. Choose another input." % action.capitalize()
				return
		var settings: Dictionary = get_node("/root/Access").Preferences.sanitized(get_node("/root/LocalProfile").profile.settings)
		var bindings: Dictionary = settings.get(capture, {}).duplicate()
		if event is InputEventKey:
			bindings["key"] = event.physical_keycode if event.physical_keycode else event.keycode
		else:
			bindings["mouse"] = event.button_index
		if _set_value(capture, bindings):
			if core_controls:
				get_parent()._refresh_fire_mode()
			get_node("/root/Access").require_fresh_confirm()
			_settings("Controls", "Binding" + capture.to_pascal_case())
	elif settings_open and panel.visible and event is InputEventKey and event.pressed and not event.is_echo() and (event.keycode == KEY_ESCAPE or event.physical_keycode == KEY_ESCAPE):
		get_viewport().set_input_as_handled()
		_menu(true)
	elif event.is_action_pressed("drill_pause"):
		if _is_private_title() and not settings_open and _private_page != "title":
			get_viewport().set_input_as_handled()
			_private_open("title", "Campaign" if _private_page == "campaign" else "Extras")
			return
		if selector or trial_selector:
			get_viewport().set_input_as_handled()
			_go(context.TITLE)
			return
		elif panel.visible and settings_open:
			_menu(true)
		elif combat and panel.visible:
			_resume()
		elif combat and _can_pause():
			_pause()
		else:
			return
		get_viewport().set_input_as_handled()


func _exit_tree() -> void:
	if _normal_campaign != null and _normal_campaign.can_brief(_core_campaign_store, _core_campaign_route):
		_normal_campaign.abandon()
	if combat and panel.visible:
		get_tree().paused = false
	if not message.is_inside_tree():
		message.free()
