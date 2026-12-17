extends RefCounted
## Attempt-local evaluator, not yet connected to ordinary pickups.
## Version 1 loot namespace and quantization are part of the replay contract.

const Profile := preload("res://combat/recovery_profile.gd")

enum Outcome { INVALID, DUPLICATE, DEAD, CAPPED, PENDING, INELIGIBLE, MISSED, OFFERED }

const VERSION := 1
const SCALE := 10_000
const UINT32_RANGE := 4_294_967_296
const BASE := 2_500
const MINIMUM := 100
const MAXIMUM := 8_500
const PITY_DEFICIT := 200
const PITY_MISSES := 2
const FACTOR_SCALE := 1_000_000
# round(1e6 * 1.5 ** (i/100)) for i=0..99. Integer arithmetic from lookup
# through decision avoids platform floating-point differences at thresholds.
const FRACTION_FACTORS := [1000000, 1004063, 1008142, 1012238, 1016351, 1020480, 1024626, 1028789, 1032969, 1037166, 1041380, 1045611, 1049859, 1054124, 1058407, 1062707, 1067025, 1071360, 1075713, 1080084, 1084472, 1088878, 1093302, 1097744, 1102204, 1106682, 1111178, 1115693, 1120226, 1124777, 1129347, 1133935, 1138542, 1143168, 1147813, 1152476, 1157159, 1161860, 1166580, 1171320, 1176079, 1180857, 1185655, 1190472, 1195309, 1200165, 1205041, 1209937, 1214853, 1219789, 1224745, 1229721, 1234717, 1239734, 1244770, 1249828, 1254906, 1260004, 1265124, 1270264, 1275425, 1280606, 1285809, 1291033, 1296279, 1301545, 1306833, 1312143, 1317474, 1322827, 1328201, 1333598, 1339016, 1344456, 1349918, 1355403, 1360910, 1366439, 1371991, 1377565, 1383162, 1388781, 1394424, 1400089, 1405778, 1411489, 1417224, 1422982, 1428763, 1434568, 1440397, 1446249, 1452125, 1458025, 1463948, 1469896, 1475868, 1481865, 1487885, 1493930]

var _profile: Profile
var _attempt_seed := 0
var _base := BASE
var _seen: Dictionary = {}
var _dry := 0


func _init(profile: Profile, attempt_seed: int, base := BASE) -> void:
	_profile = profile
	_attempt_seed = attempt_seed
	_base = clampi(base, MINIMUM, MAXIMUM)


func terminal_expected_rank_centi() -> int:
	return _profile.final_expected_rank_centi() if _profile!=null else -1


func dry_count() -> int:
	return _dry


static func base_chance(expected_centi: int, effective_rank: int, cap: int, base := BASE) -> int:
	if cap < 1 or cap > Profile.MAX_RANK or expected_centi < Profile.RANK_SCALE or expected_centi > cap * Profile.RANK_SCALE or effective_rank < 1 or effective_rank >= cap:
		return 0
	var deficit := expected_centi - effective_rank * Profile.RANK_SCALE
	var remainder := posmod(deficit, Profile.RANK_SCALE)
	@warning_ignore("integer_division")
	var whole := (deficit - remainder) / Profile.RANK_SCALE
	# Preserve existing cap-10/15 tables exactly. Extended modes alone
	# use a fading surplus floor once a player is more than five ranks
	# above the authored expected rank. No high-rank pity.
	var minimum := MINIMUM
	if cap > 15 and deficit < -500:
		const SURPLUS_FLOORS := [60, 35, 20, 10, 5, 3, 2, 1]
		@warning_ignore("integer_division")
		var step := mini((-deficit - 500 + Profile.RANK_SCALE - 1) / Profile.RANK_SCALE, SURPLUS_FLOORS.size())
		minimum = SURPLUS_FLOORS[step - 1]
	# Exact saturation bounds for any admitted base [100,8500].
	# 100*(3/2)^11 > 8500. At whole=-23 even 8500*f[99]
	# divided by 1.5^23 rounds to one basis point. Short-circuiting
	# here avoids powers exceeding signed 64-bit at rank 30 without
	# any floating-point probability math or change to old vectors.
	if whole >= 11:return MAXIMUM
	if whole <= -23:return minimum
	var numerator: int = clampi(base, MINIMUM, MAXIMUM) * FRACTION_FACTORS[remainder]
	var denominator := FACTOR_SCALE
	for _i in range(abs(whole)):
		numerator *= 3 if whole > 0 else 2
		denominator *= 2 if whole > 0 else 3
	@warning_ignore("integer_division")
	return clampi((numerator + denominator / 2) / denominator, minimum, MAXIMUM)


static func sample_uint32(attempt_seed: int, id: StringName) -> int:
	# A length-prefixed UTF-8 token and decimal signed seed are unambiguous.
	var token := String(id)
	var key := "starfall/weapon-loot/v%d:%d:%d:%s" % [VERSION, attempt_seed, token.to_utf8_buffer().size(), token]
	return key.sha256_text().substr(0, 8).hex_to_int()


static func threshold(expected_centi: int, effective_rank: int, cap: int, dry: int, base := BASE) -> int:
	var chance := base_chance(expected_centi, effective_rank, cap, base)
	if chance > 0 and expected_centi - effective_rank * Profile.RANK_SCALE >= PITY_DEFICIT and dry >= PITY_MISSES:
		return SCALE
	return chance


## Called once per resolved authored opportunity (including a suppressed one).
## Wrong IDs / invalid state fail closed. Offers spend a token and reset pity
## whether later collected or not. C04 supplies actual proof and placement.
func evaluate(id: StringName, rank: int, pending: int, alive := true, eligible := true) -> Dictionary:
	if _profile == null or _profile.rank_cap() == 0:
		return {"outcome": Outcome.INVALID}
	var token := _profile.opportunity(id)
	var cap := _profile.rank_cap()
	if token.is_empty() or rank < 1 or rank > cap or pending < 0 or pending > 1:
		return {"outcome": Outcome.INVALID}
	if _seen.has(id):
		return {"outcome": Outcome.DUPLICATE}
	_seen[id] = true
	var effective := mini(rank + pending, cap)
	var expected: int = token.expected_rank_centi
	var below := expected - effective * Profile.RANK_SCALE >= PITY_DEFICIT
	var before := _dry
	if not below:
		_dry = 0
	var result := {"outcome": Outcome.INVALID, "expected_rank_centi": expected, "effective_rank": effective,
		"chance": 0, "sample": -1, "forced": false, "dry_before": before, "dry_after": _dry}
	if not alive:
		result.outcome = Outcome.DEAD
	elif rank >= cap:
		result.outcome = Outcome.CAPPED
	elif pending != 0:
		result.outcome = Outcome.PENDING
	elif not eligible:
		result.outcome = Outcome.INELIGIBLE
	else:
		result.chance = threshold(expected, effective, cap, _dry, _base)
		result.sample = sample_uint32(_attempt_seed, id)
		result.forced = result.chance == SCALE
		if result.sample * SCALE < result.chance * UINT32_RANGE:
			result.outcome = Outcome.OFFERED
			_dry = 0
		else:
			result.outcome = Outcome.MISSED
			if below:
				_dry = mini(_dry + 1, PITY_MISSES)
	result.dry_after = _dry
	result.make_read_only()
	return result
