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
	var scroll := ScrollContainer.new();scroll.follow_focus=true;scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;base.add_child(scroll);scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left=28;scroll.offset_top=20;scroll.offset_right=-28;scroll.offset_bottom=-20
	page = VBoxContainer.new();page.size_flags_horizontal=Control.SIZE_EXPAND_FILL;page.add_theme_constant_override("separation",10);scroll.add_child(page)
	var scale: int = get_node("/root/LocalProfile").profile.settings.get("UI scale",100)
	ThemeRC.apply(page,scale)
	_label("TEST LAB · No progress or records")
	_label("Choose real candidate combat or a boss-only practice. All fittings are temporary loaners. Nothing unlocks in your campaign.")
	mode = _choice("Mode",Lab.MODES)
	sector = _choice("Sector",Normal.CHAIN)
	boss = CheckButton.new();boss.text="Boss-only practice (no full-route budget)";page.add_child(boss)
	_label("Entry weapon tier")
	rank=SpinBox.new();rank.min_value=1;rank.max_value=10;rank.value=3;rank.step=1;page.add_child(rank)
	for slot in ["primary","secondary","utility"]:
		pickers[slot] = _choice(slot.capitalize(),Fit.Modules.SLOT_MODULES[slot])
	pickers.secondary_path = _choice("Secondary path",Fit.PATHS)
	pickers.utility_path = _choice("Utility path",Fit.PATHS)
	status=Label.new();status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;page.add_child(status)
	launch=Button.new();launch.text="Launch test";page.add_child(launch);launch.pressed.connect(_launch)
	var back:=Button.new();back.text="Back to Extras";page.add_child(back);back.pressed.connect(func():get_node("/root/PrivateCoreBoot").return_to_extras())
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
		picker.add_item(String(id).capitalize());picker.set_item_metadata(picker.item_count-1,id)
	page.add_child(picker)
	return picker

func _mode_changed() -> void:
	var selected:String=mode.get_selected_metadata()
	rank.max_value=15 if selected=="Expert" else 10
	if selected=="Bullet Hell": sector.select(Normal.CHAIN.size()-1)
	sector.disabled=selected=="Bullet Hell"
	_refresh()

func draft() -> Dictionary:
	var next:=Fit.current_draft(store)
	for slot in ["primary","secondary","utility"]: next.gear[slot]=pickers[slot].get_selected_metadata()
	next.secondary_path=pickers.secondary_path.get_selected_metadata()
	next.utility_path=pickers.utility_path.get_selected_metadata()
	return next

func _refresh() -> void:
	var info:=Fit.inspect(store,sector.get_selected_metadata(),draft(),true)
	status.text="Ready · no campaign progress" if info.ok else info.reason
	launch.disabled=not info.ok

func _launch() -> void:
	var chosen:String=mode.get_selected_metadata()
	var route:String=sector.get_selected_metadata()
	var recipe:=""
	if not boss.button_pressed:
		recipe="r30_expert" if chosen=="Expert" else ("r30_bullet_full" if chosen=="Bullet Hell" else preload("res://combat/pressure/rc2_dynamic_library.gd").NormalRecipes[route])
	var scene:=Lab.mount(store,chosen,route,int(rank.value),draft(),boss.button_pressed,recipe)
	if scene==null:
		status.text="Unavailable test fitting or source";return
	scene._rc2_integrated_recovery=not boss.button_pressed
	scene._rc2_boss_practice=boss.button_pressed and chosen!="Expert"
	get_tree().change_scene_to_node(scene)
