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

## Optional stress cadence: each existing escort owns its own recurring
## sequence, preserving full group lead even when different cues overlap.
@export var firing_rate_multiplier:=1
@export var firing_interval_scale:=1.0

func clocks(index:int,end_at:float,rate:int)->Array[float]:
	var result:Array[float]=[]
	if index<0 or index>=escorts.size() or rate not in [1,2]:return result
	var first:=first_cue+(index+1)*lead
	var period:=float(escorts.size())*lead+rest
	if first>=end_at-.000001 or period<=0:return result
	var stock:=floori((end_at-first-.000001)/period)+1
	var count:=(stock-1)*rate+1
	if stock==1 and rate==2 and first+period*.5<end_at-.000001:count=2
	for i in count:result.append(first+i*period/rate)
	return result

## Held sources retain their real periodic stream until death/withdrawal.
## A finite observation reference for pricing is not a runtime stop.
func held_clocks(index:int,end_at:float,rate:int)->Array[float]:
	var result:Array[float]=[]
	if index<0 or index>=escorts.size() or rate not in [1,2]:return result
	var fire:=first_cue+(index+1)*lead
	var period:=(float(escorts.size())*lead+rest)/rate
	if period<=0:return result
	while fire<end_at-.000001:
		result.append(fire)
		fire+=period
	return result
