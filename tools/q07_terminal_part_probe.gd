extends SceneTree
const Checks:=preload("q07_terminal_part_checks.gd")
func _initialize()->void:
	call_deferred("verify")
func verify()->void:
	quit(0 if Checks.new().verify(self) else 1)
