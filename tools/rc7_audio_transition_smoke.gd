extends "r14_equipment_capsule_smoke.gd"
## Real private sortie and boss-only practice use the same presentation observer.
func verify()->void:
	root.size=Vector2i(720,960)
	var lab:=Lab.fresh()
	if lab==null:quit(1);return
	var scene:=Lab.mount(lab,"Normal",Fit.ROUTE,6,Fit.current_draft(lab),true) as Sortie
	if scene==null:quit(1);return
	root.add_child(scene)
	scene.set_physics_process(false);scene._ship.set_physics_process(false)
	var music:=scene.get_node("Music")
	check(music.director!=null and music.director.current_key=="orbital_defense","Actual mounted sector score")
	for i in 600:
		if scene._terminal!=null:break
		scene._physics_process(STEP)
	check(scene._terminal!=null,"Actual flagship entered")
	music._process(0)
	check(music.director!=null and music.director.current_key=="orbital_defense_boss","Real flagship selects distinct music")
	# Actual diagnostic Retry reinitializes the live attempt through its
	# existing route and observer, not by manually selecting a score key.
	scene.retry()
	scene.set_physics_process(false);scene._ship.set_physics_process(false)
	music._process(0)
	check(scene._terminal==null and music.director.current_key=="orbital_defense","Actual flagship Retry restores sector score")
	scene.queue_free();await process_frame
	lab.free()
	print("RC7 AUDIO live sector and flagship transition failures=%d"%failures)
	quit(int(failures>0))
