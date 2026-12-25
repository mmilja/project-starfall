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

## Exact candidate repeat of an existing autonomous physical Lens event.
## No new owner and no shortening of the source's full warning.
@export var cadence_repeat:=false


## Controller identity of an additional paid commit, if any.
@export var cadence_parent_id:StringName

func owned_by(id:StringName)->bool:
	return not id.is_empty() and (attack_id==id or (cadence_repeat and cadence_parent_id==id))
