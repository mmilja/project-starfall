class_name WaveDefinition
extends Resource

const Spawn = preload("res://combat/encounters/spawn_event.gd")

@export var id: StringName
const Rail = preload("res://combat/encounters/rail_pulse.gd")

const Drop = preload("res://combat/encounters/timed_drop.gd")

const Ambush = preload("res://combat/encounters/ambush_event.gd")

const Group = preload("res://combat/encounters/conductor_group.gd")

const CurveEvent = preload("res://combat/encounters/curve_event.gd")
@export var curves: Array[CurveEvent] = []

const Tether := preload("res://combat/encounters/tether_sweep.gd")
const EscortRelease := preload("res://combat/encounters/escort_release.gd")
@export var tethers: Array[Tether] = []
@export var escort_releases: Array[EscortRelease] = []

@export var groups: Array[Group] = []
@export var ambushes: Array[Ambush] = []
@export var drops: Array[Drop] = []
@export var rails: Array[Rail] = []
@export var terminal_encounter: PackedScene
@export var spawns: Array[Spawn] = []
## Trial-only fixed survival duration; ordinary waves default to zero.
@export var minimum_survival_seconds := 0.0
@export var clear_id: StringName
@export var clear_reward_id: StringName
@export var clear_reward_position := Vector2.ZERO
