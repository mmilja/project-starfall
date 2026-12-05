class_name WaveDefinition
extends Resource

const Spawn = preload("res://combat/encounters/spawn_event.gd")

@export var id: StringName
@export var spawns: Array[Spawn] = []
@export var clear_id: StringName
