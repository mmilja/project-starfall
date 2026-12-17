extends RefCounted

## Normal Core profiles. Ranks 1–3 use the same authored base volleys;
## ranks 4–10 are the live ordinary extension for every supported primary.
const Flare := preload("res://shared/flare_rank_profile.gd")
const Warden := preload("res://shared/warden_rank_profile.gd")
const Crossline := preload("res://shared/crossline_rank_profile.gd")
const RELEASE_REARM := 0.18
const MAX_TIER := 10
const PULSE_INTERVALS := {4: .115, 5: .115, 6: .139, 7: .139, 8: .139, 9: .139, 10: .139}
const SPREADER_INTERVALS := {4: .245, 5: .245, 6: .240, 7: .240, 8: .235, 9: .235, 10: .230}

static func supported(module: String) -> bool:
	return module in ["pulse_cannon", "plasma_spreader"]

static func interval(module: String, tier: int) -> float:
	if module == Flare.MODULE:
		return Flare.INTERVALS[tier]
	if module == Warden.MODULE:
		return Warden.INTERVALS[tier]
	if module == Crossline.MODULE:
		return Crossline.INTERVALS[tier]
	return PULSE_INTERVALS[tier] if module == "pulse_cannon" else SPREADER_INTERVALS[tier]


static func needs_physical_release(module: String) -> bool:
	return module in [Flare.MODULE, Warden.MODULE, Crossline.MODULE]


static func release_rearm(module: String) -> float:
	if module == Warden.MODULE:
		return Warden.REENTRY_SECONDS
	if module == Crossline.MODULE:
		return Crossline.REENTRY_SECONDS
	return Flare.REENTRY_SECONDS if module == Flare.MODULE else RELEASE_REARM

static func shot(offset: float, angle: float, delay: float, speed: float, distance: float, split := -1.0, split_degrees := 0.0, pierce := 0) -> Dictionary:
	return {"offset":offset,"angle":deg_to_rad(angle),"delay":delay,"speed":speed,"range":distance,"payload":1,"split":split,"split_angle":deg_to_rad(split_degrees),"pierce":pierce}

static func volley(module: String, tier: int, index: int, returning: bool, side := -1) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if module == Flare.MODULE:
		return Flare.volley(tier, index, returning)
	if module == Warden.MODULE:
		return Warden.volley(tier, index, returning)
	if module == Crossline.MODULE:
		return Crossline.volley(tier, index, returning, side)
	if tier < 4 or tier > MAX_TIER or not supported(module):
		return result
	if module == "pulse_cannon":
		if tier <= 6:
			var second := .035 if tier < 6 else .016
			if tier == 6:
				# Center joins the compressed inner triplet; the longer
				# inter-volley pause doesn't make this rank a downgrade.
				for offset in [-15.0,15.0,-7.0,0.0,7.0]:
					result.append(shot(offset,0,0.0 if absf(offset) > 10 else second,800,900))
			else:
				for i in 4:
					result.append(shot(-15.0 + 10.0 * i, 0, 0.0 if i in [0,3] else second, 800, 900))
		else:
			var pierce: int = 1 if tier >= 8 and index % 4 == 0 else 0
			var scheduled_pair:=tier==9 and index%4==0
			if scheduled_pair or (tier>=9 and returning):
				# Rank 9's close strike earns its pair in held fire.
				# Rank 10 trades that rhythm for the existing full-field tail.
				result.append(shot(-3,0,0,920,900,-1,0,pierce))
				result.append(shot(3,0,0,920,900))
			else:
				result.append(shot(0,0,0,920,900,-1,0,pierce))
			for offset in [-15.0,15.0,-7.0,7.0]:
				# Reposition the inner shot instead of growing the volley.
				if scheduled_pair and offset==7.0:continue
				result.append(shot(offset,0,.016 if absf(offset) > 10 else .033,800,900))
		if tier >= 5 and index % 3 == 0:
			# The short center tail becomes full-field at the final rung.
			result.append(shot(0,0,.065 if tier < 6 else .050,800,980 if tier == 10 else 460))
	else:
		var outer := 24.0
		var inner := 12.0 if tier < 6 else 7.0
		var outer_speed := 480.0 if tier < 7 else 400.0
		if tier == 10:
			outer = 30.0 if index % 2 == 1 else 24.0
			inner = 12.0 if index % 2 == 1 else 6.0
		if tier >= 9 and (returning or (tier==9 and index%6==0)):
			# Rank 9 makes the close-lane fan a periodic held option.
			# Rank 10 specializes in the authored dense/wide alternation.
			inner = 4.0
		result.append(shot(0,0,0,480,900))
		for sign_value: float in [-1,1]:
			result.append(shot(10 * sign_value,inner * sign_value,0,480,900))
			result.append(shot(20 * sign_value,outer * sign_value,0,outer_speed,900,180,6))
			if tier >= 5 and index % 3 == 0:
				result.append(shot(24 * sign_value,32 * sign_value,.070,480,900))
			if tier >= 8 and index % 4 == 0:
				result.append(shot(8 * sign_value,15 * sign_value,.035,480,900))
			if tier == 10 and index % 2 == 0:
				result.append(shot(5 * sign_value,11 * sign_value,0,480,900))
	return result

static func feature_label(module: String, tier: int) -> String:
	if tier < 4:
		return "Standard pattern"
	if module == Flare.MODULE:
		return Flare.LABELS.get(tier, "Standard pattern")
	if module == Warden.MODULE:
		return Warden.LABELS.get(tier, "Standard pattern")
	if module == Crossline.MODULE:
		return Crossline.LABELS.get(tier, "Standard pattern")
	var names := ["Grouped cadence","Center tail","Compressed volley","Fast center lead","Periodic pierce","Paired center strike","Full-field tail"] if module == "pulse_cannon" else ["Forking outer fan","Staggered outer pair","Tighter inner fan","Slow outer coverage","Periodic flank pair","Close-lane fan","Wide / dense alternation"]
	return names[clampi(tier,4,10)-4]
