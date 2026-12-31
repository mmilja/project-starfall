extends Control

const Rail := preload("res://combat/encounters/rail_pulse.gd")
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
