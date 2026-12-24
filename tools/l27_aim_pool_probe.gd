extends SceneTree
# Candidate geometry: actual shared Picket commitment, same variants and
# original regular/2x wing layout. No arbitrary stage quota or pilot change.
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Density:=preload("res://combat/pressure/bullet_campaign_library.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
func _initialize()->void:
	var accepted:=0;var rejected:=0
	for route:String in Dynamic.NormalRecipes:
		var regular:=Density.compile(route,"000000000003a981",false,false,false,false,5,1)
		if not regular.ok:printerr("L27 parent unavailable "+route+": "+regular.reason);quit(1);return
		for id in regular.base.added:
			var meta:Dictionary=regular.base.added[id]
			var variants:Array=regular.base.pools[id].prices.keys() if regular.base.pools.has(id) else [meta.variant]
			var wings:Array=regular.evidence.get(id,{}).get("wings",[])
			var result:=probe(route,String(id),meta.template,variants,wings)
			if not result.get("present",false):continue
			accepted+=int(result.ok);rejected+=int(not result.ok)
			print("L27 aim pool "+JSON.stringify({"route":route,"wave":id,"template":meta.template,"result":result}))
	print("L27 aim pool compatible=%d rejected=%d"%[accepted,rejected]);quit()
func probe(route:String,id:String,template:String,variants:Array,wings:Array)->Dictionary:
	var prices:={};var checked:=0;var moving:=0
	for mode in [0,1,2]:
		for v in variants:
			for right in [false,true]:
				var enc:=CombatEncounter.new();enc.id=&"l27_aim_pool"
				var w:=Dynamic.add_packet(enc,id,template,v,right);enc.waves.append(w)
				var result:=Dynamic.apply_pressure_revision(enc,w,route,5,right)
				if not result.ok:return {"present":true,"ok":false,"reason":result.reason}
				var present:=false
				for e in enc.enemies:
					if e.model_key()==&"picket" and e.picket_aim_slope==.20:e.picket_aim_slope=.35;present=true
				if not present:return {"present":false}
				if mode>0:
					for i in wings.size():Density.add_wing(enc,w,"%s_bh_%d"%[id,i],right,wings[i],route,5)
				if mode==2:Density.apply_double_rate(enc,w)
				var cat:=Catalog.new(enc);var p:=Dynamic.new_price(w,cat);var g:=Dynamic.legality(w,cat)
				if not cat.errors.is_empty() or not p.ok or not g.ok:return {"present":true,"ok":false,"reason":str(cat.errors) if not cat.errors.is_empty() else g.get("reason",p.get("reason","price")),"mode":mode,"variant":v,"right":right}
				if not prices.has(mode):prices[mode]=p.total
				if prices[mode]!=p.total:return {"present":true,"ok":false,"reason":"unequal debit","mode":mode}
				if g.geometry.witnesses.any(func(a):return a.points.size()>4):moving+=1
				checked+=1
	return {"present":true,"ok":true,"checks":checked,"moving":moving,"prices":prices}
