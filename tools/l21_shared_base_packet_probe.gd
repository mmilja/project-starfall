extends SceneTree
## Candidate-only probe. The current Normal ramp is reproduced before
## adding any mode wing, across every source pool and mirror. This does not
## alter the shipped director or assert that the revision meets the target.
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Density:=preload("res://combat/pressure/bullet_campaign_library.gd")
const Ramp:=preload("res://combat/strategy/normal_pressure_ramp.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Pacing:=preload("res://combat/pressure/hardening_pacing.gd")

func _initialize()->void:
	var rows:=0;var failures:=0;var unequal:=0;var density_invalid:=0;var pool_count:=0
	for route:String in Dynamic.NormalRecipes:
		for expert:bool in [false,true]:
			var specs:=Dynamic.recipe_for(route,"r38_expert" if expert else Dynamic.NormalRecipes[route])
			for s:Dictionary in specs:
				var id:=StringName(s.id)
				if not Ramp.HULLS[route].has(id) and not Ramp.SECTOR_HULLS[route].has(id) and not(route=="the_hive" and id==Ramp.HIVE_WAVE):continue
				pool_count+=1
				var variants:Array=s.get("variants",[s.get("variant","")])
				var density:=Density.profile_for(Density.group_key(s.template,variants),expert,id,expert)
				var base_costs:Dictionary={};var dense_costs:Dictionary={}
				for v:String in variants:
					for right:bool in [false,true]:
						var enc:=CombatEncounter.new();enc.id=&"l21_probe"
						var w:=Dynamic.add_packet(enc,String(id),s.template,v,right)
						if w==null:failures+=1;continue
						enc.waves.append(w)
						var old:=Dynamic.new_price(w,Catalog.new(enc));var result:=Dynamic.Shared.apply_packet(enc,w,route)
						var cat:=Catalog.new(enc);var base:=Dynamic.new_price(w,cat);var legal:=Dynamic.legality(w,cat)
						if not old.ok or not result.ok or not base.ok or not legal.ok:
							failures+=1;print("L21 rejected "+JSON.stringify({"route":route,"wave":id,"variant":v,"right":right,"expert":expert,"result":result,"price":base,"legal":legal.get("reason","")}));continue
						base_costs[base.total]=true
						var signature:=Pacing.signature(enc);var dense:Dictionary={}
						if not density.is_empty():
							for i in density.wings.size():Density.add_wing(enc,w,String(id)+"_bh_"+str(i),right,density.wings[i])
							cat=Catalog.new(enc);var price:=Dynamic.new_price(w,cat);var proof:=Dynamic.legality(w,cat)
							var delta:=Density.overlap_ticks(proof)-Density.overlap_ticks(legal) if proof.ok else 0
							var valid:bool=price.ok and proof.ok and price.total>base.total and delta>0 and proof.geometry.duration<=legal.geometry.duration
							if valid:dense_costs[price.total]=true
							else:density_invalid+=1
							dense={"valid":valid,"q":price.get("total",0),"delta":delta,"reason":proof.get("reason","")}
						print("L21 row "+JSON.stringify({"route":route,"wave":id,"variant":v,"right":right,"expert":expert,"change":result,"old_q":old.total,"base_q":base.total,"base_signature":signature,"dense":dense}));rows+=1
				if base_costs.size()!=1 or dense_costs.size()>1:unequal+=1;print("L21 unequal "+JSON.stringify({"route":route,"wave":id,"expert":expert,"base_costs":base_costs.keys(),"dense_costs":dense_costs.keys()}))
	print("L21 probe pools=%d rows=%d failures=%d unequal=%d density_invalid=%d"%[pool_count,rows,failures,unequal,density_invalid]);quit(int(failures+unequal+density_invalid>0))
