extends RefCounted

## Optional extended rank dispatch. Until the atomic mode integration,
## only the explicit non-banking test uses these rows.
const Base := preload("res://shared/expert_pulse_profile.gd")
const MODULE := Base.MODULE
const MAX_TIER := 30
const LABELS := {
	16:"Fast outer pair",17:"Fast inner pair",18:"Accelerated center tail",
	19:"Heavy periodic piercer",20:"Faster cadence",21:"Accelerated outer pair",
	22:"Compressed inner follow-up",23:"Accelerated priority lead",
	24:"Heavy periodic center",25:"Compressed cadence",26:"Rapid re-entry",
	27:"Heavy center tail",28:"Heavy center lead",29:"Heavy crossing tail",
	30:"Full rapid volley",
}

static func supported(tier:int)->bool:
	return tier>=16 and tier<=MAX_TIER

static func interval(tier:int)->float:
	if not supported(tier):return 0.0
	if tier>=30:return .116
	if tier>=25:return .122
	if tier>=20:return .130
	return Base.INTERVAL

static func volley(tier:int,index:int,reentry:bool,streak:int)->Array[Dictionary]:
	if not supported(tier) or index<1 or streak<1:return []
	var events:=Base.volley(15,index,reentry,streak)
	for event in events:
		var outer:=is_equal_approx(absf(event.offset),15.0)
		var inner:=is_equal_approx(absf(event.offset),7.0)
		var lead:bool=event.delay==0.0 and absf(event.offset)<=3.0
		if outer:
			event.speed=840.0
			if tier>=21:event.speed=900.0
		if inner:
			if tier>=17:event.speed=860.0
			if tier>=22 and is_equal_approx(event.delay,.033):event.delay=.016
			if tier>=29 and is_equal_approx(event.delay,.068):event.payload=2
		if lead:
			if tier>=19 and event.pierce==1:event.payload=2
			if tier>=23 and index%4==0:event.speed=1040.0
			if tier>=24 and index%3==0 and event.pierce==0:event.payload=2
			if tier>=26 and reentry:event.speed=1080.0
			if tier>=28:event.payload=2
	if index%3==0:
		if tier>=18:events.back().speed=960.0
		if tier>=27:events.back().payload=2
	return events
