extends SceneTree
# Exact directed packet proof for candidate additions only. The actual
# production whole-route qualification still runs after selection.
const D:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const B:=preload("res://combat/pressure/bullet_campaign_library.gd")
const G:=preload("res://combat/strategy/strategy_grammar.gd")
const R:=preload("res://combat/strategy/campaign_strategy_recipe.gd")
const S:=preload("res://combat/core_attempt_seed.gd")
const C:=preload("res://combat/encounters/encounter_catalog.gd")
const P:=preload("res://combat/strategy/physical_source_variants.gd")
const E:=preload("res://combat/strategy/evasive_family.gd")
const Ret:=preload("res://combat/strategy/return_reserve.gd")
const Price:=preload("res://combat/pressure/quarter_pricing.gd")
func bad(reason:String)->Dictionary:return {"ok":false,"reason":reason}

func context(route:String,expert:bool,dense:bool,rate:int)->Dictionary:
	var seed:=S.derive("%032x"%240001,S.EXPERT if expert else S.NORMAL)
	var enemy:="%016x"%seed.enemy
	var mode:StringName=S.EXPERT_BULLET_CAMPAIGN if expert and dense else (S.EXPERT if expert else (S.BULLET_CAMPAIGN if dense else S.NORMAL))
	var base:Dictionary=B.compile(route,enemy,expert,expert,false,false,20,rate) if dense else D.compile(route,enemy,"r38_expert" if expert else D.NormalRecipes[route],false,false,20)
	if not base.ok:return bad("Base "+str(base.reason))
	var root:Dictionary=base.base if dense else base
	var demos:Dictionary={}
	if mode==S.NORMAL or mode==S.BULLET_CAMPAIGN:
		for rule in R.demo_rules(route,S.NORMAL):demos[rule.wave]=rule
	return {"ok":true,"route":route,"seed":seed,"mode":mode,"base":base,"root":root,"rules":R.rules(route,mode),"demos":demos,"returns":R.return_rules(base,mode),"dense":dense,"rate":rate}

func remove_selected(enc:CombatEncounter,w:WaveDefinition)->String:
	var id:=""
	# All selected L42 additions have exactly one final count-slot actor.
	if not D.SEVENTH_BUDGET_LAYOUTS.LAYOUTS.has(w.id):return id
	var count:int=D.COUNT_LAYOUTS.LAYOUTS.get(w.id,[]).size()+D.BUDGET_LAYOUTS.LAYOUTS.get(w.id,[]).size()+D.NEXT_BUDGET_LAYOUTS.LAYOUTS.get(w.id,[]).size()+D.THIRD_BUDGET_LAYOUTS.LAYOUTS.get(w.id,[]).size()+D.FOURTH_BUDGET_LAYOUTS.LAYOUTS.get(w.id,[]).size()+D.FIFTH_BUDGET_LAYOUTS.LAYOUTS.get(w.id,[]).size()+D.SIXTH_BUDGET_LAYOUTS.LAYOUTS.get(w.id,[]).size()
	id="%s_count_%d"%[w.id,count]
	for a in w.spawns:
		if String(a.id)!=id:continue
		var def:EnemyDefinition;var path:FlightRoute
		for d in enc.enemies:
			if d.id==a.enemy_id:def=d;break
		for r in enc.routes:
			if r.id==a.route_id:path=r;break
		if def==null or path==null:return ""
		w.spawns.erase(a);enc.enemies.erase(def);enc.routes.erase(path)
		return id
	return ""

func check_one(c:Dictionary,wid:StringName,variant:String,right:bool,layout:Array)->Dictionary:
	var meta:Dictionary=c.root.added[wid]
	var enc:=CombatEncounter.new();enc.id=&"l42_directed_probe"
	var w:=D.add_packet(enc,String(wid),meta.template,variant,right);enc.waves.append(w)
	if not D.apply_pressure_revision(enc,w,c.route,20,right).ok:return bad("base apply")
	var id:=remove_selected(enc,w)
	if id.is_empty():return bad("missing selected slot")
	if not layout.is_empty():
		if not D._add_count_actor(enc,w,id,right,c.route,layout):return bad("arrival")
		var a:SpawnEvent=w.spawns.back();var d:EnemyDefinition=enc.enemies.back()
		d.health=D.Calibration.hp(d.health,a.id,20)
		if w.id not in D.Calibration.FULL_CLOCK_EXCEPTIONS and not (w.id==&"r21_4_2" and d.behavior==preload("res://combat/encounters/enemy_definition.gd").Behavior.ROOK):D.Calibration.apply_actor(a,d.behavior,20,w.id)
	if c.dense:
		var wings:Array=c.base.evidence.get(wid,{}).get("wings",[])
		for i in wings.size():B.add_wing(enc,w,"%s_bh_%d"%[wid,i],right,wings[i],c.route,20)
	if c.rate==2:B.apply_double_rate(enc,w)
	var catalog:=C.new(enc)
	var price:=D.new_price(w,catalog);var legal:=D.legality(w,catalog)
	if not catalog.errors.is_empty() or not price.ok or not legal.ok or not D.clean_count_ingress(w,catalog):return bad("base geometry/debit "+str(legal.get("reason",price.get("reason","ingress"))))
	var demo:Dictionary=c.demos.get(wid,{})
	var reprise:Dictionary=demo if c.mode==S.BULLET_CAMPAIGN else {}
	var rule:Dictionary=c.rules.get(wid,{"kind":&"","early":reprise.get("early",false)})
	if c.rules.has(wid) or not reprise.is_empty():
		var packet:=G._plain_packet(enc) if rule.kind==&"" else G._prepare(enc,wid,rule.kind,right,20)
		if not packet.ok:return bad("prepare "+packet.reason)
		var proof:=G._reprise_prove(packet,StringName(c.route),wid,c.seed,Price.MAX_Q,rule.early,reprise)
		if not proof.ok:return bad("strategy "+proof.reason)
	if c.mode==S.NORMAL and not demo.is_empty():
		var options:Array=[enc]
		if rule.kind==&"evasive":
			var actor:=G._source_actor(w,StringName(String(w.id)+"_needle"))
			if actor==null:return bad("demo missing evasion")
			var path:FlightRoute=enc.routes.filter(func(x):return x.id==actor.route_id)[0]
			var alternatives:=E.options(path)
			if alternatives.size()!=3:return bad("demo evasive options")
			options.clear()
			for alt in alternatives:
				var branch:=G._copy(enc);branch.routes[branch.routes.find(path)]=alt;options.append(branch)
		for branch in options:
			if demo.module==&"warden_plasma_cannon":branch=G._warden_demo_role(branch,wid,demo.owner)
			if branch==null:return bad("demo role")
			var result:=P.equipment_demo(branch,wid,demo.owner,demo.module,Price.MAX_Q)
			if not result.ok or not G._demo_proof(result.encounter,wid,result,demo.early):return bad("demo unsafe")
	for pair in c.returns:
		if wid not in [pair.from_wave,pair.to_wave]:continue
		var ids:Array=pair.return_ids if pair.to_wave==wid else pair.return_ids.map(func(x):return StringName(String(x).replace(String(pair.to_wave),String(wid))))
		if ids.size()==3:
			var changed:=G._group_return_relief(w)
			if changed==null:return bad("return relief")
			enc.waves[0]=changed;w=changed
		for rid in ids:
			if not G._strengthen_return(enc,w,rid):return bad("return hull")
		var absent:=Ret._branch(enc,w,ids);var full:=Ret._branch(enc,w,[])
		if not absent.ok or not full.ok or full.q<=absent.q:return bad("return geometry")
	return {"ok":true,"q":price.total,"duration":legal.geometry.duration}

func prove(contexts:Array,wid:StringName,layout:Array)->Dictionary:
	for context in contexts:
		if not context.root.added.has(wid):continue
		var meta:Dictionary=context.root.added[wid]
		var variants:Array=context.root.pools[wid].prices.keys() if context.root.pools.has(wid) else [meta.variant]
		var q:=-1
		for v in variants:
			for right in [false,true]:
				var p:=check_one(context,wid,v,right,layout)
				if not p.ok:return bad(str(context.mode)+" x"+str(context.rate)+" "+v+" "+str(right)+" "+p.reason)
				if q<0:q=p.q
				if p.q!=q:return bad("unequal source pool debit")
	return {"ok":true}

func _initialize()->void:
	var args:=OS.get_cmdline_user_args()
	var route:=args[0] if not args.is_empty() else "orbital_defense"
	var only:=args[1] if args.size()>1 else ""
	var contexts:Array=[]
	for pair in [[false,false,1],[false,true,1],[false,true,2],[true,false,1],[true,true,1]]:
		var c:=context(route,pair[0],pair[1],pair[2]);if not c.ok:printerr(c.reason);quit(1);return
		contexts.append(c)
	var ids:Array=D.SEVENTH_BUDGET_LAYOUTS.LAYOUTS.keys();ids.sort()
	for id in ids:
		if not contexts[0].root.added.has(StringName(id)) or (not only.is_empty() and id!=only):continue
		var stock:Array=D.SEVENTH_BUDGET_LAYOUTS.LAYOUTS[id][0]
		var proof:=prove(contexts,StringName(id),stock)
		if proof.ok:print("L42 DIRECTED "+JSON.stringify({"wave":id,"layout":stock,"status":"retained"}));continue
		var original_reason:String=proof.reason
		var candidates:Array=[]
		for at:float in [4.525,4.125,3.525,2.925,2.325,1.725,1.125,.525,.125,4.925]:
			for x:float in [140.0,580.0,200.0,520.0]:
				var candidate:Array=[stock[0],x,at,stock[3],stock[4]]
				if candidate!=stock:candidates.append(candidate)
		var accepted:Array=[]
		for candidate in candidates:
			if prove(contexts,StringName(id),candidate).ok:accepted=candidate;break
		if accepted.is_empty():
			var old:=prove(contexts,StringName(id),[])
			if not old.ok:print("L42 DIRECTED "+JSON.stringify({"wave":id,"layout":[],"status":"scalar_rejected","reason":old.reason,"original_reason":original_reason}));continue
		print("L42 DIRECTED "+JSON.stringify({"wave":id,"layout":accepted,"status":"replaced" if not accepted.is_empty() else "unadmitted_addition","original_reason":original_reason}))
	quit()
