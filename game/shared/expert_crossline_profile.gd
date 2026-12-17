extends RefCounted

## X07 each accepted shot remains exactly one ray on the next alternating
## side. The preview and actual emission use the same event/cadence row.
const Base := preload("res://shared/crossline_rank_profile.gd")
const MODULE := Base.MODULE
const MAX_TIER := 15
const INTERVAL := 0.110
const REENTRY_SECONDS := Base.REENTRY_SECONDS
const LABELS := {11:"Narrow alternate pair",12:"Ordered narrow pair",13:"Close / wide re-entry",14:"Periodic close wide pair",15:"Trained narrow / wide pair"}


static func supported(tier:int)->bool:
	return tier>=11 and tier<=MAX_TIER


static func row(tier:int,index:int,side:int,reentry:bool,streak:int,followup:String)->Dictionary:
	if not supported(tier) or index<1 or absi(side)!=1:return {}
	var pair:=((index-1)>>1)+1
	var angle:=17.0 if pair%2==1 else 12.0
	var interval:=INTERVAL
	var next:=""
	var consumed:=false
	# Physical re-entry wins over an interrupted training/ordered pair.
	if tier>=13 and reentry:
		angle=6.0;next="reentry"
	elif followup=="reentry" and tier>=13:
		angle=18.0
	elif followup=="trained" and tier==15:
		angle=17.0;interval=0.130
	elif followup=="ordered" and tier>=12:
		angle=10.0;interval=0.095
	elif tier==15 and index%2==1 and streak>=9:
		# Eight preceding uninterrupted launches; this is the next
		# accepted pair boundary, never a new shot or side reset.
		angle=10.0;interval=0.090;next="trained";consumed=true
	else:
		if pair%4==0:
			angle=10.0
			if tier>=12 and index%2==1:
				interval=0.125;next="ordered"
		elif tier>=14 and pair%12==11:
			angle=9.0
	# Alternate the learned very close crossing with the Expert
	# intermediate crossing while preserving all ordered/earned pairs.
	if tier==11 and pair%8==0:
		angle=7.0
	var event:=Base.volley(10,index,false,side)[0]
	event.angle=deg_to_rad(angle*side)
	return {"event":event,"interval":interval,"followup":next,"consumed":consumed}
