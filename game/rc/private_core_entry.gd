extends Node
const Scope := preload("res://rc/private_scope.gd")
const Boot := preload("res://rc/private_boot.gd")

func _ready() -> void:
	_start.call_deferred()

func _start() -> void:
	if not is_inside_tree(): return
	if not Scope.valid():
		printerr("Core playtest requires explicit editor entry or private RC export. Refusing ordinary launch.")
		get_tree().quit(2)
		return
	if get_tree().root.has_node("PrivateCoreBoot"):
		return
	var boot := Boot.new()
	boot.name = "PrivateCoreBoot"
	get_tree().root.add_child(boot)
