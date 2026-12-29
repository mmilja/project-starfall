extends RefCounted
## Isolated candidate only: an offline proof bank, never a substitute for
## real source compilation or the banking session's existing authority.
const Seed:=preload("res://combat/core_attempt_seed.gd")
const Cycle:=preload("res://combat/strategy/cyclic_flight.gd")
const Plan:=preload("res://combat/strategy/cyclic_source_plan.gd")
const Pacing:=preload("res://combat/pressure/hardening_pacing.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")

static func rows()->Array:
	var bank:Variant=JSON.parse_string(load("res://rc/rc7_cyclic_seed_bank_data.gd").DATA)
	return bank if bank is Array else []

static func choose(route:String,domain:StringName,excluded:Array)->Dictionary:
	# Two distinct roots per route and mode permit repeated retries without
	# reusing the immediately preceding attempt or any prior stage receipt.
	var options:=rows().filter(func(row):return row.route==route and row.director==String(domain) and row.root not in excluded)
	if options.is_empty():return {}
	return Seed.derive(options[0].root,domain)

# Saved-record validation asks for the same fixed price many times when
# opening a populated campaign menu. Parse the shipped bank once for this
# scalar lookup; keep rows()/choose()/admit() independent of the cache.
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

static func admit(manifest:Dictionary,recoveries:Dictionary)->Dictionary:
	var seed:Dictionary=manifest.get("seed",{})
	if not manifest.get("ok",false) or manifest.get("lab_seed",true) or manifest.get("base",{}).get("pressure_revision",0)!=20 or Seed.reproduce(seed).is_empty():return {}
	if Pacing.signature(manifest.encounter)!=manifest.source_signature:return {}
	var matches:=rows().filter(func(r):return r.route==manifest.route and r.director==String(seed.director) and r.root==seed.root and r.source_signature==manifest.source_signature and int(r.total_q)==manifest.total_q and int(r.version)==Plan.VERSION)
	if matches.size()!=1:return {}
	var row:Dictionary=matches[0]
	var catalog:=Catalog.new(manifest.encounter)
	if not catalog.errors.is_empty():return {}
	var periods:={}
	var unchanged:=[]
	for wave in manifest.encounter.waves:
		if wave.terminal_encounter!=null:continue
		var reward_rows:Dictionary=recoveries.get(wave.id,{})
		if not Plan.requires_recurring(wave,catalog,reward_rows):
			if row.periods.has(String(wave.id)) or String(wave.id) not in row.unchanged:return {}
			unchanged.append(String(wave.id))
			continue
		var stored:Dictionary=row.periods.get(String(wave.id),{})
		if stored.is_empty() or String(wave.id) in row.unchanged:return {}
		var expected:=[]
		var clear:WaveClear=catalog.clears[wave.clear_id]
		for actor in wave.spawns:
			if Cycle.completion(wave,actor,actor.id in clear.required_carriers or reward_rows.has(actor.id))!=Cycle.Completion.REPEAT:continue
			if Cycle.circuit_seconds(wave,actor,catalog.enemies[actor.enemy_id],catalog.routes[actor.route_id])<=0.0:continue
			expected.append(String(actor.id))
		if stored.size()!=expected.size() or not expected.all(func(id):return stored.has(id) and int(stored[id])>0):return {}
		var wave_periods:={}
		for id in stored:wave_periods[StringName(id)]=int(stored[id])
		periods[wave.id]=wave_periods
	if periods.size()!=row.periods.size() or unchanged.size()!=row.unchanged.size():return {}
	return {"periods":periods,"source_signature":row.source_signature,"total_q":int(row.total_q),"root":row.root}
