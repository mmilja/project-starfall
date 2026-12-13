class_name EnemyDefinition
extends Resource

enum Behavior { TARGET, NEEDLE, ROOK, RELAY, BASTION, WRAITH, MENDER, MINE_LAYER, BROADSIDE, RAIL_TENDER, DRIFT_PYLON, SCREEN_GUARD, REINFORCEMENT_COURIER, GRAPPLER, SALVAGE_BARGE }

@export var id: StringName
@export_range(1, 200, 1, "or_greater") var health := 3
@export_range(1.0, 100.0, 1.0, "or_greater") var radius := 18.0
@export var behavior: Behavior = Behavior.TARGET
@export var sprite: Texture2D
@export_range(1.0, 150.0, 1.0, "or_greater") var sprite_size := 51.0
