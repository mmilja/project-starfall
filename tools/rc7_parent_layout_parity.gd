extends SceneTree
## Compare entire source and receipt manifests between exact baseline and
## candidate packs. No profile writes or changes to source acceptance.
const Scope:=preload("res://rc/private_scope.gd")
const Bank:=preload("res://rc/rc7_cyclic_seed_bank.gd")
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Density:=preload("res://combat/pressure/bullet_campaign_library.gd")
const Recipe:=preload("res://combat/strategy/campaign_strategy_recipe.gd")
const Seed:=preload("res://combat/core_attempt_seed.gd")
const Sig:=preload("res://combat/pressure/hardening_pacing.gd")
var count:=0
var failures:=0
func _initialize()->void:call_deferred("measure")
func measure()->void:
	if not Scope.cyclic_active():printerr("Expected isolated cyclic RC7 export");quit(2);return
	var args:=OS.get_cmdline_user_args()
	var route:String=args[0] if not args.is_empty() else ""
	if route.is_empty():printerr("Expected exact bank route");quit(2);return
	for row in Bank.rows():
		if row.route!=route:continue
		var started:=Time.get_ticks_usec()
		var seed:=Seed.derive(row.root,StringName(row.director))
		var expert:bool=seed.director in [Seed.EXPERT,Seed.EXPERT_BULLET_CAMPAIGN]
		var dense:bool=seed.director in [Seed.BULLET_CAMPAIGN,Seed.EXPERT_BULLET_CAMPAIGN]
		var enemy:="%016x"%seed.enemy
		var base:=Density.compile(row.route,enemy,expert,expert,false,false,20) if dense else Dynamic.compile(row.route,enemy,"r38_expert" if expert else Dynamic.NormalRecipes[row.route],false,false,20)
		if not base.get("ok",false):failures+=1;printerr("ROOT COMPILE FAIL ",row.root);continue
		var strategy:=Recipe.compile(base,seed)
		var ok:bool=strategy.get("ok",false) and strategy.get("source_signature")==row.source_signature and strategy.get("total_q")==int(row.total_q)
		if not ok:failures+=1;printerr("ROOT STRATEGY FAIL ",row.root);continue
		var proof:={"route":row.route,"mode":row.director,"root":row.root,"base_receipt_signature":Sig.signature(base.receipts),"base_manifest_signature":Sig.signature(base),"strategy_receipt_signature":Sig.signature(strategy.receipts),"strategy_manifest_signature":Sig.signature(strategy),"source_signature":strategy.source_signature,"total_q":strategy.total_q,"ms":float(Time.get_ticks_usec()-started)/1000.0}
		count+=1
		print("ROOT COMPILE ",JSON.stringify(proof))
	print("ROOT COMPILE DONE count=",count," failures=",failures)
	quit(int(failures>0 or count!=8))
