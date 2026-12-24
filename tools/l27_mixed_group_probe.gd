extends SceneTree
# Evaluate role substitution in unlinked ordinary slots from the real
# benchmark families, with identical authored gates/variant membership.
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Density:=preload("res://combat/pressure/bullet_campaign_library.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const SELECTED:=[&"r18_entry_sweep",&"r19_gantry_rail",&"r19_approach_patrol",&"r20_1_4",&"r21_2_2",&"r21_5_3",&"r22_1_1",&"r22_3_1",&"r23_1_4",&"r23_3_1"]
func _initialize()->void:
	var accepted:=0;var rejected:=0
	for route:String in Dynamic.NormalRecipes:
		var regular:=Density.compile(route,"000000000003a981",false,false,false,false,5,1)
		if not regular.ok:printerr("L27 parent unavailable "+route+": "+regular.reason);quit(1);return
		for id in regular.base.added:
			if id not in SELECTED:continue
			var meta:Dictionary=regular.base.added[id]
			var variants:Array=regular.base.pools[id].prices.keys() if regular.base.pools.has(id) else [meta.variant]
			var wings:Array=regular.evidence.get(id,{}).get("wings",[])
			var opts:Array=[]
			for suffix:String in ["_relief","_flank","_lead"]:
				for role:String in ["picket","ghostwing"]:
					if role=="ghostwing" and route=="orbital_defense":continue
					for opposite:bool in [false,true] if role=="picket" else [false]:
						var result:=probe(route,String(id),meta.template,variants,wings,String(id)+suffix,role,opposite)
						if result.ok:opts.append({"slot":String(id)+suffix,"role":role,"opposite":opposite,"evidence":result})
			accepted+=int(not opts.is_empty());rejected+=int(opts.is_empty())
			print("L27 group pool "+JSON.stringify({"route":route,"wave":id,"template":meta.template,"candidates":opts}))
	print("L27 group compatible=%d rejected=%d"%[accepted,rejected]);quit()
func replace(enc:CombatEncounter,w:WaveDefinition,id:StringName,route:String,right:bool,role:String,opposite:bool)->bool:
	var cat:=Catalog.new(enc);var entries:=w.spawns.filter(func(a):return a.id==id)
	if entries.size()!=1:return false
	var a:SpawnEvent=entries[0];var e:EnemyDefinition=cat.enemies[a.enemy_id];var path:FlightRoute=cat.routes[a.route_id]
	if e.model_key()!=&"rook" or not a.reward_id.is_empty() or not a.demonstration_module.is_empty() or not a.controlled_attack_id.is_empty() or not a.escort_id.is_empty() or a.field_shield_seconds>0 or a.protection_seconds>0 or a.starting_damage!=0 or a.id in cat.clears[w.clear_id].required_carriers:return false
	if w.spawns.any(func(other):return other!=a and (other.enemy_id==a.enemy_id or other.route_id==a.route_id or a.id in other.protected_spawn_ids or other.escort_id==a.id or a.id in other.reinforcement_ids)):return false
	if w.groups.any(func(g):return g.coordinator==a.id or a.id in g.escorts):return false
	if w.ambushes.any(func(g):return g.spawn_id==a.id) or w.escort_releases.any(func(g):return g.owner_id==a.id or g.escort_id==a.id):return false
	var i:=w.spawns.find(a)
	w.spawns.erase(a);enc.enemies.erase(e);enc.routes.erase(path)
	var actor:=Dynamic._picket(enc,w,String(id),"base",a.at_seconds,right,opposite) if role=="picket" else Dynamic._ghostwing(enc,w,String(id),"base",a.at_seconds,right)
	if actor==null:return false
	w.spawns.erase(actor);w.spawns.insert(i,actor)
	var new_hull:EnemyDefinition=enc.enemies.back()
	new_hull.health+=Dynamic.Shared.exposure_increment(StringName(role),route,5)
	if role=="picket":new_hull.picket_aim_slope=.35
	return true
func probe(route:String,id:String,template:String,variants:Array,wings:Array,slot:String,role:String,opposite:bool)->Dictionary:
	var prices:={};var checked:=0;var moving:=0
	for mode in [0,1,2]:
		for v in variants:
			for right in [false,true]:
				var enc:=CombatEncounter.new();enc.id=&"l27_group_pool"
				var w:=Dynamic.add_packet(enc,id,template,v,right);enc.waves.append(w)
				var result:=Dynamic.apply_pressure_revision(enc,w,route,5,right)
				if not result.ok:return {"ok":false}
				if mode>0:
					for i in wings.size():Density.add_wing(enc,w,"%s_bh_%d"%[id,i],right,wings[i],route,5)
				var old:=Dynamic.legality(w,Catalog.new(enc))
				if not old.ok or not replace(enc,w,StringName(slot),route,right,role,opposite):return {"ok":false}
				if mode==2:Density.apply_double_rate(enc,w)
				var cat:=Catalog.new(enc);var p:=Dynamic.new_price(w,cat);var g:=Dynamic.legality(w,cat)
				if not cat.errors.is_empty() or not p.ok or not g.ok:return {"ok":false}
				if not prices.has(mode):prices[mode]=p.total
				if prices[mode]!=p.total:return {"ok":false}
				if g.geometry.witnesses.any(func(a):return a.points.size()>4):moving+=1
				checked+=1
	return {"ok":true,"checks":checked,"moving":moving,"prices":prices}
