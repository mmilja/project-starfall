extends "x11_expert_hive_stage_smoke.gd"
func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile");var untouched:Dictionary=live.profile.duplicate(true)
	var prior_roots:=stage_roots();var colony_roots:=foundry_roots();var crimson_shapes:=crimson_roots();var roots:=expert_hive_roots()
	var store:=fresh("user://c16-probe/ah06-auth.save");var auth:=await normal_warden_chain(store)
	if auth==null:quit(1);return
	var prior:=Fit.inspect(store,Fit.ROUTE,Fit.current_draft(store),true)
	var colony:=Fit.inspect(store,Fit.COLONY,Fit.current_draft(store),true)
	var crimson:=Fit.inspect(store,Fit.CRIMSON,Fit.current_draft(store),true)
	var draft:=Fit.current_draft(store);draft.gear.primary="plasma_spreader";draft.gear.utility="engine_accelerator";draft.secondary_path="A";draft.utility_path="A"
	var selected:=Fit.inspect(store,Fit.HIVE,draft,true)
	check(prior.ok and colony.ok and crimson.ok and selected.ok,"Actually acquired broad role")
	var normal_scene:=current_scene as Sortie
	normal_scene.set_physics_process(false);normal_scene._ship.set_physics_process(false)
	if normal_scene._core_bindings!=null:normal_scene._core_bindings.release();normal_scene._core_bindings=null
	var rows:Array[Dictionary]=[]
	for shape in ["left_first","right_first"]:
		for mouse in [false,true]:
			for strategy in [0,1,2,3,4]:
				var scene:=await mount_sovereign(store,auth,prior.fit,colony.fit,crimson.fit,selected.fit,prior_roots.left_first,colony_roots.left_first,crimson_shapes.left_first,roots[shape],mouse)
				if scene==null:quit(1);return
				var row:=guide_sovereign(scene,mouse,15,"cross",false,strategy>0,strategy in [2,4],30.0 if strategy>=3 else 50.0,strategy==4 and not mouse)
				rows.append({"shape":shape,"mouse":mouse,"strategy":strategy,"contacts":row.contacts,"finish":row.finish,"seconds":row.seconds,"openings":row.boss.openings,"accepted":row.accepted,"complete":row.complete,"phase_contacts":row.get("phase_contacts",[])})
				scene.queue_free();await process_frame
	check(live.profile==untouched and rows.size()==20,"All twenty comparisons, public profile untouched")
	for i in range(0,rows.size(),5):
		var a:=rows[i];var b:=rows[i+1];var c:=rows[i+2];var d:=rows[i+3];var e:=rows[i+4]
		check(a.complete and b.complete and c.complete and a.accepted and b.accepted and c.accepted,"Actual qualified stage comparisons")
		check(d.complete and d.accepted,"Actual closer flank comparison")
		if not a.mouse:check(not e.complete and not e.accepted and e.seconds>=749.0 and d.openings>b.openings and e.openings>b.openings,"Closer prefire rejected due actual bounded timeout")
		else:check(e.complete and e.accepted and e.openings>c.openings,"Closer prefire rejected due extra actual windows")
		check(b.phase_contacts.all(func(x):return x.wave!=7) and c.phase_contacts.all(func(x):return x.wave!=7),"No actual flank boss contact")
	print("AH06 broad Hive actual roles ",JSON.stringify(rows))
	print("AH06 Hive role rows=",rows.size()," failures=",failures)
	normal_scene.queue_free();await process_frame;store.free();quit(int(failures>0))
