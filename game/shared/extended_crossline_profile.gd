extends RefCounted

const Base:=preload("res://shared/expert_crossline_profile.gd")
const MODULE:=Base.MODULE
const MAX_TIER:=30
const LABELS:={
	16:"Faster alternating ray",17:"Closer ordinary wide pair",18:"Closer narrow pair",
	19:"Heavy periodic paired lead",20:"Faster paired cadence",21:"Rapid alternating ray",
	22:"Wider ordinary pair",23:"Tighter re-entry",24:"Heavy narrow lane",
	25:"Compressed pair cadence",26:"Rapid wide follow-up",27:"Heavy periodic wide pair",
	28:"Heavy alternating rays",29:"Rapid alternating cadence",30:"Heavy trained follow-up",
}

static func supported(tier:int)->bool:
	return tier>=16 and tier<=MAX_TIER

static func row(tier:int,index:int,side:int,reentry:bool,streak:int,followup:String)->Dictionary:
	if not supported(tier) or index<1 or absi(side)!=1:return {}
	var result:=Base.row(15,index,side,reentry,streak,followup)
	var event:Dictionary=result.event
	var angle:=absf(rad_to_deg(event.angle))
	var pair:=((index-1)>>1)+1
	var ordinary:bool=not reentry and followup.is_empty() and result.followup.is_empty() and not result.consumed
	event.speed=880.0 if tier>=21 else 840.0
	if ordinary and is_equal_approx(angle,17.0) and tier>=17:angle=18.0 if tier>=22 else 16.0
	if ordinary and is_equal_approx(angle,12.0) and tier>=18:angle=9.0
	if tier>=19 and pair%4==0 and index%2==1:event.payload=2
	if tier>=23 and reentry:angle=5.0
	if tier>=24 and angle<=10.001:event.payload=2
	if tier>=26 and followup in ["reentry","trained"]:event.speed=960.0
	if tier>=27 and ordinary and pair%8==7 and angle>10.0:event.payload=2
	if tier>=28:event.payload=2
	if tier>=30 and followup=="trained":event.payload=3
	event.angle=deg_to_rad(angle*side)
	result.interval*=.84 if tier>=29 else (.89 if tier>=25 else (.94 if tier>=20 else 1.0))
	return result
