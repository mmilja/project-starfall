class_name EnemyDefinition
extends Resource

enum Behavior { TARGET, NEEDLE, ROOK, RELAY, BASTION, WRAITH, MENDER, MINE_LAYER, BROADSIDE, RAIL_TENDER, DRIFT_PYLON, SCREEN_GUARD, REINFORCEMENT_COURIER, GRAPPLER, SALVAGE_BARGE, PICKET, BULWARK, GHOSTWING, DREADNOUGHT, WELLWRIGHT }

# Source-local definition IDs can be renamed by seeded packet materialization.
# Explicit model identity survives those copies; empty is the historical default.
const MODEL_BY_BEHAVIOR := [&"scout",&"needle",&"rook",&"relay",&"bastion",&"wraith",&"mender",&"mine",&"broadside",&"rail",&"pylon",&"guard",&"courier",&"grappler",&"barge",&"picket",&"bulwark",&"ghostwing",&"dreadnought",&"wellwright"]
const TARGET_MODELS := [&"scout",&"coordinator",&"escort",&"lens"]

@export var id: StringName
@export var model_id: StringName = &""
@export_range(1, 200, 1, "or_greater") var health := 3
@export_range(1.0, 100.0, 1.0, "or_greater") var radius := 18.0
@export var behavior: Behavior = Behavior.TARGET
## Zero keeps the exact historical Picket direction. Nonzero is source-owned.
@export var picket_aim_slope:=0.0
@export var sprite: Texture2D
@export_range(1.0, 150.0, 1.0, "or_greater") var sprite_size := 51.0


func historical_model() -> StringName:
	if behavior == Behavior.TARGET:
		match id:
			&"signal": return &"coordinator"
			&"escort": return &"escort"
			&"lens": return &"lens"
	if int(behavior) < 0 or int(behavior) >= MODEL_BY_BEHAVIOR.size():return &""
	return MODEL_BY_BEHAVIOR[behavior]

func model_compatible() -> bool:
	if model_id.is_empty():return not historical_model().is_empty()
	if behavior == Behavior.TARGET:return model_id in TARGET_MODELS
	if behavior == Behavior.REINFORCEMENT_COURIER and model_id==&"brood_carrier":return true
	return model_id == historical_model() and not model_id.is_empty()

func model_key() -> StringName:
	return model_id if not model_id.is_empty() and model_compatible() else historical_model()
