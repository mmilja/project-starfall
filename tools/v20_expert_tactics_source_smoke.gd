extends SceneTree
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Recipe:=preload("res://combat/strategy/campaign_strategy_recipe.gd")
const Grammar:=preload("res://combat/strategy/strategy_grammar.gd")
const Evidence:=preload("res://profile/strategy_source_evidence.gd")
const Seed:=preload("res://combat/core_attempt_seed.gd")
var failures:=0
func require(ok:bool,label:String)->void:
	if not ok:failures+=1;printerr(label)
func _initialize()->void:
	var cases:=0;var selected:=-1
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--v20-sector="):selected=int(arg.get_slice("=",1))
	for i in 6:
		if selected>=0 and selected!=i:continue
		var route:String=Evidence.ROUTES[i]
		for root_id in range(1,7 if selected>=0 else 2):
			var seed:=Seed.derive("%032x"%root_id,Seed.EXPERT)
			var base:=Dynamic.compile(route,"%016x"%seed.enemy,"r38_expert")
			if not base.ok:require(false,"Base compilation "+route);continue
			var source:=Recipe.compile(base,seed)
			var q:=Evidence.expected("expert",i,3)
			require(source.get("ok",false) and Grammar.verify(source) and source.total_q==q,"Revised exact Expert source "+route+str(source.get("reason","")))
			var evidence:=Evidence.capture(source)
			require(evidence.get("version")==3 and evidence.get("total_q")==q,"New exact V3 receipt")
			cases+=1
		for mode in [Seed.NORMAL,Seed.BULLET_CAMPAIGN]:require(Recipe.rules(route,mode)==Recipe.rules(route,mode,false),"Unchanged other mode rules")
	print("V20 Expert source cases=%d failures=%d"%[cases,failures]);quit(int(failures>0))
