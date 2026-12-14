extends "b02_bullet_hell_mode_smoke.gd"

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile");var untouched:Dictionary=live.profile.duplicate(true)
	var store:=fresh("user://c16-probe/b03-auth.save")
	var auth:=await normal_warden_chain(store)
	if auth==null:quit(1);return
	var scene:=current_scene as Sortie
	var roots:=roots_bullet()
	var button:=BJ.offer_from_normal(scene,store,auth,roots.original,175)
	if button==null:quit(1);return
	button.pressed.emit();await process_frame
	var panel:=scene.get_node_or_null("BulletHellBriefing")
	if panel==null:quit(1);return
	var scroll:=panel.find_child("BulletHellScroll",true,false) as ScrollContainer
	var back:=panel.find_child("BulletHellBack",true,false) as Button
	check(scroll!=null and scroll.follow_focus and back.get_theme_font_size("font_size")==31,"Actual 175% scroll and accessible fitting")
	back.pressed.emit();await process_frame
	check(scene.get_node_or_null("BulletHellBriefing")==null and button.has_focus(),"Back restores exact opener")
	scene.set_physics_process(false);scene._ship.set_physics_process(false)
	if scene._core_bindings!=null:scene._core_bindings.release();scene._core_bindings=null
	var stock:=Fit.inspect(store,Fit.ARMADA,Fit.current_draft(store),true)
	var proof_rows:Array[Dictionary]=[]
	var before:Dictionary=store.profile.duplicate(true)
	for shape in ["original","mirror"]:
		for mouse in [false,true]:
			var pair_rows:Array[Dictionary]=[]
			for low in [false,true]:
				for bus in ["Music","Effects","Warning Signals"]:live.profile.settings[bus]=0 if low else 100
				live.profile.settings["Reduced flash"]=low;live.profile.settings["Reduced shake"]=low;live.profile.settings["High contrast"]=low;live.profile.settings["Warning outlines"]=low;live.profile.settings["Gameplay Effects"]="Low" if low else "Standard"
				var s:=await mount_bullet(store,auth,stock.fit,2,roots[shape])
				if s==null:quit(1);return
				var row:=guide_bullet(s,mouse,9,"fast");pair_rows.append(row);s.queue_free();await process_frame
			check(pair_rows[0]==pair_rows[1] and pair_rows[0].complete and pair_rows[0].accepted,"Actual low effects and full matched gameplay")
			proof_rows.append({"shape":shape,"mouse":mouse,"exact":pair_rows[0]==pair_rows[1],"pressure":pair_rows[0].actual_q,"contacts":pair_rows[0].contacts,"seconds":pair_rows[0].seconds})
	live.profile=untouched
	check(store.profile==before,"No comparison records banked")
	scene.queue_free();await process_frame;store.free()
	print("B03 polish evidence ",JSON.stringify(proof_rows))
	print("B03 private mode visual pairs=",proof_rows.size()," failures=",failures)
	quit(int(failures>0))
