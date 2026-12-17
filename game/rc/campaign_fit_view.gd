extends RefCounted

## Shared current campaign presentation. This layer cannot verify,
## change ownership, save, or launch equipment; the calling mode owns that.
const Preview := preload("res://rc/fit_preview.gd")
const Fit := preload("res://profile/core_fit_contract.gd")
const Console := preload("res://rc/console_theme.gd")

static func preview_row(parent: BoxContainer, scale_percent: int, rank: int, on_rank: Callable = Callable()) -> Dictionary:
	var arrangement: BoxContainer = HBoxContainer.new() if scale_percent == 100 else VBoxContainer.new()
	arrangement.add_theme_constant_override("separation",14)
	parent.add_child(arrangement)
	var visual := VBoxContainer.new()
	visual.custom_minimum_size.x = 240 if scale_percent==100 else 0
	visual.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arrangement.add_child(visual)
	var heading := _label(visual,"Fitted ship",scale_percent)
	heading.add_theme_color_override("font_color",Console.CYAN)
	var fitted := Preview.new()
	fitted.name = "FitPreview"
	visual.add_child(fitted)
	var spinner := SpinBox.new()
	spinner.name = "PreviewWeaponTier"
	spinner.min_value = 1
	spinner.max_value = 30
	spinner.value = clampi(rank,1,30)
	visual.add_child(spinner)
	_label(visual,"Preview only",scale_percent)
	var feature := _label(visual,"",scale_percent)
	fitted.tier_preview_changed.connect(func(value:String):feature.text=value)
	fitted.set_preview_tier(int(spinner.value))
	spinner.value_changed.connect(func(value:float):
		fitted.set_preview_tier(int(value))
		if on_rank.is_valid():on_rank.call(int(value)))
	_label(visual,"Dashed = delayed fire",scale_percent)
	var equipment:=VBoxContainer.new()
	equipment.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	arrangement.add_child(equipment)
	return {"preview":fitted,"equipment":equipment}

static func _label(box:BoxContainer,text:String,scale_percent:int)->Label:
	var label:=Label.new()
	label.text=text
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size",int(16*scale_percent/100.0))
	box.add_child(label)
	return label

static func owned_options(picker:OptionButton,slot:String,owned:Array,selected:String)->void:
	picker.clear()
	picker.fit_to_longest_item=false
	for id in Fit.Modules.SLOT_MODULES[slot]:
		var unlocked:bool=id in owned
		picker.add_item(String(id).capitalize()+("" if unlocked else " · locked"))
		var last:=picker.item_count-1
		picker.set_item_metadata(last,id)
		picker.set_item_disabled(last,not unlocked)
		if id==selected:picker.select(last)
	if selected not in Fit.Modules.SLOT_MODULES[slot]:
		picker.add_item("Unavailable saved module")
		var last:=picker.item_count-1
		picker.set_item_metadata(last,selected)
		picker.set_item_disabled(last,true)
		picker.select(last)

static func fit_source(store:Node,carried:Dictionary,selected:int)->OptionButton:
	var picker:=OptionButton.new()
	picker.name="FitSource"
	picker.fit_to_longest_item=false
	picker.add_item("Equipped gear")
	picker.set_item_metadata(0,-1)
	if not carried.is_empty():
		picker.add_item("Previous fit")
		picker.set_item_metadata(1,-2)
		if selected==-2:picker.select(1)
	for index in store.profile.preset_slots.size():
		var preset:Variant=store.profile.preset_slots[index]
		if preset==null:continue
		picker.add_item("Preset: "+preset.name)
		var last:=picker.item_count-1
		picker.set_item_metadata(last,index)
		if selected==index:picker.select(last)
	return picker

static func source_draft(store:Node,source:int,carried:Dictionary)->Dictionary:
	if source==-2:return carried.duplicate(true)
	if source==-1:return Fit.current_draft(store)
	return Fit.preset_draft(store,source)
