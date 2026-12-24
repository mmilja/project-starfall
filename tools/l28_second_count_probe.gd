extends "l28_count_pool_probe.gd"
# Additional physical actors are selected only after the independent
# first-wing certificate, holding all original modes and variants fixed.
func _initialize()->void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty():quit(1);return
	var f:=FileAccess.open(args[0],FileAccess.READ)
	if f==null:quit(1);return
	var first:Array=JSON.parse_string(f.get_as_text())
	var choices:=candidates();var accepted:=0;var rejected:=0
	for route:String in D.NormalRecipes:
		var regular:=B.compile(route,"000000000003a981",false,false,false,false,7,1)
		if not regular.ok:quit(1);return
		var rows:=first.filter(func(x):return x.route==route and x.layouts.size()==1)
		rows.sort_custom(func(a,b):return a.before>b.before if a.before!=b.before else a.wave<b.wave)
		for row in rows:
			var id:StringName=StringName(row.wave);var meta:Dictionary=regular.base.added[id]
			var variants:Array=regular.base.pools[id].prices.keys() if regular.base.pools.has(id) else [meta.variant]
			var wings:Array=regular.evidence.get(id,{}).get("wings",[])
			var selected:Array=[];var evidence:={}
			# Favor a complementary class, then different entry/lanes.
			var alternatives:=choices.duplicate()
			alternatives.sort_custom(func(a,b):return int(a[0]==row.layouts[0][0])<int(b[0]==row.layouts[0][0]))
			for layout in alternatives:
				if layout==row.layouts[0]:continue
				var trial:Array=row.layouts+[layout]
				var p:=probe(route,String(id),meta.template,variants,wings,trial)
				if p.ok:selected=trial;evidence=p;break
			if selected.is_empty():rejected+=1
			else:accepted+=1
			print("L28 second pool "+JSON.stringify({"route":route,"wave":id,"template":meta.template,"before":row.before,"layouts":selected,"evidence":evidence}))
	print("L28 second summary compatible=%d rejected=%d"%[accepted,rejected]);quit()
