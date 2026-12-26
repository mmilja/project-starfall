extends SceneTree
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Density:=preload("res://combat/pressure/bullet_campaign_library.gd")
const Grammar:=preload("res://combat/strategy/strategy_grammar.gd")
const Recipe:=preload("res://combat/strategy/campaign_strategy_recipe.gd")
const Seed:=preload("res://combat/core_attempt_seed.gd")
func count(m:Dictionary)->int:
	var total:=0
	for w in m.encounter.waves:
		if w.terminal_encounter==null:total+=w.spawns.size()
	return total

func _initialize()->void:
	var requested:=OS.get_cmdline_user_args()
	var checked:=0;var failed:=0;var stress_checked:=0
	if Dynamic.sector_q_limit(19)!=0 or not Dynamic.sector_q_fits(19,8193) or Dynamic.sector_q_fits(17,8193) or Dynamic.sector_q_fits(19,0):
		printerr("L41 sector limit contract failed");quit(1);return
	for route:String in Dynamic.NormalRecipes:
		if not requested.is_empty() and route not in requested:continue
		for expert:bool in [false,true]:
			var mode:StringName=Seed.EXPERT if expert else Seed.NORMAL
			var attempt:=Seed.derive("%032x"%240001,mode);var enemy:="%016x"%attempt.enemy
			var recipe:String="r38_expert" if expert else Dynamic.NormalRecipes[route]
			var normal:=Dynamic.compile(route,enemy,recipe,false,false,19)
			var dense:=Density.compile(route,enemy,expert,expert,false,false,19)
			if not Dynamic.verify(normal) or not Density.verify(dense) or normal.source_signature!=dense.base.source_signature:
				failed+=1;printerr("L41 derived rejected "+route+" "+recipe+" "+normal.get("reason","normal verify")+"; "+dense.get("reason","verify"));continue
			if not expert:
				var strongest:=Density.compile(route,enemy,false,false,false,false,19,2)
				if not Density.verify(strongest) or strongest.base.source_signature!=normal.source_signature or strongest.total_q<=dense.total_q or strongest.overlap_ticks<dense.overlap_ticks:
					failed+=1;printerr("L41 second density rejected "+route+" "+strongest.get("reason","monotonic source"));continue
				var sg:=Grammar.compile(strongest,attempt,Recipe.rules(route,Seed.BULLET_CAMPAIGN),true,Recipe.return_rules(strongest,Seed.BULLET_CAMPAIGN),[],false)
				if not Grammar.verify(sg):failed+=1;printerr("L41 stress grammar rejected "+route+" "+sg.get("reason","verify"));continue
				print("L41 stronger "+JSON.stringify({"route":route,"parent_signature":normal.source_signature,"first_q":dense.total_q,"second_q":strongest.total_q,"first_overlap":dense.overlap_ticks,"second_overlap":strongest.overlap_ticks,"increased_packets":strongest.increased_packets,"directed_q":sg.total_q,"stress_count":count(sg),"dense_count":count(strongest),"base_count":count(normal)}));stress_checked+=1
			var a:=Grammar.compile(normal,attempt,Recipe.rules(route,mode),true,Recipe.return_rules(normal,mode),Recipe.demo_rules(route,mode),false)
			var dmode:StringName=Seed.EXPERT_BULLET_CAMPAIGN if expert else Seed.BULLET_CAMPAIGN
			var b:=Grammar.compile(dense,attempt,Recipe.rules(route,dmode),true,Recipe.return_rules(dense,dmode),Recipe.demo_rules(route,dmode),false)
			if not Grammar.verify(a) or not Grammar.verify(b):failed+=1;printerr("L41 grammar rejected "+route+" "+recipe+" "+a.get("reason","normal verified")+"; "+b.get("reason","dense verified"));continue
			print("L41 derived "+JSON.stringify({"route":route,"expert":expert,"parent_signature":normal.source_signature,"base_q":normal.total_q,"dense_q":dense.total_q,"directed_base_q":a.total_q,"directed_dense_q":b.total_q,"directed_base_count":count(a),"directed_dense_count":count(b),"base_source_count":count(normal)}));checked+=1
	print("L41 derived checked=%d stress=%d failures=%d"%[checked,stress_checked,failed]);quit(int(failed>0))
