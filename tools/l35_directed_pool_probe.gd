extends SceneTree
# Diagnostic only: identify the specific authored rule/return/demo pool
# which rejects an enlarged source, without weakening any proof.
const D:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const B:=preload("res://combat/pressure/bullet_campaign_library.gd")
const G:=preload("res://combat/strategy/strategy_grammar.gd")
const R:=preload("res://combat/strategy/campaign_strategy_recipe.gd")
const S:=preload("res://combat/core_attempt_seed.gd")
func _initialize()->void:
	var requested:=OS.get_cmdline_user_args()
	var fails:=0;var checked:=0
	for route:String in D.NormalRecipes:
		if not requested.is_empty() and route not in requested:continue
		for mode in [S.NORMAL,S.BULLET_CAMPAIGN,&"stress",S.EXPERT,S.EXPERT_BULLET_CAMPAIGN]:
			var dense:bool=mode in [S.BULLET_CAMPAIGN,S.EXPERT_BULLET_CAMPAIGN,&"stress"]
			var expert:bool=mode in [S.EXPERT,S.EXPERT_BULLET_CAMPAIGN]
			var domain:StringName=S.BULLET_CAMPAIGN if mode==&"stress" else mode
			var attempt:=S.derive("%032x"%240001,S.EXPERT if expert else S.NORMAL)
			var seed:="%016x"%attempt.enemy
			var base:Dictionary=B.compile(route,seed,expert,expert,false,false,15,2 if mode==&"stress" else 1) if dense else D.compile(route,seed,"r38_expert" if expert else D.NormalRecipes[route],false,false,15)
			if not base.ok:
				print("L35 directed pool "+JSON.stringify({"route":route,"mode":mode,"wave":"__compile","ok":false,"reason":base.reason}));fails+=1;continue
			var root:Dictionary=base.base if dense else base
			var rules:=R.rules(route,domain)
			for id in rules:
				var p:=G._pool(base,root,id,rules[id],attempt)
				checked+=1;fails+=int(not p.ok)
				if not p.ok:print("L35 directed pool "+JSON.stringify({"route":route,"mode":mode,"wave":id,"ok":p.ok,"reason":p.get("reason","")}))
			for pair in R.return_rules(base,domain):
				for id in [pair.from_wave,pair.to_wave]:
					var suffixes:Array=["_leader","_left","_right"] if (not dense and route=="the_hive") else ["_relief"]
					var ids:=suffixes.map(func(x):return StringName(String(id)+x))
					var p:=G._return_pool(root,id,ids,base)
					checked+=1;fails+=int(not p.ok)
					if not p.ok:print("L35 directed pool "+JSON.stringify({"route":route,"mode":mode,"wave":id,"ok":p.ok,"reason":p.get("reason","")}))
			if mode==S.NORMAL:
				for rule in R.demo_rules(route,mode):
					var p:=G._demo_pool(root,rule,rules.get(rule.wave,{}))
					checked+=1;fails+=int(not p.ok)
					if not p.ok:print("L35 directed pool "+JSON.stringify({"route":route,"mode":mode,"wave":rule.wave,"ok":p.ok,"reason":p.get("reason","")}))
	print("L35 directed pool summary checked=%d failures=%d"%[checked,fails]);quit()
