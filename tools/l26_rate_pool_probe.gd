extends SceneTree
## Exact regular Bullet profile, then independent source-level half-period
## Rook candidate on each actual dynamic pool. Report rejection honestly.
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Density:=preload("res://combat/pressure/bullet_campaign_library.gd")
func _initialize()->void:
	var accepted:=0;var rejected:=0;var unchanged:=0
	for route:String in Dynamic.NormalRecipes:
		var seed:="000000000003a981"
		var regular:=Density.compile(route,seed,false,false,false,false,5,1)
		if not regular.ok:printerr("Regular source unavailable "+route+": "+regular.reason);quit(1);return
		for id in regular.evidence:
			var meta:Dictionary=regular.base.added[id]
			var variants:Array=regular.base.pools[id].prices.keys() if regular.base.pools.has(id) else [meta.variant]
			var first:Dictionary=regular.evidence[id]
			var candidate:=Density.verify_profile(meta.template,variants,first.wings,route,String(id),5,true)
			if not candidate.ok:rejected+=1
			elif candidate.total==first.density_q:unchanged+=1
			else:accepted+=1
			print("L26 pool "+JSON.stringify({"route":route,"wave":id,"template":meta.template,"regular_q":first.density_q,"regular_overlap":first.overlap_delta,"rate_q":candidate.get("total",0),"rate_overlap":candidate.get("overlap_delta",0),"ok":candidate.ok,"reason":candidate.get("reason","")}))
	print("L26 rate pools accepted=%d rejected=%d unchanged=%d"%[accepted,rejected,unchanged]);quit()
