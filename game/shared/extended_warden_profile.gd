extends RefCounted

const Base:=preload("res://shared/expert_warden_profile.gd")
const MODULE:=Base.MODULE
const MAX_TIER:=30
const LABELS:={
	16:"Faster heavy rays",17:"Quicker compact finish",18:"Quicker ordinary finish",
	19:"Periodic heavy compact center",20:"Faster heavy cadence",21:"Rapid heavy rays",
	22:"Compressed compact pair",23:"Heavy periodic lead",24:"Heavy compact center",
	25:"Compressed heavy cadence",26:"Heavy re-entry lead",27:"Fast ordinary middle ray",
	28:"Heavy periodic finish",29:"Faster committed recovery",30:"Rapid heavy cadence",
}

static func supported(tier:int)->bool:
	return tier>=16 and tier<=MAX_TIER

static func synchronous(tier:int,index:int,reentry:bool,streak:int)->bool:
	return supported(tier) and Base.synchronous(15,index,reentry,streak)

static func interval(tier:int,committed:bool)->float:
	if not supported(tier):return 0.0
	if committed:return .235 if tier>=29 else Base.COMMITTED_INTERVAL
	if tier>=30:return .180
	if tier>=25:return .190
	if tier>=20:return .200
	return Base.INTERVAL

static func volley(tier:int,index:int,reentry:bool,streak:int)->Array[Dictionary]:
	if not supported(tier) or index<1 or streak<1:return []
	var events:=Base.volley(15,index,reentry,streak)
	var compact:=index%4==0
	var committed:=synchronous(tier,index,reentry,streak)
	for event in events:event.speed=880.0 if tier>=21 else 840.0
	if not reentry and not committed:
		if (tier>=17 and compact) or (tier>=18 and not compact):events[2].delay=.016
		if tier>=22 and compact:events[1].delay=.016
	if not reentry and compact and ((tier>=19 and index%8==0) or tier>=24):events[0].payload=4
	if tier>=23 and not reentry and not compact and index%3==0:events[0].payload=4
	if tier>=26 and reentry:events[0].payload=4
	if tier>=27 and not reentry and not compact:events[1].speed=960.0
	if tier>=28 and not reentry and not compact and index%6==0:events[2].payload=4
	return events
