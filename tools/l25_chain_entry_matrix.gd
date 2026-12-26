extends "l24_entry_opportunity_matrix.gd"
## Supplementary true consecutive receipt episodes, not a replacement of
## the 36 isolated starting-tier situations. Preserve the same input/fit,
## persistent rank and recovery between real paid ordinary packets.
func same_set(a:Array,b:Array)->bool:
	if a.size()!=b.size():return false
	var av:Array=a.map(func(r):return String(r.wave));var bv:Array=b.map(func(r):return String(r.wave))
	av.sort();bv.sort();return av==bv

func contiguous(rows:Array)->bool:
	if rows.size()<3 or rows.size()>5:return false
	for i in range(1,rows.size()):
		if int(rows[i].index)!=int(rows[i-1].index)+1:return false
	return true

func chain_for(rows:Array,needle:Array)->Array:
	for i in range(rows.size()-needle.size()+1):
		var window:=rows.slice(i,i+needle.size())
		if contiguous(window) and same_set(window,needle):return window
	return []

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	check(Scope.editor_requested(),"Private source scope")
	var f:=FileAccess.open(option("--plan",""),FileAccess.READ)
	if f==null:quit(1);return
	var plan:Dictionary=JSON.parse_string(f.get_as_text())
	var revision:=int(option("--revision","4"));var selected_route:=option("--route","");var limit:=int(option("--limit","0"));var source_only:=option("--source-only","0")=="1"
	if revision not in [2,3,4] or plan.modes!=MODES or plan.contexts.size()!=36 or plan.primaries!=FitContract.Modules.SLOT_MODULES.primary:quit(1);return
	roster_geometry_aim=true
	var lab:=Lab.fresh();lab.set_meta("starfall_rc3_lab_strategy",true)
	var before:Dictionary=lab.profile.duplicate(true);var live:=root.get_node("LocalProfile");var live_before:Dictionary=live.profile.duplicate(true)
	var routes:Dictionary={}
	for s in plan.contexts:
		if not selected_route.is_empty() and s.route!=selected_route:continue
		if not routes.has(s.route):routes[s.route]={"roots":s.roots,"rank":s.entry_rank,"waves":[]}
		routes[s.route].waves.append(s.packet)
	var cases:=0;var chains:=0;var unavailable:=0
	for route:String in routes:
		var route_plan:Dictionary=routes[route]
		for number in route_plan.roots:
			if limit>0 and chains>=limit:break
			var offers:Dictionary={};var ok:=true
			for mode in MODES:
				offers[mode]=ELab.preview(mode,route,int(number),revision)
				if offers[mode].is_empty():ok=false
			if not ok:failures+=1;printerr("L25 source unavailable "+route+" "+str(number));continue
			var normal:Array=offers[MODES[0]].rows;var used:Dictionary={};var selected:=0
			for i in normal.size():
				if limit>0 and chains>=limit:break
				var match_windows:Dictionary={}
				for n:int in [4,3]:
					if i+n>normal.size():continue
					var window:Array=normal.slice(i,i+n)
					if not contiguous(window) or window.any(func(r):return used.has(r.wave)) or not window.any(func(r):return String(r.wave) in route_plan.waves):continue
					var dense: Array=chain_for(offers[MODES[1]].rows,window);var stress:Array=chain_for(offers[MODES[2]].rows,window)
					if dense.is_empty() or stress.is_empty() or not same_set(dense,stress):continue
					match_windows={MODES[0]:window,MODES[1]:dense,MODES[2]:stress};break
				if match_windows.is_empty():continue
				for row in match_windows[MODES[0]]:used[row.wave]=true
				chains+=1;selected+=1
				var canonical:Array=match_windows[MODES[0]].map(func(r):return String(r.wave));canonical.sort()
				for mode in MODES:
					var offer:Dictionary=offers[mode];var window:Array=match_windows[mode]
					var spec:={"mode":mode,"route":route,"number":int(number),"seed":offer.seed,"signature":offer.signature,"row":window[0],"chain_rows":window,"pressure_revision":revision,"base_signature":offer.base_signature}
					print("L25 chain "+JSON.stringify({"route":route,"root":int(number),"mode":mode,"entry_rank":int(route_plan.rank),"members":canonical,"ordered":window.map(func(r):return String(r.wave)),"debit":int(window.back().end_q)-int(window[0].start_q),"source":offer.signature,"base":offer.base_signature}))
					if source_only:continue
					for primary in plan.primaries:
						var item:={"primary":primary,"secondary":"missile_burst","utility":"standard_shield","secondary_path":"Stock","utility_path":"Stock"}
						var scene:=Lab.mount_encounter_spec(lab,int(route_plan.rank),use_fit(lab,item),spec) as Sortie
						if scene==null:printerr("L25 chain source mount failed");quit(1);return
						prep(scene);await process_frame
						if scene._waves.budget==null or not ELab.matches(scene.private_strategy_manifest(),spec) or not scene._waves.validation_errors.is_empty() or scene.run.primary_tier!=int(route_plan.rank):printerr("L25 actual chain admission failed");quit(1);return
						var result:=flight(scene,"threat")
						result.merge({"route":route,"root":int(number),"mode":mode,"revision":revision,"entry_rank":int(route_plan.rank),"fit_primary":primary,"members":canonical,"ordered":window.map(func(r):return String(r.wave)),"source_signature":offer.signature,"base_signature":offer.base_signature,"receipt_history":scene._waves.budget.events()})
						print("L25 row "+JSON.stringify(result));cases+=1
						if not result.error.is_empty():failures+=1
						await close_scene(scene)
			if selected==0:unavailable+=1;print("L25 no matched episode "+route+" "+str(number))
	check(lab.profile==before and live.profile==live_before and not FileAccess.file_exists(lab.save_path),"L25 no banking")
	lab.free()
	check(chains>0 and (source_only or cases==chains*18),"L25 exact chain completeness")
	print("L25 completed chains=%d cases=%d no_window=%d failures=%d"%[chains,cases,unavailable,failures]);quit(int(failures>0))
