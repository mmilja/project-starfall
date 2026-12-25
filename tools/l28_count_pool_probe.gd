extends SceneTree
# Count candidates use physical enemy roles, not decorative actors.
# Preserve source IDs, variant parity, and same-mode length.
const D:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const B:=preload("res://combat/pressure/bullet_campaign_library.gd")
const C:=preload("res://combat/encounters/encounter_catalog.gd")

func add_actor(enc:CombatEncounter,w:WaveDefinition,id:String,right:bool,route:String,layout:Array)->bool:
	var role:String=layout[0];var x:float=layout[1];var at:float=layout[2];var fire:float=layout[3];var travel:float=layout[4]
	var a:SpawnEvent
	if role=="needle":
		a=D._needle(enc,w,id,"light",at,right if x<360 else not right)
	elif role=="picket":
		var points:=PackedVector2Array([Vector2(x,-50),Vector2(x,250),Vector2(x,250),Vector2(x,250),Vector2(x,-50)])
		a=D._industrial(enc,w,id,&"picket",EnemyDefinition.Behavior.PICKET,7,18.0,points,travel,at,fire,right)
		enc.enemies.back().picket_aim_slope=.20
	elif role=="rook":
		B.add_wing(enc,w,id,right,[x,at,fire,travel],route,7);a=w.spawns.back()
	else:return false
	if a==null or String(a.id)!=id:return false
	if role=="picket":enc.enemies.back().health+=D.Shared.exposure_increment(&"picket",route,7)
	return true

func probe(route:String,id:String,t:String,variants:Array,wings:Array,layouts:Array)->Dictionary:
	var prices:={};var checks:=0;var original_count:=0;var moving:=0
	for mode in [0,1,2]:
		for v in variants:
			for right in [false,true]:
				var enc:=CombatEncounter.new();enc.id=&"l28_count_probe"
				var w:=D.add_packet(enc,id,t,v,right);enc.waves.append(w)
				var app:=D.apply_pressure_revision(enc,w,route,7,right)
				if not app.ok:return {"ok":false}
				original_count=w.spawns.size()
				# Use the actual regular wings in both densities.
				if mode>0:
					for i in wings.size():B.add_wing(enc,w,"%s_bh_%d"%[id,i],right,wings[i],route,7)
				# Copy exact source baseline for a like-mode length check.
				var stock:=CombatEncounter.new();stock.id=&"l28_stock"
				var sw:=D.add_packet(stock,id,t,v,right);stock.waves.append(sw)
				if not D.apply_pressure_revision(stock,sw,route,7,right).ok:return {"ok":false}
				if mode>0:
					for i in wings.size():B.add_wing(stock,sw,"%s_bh_%d"%[id,i],right,wings[i],route,7)
				if mode==2:B.apply_double_rate(stock,sw)
				var stock_cat:=C.new(stock);var old:=D.legality(sw,stock_cat);var old_q:=D.new_price(sw,stock_cat)
				if not old.ok or not old_q.ok:return {"ok":false}
				for i in layouts.size():
					if not add_actor(enc,w,"%s_count_%d"%[id,i],right,route,layouts[i]):return {"ok":false}
				if mode==2:B.apply_double_rate(enc,w)
				var cat:=C.new(enc);var p:=D.new_price(w,cat);var g:=D.legality(w,cat)
				if not clean_ingress(w,cat,id):return {"ok":false}
				if not cat.errors.is_empty() or not p.ok or not g.ok or p.total<=old_q.total or g.geometry.duration>old.geometry.duration:return {"ok":false}
				if not prices.has(mode):prices[mode]=p.total
				if prices[mode]!=p.total:return {"ok":false}
				if g.geometry.witnesses.any(func(a):return a.points.size()>4):moving+=1
				checks+=1
	return {"ok":true,"checks":checks,"count":original_count,"moving":moving,"prices":prices}

# Same role(s) can cross during evasion, but may not occupy the same
# on-screen silhouette for a sustained quarter second.
func clean_ingress(w:WaveDefinition,cat:C,id:String)->bool:
	for a:SpawnEvent in w.spawns:
		if not String(a.id).begins_with(id+"_count_"):continue
		var ap:FlightRoute=cat.routes[a.route_id];var ae:EnemyDefinition=cat.enemies[a.enemy_id]
		for b:SpawnEvent in w.spawns:
			if a==b:continue
			var bp:FlightRoute=cat.routes[b.route_id];var be:EnemyDefinition=cat.enemies[b.enemy_id]
			var begin:=maxf(a.at_seconds,b.at_seconds);var end:=minf(a.at_seconds+ap.travel_seconds,b.at_seconds+bp.travel_seconds)
			var overlap:=0
			for i in range(ceili(begin*60),floori(end*60)):
				var pa:=ap.position_at(float(i)/60-a.at_seconds);var pb:=bp.position_at(float(i)/60-b.at_seconds)
				if D.Field.CLASSIC.has_point(pa) and D.Field.CLASSIC.has_point(pb) and pa.distance_to(pb)<ae.radius+be.radius:
					overlap+=1
					if overlap>=15:return false
				else:overlap=0
	return true

func candidates()->Array:
	var out:Array=[]
	# Alternate aim, lane gun and fast dive candidates. Start timings and
	# departure are not based on player performance or weapon rank.
	for at:float in [0.0,1.2,2.4,3.6,.6,1.8,3.0,4.2]:
		for x:float in [140.0,580.0,220.0,500.0]:
			out.append(["picket",x,at,2.1,4.3])
			out.append(["rook",x,at,2.1,4.3])
		for x:float in [140.0,580.0]:
			out.append(["needle",x,at,0.0,0.0])
	return out

func _initialize()->void:
	var accepted:=0;var rejected:=0;var total:=0;var added:=0
	var choices:=candidates()
	for route:String in D.NormalRecipes:
		var regular:=B.compile(route,"000000000003a981",false,false,false,false,7,1)
		if not regular.ok:printerr("L28 parent unavailable "+route+": "+regular.reason);quit(1);return
		for id in regular.base.added:
			var meta:Dictionary=regular.base.added[id]
			var variants:Array=regular.base.pools[id].prices.keys() if regular.base.pools.has(id) else [meta.variant]
			var wings:Array=regular.evidence.get(id,{}).get("wings",[])
			var original:WaveDefinition=regular.base.encounter.waves.filter(func(w):return w.id==id)[0]
			total+=original.spawns.size()
			var selected:Array=[];var evidence:={}
			for layout in choices:
				var p:=probe(route,String(id),meta.template,variants,wings,[layout])
				if p.ok:selected=[layout];evidence=p;break
			if selected.is_empty():rejected+=1
			else:
				accepted+=1;added+=1
				# The larger groups need two real actors to approach 30%.
				if original.spawns.size()>=5:
					for layout in choices:
						if layout==selected[0]:continue
						var trial:=selected+[layout]
						var p:=probe(route,String(id),meta.template,variants,wings,trial)
						if p.ok:selected=trial;evidence=p;added+=1;break
			print("L28 count pool "+JSON.stringify({"route":route,"wave":id,"template":meta.template,"before":original.spawns.size(),"layouts":selected,"evidence":evidence}))
	print("L28 count summary compatible=%d rejected=%d base=%d extra=%d"%[accepted,rejected,total,added]);quit()
