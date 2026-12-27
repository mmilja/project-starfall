extends AudioStreamPlayer
## Presentation-only observer of the existing sortie and real terminal.
## Never changes any combat variable or calls any game-state methods.
var director: Node
var source_sector := ""

func _ready() -> void:
	var scene := get_parent()
	if not scene.has_method("private_core_ui") or not scene.private_core_ui():
		set_process(false)
		return
	source_sector = String(scene.sector_id)
	# The inherited player is kept as a silent historical slot so the
	# existing Sortie._ready() play() path remains untouched.
	volume_db = -80.0
	director = preload("res://rc/starfall_soundtrack.gd").new()
	add_child(director)
	director.select(source_sector)

func _process(_delta: float) -> void:
	if director == null: return
	if playing: stop()
	var scene := get_parent()
	director.select(source_sector,is_instance_valid(scene._terminal))
