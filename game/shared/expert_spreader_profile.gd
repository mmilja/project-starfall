extends RefCounted

## X03 matched behavioral alternatives to the existing T10 fan, not
## more payload, projectiles, range, pierce or cadence.
const Deep := preload("res://shared/deep_weapon_profiles.gd")
const MODULE := "plasma_spreader"
const MAX_TIER := 15
const INTERVAL := 0.230
const REENTRY_SECONDS := 0.18
const LABELS := {11:"Near fork",12:"Broader dense fan",13:"Alternating fork",14:"Ordered dense fan",15:"Wide re-entry"}


static func supported(tier:int)->bool:
	return tier>=11 and tier<=MAX_TIER


static func volley(tier:int,index:int,returning:bool,wide_reentry:bool)->Array[Dictionary]:
	if not supported(tier) or index<1:return []
	var wide:=index%2==1
	var events:=Deep.volley(MODULE,10,index,returning)
	for event in events:
		var side:=signf(event.offset)
		if wide and event.split>=0.0:
			event.split=195.0 if tier>=13 and index%4==3 else 165.0
			if tier==15 and wide_reentry:event.angle=deg_to_rad(33.0*side)
		if not wide and tier>=12 and absf(event.offset)==5.0:
			event.angle=deg_to_rad(14.0*side)
			if tier>=14:event.delay=0.020
		if wide and tier==15 and wide_reentry and not returning and absf(event.offset)==10.0:
			event.angle=deg_to_rad(10.0*side)
	return events
