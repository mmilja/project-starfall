extends RefCounted

const Base:=preload("res://shared/expert_spreader_profile.gd")
const MODULE:=Base.MODULE
const MAX_TIER:=30
const LABELS:={
	16:"Faster fork parents",17:"Closer alternating forks",18:"Fast inner fan",
	19:"Heavy periodic center",20:"Faster fan cadence",21:"Wider split fork",
	22:"Earlier outer stagger",23:"Rapid fork parents",24:"Heavy center",
	25:"Compressed fan cadence",26:"Rapid dense follow-up",27:"Fast wide center",
	28:"Heavy periodic flank",29:"Compressed flank stagger",30:"Rapid alternating fan",
}

static func supported(tier:int)->bool:
	return tier>=16 and tier<=MAX_TIER

static func interval(tier:int)->float:
	if not supported(tier):return 0.0
	if tier>=30:return .195
	if tier>=25:return .205
	if tier>=20:return .215
	return Base.INTERVAL

static func volley(tier:int,index:int,returning:bool,wide_reentry:bool)->Array[Dictionary]:
	if not supported(tier) or index<1:return []
	var events:=Base.volley(15,index,returning,wide_reentry)
	for event in events:
		var offset:=absf(event.offset)
		if event.split>=0.0:
			event.speed=440.0 if tier>=23 else 420.0
			if tier>=17 and index%2==1:event.split=185.0 if index%4==3 else 155.0
			if tier>=21:event.split_angle=deg_to_rad(7.0)
		if is_equal_approx(offset,10.0) and tier>=18:event.speed=520.0
		if is_zero_approx(offset):
			if tier>=19 and index%3==0 or tier>=24:event.payload=2
			if tier>=27 and index%2==1:event.speed=560.0
		if is_equal_approx(offset,24.0) and tier>=22:
			event.delay=.040 if tier>=29 else .055
			if tier>=28:event.payload=2
		if is_equal_approx(offset,5.0) and tier>=26:event.speed=540.0
	return events
