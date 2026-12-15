extends Resource

## A nonempty ID designates a controller-owned attack.
@export var attack_id: StringName

@export var warning_at := 0.0
@export var lead := 1.25
## Extra bolt orientations for a controller-owned volley.
@export var additional_mirrors: Array[bool] = []
@export var mirrored := false
@export var emitter: StringName

## New explicit physical origin; historical static curves retain false.
@export var physical_origin := false
