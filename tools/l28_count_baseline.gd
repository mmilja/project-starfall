extends SceneTree
const D:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const B:=preload("res://combat/pressure/bullet_campaign_library.gd")
const G:=preload("res://combat/strategy/strategy_grammar.gd")
const R:=preload("res://combat/strategy/campaign_strategy_recipe.gd")
const S:=preload("res://combat/core_attempt_seed.gd")
func _initialize()->void:
	var sum_base:=0;var sum_dynamic:=0;var sum_directed:=0
	for route:String in D.NormalRecipes:
		var seed:=S.derive("%032x"%240001,S.NORMAL)
		var base:=D.compile(route,"%016x"%seed.enemy,D.NormalRecipes[route],false,false,7)
		var directed:=G.compile(base,seed,R.rules(route,S.NORMAL),true,R.return_rules(base,S.NORMAL),R.demo_rules(route,S.NORMAL),false)
		if not base.ok or not directed.ok:printerr("L28 baseline missing "+route);quit(1);return
		var b:=0;var d:=0;var f:=0
		for w in base.encounter.waves:
			if w.terminal_encounter!=null:continue
			b+=w.spawns.size();d+=w.spawns.size() if base.added.has(w.id) else 0
		for w in directed.encounter.waves:
			if w.terminal_encounter==null:f+=w.spawns.size()
		sum_base+=b;sum_dynamic+=d;sum_directed+=f
		print("L28 count baseline "+JSON.stringify({"route":route,"source":b,"dynamic":d,"directed":f,"signature":directed.source_signature}))
	print("L28 count totals source=%d dynamic=%d directed=%d"%[sum_base,sum_dynamic,sum_directed]);quit()
