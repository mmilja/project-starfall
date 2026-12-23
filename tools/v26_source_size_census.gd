extends SceneTree
const Present:=preload("res://combat/enemy_presentation.gd")
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Density:=preload("res://combat/pressure/bullet_campaign_library.gd")
const Recipe:=preload("res://combat/strategy/campaign_strategy_recipe.gd")
const Seed:=preload("res://combat/core_attempt_seed.gd")
const E:=preload("res://profile/strategy_source_evidence.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
func _initialize()->void:
	var sizes:Dictionary={}
	for mode in 4:
		for i in 6:
			var route:String=E.ROUTES[i]
			var seed:=Seed.derive("%032x"%(19001+mode*100+i),[Seed.NORMAL,Seed.EXPERT,Seed.BULLET_CAMPAIGN,Seed.EXPERT_BULLET_CAMPAIGN][mode])
			var source:=Density.compile(route,"%016x"%seed.enemy,mode==3,mode==3) if mode in [2,3] else Dynamic.compile(route,"%016x"%seed.enemy,"r38_expert" if mode==1 else Dynamic.NormalRecipes[route])
			var actual:=Recipe.compile(source,seed)
			if not actual.get("ok",false):printerr("Invalid actual source ",route," ",mode);quit(1);return
			var catalog:=Catalog.new(actual.encounter)
			for wave in actual.encounter.waves:
				for spawn in wave.spawns:
					var def:EnemyDefinition=catalog.enemies[spawn.enemy_id]
					var key:=Present.role_key(def);var art:=Present.role_hull(def);var new:=Present.hull_draw_size(def,art)
					var old:float=def.sprite_size if def.sprite!=null else def.radius*2.0
					if not sizes.has(key):sizes[key]={"min_old":old,"min_new":new,"max_old":old,"max_new":new}
					var r:Dictionary=sizes[key]
					r.min_old=minf(r.min_old,old);r.min_new=minf(r.min_new,new);r.max_old=maxf(r.max_old,old);r.max_new=maxf(r.max_new,new)
	print("V26 source draw sizes "+JSON.stringify(sizes));quit(0)
