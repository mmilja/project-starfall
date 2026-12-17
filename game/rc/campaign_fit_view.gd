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
		picker.add_item(module_label(id)+("" if unlocked else " · locked"))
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

## Derive disabled rows from the exact launch contract; never replace the
## selected path or rewrite carried gear when a pair becomes incompatible.
static func utility_options(picker: OptionButton, store: Node, route: String, draft: Dictionary) -> void:
	var utility: String = draft.gear.utility
	var chosen := draft.get("utility_path", "Stock") as String
	var descriptors: Array = Fit.UTILITY_LABELS.get(utility, ["Unavailable", "Unavailable"])
	for i in Fit.PATHS.size():
		var path: String = Fit.PATHS[i]
		var candidate := draft.duplicate(true)
		candidate.utility_path = path
		var proof := Fit.inspect(store, route, candidate, true)
		var desc: String = "No utility bonus" if i == 0 else descriptors[i-1]
		picker.set_item_disabled(i, not proof.ok)
		picker.set_item_text(i, path + " · " + desc + ("" if proof.ok else " · unavailable"))
		picker.get_popup().set_item_tooltip(i, utility_path_help(utility, path) if proof.ok else utility_incompatibility(draft, proof.reason))
	picker.fit_to_longest_item = false
	picker.tooltip_text = utility_path_help(utility, chosen)

static func module_label(id: String) -> String:
	return Fit.Utility.LABELS.get(id, id.replace("_", " ").capitalize())

static func utility_incompatibility(draft: Dictionary, fallback: String) -> String:
	var id: String = draft.gear.utility
	var path: String = draft.utility_path
	if id == Fit.Utility.Focus.ID and draft.gear.primary == "threadbeam":
		return "Focus Lens changes projectile spread. It cannot change Threadbeam’s ray."
	if id == Fit.Utility.Vector.ID and draft.gear.primary == "threadbeam":
		return "Vector Lens steers projectiles. It cannot change Threadbeam’s ray."
	if id == Fit.Utility.Induction.ID and (draft.secondary_path != "Stock" or not Fit.Utility.Induction.supports(draft.gear.secondary)):
		return "Induction Coil needs Stock Missile Burst, Warden Rack, Rail Capacitor or Signal Dart."
	if path not in Fit.UTILITY_PATHS.get(id, []):
		if id == Fit.Utility.SHIELD:
			return "Choose B for easier shield pickup collection. Shield capacity stays at three."
		if path == "Stock" and id in Fit.UTILITY_PATHS:
			return "Choose A or B to use " + module_label(id) + " in Core."
	return fallback

static func utility_path_help(id: String, path: String) -> String:
	if path == "Stock":
		return "Neutral fit. No utility bonus; shields come from pickups."
	var first := path == "A"
	match id:
		Fit.Utility.RIG: return "Reach weapon upgrades from farther away." if first else "Reach ammo and score pickups from farther away."
		Fit.Utility.ENGINE: return "Faster steering even while firing." if first else "Faster transit; fire to slow down for tighter steering."
		Fit.Utility.Focus.ID: return "Tighten your projectile spread." if first else "Widen projectile spread as the utility ranks up."
		Fit.Utility.Vector.ID: return "Bias projectiles with your sideways motion." if first else "Bias projectiles against your motion at higher utility ranks."
		Fit.Utility.SHIELD: return "Collect shield pickups from farther away. No extra slot."
		Fit.Utility.Induction.ID: return "Compatible stock secondary shots fly faster but lose reach at higher ranks." if first else "Compatible stock secondary shots gain reach but slow down at higher ranks."
		Fit.Utility.FLUX: return "Weapon upgrades fall more slowly as the utility ranks up." if first else "Weapon upgrades fall faster at higher ranks."
		Fit.Utility.SUPPLY: return "Secondary ammo falls more slowly." if first else "Secondary ammo falls faster and gains pickup reach as the utility ranks up."
	return "No Core utility effect."
