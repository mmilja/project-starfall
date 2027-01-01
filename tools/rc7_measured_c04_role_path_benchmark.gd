extends "rc7_combat_feedback_capture.gd"

func fast_hull(key:String)->Texture2D:
	if Present._role_texture_cache.has(key):return Present._role_texture_cache[key]
	if key not in Present.PRIMARY_ROLE_KEYS and key not in Present.SUPPORT_ROLE_KEYS and key not in Present.NEW_MODEL_KEYS:return null
	Present._role_texture_cache[key]=load("res://rc/art/enemy_roles/ceramic/"+key+".png") as Texture2D
	return Present._role_texture_cache[key]

func verify()->void:
	var fixture:=OS.get_environment("PERF_FIXTURE")
	check(Scope.cyclic_active() and FileAccess.get_sha256(fixture)==FIXTURE_SHA,"Exact export and fixture")
	root.size=Vector2i(720,960)
	live=root.get_node("LocalProfile");live_before=live.profile.duplicate(true)
	store=Store.new();store.save_path=Scope.campaign_path()
	for key in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(key,true)
	store.profile=store._read_valid(fixture);profile_before=store.profile.duplicate(true)
	save_existed=FileAccess.file_exists(store.save_path);save_sha=FileAccess.get_sha256(store.save_path) if save_existed else ""
	var trace:Array[String]=[];var routes:Array=[]
	for route:String in ["orbital_defense","dead_colony","crimson_nebula","the_hive","event_horizon","final_armada"]:
		var scene:Sortie=await open_route(route)
		if scene==null:break
		var start:=trace.size()
		for tick in 1200:
			if not scene.run.is_alive() or scene._terminal!=null:break
			pilot_step(scene,false)
			for actor in scene._waves.live_enemies:
				if actor.visibility>=1.0:
					trace.append(Present.role_key(actor.definition))
					var age:=scene._waves._time-actor.started_at
					if age>=0.0 and age<=Present.ARRIVAL_RING and actor.ambush==null and not (actor.position-actor.previous_position).is_zero_approx():
						trace.append(Present.role_key(actor.definition))
		release_controls(scene)
		routes.append({"route":route,"trace_count":trace.size()-start,"seconds":scene.run.elapsed_time,"wave":scene._waves.wave_index})
		await leave(scene)
	var unchanged:bool=store.profile==profile_before and live.profile==live_before and FileAccess.file_exists(store.save_path)==save_existed and (not save_existed or FileAccess.get_sha256(store.save_path)==save_sha) and FileAccess.get_sha256(fixture)==FIXTURE_SHA
	check(unchanged and routes.size()==6 and not trace.is_empty(),"Actual routes and unchanged profile")
	var checks:=0
	var keys:Array=Present.PRIMARY_ROLE_KEYS+Present.SUPPORT_ROLE_KEYS+Present.NEW_MODEL_KEYS+["c04_unknown",""]
	for key:String in keys:
		Present._role_texture_cache.erase(key)
		var a:=Present.role_hull_by_key(key)
		Present._role_texture_cache.erase(key)
		var b:=fast_hull(key)
		check(is_same(a,b),"Exact shared resource "+key)
		if a!=null:
			check(a.get_image().get_data()==b.get_image().get_data(),"Exact bytes "+key)
		else:check(not Present._role_texture_cache.has(key),"Unknown not cached "+key)
		check(is_same(fast_hull(key),Present.role_hull_by_key(key)),"Exact warm identity "+key)
		checks+=3
	var stats:Array=[]
	for order in [[false,true,true,false],[true,false,false,true]]:
		var times:Array=[];var counts:Array=[]
		for variant in order:
			var hits:=0;var t:=Time.get_ticks_usec()
			for i in 30:
				for key in trace:
					var item:=fast_hull(key) if variant else Present.role_hull_by_key(key)
					hits+=int(item!=null)
			times.append(Time.get_ticks_usec()-t);counts.append(hits)
		stats.append({"order":order,"usec":times,"hits":counts})
	var freq:Dictionary={}
	for key in trace:freq[key]=int(freq.get(key,0))+1
	print("ROLE PATH "+JSON.stringify({"routes":routes,"sources":sources,"trace_count":trace.size(),"freq":freq,"checks":checks,"stats":stats,"profile_unchanged":unchanged,"failures":failures}))
	var f:=FileAccess.open(OS.get_environment("ROLE_TRACE"),FileAccess.WRITE);f.store_string(JSON.stringify(trace));f.close()
	await finish();quit(int(not failures.is_empty()))
