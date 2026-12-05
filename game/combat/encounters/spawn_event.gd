class_name SpawnEvent
extends Resource

@export var id: StringName
@export_range(0.0, 120.0, 0.05, "or_greater") var at_seconds := 0.0
@export var enemy_id: StringName
@export var route_id: StringName
@export var reward_id: StringName
@export_range(0.0, 120.0, 0.05, "or_greater") var attack_at_seconds := 0.0
@export_range(0.0, 120.0, 0.05, "or_greater") var dive_seconds := 0.0
@export_range(0.0, 120.0, 0.05, "or_greater") var protection_starts_at_seconds := 0.0
@export_range(0.0, 120.0, 0.05, "or_greater") var protection_seconds := 0.0
@export var protected_spawn_ids: Array[StringName] = []
@export_range(0.0, 120.0, 0.05, "or_greater") var attack_interval_seconds := 0.0
@export_range(0.0, 120.0, 0.05, "or_greater") var core_open_seconds := 0.0
