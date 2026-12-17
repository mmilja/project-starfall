extends "s19_strategy_rank_matrix_smoke.gd"
const DynamicRamp:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const RampRecipe:=preload("res://combat/strategy/campaign_strategy_recipe.gd")
const RampProfile:=preload("res://combat/strategy/normal_pressure_ramp.gd")
const RampPacing:=preload("res://combat/pressure/hardening_pacing.gd")

func verify()->void:
	var rows:=0
	var deltas:Dictionary={}
	var selected:=-1
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--q03-source-sector="):selected=int(arg.get_slice("=",1))
	for i in 6:
		if selected>=0 and selected!=i:continue
		var route:String=Session.CHAIN[i]
		var starter_gate_ids:Array=[]
		for j in 8:
			var seed:=Seed.derive("%032x"%(19001+i+j*1111),Seed.NORMAL)
			var base:=DynamicRamp.compile(route,"%016x"%seed.enemy,DynamicRamp.NormalRecipes[route])
			var before:=Grammar.compile(base,seed,RampRecipe.rules(route,Seed.NORMAL),false,RampRecipe.return_rules(base,Seed.NORMAL),RampRecipe.demo_rules(route,Seed.NORMAL))
			var after:=RampRecipe.compile(base,seed)
			check(before.ok and after.ok,"Both source variants admitted: "+route+" "+str(after.get("reason")))
			if not before.ok or not after.ok:continue
			check(RampRecipe.verify(after,base,seed) and not before.has("normal_ramp"),"Admitted profile belongs to live Normal only")
			var expected:int=RampProfile.HULLS[route].size()+int(route=="dead_colony")+2*int(route=="final_armada")
			check(after.total_q-before.total_q==expected,"Exact paid durability quarter delta")
			if starter_gate_ids.is_empty():starter_gate_ids=after.gates.keys()
			check(after.gates.keys()==starter_gate_ids and after.gates.keys()==before.gates.keys(),"Same fixed gate identities")
			if not deltas.has(route):deltas[route]=[before.total_q,after.total_q,after.gates]
			check(deltas[route]==[before.total_q,after.total_q,after.gates],"Paid gate amounts fixed across eight roots")
			check(after.encounter.waves.size()==before.encounter.waves.size(),"Unchanged packet count")
			for w in after.encounter.waves.size():
				check(after.encounter.waves[w].id==before.encounter.waves[w].id,"Exact wave order")
				if not after.normal_ramp.has(after.encounter.waves[w].id):
					check(RampPacing.signature(after.encounter.waves[w])==RampPacing.signature(before.encounter.waves[w]),"Untuned source identical")
			rows+=1
	var e_seed:=Seed.derive("%032x"%6289,Seed.EXPERT)
	var e_base:=DynamicRamp.compile("orbital_defense","%016x"%e_seed.enemy,"r38_expert")
	var expert:=RampRecipe.compile(e_base,e_seed)
	check(expert.ok and not expert.has("normal_ramp"),"Expert source unchanged by Normal ramp")
	var invalid:=Grammar.compile(e_base,e_seed,RampRecipe.rules("orbital_defense",Seed.EXPERT),false,RampRecipe.return_rules(e_base,Seed.EXPERT),RampRecipe.demo_rules("orbital_defense",Seed.EXPERT),true)
	check(not invalid.ok,"Reject Normal ramp at Expert boundary")
	check(rows==(48 if selected<0 else 8),"Complete eight-root Normal source matrix")
	print("Q03 price and source rows=%d failures=%d %s"%[rows,failures,JSON.stringify(deltas)])
	quit(1 if failures>0 else 0)
