extends RefCounted

## X04: three existing heavy rays, with deliberate timing/commitment
## alternatives. Never increase payload, maximum lane, speed or pierce.
const Warden := preload("res://shared/warden_rank_profile.gd")
const MODULE := Warden.MODULE
const MAX_TIER := 15
const INTERVAL := 0.215
const COMMITTED_INTERVAL := 0.250
const REENTRY_SECONDS := Warden.REENTRY_SECONDS
const LABELS := {11:"Compact finish",12:"Ordered heavy finish",13:"Committed re-entry",14:"Compact center shunt",15:"Synchronous commitment"}


static func supported(tier:int)->bool:
	return tier>=11 and tier<=MAX_TIER


static func synchronous(tier:int,index:int,reentry:bool,streak:int)->bool:
	return tier==15 and index%4==0 and not reentry and streak>=8


static func volley(tier:int,index:int,reentry:bool,streak:int)->Array[Dictionary]:
	if not supported(tier) or index<1 or streak<1:return []
	var compact:=index%4==0
	var events:=Warden.volley(10,index,reentry)
	if not reentry:
		if compact or tier>=12:events[2].delay=0.025
		if compact and tier>=14:
			events[0].offset=0.0
			events[1].offset=-3.0
			events[2].offset=3.0
			events[1].delay=0.020
			events[2].delay=0.020
		if synchronous(tier,index,reentry,streak):
			events[1].delay=0.0
			events[2].delay=0.0
	elif tier>=13:
		events[2].delay=0.0
	return events
