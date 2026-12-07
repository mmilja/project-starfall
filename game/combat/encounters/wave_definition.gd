class_name WaveDefinition
extends Resource

const Spawn = preload("res://combat/encounters/spawn_event.gd")

@export var id: StringName
const Rail = preload("res://combat/encounters/rail_pulse.gd")

const Drop = preload("res://combat/encounters/timed_drop.gd")

const Ambush = preload("res://combat/encounters/ambush_event.gd")

@export var ambushes: Array[Ambush] = []
@export var drops: Array[Drop] = []
@export var rails: Array[Rail] = []
@export var terminal_encounter: PackedScene
@export var spawns: Array[Spawn] = []
@export var clear_id: StringName
@export var clear_reward_id: StringName
@export var clear_reward_position := Vector2.ZERO
