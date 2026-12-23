extends SceneTree
const Density:=preload("res://combat/pressure/bullet_campaign_library.gd")
const Recipe:=preload("res://combat/strategy/campaign_strategy_recipe.gd")
const Grammar:=preload("res://combat/strategy/strategy_grammar.gd")
const Seed:=preload("res://combat/core_attempt_seed.gd")
const Evidence:=preload("res://profile/strategy_source_evidence.gd")
func _initialize()->void:
	var choice:=-1
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--v22-sector="):choice=int(arg.get_slice("=",1))
	for i in 6:
		if choice>=0 and choice!=i:continue
		var route:String=Evidence.ROUTES[i];var seed:=Seed.derive("%032x"%17001,Seed.EXPERT_BULLET_CAMPAIGN)
		var base:=Density.compile(route,"%016x"%seed.enemy,true,true)
		if not base.ok:print("V22 base rejected ",route," ",base.reason);continue
		var new:=Recipe.compile(base,seed)
		print("V22 strategic ",route," base=",base.total_q," q=",new.get("total_q",-1)," ok=",new.get("ok",false)," reason=",new.get("reason",""))
	quit()
