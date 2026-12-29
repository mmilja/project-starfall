extends SceneTree
## Reconstruct all historical predecessor layouts independently, even duplicate
## keys, from fixed cyclic bank roots. A current layout is not a proof.
const Bank:=preload("res://rc/rc7_cyclic_seed_bank.gd")
const Scope:=preload("res://rc/private_scope.gd")
const Seed:=preload("res://combat/core_attempt_seed.gd")
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Density:=preload("res://combat/pressure/bullet_campaign_library.gd")
const Table:=preload("res://combat/pressure/rc7_parent_layout_data.gd")
var rows:Dictionary={}
var comparisons:int=0
func _initialize()->void:call_deferred("measure")
func fail(reason:String)->void:
	printerr("HINT GENERATOR FAIL ",reason)
	quit(1)
func measure()->void:
	if not Scope.cyclic_active():fail("Expected cyclic export");return
	var args:=OS.get_cmdline_user_args()
	var route_filter:String=args[0] if args.size()>0 else ""
	var mode_filter:String=args[1] if args.size()>1 else ""
	var all_bank:=Bank.rows().filter(func(row):return row.director in [String(Seed.BULLET_CAMPAIGN),String(Seed.EXPERT_BULLET_CAMPAIGN)] and (route_filter.is_empty() or row.route==route_filter) and (mode_filter.is_empty() or row.director==mode_filter))
	if all_bank.is_empty():fail("No exact compiled source roots");return
	for row in all_bank:
		var started:=Time.get_ticks_usec()
		var mode:=StringName(row.director)
		var expert:=mode==Seed.EXPERT_BULLET_CAMPAIGN
		var seed:=Seed.derive(row.root,mode)
		var route:String=row.route
		var base:=Dynamic.compile(route,"%016x"%seed.enemy,"r38_expert" if expert else Dynamic.NormalRecipes[route],false,false,20)
		if not base.get("ok",false) or not Dynamic.verify(base):fail("Base "+route+" "+row.root);return
		var parent:=base.duplicate(false);parent.pressure_revision=19
		for original:WaveDefinition in base.encounter.waves:
			if not base.added.has(original.id):continue
			var meta:Dictionary=base.added[original.id]
			if route=="final_armada" and meta.template=="fleet_orders" and String(original.id).get_slice("_",2).to_int()%2==1:continue
			var variants:Array=base.pools[original.id].prices.keys() if base.pools.has(original.id) else [meta.variant]
			var stock:=Density.profile_for(Density.group_key(meta.template,variants),expert,original.id,expert,false)
			if stock.is_empty():fail("No historical stock "+route+"/"+String(original.id));return
			var key:=JSON.stringify([route,String(meta.template),variants,String(original.id),stock.wings,not expert],"",true)
			var proof:=Density.derive_profile(parent,meta,variants,original.id,stock,not expert,false)
			if proof.is_empty():fail("Historical derivation rejected "+route+"/"+String(original.id));return
			if key!=Table.key(route,String(meta.template),variants,original.id,stock.wings,not expert):fail("Key changed "+key);return
			var hint:=Table.lookup(route,String(meta.template),variants,original.id,stock.wings,not expert)
			if hint!=proof.wings:fail("Historical hint mismatch "+row.root+" "+key);return
			# Callers must not be able to mutate the shipped dictionary's arrays.
			hint[0][0]=99999.0
			if Table.lookup(route,String(meta.template),variants,original.id,stock.wings,not expert)!=proof.wings:fail("Hint mutated "+key);return
			if rows.has(key):
				comparisons+=1
				if rows[key]!=proof.wings:fail("Conflicting historical layout "+row.root+" "+key);return
				continue
			rows[key]=proof.wings.duplicate(true)
			print("PARENT LAYOUT ",JSON.stringify({"key":key,"wings":proof.wings}))
		print("HINT GENERATOR ROOT ",route," ",row.director," ",row.root," layouts=",rows.size()," ms=",(Time.get_ticks_usec()-started)/1000.0)
	var expected_keys:=Table.LAYOUTS.keys().filter(func(k):
		var parts:Variant=JSON.parse_string(k)
		return parts is Array and parts.size()==6 and (route_filter.is_empty() or parts[0]==route_filter) and (mode_filter.is_empty() or parts[5]==(mode_filter==String(Seed.BULLET_CAMPAIGN))))
	if rows.size()!=expected_keys.size() or not expected_keys.all(func(k):return rows.has(k)):fail("Unverified hint key");return
	if not Table.lookup("unknown","unknown",[],&"unknown",[],false).is_empty():fail("Unknown key returned a hint");return
	print("HINT GENERATOR DONE roots=",all_bank.size()," rows=",rows.size()," duplicate_consistency_checks=",comparisons)
	quit()
