extends RefCounted

## X02 candidate rows relative to the actual exact T10 Pulse. No added
## projectiles, payload, cadence or pierce eligibility; only controlled
## timing/speed changes. Ordinary DeepWeaponProfiles stays capped at 10.
const Deep := preload("res://shared/deep_weapon_profiles.gd")
const MODULE := "pulse_cannon"
const MAX_TIER := 15
const REENTRY_SECONDS := 0.18
const INTERVAL := 0.139
const LABELS := {11:"Fast center tail",12:"Priority center lead",13:"Staggered center strike",14:"Crossing stagger",15:"Trained tail"}

static func supported(tier:int)->bool:
	return tier>=11 and tier<=MAX_TIER

static func trained_tail(tier:int,index:int,streak:int)->bool:
	return tier==15 and index%3==0 and streak>=6

static func volley(tier:int,index:int,reentry:bool,streak:int)->Array[Dictionary]:
	if not supported(tier) or index<1 or streak<1:return []
	var result:=Deep.volley(MODULE,10,index,reentry)
	# T11: same naturally eligible center-tail projectile, not extra
	# damage/count. Keep exact T10 range, payload and cadence.
	if index%3==0:result.back().speed=880.0
	# T12: T10 already launched the every-fourth piercer at delay0.
	# Shorten its flight instead of claiming the same feature twice.
	if tier>=12 and index%4==0:result[0].speed=1000.0
	# T13: the earned center pair covers two close timing windows,
	# in sustained fire as well as after a real pause.
	if tier>=13 and index%4==0:result[1].delay=0.025
	# T14: one existing inner follow-up, alternate side every sixth
	# launched volley. No third lead, lane bias or extra projectile.
	if tier>=14 and index%6==0:
		var offset:=7.0 if floori(float(index)/6.0)%2==1 else -7.0
		for event in result:
			if event.offset==offset and is_equal_approx(event.delay,0.033):event.delay=0.068
	# T15: after six uninterrupted actual volleys, the next existing
	# third-volley tail arrives earlier. T10 already had full range.
	if trained_tail(tier,index,streak):result.back().delay=0.025
	return result
