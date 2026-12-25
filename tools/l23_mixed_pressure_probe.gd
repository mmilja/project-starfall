extends SceneTree
## Investigate real additional aimed-fire sources in the common base,
## before density extensions. No gameplay mutation or claim of outcomes.
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Density:=preload("res://combat/pressure/bullet_campaign_library.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Recipe:=preload("res://combat/strategy/campaign_strategy_recipe.gd")
const Seed:=preload("res://combat/core_attempt_seed.gd")

func _pool(route:String,s:Dictionary)->Dictionary:
	var id:=StringName(s.id);var variants:Array=s.get("variants",[s.get("variant","")])
	for opposite:bool in [false,true]:
		for offset:float in [0.0,.6,1.2,1.8,2.4,3.0]:
			var equal:=-1;var delta:=999999;var legal:=true;var count:=0
			for variant:String in variants:
				for right:bool in [false,true]:
					var enc:=CombatEncounter.new();enc.id=&"l23_aim_probe"
					var w:=Dynamic.add_packet(enc,String(id),s.template,variant,right)
					if w==null:legal=false;break
					enc.waves.append(w)
					if not Dynamic.Shared.apply_packet(enc,w,route,2).ok:legal=false;break
					var before:=Catalog.new(enc);var p0:=Dynamic.new_price(w,before);var g0:=Dynamic.legality(w,before)
					if not p0.ok or not g0.ok:legal=false;break
					if w.spawns.any(func(a):return before.enemies[a.enemy_id].model_key()==&"picket"):legal=false;break
					var actor:=Dynamic._picket(enc,w,String(id)+"_aim_relief","base",offset,right,opposite)
					if actor==null:legal=false;break
					var hull:EnemyDefinition=enc.enemies.back();hull.health+=Dynamic.Shared.exposure_increment(&"picket",route,2)
					var after:=Catalog.new(enc);var p1:=Dynamic.new_price(w,after);var g1:=Dynamic.legality(w,after)
					if not after.errors.is_empty() or not p1.ok or not g1.ok or p1.total<=p0.total or g1.geometry.duration>g0.geometry.duration:legal=false;break
					var overlap:=Density.overlap_ticks(g1)-Density.overlap_ticks(g0)
					if overlap<=0:legal=false;break
					if equal<0:equal=p1.total
					if equal!=p1.total:legal=false;break
					delta=mini(delta,overlap);count+=1
				if not legal:break
			if legal and count==variants.size()*2:return {"ok":true,"opposite":opposite,"offset":offset,"q":equal,"min_overlap_gain":delta,"proofs":count}
	return {"ok":false}

func _initialize()->void:
	var passed:=0;var rejected:=0;var skipped:=0
	for route:String in Dynamic.NormalRecipes:
		var base:=Dynamic.compile(route,"000000000003a981",Dynamic.NormalRecipes[route],false,false,2)
		if not base.ok:printerr(base.reason);quit(1);return
		var reserved:=Recipe.rules(route,Seed.NORMAL)
		for key in Recipe.rules(route,Seed.BULLET_CAMPAIGN):reserved[key]=true
		for rule in Recipe.demo_rules(route,Seed.NORMAL):reserved[rule.wave]=true
		for pair in Recipe.return_rules(base,Seed.NORMAL):reserved[pair.from_wave]=true;reserved[pair.to_wave]=true
		for s in Dynamic.recipe_for(route,Dynamic.NormalRecipes[route]):
			if reserved.has(StringName(s.id)):skipped+=1;continue
			var result:=_pool(route,s)
			print("L23 mixed "+JSON.stringify({"route":route,"wave":s.id,"template":s.template,"result":result}));passed+=int(result.ok);rejected+=int(not result.ok)
	print("L23 mixed legal=%d rejected=%d reserved=%d"%[passed,rejected,skipped]);quit()
