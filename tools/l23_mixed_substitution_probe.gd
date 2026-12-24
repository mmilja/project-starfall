extends SceneTree
## Candidate-only substitution of an unlinked ordinary Rook with the
## existing Picket model at the same slot. Never changes paid source
## identity, required carrier, route ownership or authored links.
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Density:=preload("res://combat/pressure/bullet_campaign_library.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const SELECTED:=[&"r19_gantry_rail",&"r20_4_3",&"r21_5_4",&"r22_4_2",&"r22_4_4",&"r22_5_2",&"r23_1_7",&"r23_2_4",&"r23_3_8"]
func _replace(enc:CombatEncounter,w:WaveDefinition,id:StringName,route:String,right:bool,opposite:bool)->bool:
	var cat:=Catalog.new(enc);var entries:=w.spawns.filter(func(a):return a.id==id)
	if entries.size()!=1:return false
	var a:SpawnEvent=entries[0];var e:EnemyDefinition=cat.enemies[a.enemy_id];var path:FlightRoute=cat.routes[a.route_id]
	if e.model_key()!=&"rook" or not a.reward_id.is_empty() or not a.demonstration_module.is_empty() or not a.controlled_attack_id.is_empty() or not a.escort_id.is_empty() or a.field_shield_seconds>0 or a.protection_seconds>0 or a.starting_damage!=0 or a.id in cat.clears[w.clear_id].required_carriers:return false
	if w.spawns.any(func(other):return other!=a and (other.enemy_id==a.enemy_id or other.route_id==a.route_id or a.id in other.protected_spawn_ids or other.escort_id==a.id or a.id in other.reinforcement_ids)):return false
	if w.groups.any(func(g):return g.coordinator==a.id or a.id in g.escorts):return false
	w.spawns.erase(a);enc.enemies.erase(e);enc.routes.erase(path)
	var actor:=Dynamic._picket(enc,w,String(id),"base",a.at_seconds,right,opposite)
	if actor==null:return false
	var hull:EnemyDefinition=enc.enemies.back();hull.health+=Dynamic.Shared.exposure_increment(&"picket",route,2)
	return true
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
			for suffix:String in ["_relief","_lead","_flank"]:
				for opposite:bool in [false,true]:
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
								if not _replace(enc,w,StringName(String(id)+suffix),route,right,opposite):ok=false;break
								var cat:=Catalog.new(enc);var p:=Dynamic.new_price(w,cat);var g:=Dynamic.legality(w,cat)
								if not cat.errors.is_empty() or not p.ok or not g.ok or g.geometry.duration>g0.geometry.duration:ok=false;break
								if not costs.has(mode):costs[mode]=p.total
								if costs[mode]!=p.total:ok=false;break
								proofs+=1
							if not ok:break
						if not ok:break
					if ok and costs[1]>costs[0] and costs[2]>=costs[1]:opts.append({"slot":String(id)+suffix,"opposite":opposite,"q":costs,"proofs":proofs});break
				if not opts.is_empty():break
			if opts.is_empty():rejected+=1
			else:passed+=1
			print("L23 mixed substitution "+JSON.stringify({"route":route,"wave":id,"template":s.template,"candidate":opts}))
	print("L23 mixed substitution compatible=%d rejected=%d cases=%d"%[passed,rejected,eligible]);quit()
