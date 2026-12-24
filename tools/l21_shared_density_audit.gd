extends SceneTree
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Density:=preload("res://combat/pressure/bullet_campaign_library.gd")
const Grammar:=preload("res://combat/strategy/strategy_grammar.gd")
const Recipe:=preload("res://combat/strategy/campaign_strategy_recipe.gd")
const Seed:=preload("res://combat/core_attempt_seed.gd")
func _initialize()->void:
	var checked:=0;var failed:=0
	for route:String in Dynamic.NormalRecipes:
		for expert:bool in [false,true]:
			var mode:StringName=Seed.EXPERT if expert else Seed.NORMAL
			var attempt:=Seed.derive("%032x"%240001,mode);var enemy:="%016x"%attempt.enemy
			var recipe:String="r38_expert" if expert else Dynamic.NormalRecipes[route]
			var normal:=Dynamic.compile(route,enemy,recipe,false,false,1)
			var dense:=Density.compile(route,enemy,expert,expert,false,false,1)
			if not Dynamic.verify(normal) or not Density.verify(dense) or normal.source_signature!=dense.base.source_signature:
				failed+=1;printerr("L21 derived rejected "+route+" "+recipe+" "+dense.get("reason","verify"));continue
			var a:=Grammar.compile(normal,attempt,Recipe.rules(route,mode),true,Recipe.return_rules(normal,mode),Recipe.demo_rules(route,mode),false)
			var dmode:StringName=Seed.EXPERT_BULLET_CAMPAIGN if expert else Seed.BULLET_CAMPAIGN
			var b:=Grammar.compile(dense,attempt,Recipe.rules(route,dmode),true,Recipe.return_rules(dense,dmode),Recipe.demo_rules(route,dmode),false)
			if not Grammar.verify(a) or not Grammar.verify(b):failed+=1;printerr("L21 grammar rejected "+route+" "+recipe+" "+a.get("reason","normal verified")+"; "+b.get("reason","dense verified"));continue
			print("L21 derived "+JSON.stringify({"route":route,"expert":expert,"parent_signature":normal.source_signature,"base_q":normal.total_q,"dense_q":dense.total_q,"directed_base_q":a.total_q,"directed_dense_q":b.total_q}));checked+=1
	print("L21 derived checked=%d failures=%d"%[checked,failed]);quit(int(failed>0))
