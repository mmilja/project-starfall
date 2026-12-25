class_name SpawnEvent
extends Resource

@export var id: StringName
@export_range(0.0, 120.0, 0.05, "or_greater") var at_seconds := 0.0
@export var enemy_id: StringName
@export var route_id: StringName
@export var reward_id: StringName
## Later authored variant; presentation only. Never changes simulation.
@export var jammed_intent := false
## Optional prediction is suppressed only while this same-wave Relay remains visible.
@export var jammer_source_id: StringName
@export_range(0.0, 120.0, 0.05, "or_greater") var attack_at_seconds := 0.0
@export_range(0.0, 120.0, 0.05, "or_greater") var dive_seconds := 0.0
@export_range(0.0, 120.0, 0.05, "or_greater") var protection_starts_at_seconds := 0.0
@export_range(0.0, 120.0, 0.05, "or_greater") var protection_seconds := 0.0
@export var protected_spawn_ids: Array[StringName] = []
@export_range(0.0, 120.0, 0.05, "or_greater") var attack_interval_seconds := 0.0
@export_range(0.0, 120.0, 0.05, "or_greater") var core_open_seconds := 0.0

## ID of the assisted rail or curve event owned by this controller.
@export var controlled_attack_id: StringName
@export var escort_id: StringName
@export var repair_fraction := 0.2
@export var repair_range := 150.0
@export var mine_fuse := 1.2
@export var mine_duration := 0.35
@export var mine_width := 60.0
## Each pair contains the signed barrel offset and the full projectile lane width.
@export var broadside_lanes := PackedVector2Array()

@export_range(0, 199) var starting_damage := 0

## Outward normals of successive screen poses, in field coordinates.
@export var plate_normals := PackedVector2Array()
@export var plate_hold_seconds := 1.5
@export var plate_recovery_seconds := 0.6
@export var plate_phase_seconds := 0.0
## The courier reaches its signal point on its route at attack_at_seconds.
@export var reinforcement_ids: Array[StringName] = []

## Temporary actual field shield for a visible finite curve-emitter source.
@export var field_shield_seconds := 0.0

## Explicit finite protected transport with two physical bay-release slots.
@export var convoy_deployment := false

## Explicit finite hostile equipment signature source (candidate only).
@export var demonstration_module: StringName

## Exact finite expendable small hull paired with one real rail source.
@export var demo_rail_panel_for:StringName

## Explicit finite Expert armored firing/exposure schedule (zero: stock).
@export var expert_defense_cycles:=0

## Explicit finite Bullet-mode Rook cadence; stock=1.
@export var rook_cadence_multiplier:=1

## Experimental source-owned firing cadence multiplier. Stock=1.
@export var firing_rate_multiplier:=1
## Shared source cadence scale, calibrated only in revision 9.
@export var firing_interval_scale:=1.0

## Second finite deployment starts only after the previous mine settles.
func second_mine_clock()->float:
	return attack_at_seconds+mine_fuse+mine_duration+.1
