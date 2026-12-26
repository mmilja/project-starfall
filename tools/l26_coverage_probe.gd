extends SceneTree
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Density:=preload("res://combat/pressure/bullet_campaign_library.gd")
const Cat:=preload("res://combat/encounters/encounter_catalog.gd")
const Direct:=preload("res://combat/strategy/direct_cadence.gd")
func _initialize()->void:
	for route in Dynamic.NormalRecipes:
		var parent:=Density.compile(route,"000000000003a981",false,false,false,false,5,2)
		if not parent.ok:print("COVERAGE FAILED ",route," ",parent.reason);continue
		var cat:=Cat.new(parent.encounter)
		var count:={}
		for wave in parent.encounter.waves:
			for actor in wave.spawns:
				var def:EnemyDefinition=cat.enemies[actor.enemy_id]
				if def.behavior not in Direct.TYPES:continue
				var model:=def.model_key()
				var marked:bool=actor.firing_rate_multiplier==2
				if not count.has(model):count[model]={"rate2":0,"stock":0}
				count[model].rate2+=int(marked);count[model].stock+=int(not marked)
				if not marked:
					var path:FlightRoute=cat.routes[actor.route_id]
					print("L26 missing "+JSON.stringify({"route":route,"wave":wave.id,"actor":actor.id,"model":model,"reason":"not marked","dynamic":parent.base.added.has(wave.id),"finite":path.exits_on_completion,"required":actor.id in cat.clears[wave.clear_id].required_carriers,"reward":actor.reward_id,"demo":actor.demonstration_module,"ambush":wave.ambushes.any(func(a):return a.spawn_id==actor.id),"jammed":actor.jammed_intent,"first":actor.attack_at_seconds,"period":actor.attack_interval_seconds,"route_seconds":path.travel_seconds}))
		print("L26 coverage "+JSON.stringify({"route":route,"direct":count}))
	quit()
