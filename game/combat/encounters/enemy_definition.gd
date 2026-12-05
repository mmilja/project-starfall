class_name EnemyDefinition
extends Resource

@export var id: StringName
@export_range(1, 200, 1, "or_greater") var health := 3
@export_range(1.0, 100.0, 1.0, "or_greater") var radius := 18.0
