extends CanvasLayer

const UIScale := preload("res://ui/ui_scale.gd")
const Preview := preload("res://ui/rail_visual_preview.gd")

@export var selector := false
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
var _capture_cancel_mouse_held:=false
var settings_open := false
var settings_page := "Display"
var opener: Button
var _menu_scroll: ScrollContainer
var _menu_center: CenterContainer
var _campaign_frame: VBoxContainer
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
var _campaign_mode := "normal"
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
var _fit_launch_pending:=false
var _private_fit_preview: Control
var _private_preview_tier := 3
var _briefing_preview_ready:=false
var _private_fit_compare: Label
var _compare_open := false
const CampaignFitView := preload("res://rc/campaign_fit_view.gd")


## Explicit off-tree fixture injection; no title navigation enables this.
func configure_core_campaign_probe(store: Node, route: String, session: NormalCampaign = null) -> void:
	if not is_inside_tree() and selector and NormalCampaign.isolated(store) and route in CoreCampaign.CHAIN and (session == null or session.can_brief(store, route)):
		_core_campaign_store = store
		_core_campaign_route = route
		_normal_campaign = session


func configure_normal_campaign_title(store: Node) -> void:
	if not is_inside_tree() and not selector and not combat and NormalCampaign.isolated(store):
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
	_button("Quit diagnostic", func(): get_tree().quit())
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


func _private_action(label: String, detail: String, callback: Callable, name_override := "", role := "secondary") -> Button:
	var button := _button(label, callback)
	if not name_override.is_empty(): button.name = name_override
	var glyph:=""
	var mode_name:=""
	if _current_ceramic():
		match name_override:
			"StartNormalRouteQualification":mode_name="Normal"
			"ExpertCampaign":mode_name="Expert"
			"BulletHellCampaign":mode_name="Bullet Hell"
			"ExpertBulletHellCampaign":mode_name="Expert Bullet Hell"
		if not mode_name.is_empty():glyph="campaign"
		elif name_override=="LaunchLiveRoute":glyph="forward"
	RCConsole.action(button, _scale_percent, role, glyph, _is_private_title() or _is_private_fit())
	if not mode_name.is_empty():
		button.accessibility_name="Start "+mode_name+" campaign"
		RCConsole.require_full_caption(button)
	elif glyph=="forward":
		RCConsole.require_full_caption(button,"Preparing sector…")
	if not detail.is_empty(): _private_text(detail, 16, RCConsole.MUTED)
	return button


# One mode per page with stable direct action IDs. Switching tabs changes
# presentation only: the existing guarded callbacks still own every launch.
func _campaign_tag(from_index:int, mode:String) -> void:
	for i in range(from_index, options.get_child_count()):
		options.get_child(i).set_meta("campaign_mode", mode)


# Keep actual launch/replay nodes directly under options for both the
# historical and current launch contracts. Only the three header controls
# move into the pinned frame; they remain the same original Control nodes.
func campaign_tabs_control()->Control:
	return _campaign_frame.get_node_or_null("CampaignModeTabs") if is_instance_valid(_campaign_frame) else options.get_node_or_null("CampaignModeTabs")

func campaign_back_control()->Button:
	return _campaign_frame.get_node_or_null("Back") if is_instance_valid(_campaign_frame) else options.get_node_or_null("Back")

func _campaign_show(mode:String) -> void:
	var tabs := campaign_tabs_control()
	if tabs == null: return
	var selected: Button
	for tab in tabs.get_children():
		if tab.get_meta("campaign_tab") == mode: selected = tab
	if selected == null: return
	var changed:=_campaign_mode!=mode
	_campaign_mode = mode
	if changed and is_instance_valid(_campaign_frame):_menu_scroll.scroll_vertical=0
	for child in options.get_children():
		if child.has_meta("campaign_mode"):
			child.visible = child.get_meta("campaign_mode") == mode
	for tab in tabs.get_children():
		tab.set_pressed_no_signal(tab == selected)


# Reuse small original enemy portraits as a visual sector identity, not
# another set of placeholder symbols or large decorative background textures.
const SECTOR_PORTRAITS := {"orbital_defense":"rook", "dead_colony":"bastion", "crimson_nebula":"wraith", "the_hive":"brood_carrier", "event_horizon":"wellwright", "final_armada":"dreadnought"}
static var _sector_portrait_cache: Dictionary = {}

func _campaign_card(button:Button,route:String)->void:
	if not SECTOR_PORTRAITS.has(route):return
	if not _sector_portrait_cache.has(route):
		_sector_portrait_cache[route]=load("res://rc/art/enemy_roles/ceramic/"+SECTOR_PORTRAITS[route]+".png") as Texture2D
	button.icon=_sector_portrait_cache[route]
	button.expand_icon=true
	button.add_theme_constant_override("icon_max_width",roundi(38*_scale_percent/100.0))
	button.add_theme_constant_override("h_separation",roundi(12*_scale_percent/100.0))
	button.custom_minimum_size.y=roundi(56*_scale_percent/100.0)


# Flow containers shrink buttons to their measured minimum. Preserve
# the complete tab caption rather than letting ellipsis collapse to an
# empty icon-width rectangle on the native 540px window.
func _fit_tab_caption(tab:Button)->void:
	tab.text_overrun_behavior=TextServer.OVERRUN_NO_TRIMMING
	var width:float=tab.get_theme_font("font").get_string_size(tab.text,HORIZONTAL_ALIGNMENT_LEFT,-1,tab.get_theme_font_size("font_size")).x
	width+=tab.get_theme_stylebox("normal").get_minimum_size().x+4.0
	if tab.icon!=null:width+=tab.get_theme_constant("icon_max_width")+tab.get_theme_constant("h_separation")
	tab.custom_minimum_size.x=ceilf(width)


func _campaign_tabs(full:bool) -> void:
	var tabs := HFlowContainer.new()
	tabs.name = "CampaignModeTabs"
	tabs.add_theme_constant_override("h_separation", 8)
	tabs.add_theme_constant_override("v_separation", 8)
	options.add_child(tabs)
	var names := {"normal":"Normal", "expert":"Expert", "bullet_campaign":"Bullet Hell", "expert_bullet_campaign":"Expert Bullet Hell"}
	for mode:String in names:
		if mode == "expert_bullet_campaign" and not full: continue
		var tab := _button(names[mode], _campaign_show.bind(mode), tabs)
		tab.name = "CampaignTab" + mode.to_pascal_case()
		tab.toggle_mode = true
		tab.set_meta("campaign_tab", mode)
		RCConsole.action(tab,_scale_percent,"secondary","",true)
		tab.alignment=HORIZONTAL_ALIGNMENT_CENTER
		_fit_tab_caption(tab)


# Current playtest presentation only. Earlier private/editor screens keep
# their historical layouts and all navigation callbacks remain unchanged.
func _current_ceramic() -> bool:
	return preload("res://rc/private_scope.gd").cyclic_active()


# A bounded, noninteractive portrait reuses the already-generated Ceramic
# Vanguard hull. The hero never introduces a new asset or preview simulation.
static var _ceramic_identity_texture:Texture2D
func _ceramic_identity(height: int) -> void:
	var frame := PanelContainer.new()
	frame.name = "CeramicIdentity"
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	options.add_child(frame)
	var hull := TextureRect.new()
	hull.name = "VanguardPortrait"
	if _ceramic_identity_texture==null:
		_ceramic_identity_texture=load("res://art/vanguard/ceramic_patrol/hull/vanguard.png") as Texture2D
	hull.texture = _ceramic_identity_texture
	hull.custom_minimum_size.y = height if _scale_percent <= 125 else mini(height, 128)
	hull.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hull.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hull.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hull.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.add_child(hull)


func _console_rule(icon_name:String, text:String)->void:
	var row:=HBoxContainer.new()
	row.mouse_filter=Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation",10)
	options.add_child(row)
	var icon:=TextureRect.new()
	icon.texture=RCConsole.glyph(icon_name)
	icon.custom_minimum_size=Vector2.ONE*roundi(23*_scale_percent/100.0)
	icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var label:=_display_label(row,text)
	label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	label.add_theme_color_override("font_color",RCConsole.TEXT)


func _campaign_replay_heading(mode:String)->void:
	var heading:=_private_text("Replay · no sector unlocks" if _current_ceramic() else "Sector replay",22,RCConsole.TEXT)
	if _current_ceramic():
		heading.name="ReplayHeading"+mode.to_pascal_case()
		heading.accessibility_name="Sector replay"
		heading.accessibility_description="Standalone replays do not unlock later campaign sectors."


func _private_rc_title(store: Node) -> void:
	var first: Button
	if _private_page == "campaign":
		_private_text("Campaign" if _current_ceramic() else "CAMPAIGN", 32, RCConsole.CYAN)
		var full:=preload("res://rc/private_scope.gd").integrated_store(store)
		_campaign_tabs(full)
		var section:=options.get_child_count()
		_private_text("Normal campaign", 20, RCConsole.TEXT)
		first = _private_action("Start Normal" if _current_ceramic() else "Start campaign", "", func():
			var session := NormalCampaign.from_title(store, CoreFit.ROUTE, true, false, true, "", false, {}, true)
			if session != null:
				store.set_meta("rc2_return_page", "campaign")
				store.set_meta("rc2_return_focus", "StartNormalRouteQualification")
				CoreCampaign.open_briefing(get_tree(), store, CoreFit.ROUTE, session), "StartNormalRouteQualification", "primary")
		_campaign_replay_heading("normal")
		if not _current_ceramic():_private_text("Replays do not unlock sectors.", 16, RCConsole.MUTED)
		var index := 0
		for candidate: String in NormalCampaign.CHAIN:
			var route := candidate
			index += 1
			var available := NormalCampaign.unlocked(store, route)
			var cleared: bool = int(store.profile.get(NormalCampaign.PROGRESS_KEY, {}).get("cleared_prefix", 0)) >= index
			var status := "Cleared" if cleared else ("Unlocked" if available else "Locked")
			var button := _private_action("%02d  %s  ·  %s" % [index, store.catalog.sectors[route].display_name, status], "", func():
				var session := NormalCampaign.from_title(store, route, false, false, true, "", false, {}, true)
				if session != null:
					store.set_meta("rc2_return_page", "campaign")
					store.set_meta("rc2_return_focus", "Replay" + route.to_pascal_case())
					CoreCampaign.open_briefing(get_tree(), store, route, session), "Replay" + route.to_pascal_case())
			button.disabled = not available
			_campaign_card(button,route)
		_campaign_tag(section,"normal")
		var mode_records := preload("res://profile/core_mode_records.gd")
		var qualified: bool = mode_records.private_live_candidate_completed(store)
		var expert_records:=preload("res://profile/expert_campaign_records.gd")
		var full_records:=preload("res://profile/full_bullet_records.gd")
		section=options.get_child_count()
		_private_text("Expert campaign",20,RCConsole.TEXT)
		var expert:=_private_action("Start Expert", "" if qualified else "Clear Normal to unlock.", func():
			load("res://profile/expert_journey.gd").open_saved_campaign(self,store,options.get_node("ExpertCampaign")), "ExpertCampaign", "primary")
		expert.disabled=not qualified
		_campaign_replay_heading("expert")
		var expert_replay:=qualified and expert_records.unlocked(store,NormalCampaign.CHAIN[0])
		if not expert_replay:_private_text("Clear Expert to unlock its sector replays.",16,RCConsole.MUTED)
		for route_id: String in NormalCampaign.CHAIN:
			var replay_route:=route_id
			var label: String = "ExpertReplay" + replay_route.to_pascal_case()
			var replay:=_private_action("%02d  %s  ·  %s" % [NormalCampaign.CHAIN.find(replay_route)+1,store.catalog.sectors[replay_route].display_name,("Cleared" if _current_ceramic() else "Unlocked") if expert_replay else "Locked"], "", func():
				load("res://profile/expert_journey.gd").open_saved_replay(self,store,replay_route,options.get_node(label)), label)
			replay.disabled=not expert_replay
			_campaign_card(replay,replay_route)
		_campaign_tag(section,"expert")
		section=options.get_child_count()
		_private_text("Bullet Hell campaign",20,RCConsole.TEXT)
		var bullet:=_private_action("Start Bullet Hell", ("" if full else "Final Armada preview.") if qualified else "Clear Normal to unlock.", func():
			if full:load("res://profile/full_bullet_journey.gd").open_saved_campaign(self,store,"bullet_campaign",options.get_node("BulletHellCampaign"))
			else:load("res://profile/bullet_hell_journey.gd").open_saved_campaign(self,store,options.get_node("BulletHellCampaign")), "BulletHellCampaign", "primary")
		bullet.disabled=not qualified
		_campaign_tag(section,"bullet_campaign")
		if full:
			section=options.get_child_count()
			_private_text("Expert Bullet Hell campaign",20,RCConsole.TEXT)
			var eb_ready:bool=not full_records.parent_witness(store,"expert_bullet_campaign").is_empty()
			var expert_bullet:=_private_action("Start Expert Bullet Hell", "" if eb_ready else "Clear Expert to unlock.", func():
				load("res://profile/full_bullet_journey.gd").open_saved_campaign(self,store,"expert_bullet_campaign",options.get_node("ExpertBulletHellCampaign")), "ExpertBulletHellCampaign", "primary")
			expert_bullet.disabled=not eb_ready
			_campaign_tag(section,"expert_bullet_campaign")
			for mode_id in full_records.MODES:
				var replay_mode:String=mode_id
				section=options.get_child_count()
				var replay_available:bool=full_records.unlocked(store,replay_mode,NormalCampaign.CHAIN[0])
				_campaign_replay_heading(replay_mode)
				if not replay_available:_private_text("Clear this campaign to unlock its sector replays.",16,RCConsole.MUTED)
				for route_id: String in NormalCampaign.CHAIN:
					var replay_route:=route_id
					var name: String = replay_mode.to_pascal_case()+"Replay"+replay_route.to_pascal_case()
					var card:=_private_action("%02d  %s  ·  %s" % [NormalCampaign.CHAIN.find(replay_route)+1,store.catalog.sectors[replay_route].display_name,("Cleared" if _current_ceramic() else "Unlocked") if replay_available else "Locked"],"",func():
						load("res://profile/full_bullet_journey.gd").open_saved_replay(self,store,replay_mode,replay_route,options.get_node(name)),name)
					card.disabled=not replay_available
					_campaign_card(card,replay_route)
				_campaign_tag(section,replay_mode)
		var back:=_private_action("Back", "", _private_open.bind("title", "Campaign"), "Back", "back")
		if _current_ceramic():
			options.move_child(back,2)
			back.accessibility_name="Back to main menu"
		var focus:=options.get_node_or_null(_private_focus) as Button
		if focus!=null and focus.has_meta("campaign_mode"):_campaign_mode=focus.get_meta("campaign_mode")
		if not full and _campaign_mode=="expert_bullet_campaign":_campaign_mode="normal"
		_campaign_show(_campaign_mode)
		if _campaign_mode!="normal":
			first=options.get_node("CampaignModeTabs/CampaignTab"+_campaign_mode.to_pascal_case()) as Button
	elif _private_page == "extras":
		_private_text("Extras" if _current_ceramic() else "EXTRAS", 32, RCConsole.CYAN)
		if _current_ceramic():
			_private_text("Training & testing", 20, RCConsole.TEXT)
			_ceramic_identity(150)
		first = _private_action("Learn to Fly", "Flight and combat basics.", func():
			context.set_meta(&"c25r_practice_return_store", store)
			store.set_meta("rc2_return_page", "extras")
			store.set_meta("rc2_return_focus", "OptionalCorePractice")
			_go("res://ui/c14_practice_briefing.tscn"), "OptionalCorePractice")
		_private_action("Test Lab", "Practice any sector or boss.", func():
			get_node("/root/PrivateCoreBoot").open_test_lab(), "TestLab")
		_private_action("Back", "", _private_open.bind("title", "Extras"), "Back", "back")
	else:
		_private_text("STARFALL", 52, RCConsole.TEXT)
		_private_text("FLIGHT CONTROL  /  CORE", 19, RCConsole.CYAN)
		var build_text:="Classic · " + String(ProjectSettings.get_setting("application/config/version", "Editor"))
		if not _current_ceramic():_private_text(build_text, 16, RCConsole.MUTED)
		if _current_ceramic():
			_ceramic_identity(230)
		else:
			var space := Control.new()
			space.custom_minimum_size.y = roundi(28 * _scale_percent / 100.0)
			options.add_child(space)
		first = _private_action("Campaign", "", _private_open.bind("campaign"), "Campaign", "primary")
		_private_action("Settings", "", _settings, "Settings")
		_private_action("Extras", "", _private_open.bind("extras"), "Extras")
		_private_action("Exit", "", func(): get_tree().quit(), "ExitGame")
		if _current_ceramic():
			var build:=_private_text(build_text, 14, RCConsole.MUTED)
			build.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			build.name="BuildIdentity"
	get_node("/root/Access").require_fresh_confirm()
	var requested := options.get_node_or_null(_private_focus) as Button
	if _current_ceramic() and _private_page=="campaign":
		_pin_campaign_header()
	(requested if requested != null and requested.visible and not requested.disabled else first).grab_focus()
	# A deep replay return builds the campaign body before its final
	# container layout. Restore the already-focused card's visibility
	# without moving focus if the player navigates away meanwhile.
	if _current_ceramic() and _private_page=="campaign" and is_instance_valid(requested) and requested.has_focus() and "Replay" in String(requested.name) and _menu_scroll.is_ancestor_of(requested):
		CampaignFitView.reveal_disclosure_item(_menu_scroll,requested,requested,true)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not combat:
		var score := preload("res://rc/starfall_soundtrack.gd").new()
		add_child(score)
		score.select("menu")
	display.preview_finished.connect(_display_finished)
	layer = 5
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.color = Color("131d29")
	if _is_private_title() or _is_private_fit(): RCConsole.backdrop(panel, true)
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
		if _current_ceramic():
			get_parent().child_entered_tree.connect(_bind_terminal_salvage_ui)
		opener = Button.new()
		add_child(opener)
		opener.position = Vector2(572, 70)
		opener.text = "Pause"
		opener.focus_mode = Control.FOCUS_NONE
		# A left-mouse Hold firing binding is globally visible to the
		# cannon. Pause on press, before any subsequent live physics tick.
		if _current_ceramic():opener.action_mode=BaseButton.ACTION_MODE_BUTTON_PRESS
		opener.pressed.connect(_pause)
		apply_pause_scale()
		panel.hide()
	elif selector:
		_sector_menu()
	else:
		_menu()


# Present only the existing terminal choices; the terminal retains every
# offered part, confirmation callback and settlement decision.
func _bind_terminal_salvage_ui(child:Node)->void:
	if not child.has_method("salvage_names") or not child.has_method("salvage_ids"):return
	var results:=child.get_node_or_null("Results") as VBoxContainer
	if results==null:return
	var hook:=_style_terminal_salvage_choice.bind(child)
	if not results.child_entered_tree.is_connected(hook):results.child_entered_tree.connect(hook)

func _style_terminal_salvage_choice(child:Node,terminal:Node)->void:
	if not child is Button:return
	var source:=get_parent()
	if not source.has_method("private_core_ui") or not source.private_core_ui():return
	var button:=child as Button
	var names:Dictionary=terminal.salvage_names()
	var ids:Dictionary=terminal.salvage_ids()
	var id:=""
	# Use only the original label assigned by the terminal before add_child.
	# Skip an ambiguous match rather than presenting the wrong reward.
	for part in names:
		if names[part]!=button.text:continue
		if not id.is_empty():return
		id=String(ids.get(part,""))
	if id.is_empty() or not CoreFit.Modules.EFFECTS.has(id) and CoreFit.Modules.rig_upgrade_label(id).is_empty():return
	var percent:int=get_node("/root/LocalProfile").profile.settings.get("UI scale",100)
	var upgrade:=CoreFit.Modules.rig_upgrade_label(id)
	button.text=upgrade if not upgrade.is_empty() else CampaignFitView.module_label(id)
	button.accessibility_name=button.text
	var effect:String=CoreFit.Modules.EFFECTS.get(id,button.text)
	if not upgrade.is_empty():effect="Standard Rig upgrade. "+effect
	button.tooltip_text=effect
	button.accessibility_description=effect
	var results:=button.get_parent() as VBoxContainer
	if results==null:return
	if not results.has_meta("current_salvage_presentation"):
		results.set_meta("current_salvage_presentation",true)
		RCConsole.apply(results,percent,true)
		var title:=results.get_node_or_null("Title") as Label
		if title!=null:
			if source.has_method("is_private_lab") and source.is_private_lab():
				title.text="Practice salvage · select one"
			title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	RCConsole.action(button,percent,"secondary","",true)
	button.icon=CampaignFitView._equipment_icon(id)
	button.expand_icon=true
	button.add_theme_constant_override("icon_max_width",roundi(24*percent/100.0))
	button.add_theme_constant_override("h_separation",roundi(9*percent/100.0))
	RCConsole.require_full_caption(button)
	if preload("res://rc/private_scope.gd").cyclic_active():
		_bind_salvage_effect(terminal,results,button)


# A noninteractive sibling preserves the original choice list and callback
# order. Read the already-authoritative effect, not a second catalog.
func _bind_salvage_effect(terminal:Node,results:VBoxContainer,button:Button)->void:
	var detail:=terminal.get_node_or_null("SalvageEffect") as PanelContainer
	if detail==null:
		detail=PanelContainer.new();detail.name="SalvageEffect";detail.theme=results.theme
		detail.mouse_filter=Control.MOUSE_FILTER_IGNORE;detail.hide()
		detail.size=Vector2(results.size.x,0)
		var copy:=Label.new();copy.name="Effect";copy.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		copy.mouse_filter=Control.MOUSE_FILTER_IGNORE;detail.add_child(copy)
		terminal.add_child(detail)
		results.resized.connect(_layout_salvage_effect.bind(results,detail),CONNECT_DEFERRED)
		results.visibility_changed.connect(_refresh_salvage_effect.bind(results,detail))
		detail.minimum_size_changed.connect(_layout_salvage_effect.bind(results,detail),CONNECT_DEFERRED)
	button.focus_entered.connect(_show_salvage_effect.bind(results,detail,button,false))
	button.mouse_entered.connect(_show_salvage_effect.bind(results,detail,button,true))
	button.mouse_exited.connect(_restore_salvage_effect.bind(results,detail))
	button.visibility_changed.connect(_refresh_salvage_effect.bind(results,detail))

func _show_salvage_effect(results:VBoxContainer,detail:PanelContainer,button:Button,pointer_preview:=false)->void:
	if not results.is_visible_in_tree() or not button.is_visible_in_tree() or button.disabled:return
	var copy:=detail.get_node("Effect") as Label
	var margin:=detail.get_theme_stylebox("panel").get_minimum_size().x
	copy.size=Vector2(maxf(1,results.size.x-margin),0)
	copy.text=button.text+"\n"+button.accessibility_description
	var owner:=get_viewport().gui_get_focus_owner() as Button
	if pointer_preview and owner!=null and owner!=button and owner.get_parent()==results and owner.is_visible_in_tree() and not owner.disabled:
		copy.text="Pointer preview: "+button.text+"\n"+button.accessibility_description+"\nKeyboard/controller confirm: "+owner.text
	detail.show()
	_layout_salvage_effect.call_deferred(results,detail)

func _restore_salvage_effect(results:VBoxContainer,detail:PanelContainer)->void:
	var owner:=get_viewport().gui_get_focus_owner() as Button
	if owner!=null and owner.get_parent()==results and owner.is_visible_in_tree():_show_salvage_effect(results,detail,owner)

func _refresh_salvage_effect(results:VBoxContainer,detail:PanelContainer)->void:
	if not is_instance_valid(results) or not is_instance_valid(detail):return
	if results.is_visible_in_tree():
		for child in results.get_children():
			if child is Button and child.is_visible_in_tree() and not child.disabled:return
	detail.hide()

func _layout_salvage_effect(results:VBoxContainer,detail:PanelContainer)->void:
	if not is_instance_valid(results) or not is_instance_valid(detail) or not detail.visible:return
	detail.size=Vector2(results.size.x,detail.get_combined_minimum_size().y)
	var y:=results.position.y+results.size.y+8
	if y+detail.size.y>get_viewport().get_visible_rect().end.y-12:y=results.position.y-detail.size.y-8
	detail.position=Vector2(results.position.x,y)

func apply_pause_scale() -> void:
	if not is_instance_valid(opener):
		return
	var percent: int = get_node("/root/LocalProfile").profile.settings.get("UI scale", 100)
	if _current_ceramic():
		# Keep the only in-flight menu target consistent with the console's
		# current 44px action height and the player's selected UI scale.
		RCConsole.apply(opener,percent,true)
		RCConsole.action(opener,percent,"secondary","",true)
		RCConsole.require_full_caption(opener)
		opener.custom_minimum_size.x=maxf(opener.custom_minimum_size.x,roundi(90*percent/100.0))
		opener.size=opener.get_combined_minimum_size()
		opener.alignment=HORIZONTAL_ALIGNMENT_CENTER
		opener.accessibility_name="Pause"
		opener.accessibility_description="Pause the current sortie."
		opener.position.x=get_viewport().get_visible_rect().size.x-opener.size.x-24
	else:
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


func _pin_campaign_header()->void:
	var header_controls:=options.get_children().slice(0,3)
	_campaign_frame=VBoxContainer.new()
	_campaign_frame.name="CampaignFrame"
	_campaign_frame.theme=options.theme
	_campaign_frame.add_theme_constant_override("separation",12)
	panel.add_child(_campaign_frame)
	_campaign_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_campaign_frame.offset_left=28;_campaign_frame.offset_right=-28
	_campaign_frame.offset_top=18;_campaign_frame.offset_bottom=-18
	for child in header_controls:child.reparent(_campaign_frame,false)
	_menu_scroll.reparent(_campaign_frame,false)
	_menu_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	_menu_scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_menu_scroll.scroll_vertical=0

func _restore_campaign_scroll()->void:
	if not is_instance_valid(_campaign_frame):return
	# Return the live body scroll (and options) before disposing of the
	# header. The next page rebuild retains the original scroll owner.
	_menu_scroll.reparent(panel,false)
	_menu_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu_scroll.offset_left=28;_menu_scroll.offset_right=-28
	_menu_scroll.offset_top=18;_menu_scroll.offset_bottom=-18
	_menu_scroll.scroll_vertical=0
	panel.remove_child(_campaign_frame)
	_campaign_frame.queue_free()
	_campaign_frame=null


func _restore_fit_scroll() -> void:
	if _menu_scroll.get_parent()!=options:return
	# The current Hangar owns a fixed header and the usual scrolling body.
	# Return the normal page scroll to its original place before rebuilding.
	for child in _menu_scroll.get_children():
		_menu_scroll.remove_child(child)
		child.queue_free()
	_menu_scroll.reparent(panel,false)
	_menu_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu_scroll.offset_left=28;_menu_scroll.offset_right=-28
	_menu_scroll.offset_top=18;_menu_scroll.offset_bottom=-18


func _clear() -> void:
	# Capture feedback can live directly below its binding row. Detach it
	# before freeing that settings page so the reusable label stays valid.
	if message.get_parent()!=null and message.get_parent()!=options:message.get_parent().remove_child(message)
	_restore_campaign_scroll()
	_restore_fit_scroll()
	# Detach the old screen before changing theme/scale. Avoid restyling a
	# complete outgoing menu that will be discarded in the same frame.
	for child in options.get_children():
		options.remove_child(child)
		if child != message:
			child.queue_free()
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
		var ceramic:bool = _is_private_title() or _is_private_fit() or (combat and get_parent().private_core_ui())
		if _current_ceramic() and (internal_practice_briefing or (combat and ceramic)):
			ceramic = true
			if not panel.has_node("PrivateConsoleBackdrop"):
				RCConsole.backdrop(panel, true)
		RCConsole.apply(options, _scale_percent, ceramic)
		options.add_theme_constant_override("separation", 12)
	capture = ""
	display_countdown = null
	display_effective = null
	message.text = ""
	message.visible = true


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


func _retired_entry() -> void:
	_clear()
	_heading("Core campaign")
	_display_label(options,"Open Project Starfall from its main Core scene. This old entry is no longer playable.")
	_button("Quit",func(): get_tree().quit()).grab_focus()


func _sector_menu() -> void:
	if _core_campaign_store != null:
		_core_campaign_briefing()
		return
	_retired_entry()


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
	if _current_ceramic():
		# Rebuilding the Hangar after Settings abandons any old UI launch
		# acknowledgement; it never binds an old pending fitting.
		_fit_launch_pending=false
		if not _briefing_preview_ready:
			var entry:=_normal_campaign.briefing_entry_tier(_core_campaign_store,_core_campaign_route)
			if entry>0:_private_preview_tier=entry
			_briefing_preview_ready=true
	settings_open = false
	var store := _core_campaign_store
	var title:=_private_text(store.catalog.sectors[_core_campaign_route].display_name, 32, RCConsole.TEXT)
	title.name="HangarTitle"
	var integrated:bool=preload("res://rc/private_scope.gd").integrated_store(store)
	if _normal_campaign.origin().kind == "standalone":
		_private_text("Standalone replay · no new sector unlocks", 16, RCConsole.AMBER)
	var carried := _normal_campaign.carried_fit_draft()
	var previous:=CoreFit.last_valid_draft(store,_core_campaign_route)
	if _fit_draft.is_empty():
		if not carried.is_empty():
			_fit_source = -2
			_fit_draft = carried.duplicate(true)
		elif not previous.is_empty():
			_fit_source=-3
			_fit_draft=previous.duplicate(true)
		else: _fit_draft = CoreFit.current_draft(store)
	var rank_changed:=func(rank:int):
		_private_preview_tier=rank
		CampaignFitView.refresh_equipment_cards(options,_fit_draft,rank)
		if _compare_open: _refresh_compare_stats()
	var view:=CampaignFitView.preview_row(options,_scale_percent,_private_preview_tier,rank_changed,integrated)
	_private_fit_preview=view.preview
	var rows:VBoxContainer=view.equipment
	_private_fit_heading(rows, "Equipment")
	var source:=CampaignFitView.fit_source(store,carried,_fit_source,previous,_scale_percent)
	view.source_slot.add_child(source)
	CampaignFitView.attach_fit_source_details(view.source_slot,source,_scale_percent)
	var gear_pickers:Dictionary={}
	var cards:Dictionary={}
	for key: String in ["primary", "secondary", "utility"]:
		var slot := key
		var card:=CampaignFitView.equipment_card(rows,slot,_scale_percent)
		cards[slot]=card
		var picker := OptionButton.new()
		picker.name = "Fit" + slot.capitalize()
		CampaignFitView.owned_options(picker,slot,store.profile.owned_modules,_fit_draft.gear[slot],_scale_percent)
		card.add_child(picker)
		gear_pickers[slot]=picker
		picker.item_selected.connect(func(index: int):
			if picker.is_item_disabled(index): return
			_fit_draft.gear[slot] = picker.get_item_metadata(index)
			_refresh_fit())
	_fit_secondary_path = OptionButton.new()
	_fit_secondary_path.name = "FitSecondaryPath"
	_fit_secondary_path.fit_to_longest_item = false
	cards.secondary.add_child(_fit_secondary_path)
	CampaignFitView.attach_path_cards(_fit_secondary_path,_scale_percent)
	_fit_utility_path = OptionButton.new()
	_fit_utility_path.name = "FitUtilityPath"
	_fit_utility_path.fit_to_longest_item = false
	cards.utility.add_child(_fit_utility_path)
	CampaignFitView.attach_path_cards(_fit_utility_path,_scale_percent)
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
		if _fit_utility_path.is_item_disabled(index): return
		_fit_draft.utility_path = _fit_utility_path.get_item_metadata(index)
		_refresh_fit())
	source.item_selected.connect(func(index:int):
		var next:=CampaignFitView.source_draft(store,int(source.get_item_metadata(index)),carried,previous)
		if next.is_empty():return
		_fit_source=source.get_item_metadata(index)
		_fit_draft=next
		for slot in gear_pickers:CampaignFitView.owned_options(gear_pickers[slot],slot,store.profile.owned_modules,next.gear[slot],_scale_percent)
		_fit_secondary_path.select(CoreFit.PATHS.find(next.secondary_path))
		_fit_utility_path.select(CoreFit.PATHS.find(next.utility_path))
		_refresh_fit())
	_button("Compare with equipped", func():
		_compare_open = not _compare_open
		_refresh_fit()
		if _current_ceramic() and _compare_open:CampaignFitView.reveal_comparison_start(options.find_child("CompareEquippedFit",true,false) as Button,_private_fit_compare)).name = "CompareEquippedFit"
	_private_fit_compare = _private_text("", 16, RCConsole.MUTED)
	_private_fit_compare.name = "FitComparison"
	_fit_status = _private_text("", 17, RCConsole.AMBER)
	_fit_status.name = "FitStatus"
	_fit_launch = _private_action("Launch sortie", "", func():
		if _fit_launch_pending or not _normal_campaign.can_brief(store, _core_campaign_route): return
		var requested:=CoreFit.inspect(store,_core_campaign_route,_fit_draft,true)
		if not requested.ok:
			_refresh_fit()
			return
		_fit_launch_pending=true
		var launch_button:=_fit_launch
		launch_button.disabled=true
		launch_button.text="Preparing sector…"
		# Give the visible acknowledgement a frame before the existing
		# synchronous preparation begins. No validation is bypassed.
		await get_tree().process_frame
		await get_tree().process_frame
		if not is_instance_valid(launch_button) or launch_button!=_fit_launch or not _normal_campaign.can_brief(store,_core_campaign_route):
			_fit_launch_pending=false
			return
		var selected := CoreFit.inspect(store, _core_campaign_route, _fit_draft, true)
		if not selected.ok or selected.fit!=requested.fit:
			_restore_fit_launch()
			return
		var packed := CoreFit.scene_for(selected.fit)
		if packed == null:
			_restore_fit_launch("Sector unavailable. Try again.")
			return
		var fixture := packed.instantiate()
		fixture.sector_id = _core_campaign_route
		fixture.encounter = store.catalog.sectors[_core_campaign_route].encounter
		fixture.internal_route_label = store.catalog.sectors[_core_campaign_route].display_name
		if not fixture.configure_core_campaign_sortie(store, "", {}, _normal_campaign, selected.fit):
			fixture.free()
			_restore_fit_launch("Sector unavailable. Try again.")
			return
		if get_tree().change_scene_to_node(fixture)!=OK:
			fixture.free()
			_restore_fit_launch("Sector unavailable. Try again."), "LaunchLiveRoute", "primary")
	# The primary action must not be buried below the scrollable fitting
	# controls. Keep the existing validation/session callback and its ID.
	var action_index:=2 if _normal_campaign.origin().kind=="standalone" else 1
	options.move_child(_fit_status,action_index)
	options.move_child(_fit_launch,action_index+1)
	CampaignFitView.recovery_roadmap(options,store,_scale_percent)
	RCConsole.action(_button("Settings", _settings),_scale_percent,"secondary","settings",true)
	var back:=_button("Back to Campaign", _go.bind(context.TITLE))
	RCConsole.action(back,_scale_percent,"back","",true)
	if integrated:
		options.move_child(back,action_index+2)
		_pin_fit_header(action_index+3)
	_refresh_fit()
	if _current_ceramic() and _compare_open:
		CampaignFitView.ensure_comparison_reader(options.find_child("CompareEquippedFit",true,false) as Button,_private_fit_compare)
	get_node("/root/Access").require_fresh_confirm()
	source.grab_focus()


func _pin_fit_header(count:int, body_name:String="HangarBody")->void:
	# Preserve the original direct LaunchLiveRoute/Back nodes, but keep the
	# equipment body independently scrollable at every supported UI scale.
	var content:=options.get_children().slice(count)
	options.reparent(panel,false)
	options.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	options.offset_left=28;options.offset_right=-28
	options.offset_top=18;options.offset_bottom=-18
	_menu_scroll.reparent(options,false)
	_menu_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	_menu_scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_menu_scroll.scroll_vertical=0
	var body:=VBoxContainer.new();body.name=body_name
	body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",12)
	_menu_scroll.add_child(body)
	for child in content:child.reparent(body,false)


func _restore_fit_launch(error:String="")->void:
	_fit_launch_pending=false
	if not is_instance_valid(_fit_launch):return
	_fit_launch.text="Launch sortie"
	_refresh_fit()
	if not error.is_empty():_fit_status.text=error


func _private_fit_details() -> void:
	if not is_instance_valid(_private_fit_preview): return
	_private_fit_preview.set_draft(_fit_draft)
	CampaignFitView.refresh_equipment_cards(options,_fit_draft,_private_preview_tier)
	_refresh_compare_stats()


func _refresh_compare_stats() -> void:
	if not is_instance_valid(_private_fit_compare): return
	_private_fit_compare.visible = _compare_open
	if _current_ceramic():CampaignFitView.refresh_comparison_disclosure(options.find_child("CompareEquippedFit",true,false) as Button,_compare_open)
	if _compare_open:
		_private_fit_compare.text = CampaignFitView.compare_at_rank(CoreFit.current_draft(_core_campaign_store), _fit_draft, _private_preview_tier,_core_campaign_store.profile.owned_modules)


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
		if selected.ok:CoreFit.remember_valid_draft(_core_campaign_store,_core_campaign_route,_fit_draft)
		_fit_status.text = ("Normal · ready to launch" if preload("res://rc/private_scope.gd").integrated_store(_core_campaign_store) else "Ready to launch") if selected.ok else selected.reason
		if _current_ceramic() and selected.ok:
			var entry:=_normal_campaign.briefing_entry_tier(_core_campaign_store,_core_campaign_route)
			_fit_status.text="Normal · entry T%d / 20 · ready"%entry if entry>0 else "Normal · entry unavailable"
		_fit_status.add_theme_color_override("font_color",RCConsole.CYAN if selected.ok else RCConsole.AMBER)
		CampaignFitView.utility_options(_fit_utility_path, _core_campaign_store, _core_campaign_route, _fit_draft)
		CampaignFitView.refresh_path_cards(_fit_secondary_path,_fit_draft,false)
		CampaignFitView.refresh_path_cards(_fit_utility_path,_fit_draft,true,_core_campaign_store.profile.owned_modules)
		if not selected.ok: _fit_status.text = CampaignFitView.utility_incompatibility(_fit_draft, selected.reason)
		_private_fit_details()
	_fit_launch.disabled = _fit_launch_pending or not selected.ok or not _normal_campaign.can_brief(_core_campaign_store, _core_campaign_route)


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
	if _current_ceramic():
		_private_text("Pulse Cannon / Missile Burst", 18, RCConsole.CYAN)
		_console_rule("shield", "Shields absorb hits automatically.")
		_console_rule("rank", "Unshielded hits cost a tier. At Tier 1, the next unshielded hit ends the sortie.")
		_private_text("Optional training. No gear, score or progress carries over.", 16, RCConsole.MUTED)
	else:
		_display_label(options, "Optional. Practise with loaner Pulse Cannon and Missile Burst. No gear, score, or progress carries out of practice.")
		_display_label(options, "Shield pickups absorb hits automatically. Unshielded hits reduce weapon tier. At Tier 1, the next unshielded hit ends the sortie.")
	var learn := _button("Learn rules in practice", func():
		get_node("/root/Access").require_fresh_confirm()
		_go("res://combat/c14_practice_fixture.tscn"))
	var skip := _button("Skip practice", func():
		var seen: Dictionary = context.get_meta(&"core_practice_seen", {})
		if seen.get("status") != "completed":
			context.set_meta(&"core_practice_seen", {"version": 1, "status": "skipped"})
		_leave_practice())
	var settings := _button("Settings", _settings)
	var back := _button("Back", _leave_practice)
	if _current_ceramic():
		RCConsole.action(learn,_scale_percent,"primary","controls",true)
		RCConsole.action(skip,_scale_percent,"secondary","forward",true)
		RCConsole.action(settings,_scale_percent,"secondary","settings",true)
		RCConsole.action(back,_scale_percent,"back","",true)
	(settings if focus_settings else learn).grab_focus()


func _menu(focus_settings := false) -> void:
	settings_open = false
	if _normal_title_store != null:
		_normal_title(focus_settings)
		return
	if _is_private_fit():
		_private_fit_briefing()
		if focus_settings:
			var button:=options.find_child("Settings",true,false) as Button
			if button!=null:
				button.grab_focus()
				if _current_ceramic():CampaignFitView.reveal_disclosure_item(_menu_scroll,button,button,true)
		return
	_clear()
	if internal_practice_briefing:
		_practice_briefing(focus_settings)
		return
	if internal_cohesive_briefing:
		_cohesive_briefing(focus_settings)
		return
	if not combat:
		_retired_entry()
		return
	_heading("Flight paused" if get_parent().is_core_practice() else "Paused")
	if _current_ceramic() and get_parent().private_core_ui():
		_private_text("FLIGHT CONTROL", 19, RCConsole.CYAN)
	var resume := _button("Resume", _resume)
	if get_parent().private_core_ui(): RCConsole.action(resume, _scale_percent, "primary", "", true)
	resume.grab_focus()
	var access := get_node("/root/Access")
	var resume_hint := Label.new()
	resume_hint.text = "Pause / resume: " + access.binding_label(&"drill_pause")
	if _current_ceramic(): resume_hint.add_theme_color_override("font_color",RCConsole.MUTED)
	if _core_controls_active():
		resume_hint.tooltip_text = get_parent().core_control_hint()
	resume_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	options.add_child(resume_hint)
	var settings := _button("Settings", _settings)
	var ceramic:bool=get_parent().private_core_ui()
	if ceramic:RCConsole.action(settings,_scale_percent,"secondary","settings",true)
	if focus_settings:
		settings.grab_focus()
	if combat:
		var sortie := get_parent()
		if sortie.is_core_practice():
			var restart:=_button("Restart practice", func():
				_resume()
				sortie.retry()
			)
			var back:=_button("Back to practice briefing", _go.bind("res://ui/c14_practice_briefing.tscn"))
			if ceramic:
				RCConsole.action(restart,_scale_percent,"secondary","restart",true)
				RCConsole.action(back,_scale_percent,"back","",true)
		elif sortie.is_core_cohesive_pilot():
			var back:=_button("Back to Core briefing", _go.bind(COHESIVE_BRIEFING))
			if ceramic:RCConsole.action(back,_scale_percent,"back","",true)
		elif preload("res://rc/private_scope.gd").valid() and ceramic:
			RCConsole.action(_button("Back to Test Lab" if sortie.is_private_lab() else "Back to Campaign", _go.bind(context.TITLE)), _scale_percent, "back", "", true)
		else:
			var leave:=_button("Quit",func(): get_tree().quit())
			if ceramic:RCConsole.action(leave,_scale_percent,"back","exit",true)
	if _current_ceramic() and ceramic:
		_ceramic_identity(175)


func _settings(page: String = "", focus_name: String = "") -> void:
	_private_settings(page, focus_name)


func _setting_row(parent: Control, title: String, help: String, widget: Control) -> void:
	var card := PanelContainer.new()
	parent.add_child(card)
	var horizontal:=_scale_percent<=125
	var binding_caption:=""
	var binding_width:=0.0
	# A long real key/mouse mapping must not widen the settings viewport.
	if _current_ceramic() and widget is Button and String(widget.name).begins_with("Binding"):
		binding_caption=widget.text
		var font:=options.get_theme_font("font","Button")
		var font_size:=options.get_theme_font_size("font_size","Button")
		var button_margin:=options.get_theme_stylebox("normal","Button").get_minimum_size().x
		var caption_width:=font.get_string_size(binding_caption,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x+button_margin
		binding_width=get_viewport().get_visible_rect().size.x-56.0-_menu_scroll.get_v_scroll_bar().get_combined_minimum_size().x-options.get_theme_stylebox("panel","PanelContainer").get_minimum_size().x
		if horizontal and caption_width+230.0+14.0>binding_width:horizontal=false
	var row: BoxContainer = HBoxContainer.new() if horizontal else VBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	card.add_child(row)
	var label_box := VBoxContainer.new()
	label_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if horizontal: label_box.custom_minimum_size.x = 230
	row.add_child(label_box)
	var high: bool = get_node("/root/LocalProfile").profile.settings.get("High contrast",false)
	var label := _display_label(label_box, title)
	if _current_ceramic():
		# The value widgets otherwise announce "On", "Hold" or a number with
		# no context when reached with keyboard/controller or accessibility.
		label.name="SettingLabel"
		var target:=widget
		if not widget is BaseButton and not widget is Range:
			var slider:=widget.find_children("*","HSlider",true,false)
			if not slider.is_empty():target=slider[0]
		target.accessibility_name=title
		target.accessibility_description=help
		if target.tooltip_text.is_empty():
			target.tooltip_text=title+(" — "+help if not help.is_empty() else "")
	label.add_theme_color_override("font_color", Color.WHITE if high else RCConsole.TEXT)
	if not help.is_empty():
		var hint := _display_label(label_box, help)
		if _current_ceramic():hint.name="SettingHelp"
		hint.add_theme_font_size_override("font_size", roundi(14 * _scale_percent / 100.0))
		hint.add_theme_color_override("font_color", Color.WHITE if high else RCConsole.MUTED)
	widget.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	widget.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if widget is OptionButton:
		widget.fit_to_longest_item = false
		if _current_ceramic():widget.get_popup().add_theme_font_size_override("font_size",roundi(18*_scale_percent/100.0))
	if widget is Button: widget.custom_minimum_size.y = roundi(40 * _scale_percent / 100.0)
	row.add_child(widget)
	if not binding_caption.is_empty():
		widget.accessibility_description="Current binding: "+binding_caption+". Press to change."+(" "+help if not help.is_empty() else "")
		widget.tooltip_text=title+" — "+binding_caption+(" — "+help if not help.is_empty() else "")
		if widget.get_combined_minimum_size().x>binding_width:
			UIScale.wrap_text(widget as Button,maxf(1.0,binding_width-widget.get_theme_stylebox("normal").get_minimum_size().x))


func _setting_toggle(parent: Control, key: String, help: String, values: Dictionary) -> void:
	var toggle := CheckButton.new()
	toggle.name = key.to_pascal_case()
	toggle.button_pressed = values.get(key, false)
	toggle.text = "On" if toggle.button_pressed else "Off"
	_setting_row(parent, key, help, toggle)
	toggle.toggled.connect(func(on: bool):
		var saved:=_set_value(key, on)
		if not saved: toggle.set_pressed_no_signal(not on)
		elif _current_ceramic() and key=="High contrast":
			_refresh_settings_contrast(on)
			if combat: get_parent().apply_ui_scale()
		toggle.text = "On" if toggle.button_pressed else "Off")


func _refresh_settings_contrast(high:bool)->void:
	# Recolor only actual settings labels; do not rebuild the page or
	# overwrite the independent warning sample, input focus or scroll.
	var colors:={"SettingLabel":RCConsole.TEXT,"SettingHelp":RCConsole.MUTED,"SettingReadout":RCConsole.CYAN,"SettingSectionLabel":RCConsole.CYAN,"WarningPreviewBrightnessReadout":RCConsole.TEXT}
	for role in colors:
		for label in options.find_children(role,"Label",true,false):
			label.add_theme_color_override("font_color",Color.WHITE if high else colors[role])


func _refresh_warning_slider_display(values:Dictionary)->void:
	if not _current_ceramic() or not settings_open or settings_page!="Audio":return
	var warning:=options.find_child("WarningSignals",true,false) as HSlider
	if warning==null:return
	var linked:=not values.has("Warning Signals")
	if linked:warning.set_value_no_signal(get_node("/root/Access").Preferences.effective(values,"Warning Signals"))
	var readout:=warning.get_parent().get_node_or_null("SettingReadout") as Label
	if readout!=null:readout.text="%d%%"%roundi(warning.value)
	var row:=warning.get_parent().get_parent()
	if row.has_meta("audio_audition_controls"):row=row.get_parent()
	var hint:=row.find_child("SettingHelp",true,false) as Label
	var help:="Follows Effects until adjusted." if linked else "Independent of effects."
	if hint!=null:hint.text=help
	warning.accessibility_description=help
	warning.tooltip_text="Warning Signals — "+help
	var follow:=options.find_child("WarningSignalsFollowEffects",true,false) as Button
	if follow!=null:
		follow.text="Following Effects" if linked else "Follow Effects"
		follow.accessibility_name=follow.text
		follow.accessibility_description="Warning volume already follows Effects." if linked else "Link warning volume to Effects without resetting other audio settings."
		follow.tooltip_text=follow.accessibility_description
	# A formerly muted bus may have become audible, including a linked
	# Warning volume changed through Effects. Clear only audition feedback.
	var access:=get_node("/root/Access")
	for key in ["Effects","Warning Signals"]:
		if access.Preferences.effective(values,key)<=0:continue
		var status:=options.find_child(key.to_pascal_case()+"AuditionStatus",true,false) as Label
		var button:=options.find_child(key.to_pascal_case()+"Audition",true,false) as Button
		if status!=null and status.visible:
			status.hide()
			status.text=""
			if button!=null:button.accessibility_description=_audition_description(key);button.tooltip_text=button.accessibility_description

func _follow_effects_volume()->void:
	var profile:=get_node("/root/LocalProfile")
	var values:Dictionary=profile.profile.settings.duplicate(true)
	if not values.has("Warning Signals"):return
	values.erase("Warning Signals")
	if not get_node("/root/Access").save(values):
		_settings_feedback("Save failed. Try again.")
		return
	_settings_feedback("")
	_refresh_warning_slider_display(profile.profile.settings)


func _audition_description(key:String)->String:
	return ("Play a representative shield impact at the current Effects volume." if key=="Effects" else "Play a representative incoming Broadside warning at the current Warning Signals volume.")+" Does not save or change settings."

func _setting_slider(parent: Control, key: String, help: String, value: float, minimum := 0.0, audition:Node=null) -> void:
	var controls := HBoxContainer.new()
	var readout := Label.new()
	if _current_ceramic():readout.name="SettingReadout"
	readout.text = "%d%%" % roundi(value)
	readout.custom_minimum_size.x = roundi(52 * _scale_percent / 100.0)
	readout.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	readout.add_theme_color_override("font_color",Color.WHITE if get_node("/root/LocalProfile").profile.settings.get("High contrast",false) else RCConsole.CYAN)
	var slider := HSlider.new()
	# Scrolling Settings must not also silently change/save a hovered value.
	# Dragging and focus-based keyboard/controller adjustment remain live.
	if _current_ceramic():slider.scrollable=false
	slider.name = key.to_pascal_case()
	slider.min_value = minimum
	slider.max_value = 100.0
	slider.value = value
	slider.custom_minimum_size = Vector2(120, 30)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls.add_child(slider)
	controls.add_child(readout)
	var widget:Control=controls
	var sample:Button
	var sample_status:Label
	var follow:Button
	if _current_ceramic() and is_instance_valid(audition) and key in ["Effects","Warning Signals"]:
		var wrapper:=VBoxContainer.new()
		wrapper.name=key.to_pascal_case()+"AuditionControls"
		wrapper.set_meta("audio_audition_controls",true)
		wrapper.add_theme_constant_override("separation",6)
		wrapper.add_child(controls)
		sample=Button.new()
		sample.name=key.to_pascal_case()+"Audition"
		sample.text="Preview shield impact" if key=="Effects" else "Preview warning"
		sample.accessibility_name=("Preview Effects shield impact" if key=="Effects" else "Preview Warning Signals")
		sample.accessibility_description=_audition_description(key)
		sample.tooltip_text=sample.accessibility_description
		wrapper.add_child(sample)
		sample_status=Label.new()
		sample_status.name=key.to_pascal_case()+"AuditionStatus"
		sample_status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		sample_status.add_theme_font_size_override("font_size",roundi(14*_scale_percent/100.0))
		sample_status.add_theme_color_override("font_color",Color.WHITE if get_node("/root/LocalProfile").profile.settings.get("High contrast",false) else RCConsole.MUTED)
		wrapper.add_child(sample_status)
		sample_status.hide()
		if key=="Warning Signals":
			follow=Button.new()
			follow.name="WarningSignalsFollowEffects"
			var linked:bool=not get_node("/root/LocalProfile").profile.settings.has("Warning Signals")
			follow.text="Following Effects" if linked else "Follow Effects"
			follow.accessibility_name=follow.text
			follow.accessibility_description="Warning volume already follows Effects." if linked else "Link warning volume to Effects without resetting other audio settings."
			follow.tooltip_text=follow.accessibility_description
			wrapper.add_child(follow)
		widget=wrapper
	_setting_row(parent, key, help, widget)
	if is_instance_valid(sample):
		RCConsole.action(sample,_scale_percent,"secondary","audio",true)
		RCConsole.require_full_caption(sample)
		sample.pressed.connect(func():
			if not is_instance_valid(audition):return
			var audible:bool=audition.call("play",StringName(key))
			var bus:=AudioServer.get_bus_index(key)
			var muted:=bus>=0 and AudioServer.is_bus_mute(bus)
			sample_status.text="" if audible else ("Volume muted. Raise it to hear the sample." if muted else "Sample unavailable.")
			sample_status.visible=not audible
			if not audible:_ensure_audition_feedback_visible.call_deferred(sample_status,sample)
			sample.accessibility_description=_audition_description(key)+(" "+sample_status.text if not audible else "")
			sample.tooltip_text=sample.accessibility_description)
	if is_instance_valid(follow):
		RCConsole.action(follow,_scale_percent,"secondary","audio",true)
		RCConsole.require_full_caption(follow,"Following Effects")
		follow.pressed.connect(_follow_effects_volume)
	var drag := {"active": false}
	var access := get_node("/root/Access")
	var profile := get_node("/root/LocalProfile")
	var audio: bool = key in access.BUSES
	var restore := func():
		var committed: Dictionary = profile.profile.settings
		slider.set_value_no_signal(access.Preferences.effective(committed, key))
		readout.text = "%d%%" % roundi(slider.value)
		if audio: access.preview_audio(committed)
		if key in ["Effects","Warning Signals"]:_refresh_warning_slider_display(committed)
	slider.drag_started.connect(func(): drag.active = true)
	slider.value_changed.connect(func(level: float):
		if drag.active:
			if audio:
				var preview: Dictionary = profile.profile.settings.duplicate()
				preview[key] = level
				access.preview_audio(preview)
				if key in ["Effects","Warning Signals"]:_refresh_warning_slider_display(preview)
		elif not _set_value(key, level):
			restore.call()
		elif key in ["Effects","Warning Signals"]:_refresh_warning_slider_display(profile.profile.settings)
		readout.text = "%d%%" % roundi(slider.value))
	slider.drag_ended.connect(func(changed: bool):
		if not drag.active: return
		drag.active = false
		if not changed or slider.value == access.Preferences.effective(profile.profile.settings, key) or not _set_value(key, slider.value):
			restore.call()
		elif key in ["Effects","Warning Signals"]:_refresh_warning_slider_display(profile.profile.settings))
	slider.tree_exiting.connect(func():
		# Leaving settings during an unfinished drag discards only the preview.
		if drag.active and audio and is_instance_valid(access) and is_instance_valid(profile) and access.is_inside_tree() and profile.is_inside_tree():
			access.preview_audio(profile.profile.settings)
		drag.active = false)


func _ensure_audition_feedback_visible(status:Label,origin:Button)->void:
	if is_instance_valid(status) and status.visible and _menu_scroll.is_ancestor_of(status) and is_instance_valid(origin) and origin.has_focus() and settings_open and settings_page=="Audio":_menu_scroll.ensure_control_visible(status)


func _private_settings(page: String, focus_name: String) -> void:
	_clear()
	settings_open = true
	var access := get_node("/root/Access")
	var pages: Array = access.Preferences.PAGES
	if page in pages: settings_page = page
	if settings_page not in pages: settings_page = "Display"
	_heading("Settings")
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
		RCConsole.action(tab, _scale_percent,"primary" if name_text==settings_page else "secondary",RCConsole.action_glyph(tab.name,""),true)
		tab.alignment=HORIZONTAL_ALIGNMENT_CENTER
		_fit_tab_caption(tab)
		tab.toggle_mode = true
		tab.button_pressed = name_text == settings_page
	# Navigation remains available before long accessibility/control lists.
	RCConsole.action(_button("Back",_menu.bind(true)), _scale_percent, "back", "", _is_private_title() or _is_private_fit())
	var body := VBoxContainer.new()
	body.name = "PageContent"
	body.add_theme_constant_override("separation", 9)
	options.add_child(body)
	match settings_page:
		"Display":
			_display_page(body)
		"Controls":
			_settings_section(body,"Firing","controls")
			var fire_modes:Array=access.Preferences.FIRE_MODES
			var mode := _display_choice(body, "Primary firing", "PrimaryFireMode", fire_modes, values.get("Primary fire mode", "Hold"), "Hold: keep pressed. Toggle: press to start or stop. Pause and retry stop fire." if _current_ceramic() else "")
			mode.item_selected.connect(func(index: int):
				if not _set_value("Primary fire mode", mode.get_item_text(index)):
					mode.select(fire_modes.find(get_node("/root/LocalProfile").profile.settings.get("Primary fire mode", "Hold"))))
			if not _current_ceramic():mode.tooltip_text = "Pause and retry stop toggle fire."
			_settings_section(body,"Bindings","controls")
			var names := {"steer_left":"Move left", "steer_right":"Move right", "primary_fire":"Primary weapon", "secondary_fire":"Secondary weapon", "drill_pause":"Pause / Resume"}
			for action: String in names:
				var binding := Button.new()
				binding.name = "Binding" + action.to_pascal_case()
				binding.text = access.binding_label(_controls_action(action))
				binding.pressed.connect(_capture.bind(action))
				var binding_help:=""
				if _current_ceramic() and action=="primary_fire" and binding.text!=access.binding_label(_controls_action(action),true):
					binding_help="Wheel turns firing on/off in Toggle. Hold needs a held key or button."
				elif _current_ceramic() and action in ["steer_left","steer_right"]:
					if access.steering_inputs_overlap():binding_help="Shared steering inputs cancel. Assign distinct inputs or move the mouse."
					elif binding.text!=access.binding_label(_controls_action(action),true) or access.binding_label(_controls_action(action),true)=="Unbound":binding_help="Steering needs a held key or button. Moving the mouse also works."
				_setting_row(body, names[action], binding_help, binding)
		"Accessibility":
			_settings_section(body,"HUD & warnings","accessibility")
			for key: String in ["High contrast","Warning outlines"]:
				_setting_toggle(body,key,"",values)
			var scales:Array=access.Preferences.UI_SCALES
			var scale_labels:Array=[]
			for percent in scales:scale_labels.append("%d%%"%percent)
			var scale := _display_choice(body, "UI and HUD scale", "UIScale", scale_labels, "%d%%" % values.get("UI scale",100))
			scale.item_selected.connect(func(index: int):
				if _set_value("UI scale", scales[index]):
					_settings("Accessibility", "UIScale")
					if combat:
						get_parent().apply_ui_scale()
						apply_pause_scale()
				elif _current_ceramic():scale.select(scales.find(get_node("/root/LocalProfile").profile.settings.get("UI scale",100)))
				else: _settings("Accessibility", "UIScale"))
			var sample := VBoxContainer.new()
			var preview := _button("Preview warnings", func(): sample.visible = not sample.visible, body)
			preview.name = "WarningSampleToggle"
			RCConsole.action(preview,_scale_percent,"secondary","accessibility",true)
			body.add_child(sample)
			_add_warning_preview(sample,values)
			sample.hide()
			# Keep the existing sample independent from the saved preferences.
			# Expose the disclosure state without a second focus target.
			if _current_ceramic():
				preview.accessibility_name="Warning preview"
				preview.accessibility_description="Collapsed · sample only; not saved."
				preview.tooltip_text=preview.accessibility_description
			preview.pressed.connect(func():
				if _current_ceramic():
					preview.text="Hide warning preview" if sample.visible else "Preview warnings"
					preview.accessibility_description=("Expanded" if sample.visible else "Collapsed")+" · sample only; not saved."
					preview.tooltip_text=preview.accessibility_description
					# At the two largest UI scales the opener can be visible
					# while the actual warning artwork is fully below the fold.
					# Reveal the existing sample after layout without stealing
					# focus, moving fixed navigation, or changing preferences.
					if sample.visible:CampaignFitView.reveal_disclosure_item(_menu_scroll,preview,sample.get_node("RailPreview") as Control,true))
			_settings_section(body,"Motion & effects","display")
			for key: String in ["Reduced flash","Reduced shake","Background Motion"]:
				var flags := values.duplicate()
				flags[key] = values.get(key, access.Preferences.DEFAULTS[key])
				_setting_toggle(body,key,"",flags)
			_setting_slider(body,"Background Brightness","Dim scenery without hiding threats.",values.get("Background Brightness",100),20.0)
			var effect_levels:Array=access.Preferences.EFFECT_LEVELS
			var effects:=_display_choice(body,"Decorative effects" if _current_ceramic() else "Gameplay effects","GameplayEffects",effect_levels,values.get("Gameplay Effects","Standard"),"Low reduces decoration; attack warnings stay." if _current_ceramic() else "")
			effects.item_selected.connect(func(index: int):
				if not _set_value("Gameplay Effects",effect_levels[index]):
					if _current_ceramic():effects.select(effect_levels.find(get_node("/root/LocalProfile").profile.settings.get("Gameplay Effects","Standard")))
					else:_settings("Accessibility","GameplayEffects"))
		"Audio":
			var help := {"Music":"","Effects":"","Warning Signals":"Follows Effects until adjusted." if _current_ceramic() and not values.has("Warning Signals") else "Independent of effects."}
			var audition:Node
			if _current_ceramic():
				audition=preload("res://rc/audio_audition.gd").new()
				audition.name="AudioAudition"
				body.add_child(audition)
			for bus: String in access.BUSES:
				_setting_slider(body,bus,help.get(bus,""),access.Preferences.effective(values,bus),0.0,audition)
	var reset := _button("Restore %s defaults"%settings_page if _current_ceramic() else "Restore defaults",_restore)
	reset.name = ("Restore " + settings_page + " defaults").to_pascal_case()
	RCConsole.action(reset,_scale_percent,"secondary","restart",true)
	reset.disabled = settings_page == "Display" and not display.available()
	options.add_child(message)
	if _current_ceramic():
		# Keep page navigation, Back and save feedback reachable while large-scale settings scroll.
		options.move_child(message,3)
		message.name="SettingsFeedback"
		_settings_feedback("")
		# Display proposals must not require scrolling past every field
		# to reach their existing reversible Apply action.
		var pinned_count:=4
		var display_apply:=body.find_child("ApplyDisplay",true,false) as Button
		if settings_page=="Display" and display_apply!=null:
			display_apply.reparent(options,false)
			options.move_child(display_apply,4)
			pinned_count+=1
		_pin_fit_header(pinned_count,"SettingsBody")
	var focus := body.find_child(focus_name,true,false) as Control if not focus_name.is_empty() else null
	if focus==null and _current_ceramic() and focus_name==String(reset.name):focus=reset
	if focus == null: focus = tabs.get_node("OptionsPage" + settings_page) as Control
	focus.grab_focus()
	# A successful binding capture rebuilds the entire pinned Controls
	# body. Its first focus request precedes the final container layout;
	# at larger scales a valid focused row can remain below the viewport.
	# Reveal the same row after layout only while it still has focus.
	if _current_ceramic() and settings_page=="Controls" and not focus_name.is_empty() and focus is Button and String(focus.name).begins_with("Binding"):
		CampaignFitView.reveal_disclosure_item(_menu_scroll,focus as Button,focus,true)


func _settings_section(parent:Control,title:String,kind:String)->void:
	var row:=HBoxContainer.new()
	row.name="SettingsSection"+title.to_pascal_case().replace("&","").replace(" ","")
	row.add_theme_constant_override("separation",8)
	parent.add_child(row)
	var icon:=TextureRect.new()
	icon.texture=RCConsole.glyph(kind)
	icon.custom_minimum_size=Vector2.ONE*roundi(19*_scale_percent/100.0)
	icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(icon)
	var label:=_display_label(row,title)
	if _current_ceramic():label.name="SettingSectionLabel"
	label.add_theme_color_override("font_color",Color.WHITE if get_node("/root/LocalProfile").profile.settings.get("High contrast",false) else RCConsole.CYAN)
	label.size_flags_horizontal=Control.SIZE_EXPAND_FILL


func _add_warning_preview(body: Control, values: Dictionary) -> void:
	_display_label(body, "Rail warning preview · sample only (does not change your settings)")
	var preview := Preview.new()
	preview.name = "RailPreview"
	preview.visual = values.duplicate(true)
	body.add_child(preview)
	var sample_flags:Dictionary={}
	for key in ["High contrast", "Warning outlines"]:
		var toggle := CheckButton.new()
		toggle.text = "Preview " + key.to_lower()
		toggle.button_pressed = values.get(key, false)
		body.add_child(toggle)
		if _current_ceramic():
			toggle.name="Preview"+key.to_pascal_case()
			sample_flags[key]=toggle
		toggle.toggled.connect(func(on: bool):
			preview.visual[key] = on
			preview.queue_redraw())
	var sample := HSlider.new()
	if _current_ceramic():sample.scrollable=false
	sample.name = "PreviewBrightness"
	if _current_ceramic():
		sample.accessibility_name="Warning preview brightness"
		sample.accessibility_description="Changes the warning sample only; not saved."
		sample.tooltip_text=sample.accessibility_description
	sample.min_value = 20
	sample.max_value = 100
	sample.value = values.get("Background Brightness", 100)
	var readout:Label
	if _current_ceramic():
		readout=_display_label(body,"Sample brightness · %d%%"%roundi(sample.value))
		readout.name="WarningPreviewBrightnessReadout"
		readout.add_theme_color_override("font_color",Color.WHITE if values.get("High contrast",false) else RCConsole.TEXT)
	body.add_child(sample)
	sample.value_changed.connect(func(level: float):
		if is_instance_valid(readout):readout.text="Sample brightness · %d%%"%roundi(level)
		preview.visual["Background Brightness"] = level
		preview.queue_redraw())

	if _current_ceramic():
		# First disclosure follows the actually saved settings. After that,
		# sample-only controls remain independent, including across reopen.
		var first_open:={"pending":true}
		body.visibility_changed.connect(func():
			if not body.visible or not body.is_visible_in_tree() or not first_open.pending:return
			first_open.pending=false
			var access:=get_node("/root/Access")
			var saved:Dictionary=access.Preferences.sanitized(get_node("/root/LocalProfile").profile.settings)
			for key:String in sample_flags:
				var on:bool=access.Preferences.effective(saved,key)
				(sample_flags[key] as CheckButton).set_pressed_no_signal(on)
				preview.visual[key]=on
			var brightness:float=access.Preferences.effective(saved,"Background Brightness")
			sample.set_value_no_signal(brightness)
			preview.visual["Background Brightness"]=brightness
			if is_instance_valid(readout):readout.text="Sample brightness · %d%%"%roundi(brightness)
			preview.queue_redraw())


func _display_label(parent: Control, content: String) -> Label:
	var label := Label.new()
	label.text = content
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label


func _display_choice(parent: Control, title: String, node_name: String, choices: Array, selected: Variant, help := "") -> OptionButton:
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
	if private: _setting_row(parent, title, help, item)
	else: parent.add_child(item)
	return item


func _display_page(body: Control) -> void:
	if _current_ceramic():
		_settings_section(body,"Current display","display")
	display_effective = _display_label(body, display.effective_label())
	display_effective.name = "DisplayEffective"
	if not display.message.is_empty():
		_display_label(body, display.message)
	if not display.available():
		return
	display_draft = display.effective()
	_settings_section(body,"Proposed window" if _current_ceramic() else "Window","display")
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
	_settings_section(body,"Proposed performance" if _current_ceramic() else "Performance","settings")
	var sync := CheckButton.new()
	sync.name = "DisplayVSync"
	sync.button_pressed = display_draft.vsync
	sync.text = ("On" if sync.button_pressed else "Off") if _current_ceramic() else "VSync"
	sync.toggled.connect(func(on: bool):
		display_draft.vsync = on
		if _current_ceramic():sync.text="On" if on else "Off")
	if private: _setting_row(body, "Vertical sync", "Reduce screen tearing.", sync)
	else: body.add_child(sync)
	var cap := _display_choice(body, "Frame limit", "DisplayFrameCap", display.Policy.CAPS, display_draft.frame_cap)
	cap.item_selected.connect(func(index: int): display_draft.frame_cap = cap.get_item_metadata(index))
	_display_label(body, "Apply previews your choices. Keep saves; Revert restores." if _current_ceramic() else "Apply to preview. Keep to save.")
	var apply_button := _button("Apply display settings", func(): _apply_display(display_draft.duplicate(true)), body)
	apply_button.name = "ApplyDisplay"
	RCConsole.action(apply_button,_scale_percent,"primary","display",true)
	if _current_ceramic():
		apply_button.accessibility_name="Apply display settings"
		apply_button.accessibility_description="Preview proposed settings. Keep saves; Revert restores."
		apply_button.tooltip_text=apply_button.accessibility_description
		RCConsole.require_full_caption(apply_button)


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
	_heading("Settings" if _current_ceramic() else "Options")
	_display_label(options, "Applying display settings…")
	await display.begin(candidate)
	_settings("Display")


func _display_confirmation() -> void:
	if _current_ceramic(): _private_text("PREVIEW · NOT SAVED",20,RCConsole.AMBER)
	_display_label(options, display.effective_label())
	_display_label(options, "Keep these display settings?")
	display_countdown = _display_label(options, "Revert in %d seconds" % display.remaining_seconds())
	display_countdown.name = "DisplayCountdown"
	var keep:=_button("Keep Display Settings", display.keep)
	var revert:=_button("Revert", display.revert)
	if _current_ceramic():
		RCConsole.action(keep,_scale_percent,"primary","confirm",true)
		RCConsole.action(revert,_scale_percent,"back","",true)
	# Safe fallback remains the default keyboard focus.
	revert.grab_focus()


func _display_finished() -> void:
	if settings_open and settings_page == "Display":
		_settings("Display")


func _settings_feedback(text:String,success:=false)->void:
	message.text=text
	if not _current_ceramic() or not settings_open:return
	if capture.is_empty() and message.get_parent()!=options:
		message.reparent(options,false)
		options.move_child(message,3)
	message.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	message.add_theme_color_override("font_color",RCConsole.CYAN if success else RCConsole.AMBER)
	message.add_theme_font_size_override("font_size",roundi(16*_scale_percent/100.0))
	message.visible=not text.is_empty()

func _capture(action: String) -> void:
	capture = action
	_settings_feedback("Press a key or mouse button. Esc or controller B cancels." if _current_ceramic() else "Press a key or mouse button. Escape cancels.")
	if _current_ceramic():
		var back:=options.get_node_or_null("Back") as Button
		if back!=null and not back.has_meta("capture_original_ui"):
			back.set_meta("capture_original_ui",{"text":back.text,"tooltip":back.tooltip_text,"name":back.accessibility_name,"description":back.accessibility_description})
			back.text="Cancel binding"
			back.tooltip_text="Cancel this binding capture without saving."
			back.accessibility_name=back.text
			back.accessibility_description=back.tooltip_text
		var binding:=options.find_child("Binding"+action.to_pascal_case(),true,false) as Button
		if binding!=null:
			var card:=binding.get_parent().get_parent() as PanelContainer
			if card!=null:
				var body:=card.get_parent()
				message.reparent(body,false)
				body.move_child(message,card.get_index()+1)
				message.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
				message.add_theme_color_override("font_color",RCConsole.AMBER)
				message.add_theme_font_size_override("font_size",roundi(16*_scale_percent/100.0))
				_ensure_settings_feedback_visible.call_deferred()


func _cancel_binding_capture()->void:
	var action:=capture
	capture=""
	_settings_feedback("")
	if not _current_ceramic():return
	var back:=options.get_node_or_null("Back") as Button
	if back!=null and back.has_meta("capture_original_ui"):
		var old:Dictionary=back.get_meta("capture_original_ui")
		back.text=old.text;back.tooltip_text=old.tooltip;back.accessibility_name=old.name;back.accessibility_description=old.description
		back.remove_meta("capture_original_ui")
	var binding:=options.find_child("Binding"+action.to_pascal_case(),true,false) as Button
	if is_instance_valid(binding) and binding.is_visible_in_tree():binding.grab_focus()

func _ensure_settings_feedback_visible()->void:
	if is_instance_valid(message) and message.visible and _menu_scroll.is_ancestor_of(message):
		_menu_scroll.ensure_control_visible(message)


func _restore() -> void:
	if settings_page == "Display":
		_apply_display(display.default_config())
		return
	var reset_name:=("Restore "+settings_page+" defaults").to_pascal_case() if _current_ceramic() else ""
	if get_node("/root/Access").reset_page(settings_page):
		if settings_page == "Controls" and _core_controls_active():
			get_parent()._refresh_fire_mode()
		if settings_page == "Accessibility" and combat:
			get_parent().apply_ui_scale()
			apply_pause_scale()
		_settings(settings_page,reset_name)
		if _current_ceramic():_settings_feedback(settings_page+" defaults restored.",true)
	else:
		_settings_feedback("Save failed. Try again.")
	if _current_ceramic():
		var reset:=options.find_child(reset_name,true,false) as Button
		if reset!=null:CampaignFitView.reveal_disclosure_item(_menu_scroll,reset,reset,true)

func _set_value(key: String, value: Variant) -> bool:
	var values: Dictionary = get_node("/root/LocalProfile").profile.settings.duplicate()
	values[key] = value
	if get_node("/root/Access").save(values):
		if _current_ceramic() and settings_open:_settings_feedback("")
		return true
	_settings_feedback("Save failed. Try again.")
	return false


func _input(event: InputEvent) -> void:
	if _capture_cancel_mouse_held and event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		_capture_cancel_mouse_held=false
		if not event.pressed:
			get_viewport().set_input_as_handled()
			return
	# B is a menu action, never a new steering, firing or unpaused-flight
	# binding. A popup gets first refusal, just like Escape.
	var menu_cancel:bool=_current_ceramic() and (event is InputEventJoypadButton or event is InputEventKey) and event.is_action_pressed("ui_cancel") and not event.is_echo()
	# Native keyboard focus movement and real menu pointer targets also
	# take priority over a matching flight shortcut. Capture and a live
	# unpaused sortie retain their original input authority.
	if _current_ceramic() and capture.is_empty() and panel.visible and not menu_cancel and event.is_action("drill_pause"):
		var menu_input:=preload("res://ui/menu_input.gd")
		if menu_input.owns_navigation_key(panel,event) or menu_input.owns_left_pointer(panel,event):return
	# A valid remapped pause key may also be UI Accept (e.g. Enter).
	# A real focused button in the open menu owns both Accept press and
	# release; native confirmation consumes other pause events while pending.
	# Never give binding capture or an unpaused sortie a new input behavior.
	if _current_ceramic() and capture.is_empty() and panel.visible and event is InputEventKey and not menu_cancel and not event.is_echo() and event.is_action("drill_pause") and event.is_action("ui_accept"):
		var accept_focus:=get_viewport().gui_get_focus_owner()
		if _fit_launch_pending and accept_focus==_fit_launch:
			get_viewport().set_input_as_handled()
			return
		if accept_focus is BaseButton and not accept_focus.disabled and accept_focus.is_visible_in_tree() and panel.is_ancestor_of(accept_focus):return
	# The wheel is a valid gameplay pause binding, but a visible overflowing
	# menu body must receive wheel scrolling before that binding can cancel
	# a fitting, leave Settings, or resume a paused flight.
	if _current_ceramic() and capture.is_empty() and not (settings_open and (display.previewing or display.busy)) and panel.visible and event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and event.is_action_pressed("drill_pause") and _menu_scroll.is_visible_in_tree():
		var wheel_local:=_menu_scroll.make_input_local(event) as InputEventMouseButton
		var bar:=_menu_scroll.get_v_scroll_bar()
		if bar.max_value>bar.page+1.0 and Rect2(Vector2.ZERO,_menu_scroll.size).has_point(wheel_local.position):return
	# A remapped flight pause may be a digit or editing key. While the
	# actual Hangar text editor owns focus, let that key reach the editor;
	# Escape and controller B still explicitly cancel the fitting.
	if _current_ceramic() and _is_private_fit() and not settings_open and capture.is_empty() and event is InputEventKey and not menu_cancel and event.is_action_pressed("drill_pause"):
		var focused:=get_viewport().gui_get_focus_owner()
		if focused is LineEdit and focused.editable and options.is_ancestor_of(focused):return
	if _current_ceramic() and capture.is_empty() and event.is_pressed() and not event.is_echo() and (event.is_action("ui_cancel") or event.is_action("drill_pause")):
		# Escape closes a picker first, not its entire Hangar/settings page.
		for picker in options.find_children("*","OptionButton",true,false):
			if picker.get_popup().visible:return
	if settings_open and (display.previewing or display.busy):
		if menu_cancel or (event is InputEventKey and event.pressed and not event.is_echo() and (event.keycode == KEY_ESCAPE or event.physical_keycode == KEY_ESCAPE)):
			get_viewport().set_input_as_handled()
			if display.previewing:
				display.revert()
		elif event.is_action("drill_pause"):
			get_viewport().set_input_as_handled()
		return
	if capture != "":
		if _current_ceramic() and event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
			var back:=options.get_node_or_null("Back") as Button
			if back!=null and back.is_visible_in_tree():
				var local:=back.make_input_local(event) as InputEventMouseButton
				if Rect2(Vector2.ZERO,back.size).has_point(local.position):
					get_viewport().set_input_as_handled()
					_capture_cancel_mouse_held=true
					_cancel_binding_capture()
					return
		if _current_ceramic() and event is InputEventJoypadButton:
			# Capture remains keyboard/mouse only. Do not let A activate a
			# second control or bind B to a gameplay command.
			get_viewport().set_input_as_handled()
			if menu_cancel:
				_cancel_binding_capture()
			return
		if not (event is InputEventKey or event is InputEventMouseButton):
			return
		get_viewport().set_input_as_handled()
		if not event.is_pressed() or event.is_echo():
			return
		if event is InputEventKey and (event.keycode == KEY_ESCAPE or event.physical_keycode == KEY_ESCAPE):
			_cancel_binding_capture()
			return
		var core_controls := _core_controls_active()
		for action in get_node("/root/Access").ACTIONS:
			if action != capture and event.is_action(_controls_action(action)):
				if _current_ceramic() and action in ["drill_restart","drill_hitboxes"]:
					_settings_feedback(("Restart sortie" if action=="drill_restart" else "Contact overlay")+" is reserved. Choose another input, or cancel with Esc / controller B.")
					_ensure_settings_feedback_visible.call_deferred()
					return
				var caption:String={"steer_left":"Move left","steer_right":"Move right","primary_fire":"Primary weapon","secondary_fire":"Secondary weapon","drill_pause":"Pause / Resume"}.get(action,action.capitalize()) if _current_ceramic() else action.capitalize()
				_settings_feedback("Already used by %s. Choose another input." % caption)
				if _current_ceramic():_ensure_settings_feedback_visible.call_deferred()
				return
		var settings: Dictionary = get_node("/root/Access").Preferences.sanitized(get_node("/root/LocalProfile").profile.settings)
		var bindings: Dictionary = settings.get(capture, {}).duplicate()
		if event is InputEventKey:
			var captured_key:int=event.physical_keycode if event.physical_keycode else event.keycode
			# Zero is a historical save sentinel, not a new usable input.
			# Reject identities the existing sanitizer cannot preserve before
			# saving, so capture remains retryable and the old binding survives.
			if _current_ceramic() and (captured_key==0 or not get_node("/root/Access").Preferences._valid_key(captured_key)):
				_settings_feedback("Input not recognized. Choose another key or mouse button.")
				_ensure_settings_feedback_visible.call_deferred()
				return
			bindings["key"] = captured_key
		else:
			var captured_button:int=event.button_index
			# Extended button identities beyond the supported persisted range
			# must not erase the existing pointer binding during sanitization.
			if _current_ceramic() and (captured_button<=MOUSE_BUTTON_NONE or captured_button>MOUSE_BUTTON_XBUTTON2):
				_settings_feedback("Input not recognized. Choose another key or mouse button.")
				_ensure_settings_feedback_visible.call_deferred()
				return
			bindings["mouse"] = captured_button
		if _set_value(capture, bindings):
			if core_controls:
				get_parent()._refresh_fire_mode()
			get_node("/root/Access").require_fresh_confirm()
			_settings("Controls", "Binding" + capture.to_pascal_case())
	elif settings_open and panel.visible and (menu_cancel or (_current_ceramic() and event.is_action_pressed("drill_pause") and not event.is_echo()) or (event is InputEventKey and event.pressed and not event.is_echo() and (event.keycode == KEY_ESCAPE or event.physical_keycode == KEY_ESCAPE))):
		get_viewport().set_input_as_handled()
		_menu(true)
	elif event.is_action_pressed("drill_pause") or (menu_cancel and (_is_private_title() or selector or internal_practice_briefing or (combat and panel.visible))):
		if _current_ceramic() and internal_practice_briefing and not settings_open:
			get_viewport().set_input_as_handled()
			_leave_practice()
			return
		if _is_private_title() and not settings_open and _private_page != "title":
			get_viewport().set_input_as_handled()
			_private_open("title", "Campaign" if _private_page == "campaign" else "Extras")
			return
		if selector:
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
