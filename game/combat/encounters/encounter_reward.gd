class_name EncounterReward
extends Resource

const RunState = preload("res://combat/run_state.gd")

@export var id: StringName
@export var kind: RunState.Pickup = RunState.Pickup.WEAPON
@export var unlock_id: StringName
@export var unlock_name: String
@export var drops_pickup_with_recovery := false
