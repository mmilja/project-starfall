class_name ConductorGroup
extends Resource

@export var coordinator: StringName
@export var escorts: Array[StringName] = []
@export var first_cue := 0.5
@export var lead := 0.75
@export var rest := 1.0

## Opt-in living escorts that disengage after this coordinator is defeated.
@export var withdraw_on_coordinator_loss: Array[StringName] = []

## Explicit new finite moving group contract; old groups remain unchanged.
@export var finite_exit_withdrawal := false
