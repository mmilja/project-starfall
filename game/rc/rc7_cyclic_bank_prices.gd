extends RefCounted
## Exact immutable bank prices only; no live encounter admission.
const Seed:=preload("res://combat/core_attempt_seed.gd")

static func rows()->Array:
	var bank:Variant=JSON.parse_string(load("res://rc/rc7_cyclic_seed_bank_data.gd").DATA)
	return bank if bank is Array else []

static var _price_index: Dictionary = {}
static var _price_index_ready := false

static func price(route:String,mode:String)->int:
	var domains:={"normal":Seed.NORMAL,"expert":Seed.EXPERT,"bullet":Seed.BULLET_CAMPAIGN,"expert_bullet":Seed.EXPERT_BULLET_CAMPAIGN}
	if not domains.has(mode):return 0
	if not _price_index_ready:
		var groups: Dictionary = {}
		for row in rows():
			var key: String = "%s/%s" % [row.route,row.director]
			if not groups.has(key):groups[key]=[]
			groups[key].append(int(row.total_q))
		for key in groups:
			var prices: Array = groups[key]
			var q: int = prices[0]
			_price_index[key] = q if prices.size()>=2 and q>0 and prices.all(func(v):return v==q) else 0
		_price_index.make_read_only()
		_price_index_ready=true
	return int(_price_index.get("%s/%s" % [route,String(domains[mode])],0))

