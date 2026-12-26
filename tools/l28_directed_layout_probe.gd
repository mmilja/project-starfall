extends "l28_count_pool_probe.gd"
# Select replacement count layouts against the real directed variants,
# return/no-return branches and protected demos, not just ordinary pools.
const G:=preload("res://combat/strategy/strategy_grammar.gd")
const R:=preload("res://combat/strategy/campaign_strategy_recipe.gd")
const S:=preload("res://combat/core_attempt_seed.gd")
const Returns:=preload("res://combat/strategy/return_reserve.gd")
const Physical:=preload("res://combat/strategy/physical_source_variants.gd")
const Evasion:=preload("res://combat/strategy/evasive_family.gd")
const Price:=preload("res://combat/pressure/quarter_pricing.gd")

func demo_ok(enc:CombatEncounter,w:WaveDefinition,rule:Dictionary,strategic:Dictionary)->bool:
	var options:Array=[enc]
	if strategic.get("kind")==&"evasive":
		var actor:=G._source_actor(w,StringName(String(w.id)+"_needle"))
		if actor==null or actor.id==rule.owner:return false
		var original:FlightRoute=enc.routes.filter(func(r):return r.id==actor.route_id)[0]
		var routes:=Evasion.options(original)
		if routes.size()!=3:return false
		options.clear()
		for path in routes:
			var branch:=G._copy(enc);branch.routes[branch.routes.find(original)]=path;options.append(branch)
	for branch in options:
		if rule.module==&"warden_plasma_cannon":
			branch=G._warden_demo_role(branch,rule.wave,rule.owner)
			if branch==null:return false
		var r:=Physical.equipment_demo(branch,rule.wave,rule.owner,rule.module,Price.MAX_Q)
		if not r.ok or not G._demo_proof(r.encounter,rule.wave,r,rule.early):return false
	return true

func build(route:String,id:StringName,meta:Dictionary,variant:String,right:bool,wings:Array,rate:bool,layouts:Array)->CombatEncounter:
	var enc:=CombatEncounter.new();enc.id=&"l28_directed_layout"
	var w:=D.add_packet(enc,String(id),meta.template,variant,right);enc.waves.append(w)
	if not D.apply_pressure_revision(enc,w,route,7,right).ok:return null
	for i in layouts.size():
		if not D._add_count_actor(enc,w,"%s_count_%d"%[id,i],right,route,layouts[i]):return null
	for i in wings.size():B.add_wing(enc,w,"%s_bh_%d"%[id,i],right,wings[i],route,7)
	if rate:B.apply_double_rate(enc,w)
	return enc

func check_layout(route:String,id:StringName,layouts:Array,sources:Array)->bool:
	for ctx in sources:
		var base:Dictionary=ctx.base;var root:Dictionary=base.base if base.has("mode") else base
		var meta:Dictionary=root.added.get(id,{})
		if meta.is_empty():return false
		var variants:Array=root.pools[id].prices.keys() if root.pools.has(id) else [meta.variant]
		var wings:Array=base.get("evidence",{}).get(id,{}).get("wings",[])
		var rules:Dictionary=ctx.rules
		var demo:Array=ctx.demos.filter(func(d):return d.wave==id)
		var is_return:bool=ctx.returns.any(func(r):return r.from_wave==id or r.to_wave==id)
		var prices:=-1
		for v in variants:
			for right in [false,true]:
				var stock:=build(route,id,meta,v,right,wings,ctx.rate,[])
				var enc:=build(route,id,meta,v,right,wings,ctx.rate,layouts)
				if stock==null or enc==null:return false
				var w:WaveDefinition=enc.waves[0]
				var cat:=C.new(enc);var oldcat:=C.new(stock)
				var g:=D.legality(w,cat);var old:=D.legality(stock.waves[0],oldcat)
				var p:=D.new_price(w,cat)
				if not cat.errors.is_empty() or not p.ok or not g.ok or not old.ok or g.geometry.duration>old.geometry.duration:return false
				if prices<0:prices=p.total
				if prices!=p.total:return false
				if rules.has(id):
					var rule:Dictionary=rules[id]
					var packet:=G._prepare(enc,id,rule.kind,right)
					if not packet.ok:return false
					if String(rule.kind).begins_with("bullet_cadence"):
						var newer:CombatEncounter=packet.encounter
						var ng:=D.legality(newer.waves[0],C.new(newer))
						if not ng.ok or ng.geometry.duration!=g.geometry.duration:return false
					var actual:=G._prove(packet,StringName(route),id,ctx.seed,Price.MAX_Q,rule.early)
					if not actual.ok:return false
				for rule in demo:
					if not demo_ok(enc,w,rule,rules.get(id,{})):return false
				if is_return:
					var suffixes:Array=["_leader","_left","_right"] if (not base.has("mode") and route=="the_hive") else ["_relief"]
					var ids:=suffixes.map(func(x):return StringName(String(id)+x))
					if ids.size()==3:
						w=G._group_return_relief(w)
						if w==null:return false
						enc.waves[0]=w
					for actor in ids:
						if not G._strengthen_return(enc,w,actor):return false
					var a:=Returns._branch(enc,w,ids);var b:=Returns._branch(enc,w,[])
					if not a.ok or not b.ok or b.q<=a.q:return false
	return true

func _initialize()->void:
	var requested:=OS.get_cmdline_user_args()
	if requested.size()!=2:quit(1);return
	var route:String=requested[0]
	var wanted:Array=JSON.parse_string(requested[1])
	var sources:Array=[]
	for mode in [S.NORMAL,S.BULLET_CAMPAIGN,&"stress",S.EXPERT,S.EXPERT_BULLET_CAMPAIGN]:
		var dense:bool=mode in [S.BULLET_CAMPAIGN,S.EXPERT_BULLET_CAMPAIGN,&"stress"]
		var expert:bool=mode in [S.EXPERT,S.EXPERT_BULLET_CAMPAIGN]
		var domain:StringName=S.BULLET_CAMPAIGN if mode==&"stress" else mode
		var attempt:=S.derive("%032x"%240001,S.EXPERT if expert else S.NORMAL)
		var seed:="%016x"%attempt.enemy
		var base:Dictionary=B.compile(route,seed,expert,expert,false,false,7,2 if mode==&"stress" else 1) if dense else D.compile(route,seed,"r38_expert" if expert else D.NormalRecipes[route],false,false,7)
		if not base.ok:printerr("Old admitted parent unavailable "+route+": "+base.reason);quit(1);return
		sources.append({"base":base,"seed":attempt,"rules":R.rules(route,domain),"demos":R.demo_rules(route,domain) if mode==S.NORMAL else [],"returns":R.return_rules(base,domain),"rate":mode==&"stress"})
	var choices:=candidates();var accepted:=0;var rejected:=0
	for name in wanted:
		var id:=StringName(name)
		var selected:Array=[]
		var existing:Array=D.COUNT_LAYOUTS.LAYOUTS.get(id,[])
		# First try the current proposal, then one robust physical actor.
		if not existing.is_empty() and check_layout(route,id,existing,sources):selected=existing
		else:
			var ordered:=choices.duplicate()
			# Visible dives exercise a different channel than the existing
			# gunners; prefer them for loaded commander/beam groups.
			ordered.sort_custom(func(a,b):return int(a[0]!="needle")<int(b[0]!="needle"))
			for layout in ordered:
				if check_layout(route,id,[layout],sources):selected=[layout];break
		if selected.is_empty():rejected+=1
		else:accepted+=1
		print("L28 directed layout "+JSON.stringify({"route":route,"wave":id,"original":existing,"layouts":selected}))
	print("L28 directed layout summary redesigned=%d excluded=%d"%[accepted,rejected]);quit()
