extends RefCounted

const Base:=preload("res://shared/expert_threadbeam_profile.gd")
const MODULE:=Base.MODULE
const MAX_TIER:=30
const LABELS:={
	16:"Quicker precise ramp",17:"Stronger sustained lock",18:"Further precise reach",
	19:"Four-tick exact reacquisition",20:"Stronger terminal hold",21:"Rapid precise ramp",
	22:"Extended exact reach",23:"Intense sustained lock",24:"Five-tick reacquisition",
	25:"High sustained focus",26:"Rapid commitment",27:"Full precise reach",
	28:"Intense continuous beam",29:"Six-tick reacquisition",30:"Maximum continuous focus",
}

static func supported(tier:int)->bool:
	return tier>=16 and tier<=MAX_TIER

static func rank(tier:int)->Dictionary:
	if not supported(tier):return {}
	var p:=Base.rank(15)
	p.label=LABELS[tier]
	p.ramp=.317 if tier>=26 else (.350 if tier>=21 else .383)
	if tier>=29:p.grace=.100
	elif tier>=24:p.grace=.08334
	elif tier>=19:p.grace=.067
	if tier>=27:p.reach_delta=44
	elif tier>=22:p.reach_delta=36
	elif tier>=18:p.reach_delta=28
	if tier>=30:p.hold_bonus=1.48
	elif tier>=28:p.hold_bonus=1.40
	elif tier>=25:p.hold_bonus=1.34
	elif tier>=23:p.hold_bonus=1.28
	elif tier>=20:p.hold_bonus=1.23
	elif tier>=17:p.hold_bonus=1.18
	return p
