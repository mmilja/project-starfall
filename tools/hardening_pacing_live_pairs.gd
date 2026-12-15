extends "hardening_pacing_campaign_smoke.gd"

## Compare the actual bankable v1 and v2 routes, not patched fixture clocks.
## Each pair uses a distinct isolated store with precisely the same raw root,
## own starter fitting and matched steering strategy. No public profile writes.
func mount_paced(store:Node,route:String,root_id:String,hardened:bool)->Sortie:
	var fit:=Fit.inspect(store,route,Fit.current_draft(store),true)
	var session:=Session.from_title(store,route,false,false,true,root_id,false,{},hardened)
	check(fit.ok and session!=null,"Actual matched isolated admission")
	if not fit.ok or session==null:return null
	var scene:=Fit.scene_for(fit.fit).instantiate() as Sortie
	scene.sector_id=route;scene.encounter=store.catalog.sectors[route].encounter
	check(scene.configure_core_campaign_sortie(store,"",{},session,fit.fit),"Actual guarded live route")
	root.add_child(scene);await quiet(scene)
	check(scene._waves.budget!=null and scene.normal_campaign_attempt().seed.root==root_id,"Actual seed and live debit")
	return scene

func row_summary(row:Dictionary)->Dictionary:
	return {"complete":row.complete,"banked":row.banked,"contacts":row.contacts,"finish":row.finish_tier,"offered":row.offered,"collected":row.collected,"seconds":row.seconds,"preboss":row.preboss_seconds,"quiet":row.quiet,"q":row.resolved_q,"salvage":row.salvage,"peak":row.peak}

func route_pair(route:String,root_id:String,mouse:bool,tier:int,slow:bool,index:int)->Dictionary:
	var summaries:Array[Dictionary]=[]
	var seeds:Array[Dictionary]=[]
	for hardened in [false,true]:
		var path:="user://c16-probe/ah-paced-pair-%d-%d.save"%[index,int(hardened)]
		var store:=colony_store(path) if route==Fit.COLONY else (crimson_store(path) if route==Fit.CRIMSON else fresh(path))
		var scene:=await mount_paced(store,route,root_id,hardened)
		if scene==null:return {}
		seeds.append(scene.normal_campaign_attempt().seed)
		var row:Dictionary
		match route:
			Fit.ROUTE:row=guide(scene,mouse,tier)
			Fit.COLONY:row=fly_colony(scene,mouse,tier,false,true,slow,true)
			Fit.CRIMSON:row=fly_crimson(scene,mouse,tier,false)
		var result:=row_summary(row)
		result["formation"]=scene.orbital_qualification_manifest().choice if route==Fit.ROUTE else ("/".join(scene.colony_qualification_manifest().trial_variants) if route==Fit.COLONY else scene.crimson_qualification_manifest().choice)
		var evidence:Dictionary=store.profile.get(Records.KEY,{}).get("modes",{}).get("normal",{}).get("standalone",{}).get(route,{})
		check(result.complete and result.banked and evidence.get("qualification")== (Session.HARDENED_RECORD_CLASS if hardened else Session.LIVE_RECORD_CLASS),"Actual exact route bank and qualification provenance")
		if route==Fit.COLONY:check(row.safe_crossings==5 and row.clear_corridors==5 and row.salvage=="induction_coil","Actual five safe Colony rail crossings and Coil")
		summaries.append(result)
		scene.queue_free();await process_frame;store.free()
	check(seeds[0]==seeds[1],"Same independent enemy and loot seed")
	return {"route":route,"root":root_id,"mouse":mouse,"entry":tier,"slow":slow,"v1":summaries[0],"v2":summaries[1]}

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile");var untouched:Dictionary=live.profile.duplicate(true)
	var rows:Array[Dictionary]=[]
	var orbital:=roots();var colony:=colony_roots();var crimson:=crimson_roots()
	var colony_keys:=colony.keys()
	# At least two actual shapes, both input paths, low & high stress.
	for route in [Fit.ROUTE,Fit.COLONY,Fit.CRIMSON]:
		var raw:Array=orbital.values() if route==Fit.ROUTE else ([colony[colony_keys[0]],colony[colony_keys[-1]]] if route==Fit.COLONY else crimson.values())
		for root_id in raw:
			for mouse in [false,true]:
				var ranks:Array=[1,3,8] if route==Fit.ROUTE else ([6] if route==Fit.COLONY else [1,8,10])
				for tier in ranks:
					for slow in ([false,true] if route==Fit.COLONY else [false]):
						var row:=await route_pair(route,root_id,mouse,tier,slow,rows.size())
						if row.is_empty():quit(1);return
						rows.append(row)
	check(rows.size()==32 and live.profile==untouched,"32 actual matched isolated pairs")
	print("AH02-04 actual v1/v2 pacing pairs ",JSON.stringify(rows))
	print("AH02-04 actual paced pairs=",rows.size()," failures=",failures)
	quit(int(failures>0))
