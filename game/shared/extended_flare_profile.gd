extends RefCounted

const Base:=preload("res://shared/expert_flare_profile.gd")
const MODULE:=Base.MODULE
const MAX_TIER:=30
const LABELS:={
	16:"Faster flare parent",17:"Closer odd fork",18:"Closer even fork",
	19:"Heavy periodic fork",20:"Faster flare cadence",21:"Rapid parent",
	22:"Wider near fork",23:"Rapid far fork",24:"Heavy re-entry parent",
	25:"Compressed flare cadence",26:"Earlier far fork",27:"Wider sustained fork",
	28:"Heavy flare parents",29:"Fastest flare parent",30:"Rapid flare cadence",
}

static func supported(tier:int)->bool:
	return tier>=16 and tier<=MAX_TIER

static func wide_commitment(tier:int,index:int,reentry:bool,streak:int)->bool:
	return supported(tier) and Base.wide_commitment(15,index,reentry,streak)

static func interval(tier:int)->float:
	if not supported(tier):return 0.0
	if tier>=30:return .105
	if tier>=25:return .115
	if tier>=20:return .125
	return Base.INTERVAL

static func volley(tier:int,index:int,reentry:bool,streak:int)->Array[Dictionary]:
	if not supported(tier) or index<1 or streak<1:return []
	var events:=Base.volley(15,index,reentry,streak)
	var parent:=events[0]
	var committed:=wide_commitment(tier,index,reentry,streak)
	parent.speed=880.0 if tier>=21 else 840.0
	if not reentry:
		if tier>=17 and index%2==1:parent.split=148.0
		if tier>=18 and index%4==2:parent.split=228.0
		if tier>=19 and index%4==0:parent.payload=2
		if tier>=22 and index%2==1 and not committed:parent.split_angle=deg_to_rad(13.0)
		if tier>=23 and index%4==0:parent.speed=920.0
		if tier>=26 and index%4==0:parent.split=248.0
		if tier>=27 and committed:parent.split_angle=deg_to_rad(20.0)
	elif tier>=24:parent.payload=2
	if tier>=28:parent.payload=2
	if tier>=29:parent.speed=960.0
	return events
