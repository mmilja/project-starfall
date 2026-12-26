extends SceneTree
# Select real extra physical actors by incremental price, not by inflating a ceiling.
# Hold the scalar-only revision and original dense layout fixed; prove all mirrors
# and variants and ordinary/dense/2x admission before recording an option.
const D:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const B:=preload("res://combat/pressure/bullet_campaign_library.gd")
const C:=preload("res://combat/encounters/encounter_catalog.gd")

func candidate_rows()->Array:
	var out:Array=[]
	for at:float in [4.925,4.525,4.125,3.525,2.925,2.325,1.725,1.125,.525,.125]:
		for x:float in [140.0,580.0,200.0,520.0]:
			out.append(["rook",x,at,2.1,4.3])
			if x in [140.0,580.0]:out.append(["needle",x,at,0.0,0.0])
	return out

func check(route:String,id:String,t:String,v:String,right:bool,wings:Array,layouts:Array,mode:int,revision:=20)->Dictionary:
	var enc:=CombatEncounter.new();enc.id=&"l42_second_budget_probe"
	var w:=D.add_packet(enc,id,t,v,right);enc.waves.append(w)
	if not D.apply_pressure_revision(enc,w,route,revision,right).ok:return {"ok":false}
	var old_count:=w.spawns.size()
	for i in layouts.size():
		var new_index:int=D.COUNT_LAYOUTS.LAYOUTS.get(w.id,[]).size()+D.BUDGET_LAYOUTS.LAYOUTS.get(w.id,[]).size()+D.NEXT_BUDGET_LAYOUTS.LAYOUTS.get(w.id,[]).size()+D.THIRD_BUDGET_LAYOUTS.LAYOUTS.get(w.id,[]).size()+D.FOURTH_BUDGET_LAYOUTS.LAYOUTS.get(w.id,[]).size()+D.FIFTH_BUDGET_LAYOUTS.LAYOUTS.get(w.id,[]).size()+D.SIXTH_BUDGET_LAYOUTS.LAYOUTS.get(w.id,[]).size()+i
		if not D._add_count_actor(enc,w,"%s_count_%d"%[id,new_index],right,route,layouts[i]):return {"ok":false}
		var actor:SpawnEvent=w.spawns.back();var hull:EnemyDefinition=enc.enemies.back()
		hull.health=D.Calibration.hp(hull.health,actor.id,revision)
		if w.id not in D.Calibration.FULL_CLOCK_EXCEPTIONS:D.Calibration.apply_actor(actor,hull.behavior,revision,w.id)
	if mode>0:
		for i in wings.size():B.add_wing(enc,w,"%s_bh_%d"%[id,i],right,wings[i],route,revision)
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

var expert_cache:Dictionary={}
func expert_witness(route:String,id:String,t:String,layouts:Array)->bool:
	var k:=route+"/"+id
	if not expert_cache.has(k):
		var context:Dictionary={"absent":true}
		for spec in D.recipe_for(route,"r38_expert"):
			if String(spec.id)!=id:continue
			var vs:Array=spec.get("variants",[spec.get("variant","")])
			var stock:=B.profile_for(B.group_key(spec.template,vs),true,StringName(id),true)
			if stock.is_empty():context={"invalid":true};break
			var profile:=B.derive_profile({"pressure_revision":19,"route":route},{"template":spec.template},vs,StringName(id),stock,false)
			if profile.is_empty():context={"invalid":true};break
			var wings:Array=profile.wings
			var old:Array=[]
			for mode in [0,1]:old.append(check(route,id,spec.template,vs[0],false,wings,[],mode,19))
			if not old.all(func(p):return p.ok):context={"invalid":true};break
			context={"variants":vs,"wings":wings,"template":spec.template,"old":old}
			break
		expert_cache[k]=context
	var c:Dictionary=expert_cache[k]
	if c.has("absent"):return true
	if c.has("invalid"):return false
	for mode in [0,1]:
		var expected:=-1
		for v in c.variants:
			for right in [false,true]:
				var result:=check(route,id,c.template,v,right,c.wings,layouts,mode)
				if not result.ok or result.duration>c.old[mode].duration or result.q<=c.old[mode].q:return false
				if expected<0:expected=result.q
				if result.q!=expected:return false
	return true

func _initialize()->void:
	var requested:=OS.get_cmdline_user_args()
	var candidates:=candidate_rows()
	for route:String in D.NormalRecipes:
		if not requested.is_empty() and route not in requested:continue
		var base:=B.compile(route,"000000000003a981",false,false,false,false,19,1)
		if not base.ok:print("L42 BUDGET BASE FAIL ",route," ",base.reason);continue
		var total:=0
		for id in base.base.added:total+=base.base.pools[id].total if base.base.pools.has(id) else 0
		# Total sector is the actual sum, not a sector-mean packet.
		print("L42 second budget sector "+JSON.stringify({"route":route,"source_q":base.base.total_q,"target_q":roundi(.1*base.base.total_q),"dynamic_pool_q":total}))
		for id in base.base.added:
			if requested.size()>1 and String(id)!=requested[1]:continue
			var meta:Dictionary=base.base.added[id]
			var variants:Array=base.base.pools[id].prices.keys() if base.base.pools.has(id) else [meta.variant]
			var wings:Array=base.evidence.get(id,{}).get("wings",[])
			var stock:Array=[]
			for mode in [0,1,2]:stock.append(check(route,String(id),meta.template,variants[0],false,wings,[],mode,19))
			if not stock.all(func(p):return p.ok):
				print("L42 second budget skip "+JSON.stringify({"route":route,"wave":id,"reason":"scalar-only source unavailable"}));continue
			var target:=roundi(float(stock[0].q)*.1*float(base.base.total_q)/maxi(1,total))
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
				if p.ok and expert_witness(route,String(id),meta.template,[opt.layout]):selected=[opt.layout];witness=p;break
			print("L42 second budget packet "+JSON.stringify({"route":route,"wave":id,"base_q":stock[0].q,"target_delta":target,"layouts":selected,"evidence":witness}))
	quit()
