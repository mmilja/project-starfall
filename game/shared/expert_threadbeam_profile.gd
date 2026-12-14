extends RefCounted

## Actual centerline only. Short, damage-free exact-identity reacquisition
## and finite terminal focus windows, not a permanent damage multiplier.
const Base := preload("res://shared/threadbeam_rank_profile.gd")
const MODULE := Base.MODULE
const MAX_TIER := 15
const GRIP_SECONDS := 0.05
const LABELS := {11:"Exact target reacquisition",12:"Extended narrow ray",13:"Terminal focus pulse",14:"Extended exact reacquisition",15:"Sustained terminal focus"}


static func supported(tier:int)->bool:
	return tier>=11 and tier<=MAX_TIER


static func rank(tier:int)->Dictionary:
	if not supported(tier):return {}
	var row:=Base.rank(10)
	row["label"]=LABELS[tier]
	row["grace"]=0.06 if tier>=14 else 0.04
	if tier>=12:
		row.reach_delta=20
		row.aim_cos=cos(deg_to_rad(35.0))
	return row


## Integrate only the actual overlap of this step with bounded focus
## windows; no overlap between windows and no partial-step overshoot.
static func extra_seconds(tier:int,before:float,after:float)->float:
	var extra:=0.0
	if tier>=13:extra+=maxf(0.0,minf(after,0.8)-maxf(before,0.6))*0.05
	if tier>=15:extra+=maxf(0.0,minf(after,1.05)-maxf(before,0.8))*0.10
	return extra
