class_name PickupReward
extends Resource

const RunState = preload("res://combat/run_state.gd")

@export var id: StringName
@export var kind: RunState.Pickup = RunState.Pickup.WEAPON
