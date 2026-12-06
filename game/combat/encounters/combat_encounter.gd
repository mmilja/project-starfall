class_name CombatEncounter
extends Resource

const Enemy = preload("res://combat/encounters/enemy_definition.gd")
const Route = preload("res://combat/encounters/flight_route.gd")
const Reward = preload("res://combat/encounters/encounter_reward.gd")
const Clear = preload("res://combat/encounters/wave_clear.gd")
const Wave = preload("res://combat/encounters/wave_definition.gd")
const Drop = preload("res://combat/encounters/timed_drop.gd")

@export var id: StringName
@export var enemies: Array[Enemy] = []
@export var routes: Array[Route] = []
@export var rewards: Array[Reward] = []
@export var clear_conditions: Array[Clear] = []
@export var requires_terminal := false
@export var waves: Array[Wave] = []
@export var timed_drops: Array[Drop] = []
