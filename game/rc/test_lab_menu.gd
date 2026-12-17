extends CanvasLayer
const Lab := preload("res://rc/test_lab.gd")
const Fit := preload("res://profile/core_fit_contract.gd")
const Normal := preload("res://profile/normal_campaign_session.gd")
const ThemeRC := preload("res://rc/console_theme.gd")
var store: Node
var mode: OptionButton
var sector: OptionButton
var rank: SpinBox
var boss: CheckButton
var pickers := {}
var status: Label
var launch: Button
var page: VBoxContainer

func _ready() -> void:
	store = get_node("/root/PrivateCoreBoot").lab_store()
	if store == null:
		get_tree().quit(2)
		return
	var base := ColorRect.new();base.color=Color("08131f");add_child(base);base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ThemeRC.backdrop(base)
	var frame := VBoxContainer.new()
	frame.add_theme_constant_override("separation", 10)
	base.add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.offset_left = 28
	frame.offset_top = 20
	frame.offset_right = -28
	frame.offset_bottom = -20
	var scale: int = get_node("/root/LocalProfile").profile.settings.get("UI scale",100)
	ThemeRC.apply(frame, scale)
	var title := Label.new()
	title.text = "TEST LAB"
	title.add_theme_font_size_override("font_size", roundi(28 * scale / 100.0))
	title.add_theme_color_override("font_color", ThemeRC.CYAN)
	frame.add_child(title)
	var badge := Label.new()
	badge.text = "Practice only · no campaign progress or records"
	badge.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	badge.add_theme_color_override("font_color", ThemeRC.MUTED)
	frame.add_child(badge)
	var scroll := ScrollContainer.new()
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_child(scroll)
	page = VBoxContainer.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation", 8)
	scroll.add_child(page)
	_label("Encounter")
	mode = _choice("Mode",Lab.DISPLAY_MODES)
	sector = _choice("Sector",Normal.CHAIN)
	boss = CheckButton.new();boss.text="Boss only";page.add_child(boss)
	_label("Entry weapon tier")
	rank=SpinBox.new();rank.min_value=1;rank.max_value=20;rank.value=3;rank.step=1;page.add_child(rank)
	_label("Loaner equipment")
	for slot in ["primary","secondary","utility"]:
		pickers[slot] = _choice(slot.capitalize(),Fit.Modules.SLOT_MODULES[slot])
	pickers.secondary_path = _choice("Secondary path",Fit.PATHS)
	pickers.utility_path = _choice("Utility path",Fit.PATHS)
	status = Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.add_theme_color_override("font_color", ThemeRC.AMBER)
	frame.add_child(status)
	var actions := HFlowContainer.new()
	actions.add_theme_constant_override("h_separation", 8)
	frame.add_child(actions)
	launch = Button.new()
	launch.text = "Launch test"
	ThemeRC.action(launch, scale, "primary", "forward")
	actions.add_child(launch)
	launch.pressed.connect(_launch)
	var back := Button.new()
	back.text = "Back to Extras"
	ThemeRC.action(back, scale, "back")
	actions.add_child(back)
	actions.move_child(back, 0)
	launch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.pressed.connect(func():get_node("/root/PrivateCoreBoot").return_to_extras())
	mode.item_selected.connect(func(_i):_mode_changed())
	sector.item_selected.connect(func(_i):_refresh())
	for picker in pickers.values():picker.item_selected.connect(func(_i):_refresh())
	_mode_changed();mode.grab_focus()

func _label(text:String) -> void:
	var label:=Label.new();label.text=text;label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;page.add_child(label)

func _choice(title:String, ids:Array) -> OptionButton:
	_label(title)
	var picker:=OptionButton.new();picker.fit_to_longest_item=false
	for id in ids:
		var label_text := String(id) if ids == Lab.DISPLAY_MODES else String(id).capitalize()
		picker.add_item(label_text)
		picker.set_item_metadata(picker.item_count-1,id)
	page.add_child(picker)
	return picker

func _mode_changed() -> void:
	var selected:String=mode.get_selected_metadata()
	rank.max_value=30 if selected in ["Expert","Expert Bullet Hell"] else 20
	sector.disabled=false
	_refresh()

func draft() -> Dictionary:
	var next:=Fit.current_draft(store)
	for slot in ["primary","secondary","utility"]: next.gear[slot]=pickers[slot].get_selected_metadata()
	next.secondary_path=pickers.secondary_path.get_selected_metadata()
	next.utility_path=pickers.utility_path.get_selected_metadata()
	return next

func _refresh() -> void:
	var info:=Fit.inspect(store,sector.get_selected_metadata(),draft(),true)
	status.text="" if info.ok else info.reason
	status.visible=not info.ok
	launch.disabled=not info.ok

func _launch() -> void:
	var chosen:String=mode.get_selected_metadata()
	var route:String=sector.get_selected_metadata()
	var scene:=Lab.mount_current(store,chosen,route,int(rank.value),draft(),boss.button_pressed)
	if scene==null:
		status.text="Unavailable test fitting or source"
		status.show()
		return
	get_tree().change_scene_to_node(scene)
