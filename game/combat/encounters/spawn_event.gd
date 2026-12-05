class_name SpawnEvent
extends Resource

@export var id: StringName
@export_range(0.0, 120.0, 0.05, "or_greater") var at_seconds := 0.0
@export var enemy_id: StringName
@export var route_id: StringName
@export var reward_id: StringName
@export_range(0.0, 120.0, 0.05, "or_greater") var attack_at_seconds := 0.0
@export_range(0.0, 120.0, 0.05, "or_greater") var dive_seconds := 0.0
