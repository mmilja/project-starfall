class_name AmbushEvent
extends Resource

enum Side { LEFT, RIGHT }

@export var spawn_id: StringName
@export var side: Side
# Seconds after the referenced spawn. Its marker appears at spawn time.
@export var reveal_start := 1.0
@export var reveal_end := 2.0
@export var first_attack := 3.0
