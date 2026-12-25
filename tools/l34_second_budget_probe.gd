extends SceneTree
# Select real extra physical actors by incremental price, not by inflating a ceiling.
# Hold the scalar-only revision and original dense layout fixed; prove all mirrors
# and variants and ordinary/dense/2x admission before recording an option.
const D:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const B:=preload("res://combat/pressure/bullet_campaign_library.gd")
const C:=preload("res://combat/encounters/encounter_catalog.gd")

func candidate_rows()->Array:
	var out:Array=[]
	for at:float in [0.0,1.2,2.4,3.6,.6,1.8,3.0,4.2]:
		for x:float in [140.0,580.0,220.0,500.0]:
			out.append(["rook",x,at,2.1,4.3])
			if x in [140.0,580.0]:out.append(["needle",x,at,0.0,0.0])
	return out

func check(route:String,id:String,t:String,v:String,right:bool,wings:Array,layouts:Array,mode:int)->Dictionary:
	var enc:=CombatEncounter.new();enc.id=&"l34_second_budget_probe"
	var w:=D.add_packet(enc,id,t,v,right);enc.waves.append(w)
	if not D.apply_pressure_revision(enc,w,route,14,right).ok:return {"ok":false}
	var old_count:=w.spawns.size()
	for i in layouts.size():
		var new_index:int=D.COUNT_LAYOUTS.LAYOUTS.get(w.id,[]).size()+D.BUDGET_LAYOUTS.LAYOUTS.get(w.id,[]).size()+D.NEXT_BUDGET_LAYOUTS.LAYOUTS.get(w.id,[]).size()+i
		if not D._add_count_actor(enc,w,"%s_count_%d"%[id,new_index],right,route,layouts[i]):return {"ok":false}
		var actor:SpawnEvent=w.spawns.back();var hull:EnemyDefinition=enc.enemies.back()
		hull.health=D.Calibration.hp(hull.health,actor.id,14)
		if w.id not in D.Calibration.FULL_CLOCK_EXCEPTIONS:D.Calibration.apply_actor(actor,hull.behavior,14,w.id)
	if mode>0:
		for i in wings.size():B.add_wing(enc,w,"%s_bh_%d"%[id,i],right,wings[i],route,14)
	if mode==2:B.apply_double_rate(enc,w)
	var cat:=C.new(enc);var p:=D.new_price(w,cat);var g:=D.legality(w,cat)
	if not cat.errors.is_empty() or not p.ok or not g.ok or not D.clean_count_ingress(w,cat):return {"ok":false}
	return {"ok":true,"q":p.total,"duration":g.geometry.duration,"count":old_count}

func prove(route:String,id:String,t:String,variants:Array,wings:Array,layouts:Array,stock:Array)->Dictionary:
	var prices:=[];var deltas:=[]
	for mode in [0,1,2]:
		var expected:=-1
		for v in variants:
			for right in [false,true]:
				var p:=check(route,id,t,v,right,wings,layouts,mode)
				if not p.ok or p.duration>stock[mode].duration or p.q<=stock[mode].q:return {"ok":false}
				if expected<0:expected=p.q
				if expected!=p.q:return {"ok":false}
		prices.append(expected);deltas.append(expected-stock[mode].q)
	return {"ok":true,"prices":prices,"deltas":deltas}

func _initialize()->void:
	var requested:=OS.get_cmdline_user_args()
	var candidates:=candidate_rows()
	for route:String in D.NormalRecipes:
		if not requested.is_empty() and route not in requested:continue
		var base:=B.compile(route,"000000000003a981",false,false,false,false,13,1)
		if not base.ok:print("L34 BUDGET BASE FAIL ",route," ",base.reason);continue
		var total:=0
		for id in base.base.added:total+=base.base.pools[id].total if base.base.pools.has(id) else 0
		# Total sector is the actual sum, not a sector-mean packet.
		print("L34 second budget sector "+JSON.stringify({"route":route,"source_q":base.base.total_q,"target_q":roundi(.2*base.base.total_q),"dynamic_pool_q":total}))
		for id in base.base.added:
			if id in [&"r18_relay_patrol",&"r18_dive_screen",&"r18_protected_flank",&"r19_approach_patrol",&"r20_4_4",&"r20_1_3",&"r22_5_3",&"r23_3_3",&"r21_3_3",&"r21_4_3",&"r23_2_7",&"r21_1_2"]:continue
			var meta:Dictionary=base.base.added[id]
			var variants:Array=base.base.pools[id].prices.keys() if base.base.pools.has(id) else [meta.variant]
			var wings:Array=base.evidence.get(id,{}).get("wings",[])
			var stock:Array=[]
			for mode in [0,1,2]:stock.append(check(route,String(id),meta.template,variants[0],false,wings,[],mode))
			if not stock.all(func(p):return p.ok):
				print("L34 second budget skip "+JSON.stringify({"route":route,"wave":id,"reason":"scalar-only source unavailable"}));continue
			var target:=roundi(float(stock[0].q)*.2*float(base.base.total_q)/maxi(1,total))
			var options:Array=[]
			# Screen one variant cheaply, then prove a small price-ranked list across all.
			for layout in candidates:
				var p:=check(route,String(id),meta.template,variants[0],false,wings,[layout],0)
				if not p.ok or p.duration>stock[0].duration or p.q<=stock[0].q:continue
				options.append({"layout":layout,"delta":p.q-stock[0].q})
			options.sort_custom(func(a,b):return abs(a.delta-target)<abs(b.delta-target) if abs(a.delta-target)!=abs(b.delta-target) else a.delta<b.delta)
			var selected:=[];var witness:={}
			for opt in options:
				var p:=prove(route,String(id),meta.template,variants,wings,[opt.layout],stock)
				if p.ok:selected=[opt.layout];witness=p;break
			print("L34 second budget packet "+JSON.stringify({"route":route,"wave":id,"base_q":stock[0].q,"target_delta":target,"layouts":selected,"evidence":witness}))
	quit()
