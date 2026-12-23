extends SceneTree
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Density:=preload("res://combat/pressure/bullet_campaign_library.gd")
const Recipe:=preload("res://combat/strategy/campaign_strategy_recipe.gd")
const Seed:=preload("res://combat/core_attempt_seed.gd")
func _initialize()->void:
	for route in Dynamic.NormalRecipes:
		var seed:=Seed.derive("%032x"%17001,Seed.BULLET_CAMPAIGN)
		var root:=Dynamic.compile(route,"%016x"%seed.enemy,Dynamic.NormalRecipes[route])
		var rules:=Recipe.rules(route,Seed.BULLET_CAMPAIGN);var returns:=Recipe.return_rules(root,Seed.BULLET_CAMPAIGN)
		var reserved:Array=[]
		for ret in returns:reserved.append_array([ret.from_wave,ret.to_wave])
		for wave in root.added:
			var meta:Dictionary=root.added[wave]
			if route=="final_armada" and meta.template=="fleet_orders" and String(wave).get_slice("_",2).to_int()%2==1:continue
			var variants:Array=root.pools[wave].prices.keys() if root.pools.has(wave) else [meta.variant]
			var key:=Density.group_key(meta.template,variants)
			if Density.NORMAL_CADENCE_PROFILES.has(key):print("V21 slot "+JSON.stringify({"route":route,"wave":wave,"key":key,"overlay":rules.get(wave,{}).get("kind","none"),"reserved":wave in reserved}))
	quit()
