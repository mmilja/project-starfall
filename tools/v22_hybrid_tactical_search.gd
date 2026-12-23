extends SceneTree
const Density:=preload("res://combat/pressure/bullet_campaign_library.gd")
const Recipe:=preload("res://combat/strategy/campaign_strategy_recipe.gd")
const Grammar:=preload("res://combat/strategy/strategy_grammar.gd")
const Seed:=preload("res://combat/core_attempt_seed.gd")
const ROUTES:=["orbital_defense","dead_colony","crimson_nebula","the_hive","event_horizon","final_armada"]
const CANDIDATES:=[
	[["r18_patrol_relief","expert_defense"],["r18_patrol_relief","expert_rook"]],
	[["r19_gantry_rail","expert_defense"],["r19_approach_patrol","expert_rook"],["r19_approach_patrol","expert_defense"]],
	[["r20_3_1","expert_rook"],["r20_4_2","expert_rook"]],
	[["r21_1_2","expert_defense"],["r21_2_3","expert_defense"],["r21_5_2","expert_rook"]],
	[["r22_1_4","expert_defense"],["r22_2_1","expert_defense"],["r22_4_3","expert_rook"]],
	[["r23_1_6","expert_rook"],["r23_2_5","expert_defense"],["r23_1_3","expert_defense"]],
]
func _initialize()->void:
	var selected:=-1
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--v22-sector="):selected=int(arg.get_slice("=",1))
	for i in 6:
		if selected>=0 and selected!=i:continue
		var route:String=ROUTES[i];var seed:=Seed.derive("%032x"%17001,Seed.EXPERT_BULLET_CAMPAIGN)
		var base:=Density.compile(route,"%016x"%seed.enemy,true,true)
		if not base.ok:print("V22 error ",route," ",base);continue
		var old:=Recipe.compile(base,seed)
		for option in CANDIDATES[i]:
			var rules:=Recipe.rules(route,Seed.EXPERT_BULLET_CAMPAIGN)
			if rules.has(StringName(option[0])):continue
			rules[StringName(option[0])]={"kind":StringName(option[1]),"early":false}
			var result:=Grammar.compile(base,seed,rules,false,Recipe.return_rules(base,Seed.EXPERT_BULLET_CAMPAIGN),[],false)
			print("V22 tactical ",route," ",option[0]," ",option[1]," old=",old.get("total_q",-1)," new=",result.get("total_q",-1)," ok=",result.get("ok",false)," reason=",result.get("reason",""))
	quit()
