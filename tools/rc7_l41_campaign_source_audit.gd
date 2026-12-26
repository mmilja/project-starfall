extends SceneTree
# Test real campaign-domain sources, not a Lab override. Preserve all prior
# receipts and compare the selected physical source against the L41 Lab.
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Density:=preload("res://combat/pressure/bullet_campaign_library.gd")
const Grammar:=preload("res://combat/strategy/strategy_grammar.gd")
const Recipe:=preload("res://combat/strategy/campaign_strategy_recipe.gd")
const Seed:=preload("res://combat/core_attempt_seed.gd")
const Scope:=preload("res://rc/private_scope.gd")
const Evidence:=preload("res://profile/strategy_source_evidence.gd")

func _initialize()->void:
	var checked:=0
	var failures:=0
	var selected:=OS.get_cmdline_user_args()
	if Scope.campaign_pressure(null)!=0 or Scope.rc7_active():printerr("RC7 unauthenticated pressure");quit(1);return
	for route:String in Dynamic.NormalRecipes:
		if selected.size()>int("--campaign-seeds" in selected) and route not in selected:continue
		for mode:StringName in [Seed.NORMAL,Seed.EXPERT,Seed.BULLET_CAMPAIGN,Seed.EXPERT_BULLET_CAMPAIGN]:
			var expert:=mode in [Seed.EXPERT,Seed.EXPERT_BULLET_CAMPAIGN]
			var dense:=mode in [Seed.BULLET_CAMPAIGN,Seed.EXPERT_BULLET_CAMPAIGN]
			var root_value:=240001
			if "--campaign-seeds" in selected:
				var base_root:=1501 if mode==Seed.NORMAL else (1600 if mode==Seed.EXPERT else (1700 if mode==Seed.EXPERT_BULLET_CAMPAIGN else 1800))
				root_value=base_root+Evidence.ROUTES.find(route)
			var seed:=Seed.derive("%032x"%root_value,mode)
			var enemy:="%016x"%seed.enemy
			var base:=Density.compile(route,enemy,expert,expert,false,false,19) if dense else Dynamic.compile(route,enemy,"r38_expert" if expert else Dynamic.NormalRecipes[route],false,false,19)
			var campaign:=Recipe.compile(base,seed)
			var lab:=Grammar.compile(base,seed,Recipe.rules(route,mode),true,Recipe.return_rules(base,mode),Recipe.demo_rules(route,mode),false)
			if not Recipe.verify(campaign,base,seed) or not Grammar.verify(lab) or campaign.get("source_signature","")!=lab.get("source_signature","") or campaign.total_q!=lab.total_q or campaign.receipts!=lab.receipts or campaign.total_q!=Evidence.expected(String(campaign.get("mode","")),Evidence.ROUTES.find(route),4):
				failures+=1
				printerr("RC7 campaign source rejected "+route+" "+String(mode)+" "+campaign.get("reason","receipt/source mismatch")+" / "+lab.get("reason","verified"))
				continue
			print("RC7 campaign source "+route+" "+String(mode)+" revision=19 q="+str(campaign.total_q))
			checked+=1
	print("RC7 L41 campaign source checked=%d failures=%d"%[checked,failures])
	quit(int(failures!=0))
