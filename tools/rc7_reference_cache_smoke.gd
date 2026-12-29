extends SceneTree
## The cache is applicable only to the actual isolated cyclic RC7 export.
## Every case independently reconstructs its admitted source and checks that
## repeated comparisons still reject altered live facts, not just cold forgeries.
const Scope:=preload("res://rc/private_scope.gd")
const Bank:=preload("res://rc/rc7_cyclic_seed_bank.gd")
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Density:=preload("res://combat/pressure/bullet_campaign_library.gd")
const Recipe:=preload("res://combat/strategy/campaign_strategy_recipe.gd")
const Grammar:=preload("res://combat/strategy/strategy_grammar.gd")
const Seed:=preload("res://combat/core_attempt_seed.gd")
var failures:=0
var checks:=0
func _initialize()->void:call_deferred("verify")
func check(ok:bool,what:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("REFERENCE CACHE FAIL ",what)
func verify()->void:
	if not Scope.cyclic_active():printerr("Expected isolated cyclic RC7 export");quit(2);return
	var args:=OS.get_cmdline_user_args()
	var route:=args[0] if args.size()>0 else "orbital_defense"
	var mode:=StringName(args[1]) if args.size()>1 else Seed.NORMAL
	var seeds:=Bank.rows().filter(func(row):return row.route==route and row.director==String(mode))
	if seeds.size()!=2:printerr("Expected two certified roots");quit(2);return
	for row in seeds:
		var seed:=Seed.derive(row.root,mode)
		var expert:=mode in [Seed.EXPERT,Seed.EXPERT_BULLET_CAMPAIGN]
		var dense:=mode in [Seed.BULLET_CAMPAIGN,Seed.EXPERT_BULLET_CAMPAIGN]
		var enemy:="%016x"%seed.enemy
		var base:=Density.compile(route,enemy,expert,expert,false,false,20) if dense else Dynamic.compile(route,enemy,"r38_expert" if expert else Dynamic.NormalRecipes[route],false,false,20)
		check(base.get("ok",false),"Cold actual base")
		if not base.get("ok",false):continue
		var base_verify:Callable=Density.verify if dense else Dynamic.verify
		check(base_verify.call(base),"Initial base reconstruction")
		check(base_verify.call(base),"Repeat exact base comparison")
		var strategy:=Recipe.compile(base,seed)
		check(strategy.get("ok",false),"Cold strategy")
		if not strategy.get("ok",false):continue
		check(strategy.total_q==int(row.total_q) and strategy.source_signature==row.source_signature,"Exact admitted bank receipt")
		check(Recipe.verify(strategy,base,seed) and Grammar.verify(strategy),"Repeat verified current source")
		var fake:=strategy.duplicate();fake.total_q+=1;fake.make_read_only()
		check(not Grammar.verify(fake),"Distinct forged receipt never cache hit")
		var old_id:StringName=strategy.encounter.id
		strategy.encounter.id=&"changed_for_test"
		check(not Grammar.verify(strategy),"Same cached candidate with changed resource rejected")
		strategy.encounter.id=old_id
		check(Grammar.verify(strategy),"Restored exact resource passes")
		strategy.gates[&"invented_gate"]=1
		check(not Grammar.verify(strategy),"Same cached candidate with changed nested facts rejected")
		strategy.gates.erase(&"invented_gate")
		check(Grammar.verify(strategy),"Restored exact nested facts pass")
		var base_id:StringName=base.encounter.id
		base.encounter.id=&"changed_base_for_test"
		check(not base_verify.call(base) and not Grammar.verify(strategy),"Current base resource revalidated even on strategy cache hit")
		base.encounter.id=base_id
		check(base_verify.call(base) and Grammar.verify(strategy),"Exact base restored")
		if strategy.has("demo_specs"):
			var spec:Dictionary=strategy.demo_specs[0]
			var old:Dictionary=spec.reference
			spec.reference={}
			check(not Grammar.verify(strategy),"Same cached demonstration reference rejected after alteration")
			spec.reference=old
			check(Grammar.verify(strategy),"Restored exact demo reference passes")
		print("REFERENCE CACHE root=",row.root," route=",route," mode=",mode," checks=",checks," failures=",failures)
	print("REFERENCE CACHE checks=",checks," failures=",failures);quit(int(failures>0))
