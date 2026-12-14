extends RefCounted

## X05 keeps exactly one straight parent and one fork. T10's older
## re-entry row was absent; these candidates intentionally restore a
## distinct short re-entry without changing the existing phase clock.
const Flare := preload("res://shared/flare_rank_profile.gd")
const MODULE := Flare.MODULE
const MAX_TIER := 15
const INTERVAL := 0.135
const REENTRY_SECONDS := Flare.REENTRY_SECONDS
const LABELS := {11:"Shallow fork",12:"Alternating far fan",13:"Close re-entry fork",14:"Far narrow fork",15:"Sustained wide fork"}


static func supported(tier:int)->bool:
	return tier>=11 and tier<=MAX_TIER


static func wide_commitment(tier:int,index:int,reentry:bool,streak:int)->bool:
	return tier==15 and index%2==1 and not reentry and streak>=8


static func volley(tier:int,index:int,reentry:bool,streak:int)->Array[Dictionary]:
	if not supported(tier) or index<1 or streak<1:return []
	var events:=Flare.volley(10,index,false)
	var parent:=events[0]
	if tier>=13 and reentry:
		parent.split=144.0
		parent.split_angle=deg_to_rad(12.0)
	elif index%2==1:
		parent.split=160.0
		if wide_commitment(tier,index,reentry,streak):
			parent.split_angle=deg_to_rad(19.0)
	elif tier>=14 and index%4==0:
		parent.split=256.0
		parent.split_angle=deg_to_rad(18.0)
	elif tier>=12 and index%4==2:
		parent.split_angle=deg_to_rad(20.0)
	return events
