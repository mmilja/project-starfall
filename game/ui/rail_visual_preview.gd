extends Control

const Rail := preload("res://combat/encounters/rail_pulse.gd")
const RCConsole := preload("res://rc/console_theme.gd")
const SCENERY_PATH := "res://art/dead_colony/foundry.svg"
var _scenery: Texture2D
var visual := {}
var rail := Rail.new()


func _ready() -> void:
	# This sample is only instantiated by Accessibility, not the title.
	_scenery = load(SCENERY_PATH) as Texture2D
	custom_minimum_size = Vector2(0, 146)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	rail.left = 0
	rail.right = 440
	rail.escape_x = 570


func _draw() -> void:
	var zoom := Vector2(size.x / 720.0, size.y / 240.0)
	draw_set_transform(Vector2.ZERO, 0, zoom)
	var brightness: float = visual.get("Background Brightness", 100.0) / 100.0
	draw_texture_rect(_scenery, Rect2(0, 0, 720, 240), false, Color(brightness, brightness, brightness))
	rail.draw(self, 240, false, visual)
	draw_set_transform(Vector2.ZERO)


## Mount the sample and its unsaved controls inside the Settings disclosure.
func mount(body: Control, values: Dictionary, ceramic: bool, make_label: Callable) -> void:
	self.name = "RailPreview"
	self.visual = values.duplicate(true)
	body.add_child(self)
	var sample_flags:Dictionary={}
	for key in ["High contrast", "Warning outlines"]:
		var toggle := CheckButton.new()
		toggle.text = "Preview " + key.to_lower()
		toggle.button_pressed = values.get(key, false)
		body.add_child(toggle)
		if ceramic:
			toggle.name="Preview"+key.to_pascal_case()
			sample_flags[key]=toggle
		toggle.toggled.connect(func(on: bool):
			self.visual[key] = on
			self.queue_redraw())
	var sample := HSlider.new()
	if ceramic:sample.scrollable=false
	sample.name = "PreviewBrightness"
	if ceramic:
		sample.accessibility_name="Warning preview brightness"
		sample.accessibility_description="Changes the warning sample only; not saved."
		sample.tooltip_text=sample.accessibility_description
	sample.min_value = 20
	sample.max_value = 100
	sample.value = values.get("Background Brightness", 100)
	var readout:Label
	if ceramic:
		readout=make_label.call(body,"Sample brightness · %d%%"%roundi(sample.value))
		readout.name="WarningPreviewBrightnessReadout"
		readout.add_theme_color_override("font_color",Color.WHITE if values.get("High contrast",false) else RCConsole.TEXT)
	body.add_child(sample)
	sample.value_changed.connect(func(level: float):
		if is_instance_valid(readout):readout.text="Sample brightness · %d%%"%roundi(level)
		self.visual["Background Brightness"] = level
		self.queue_redraw())

	if ceramic:
		# First disclosure follows the actually saved settings. After that,
		# sample-only controls remain independent, including across reopen.
		var first_open:={"pending":true}
		body.visibility_changed.connect(func():
			if not body.visible or not body.is_visible_in_tree() or not first_open.pending:return
			first_open.pending=false
			var access:=body.get_node("/root/Access")
			var saved:Dictionary=access.Preferences.sanitized(body.get_node("/root/LocalProfile").profile.settings)
			for key:String in sample_flags:
				var on:bool=access.Preferences.effective(saved,key)
				(sample_flags[key] as CheckButton).set_pressed_no_signal(on)
				self.visual[key]=on
			var brightness:float=access.Preferences.effective(saved,"Background Brightness")
			sample.set_value_no_signal(brightness)
			self.visual["Background Brightness"]=brightness
			if is_instance_valid(readout):readout.text="Sample brightness · %d%%"%roundi(brightness)
			self.queue_redraw())
