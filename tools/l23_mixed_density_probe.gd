extends SceneTree
## Candidate-only test of the existing mixed-base placements against both
## real already-derived density settings. Test context is group/mechanism,
## never player outcome. Preserves source proof and exact same duration.
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Density:=preload("res://combat/pressure/bullet_campaign_library.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const SELECTED:=[&"r19_gantry_rail",&"r20_4_3",&"r21_5_4",&"r22_4_2",&"r22_4_4",&"r22_5_2",&"r23_1_7",&"r23_2_4",&"r23_3_8"]
func _initialize()->void:
	var eligible:=0;var passed:=0;var rejected:=0
	for route:String in Dynamic.NormalRecipes:
		var selected:=Dynamic.recipe_for(route,Dynamic.NormalRecipes[route]).filter(func(s):return StringName(s.id) in SELECTED)
		if selected.is_empty():continue
		var normal:=Dynamic.compile(route,"000000000003a981",Dynamic.NormalRecipes[route],false,false,2)
		var first:=Density.compile(route,normal.seed,false,false,false,false,2,1)
		var second:=Density.compile(route,normal.seed,false,false,false,false,2,2)
		if not first.ok or not second.ok:printerr("L23 parent unavailable "+route);quit(1);return
		for s:Dictionary in selected:
			eligible+=1;var id:=StringName(s.id);var variants:Array=s.get("variants",[s.get("variant","")])
			var opts:Array=[]
			for opposite:bool in [false,true]:
				for offset:float in [0.0,.6,1.2,1.8,2.4,3.0]:
					var costs:Dictionary={};var ok:=true;var proofs:=0
					for mode:int in [0,1,2]:
						var profile:Dictionary=first.evidence.get(id,{}) if mode==1 else (second.evidence.get(id,{}) if mode==2 else {})
						for v:String in variants:
							for right:bool in [false,true]:
								var enc:=CombatEncounter.new();enc.id=&"l23_mix_density"
								var w:=Dynamic.add_packet(enc,String(id),s.template,v,right);enc.waves.append(w)
								if not Dynamic.Shared.apply_packet(enc,w,route,2).ok:ok=false;break
								for i in profile.get("wings",[]).size():Density.add_wing(enc,w,"%s_bh_%d"%[id,i],right,profile.wings[i],route,2)
								var g0:=Dynamic.legality(w,Catalog.new(enc))
								if not g0.ok:ok=false;break
								if Dynamic._picket(enc,w,String(id)+"_aim_relief","base",offset,right,opposite)==null:ok=false;break
								var hull:EnemyDefinition=enc.enemies.back();hull.health+=Dynamic.Shared.exposure_increment(&"picket",route,2)
								var cat:=Catalog.new(enc);var p:=Dynamic.new_price(w,cat);var g:=Dynamic.legality(w,cat)
								if not cat.errors.is_empty() or not p.ok or not g.ok or g.geometry.duration>g0.geometry.duration or Density.overlap_ticks(g)<=Density.overlap_ticks(g0):ok=false;break
								if not costs.has(mode):costs[mode]=p.total
								if costs[mode]!=p.total:ok=false;break
								proofs+=1
							if not ok:break
						if not ok:break
					if ok and costs[1]>costs[0] and costs[2]>=costs[1]:opts.append({"offset":offset,"opposite":opposite,"q":costs,"proofs":proofs});break
				if not opts.is_empty():break
			if opts.is_empty():rejected+=1
			else:passed+=1
			print("L23 mixed density "+JSON.stringify({"route":route,"wave":id,"template":s.template,"candidate":opts}))
	print("L23 mixed density compatible=%d rejected=%d cases=%d"%[passed,rejected,eligible]);quit()
