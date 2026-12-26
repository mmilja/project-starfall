extends SceneTree
# Full exact route source admission with every authored pool alternative
# certified by the production grammar, no reward authority for dense reprises.
const D:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const B:=preload("res://combat/pressure/bullet_campaign_library.gd")
const G:=preload("res://combat/strategy/strategy_grammar.gd")
const R:=preload("res://combat/strategy/campaign_strategy_recipe.gd")
const S:=preload("res://combat/core_attempt_seed.gd")
func _initialize()->void:
	var requested:=OS.get_cmdline_user_args()
	var failures:=0
	var count:=0
	for route:String in D.NormalRecipes:
		if not requested.is_empty() and route not in requested:continue
		for mode in ["Normal","Bullet Hell","Bullet Hell ×2"]:
			var dense:bool=mode!="Normal"
			var seed:=S.derive("%032x"%240001,S.BULLET_CAMPAIGN if dense else S.NORMAL)
			var key:="%016x"%seed.enemy
			var base:Dictionary=B.compile(route,key,false,false,false,false,19,2 if mode=="Bullet Hell ×2" else 1) if dense else D.compile(route,key,D.NormalRecipes[route],false,false,19)
			if not base.ok:print("L41 FAIL ",route," ",mode," ",base.reason);failures+=1;continue
			var rules:=R.rules(route,seed.director)
			var manifest:=G.compile(base,seed,rules,true,R.return_rules(base,seed.director),R.demo_rules(route,seed.director),false)
			if not manifest.ok:print("L41 FAIL ",route," ",mode," ",manifest.reason);failures+=1;continue
			var actual:={}
			for w in manifest.encounter.waves:
				for a in w.spawns:
					if not a.demonstration_module.is_empty():actual[w.id]=a.demonstration_module
			var expected:={}
			for special in R.demo_rules(route,S.NORMAL):expected[special.wave]=special.module
			if actual!=expected or (dense and manifest.has("demo_specs")) or (dense and manifest.get("reprise_rules",{}).size()!=expected.size()):
				print("L41 FAIL ",route," ",mode," ",actual," expected ",expected);failures+=1;continue
			print("L41 PASS ",route," ",mode," ",actual," total_q=",manifest.total_q)
			count+=1
	print("L41 SUMMARY count=",count," failures=",failures)
	quit(int(failures>0))
