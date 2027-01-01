extends "rc7_combat_feedback_capture.gd"
## Optional actual natural pickup draw-opportunity and headless callback witness.
## Candidate reproduces same atlas commands, but does not touch production.
const Art:=preload("res://combat/pickup_presentation.gd")

class DrawProbe extends Node2D:
	var rows:Array=[]
	var high:=false
	var fast:=false
	var draws:=0
	var usec:=0
	var icons:=0
	var capsules:=0
	func _icon(at:Vector2,kind:int)->void:
		var region:=Art.sprite_source(kind)
		if not region.has_area():return
		var sheet:=Art.drop_atlas()
		if sheet==null:
			Art._case(self,at,PackedVector2Array(Art.OUTLINES[kind]),high)
			return
		var frame:=Rect2(at-Vector2.ONE*Art.DRAW_FRAME*.5,Vector2.ONE*Art.DRAW_FRAME)
		draw_texture_rect_region(sheet,frame,Rect2(region))
		if high:
			var outline:=Art._points(at,PackedVector2Array(Art.OUTLINES[kind]))
			outline.append(outline[0]);draw_polyline(outline,Color.WHITE,1.8,true)
	func _draw()->void:
		var t:=Time.get_ticks_usec()
		for row in rows:
			if row[0]==0:
				if fast:_icon(row[1],row[2])
				else:Art.icon(self,row[1],row[2],Color.WHITE,high)
				icons+=1
			else:
				var ink:=Art.gear_ink(row[2],high)
				Art.capsule(self,row[1],ink,row[3],false,row[2])
				capsules+=1
		usec+=Time.get_ticks_usec()-t;draws+=1

func verify()->void:
	var fixture:=OS.get_environment("PERF_FIXTURE")
	if not check(Scope.cyclic_active() and FileAccess.get_sha256(fixture)==FIXTURE_SHA,"Exact export and fixture"):quit(2);return
	root.size=Vector2i(720,960)
	live=root.get_node("LocalProfile");live_before=live.profile.duplicate(true)
	store=Store.new();store.save_path=Scope.campaign_path()
	for key in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(key,true)
	store.profile=store._read_valid(fixture);profile_before=store.profile.duplicate(true)
	if not check(not profile_before.is_empty(),"Actual validated generated profile"):await finish();quit(2);return
	save_existed=FileAccess.file_exists(store.save_path);save_sha=FileAccess.get_sha256(store.save_path) if save_existed else ""
	var trajectory:Array=[];var routes:Array=[]
	for route:String in ["orbital_defense","dead_colony","crimson_nebula","the_hive","event_horizon","final_armada"]:
		var scene:Sortie=await open_route(route)
		if scene==null:break
		var n:=0;var g:=0;var frames_with_rows:=0
		for _tick in 1800:
			if not scene.run.is_alive() or scene._terminal!=null:break
			pilot_step(scene,false)
			var rows:Array=[]
			for p in scene._range._pickups:rows.append([0,p.position,p.kind]);n+=1
			for c in scene._range._capsules:rows.append([1,c.position,c.id,scene.run.elapsed_time-c.birth_time]);g+=1
			if not rows.is_empty():trajectory.append(rows);frames_with_rows+=1
		release_controls(scene)
		routes.append({"route":route,"seconds":scene.run.elapsed_time,"icons":n,"capsules":g,"frames":frames_with_rows})
		await leave(scene)
	var unchanged:bool=store.profile==profile_before and live.profile==live_before and FileAccess.file_exists(store.save_path)==save_existed and (not save_existed or FileAccess.get_sha256(store.save_path)==save_sha) and FileAccess.get_sha256(fixture)==FIXTURE_SHA
	check(unchanged and routes.size()==6 and trajectory.size()==421,"Actual six routes, exact observed frames and unchanged profile")
	print("PICKUP TRACE "+JSON.stringify({"routes":routes,"sources":sources,"frames":trajectory.size(),"profile_unchanged":unchanged,"failures":failures}))
	var f:=FileAccess.open(OS.get_environment("PICKUP_TRACE"),FileAccess.WRITE)
	if not check(f!=null,"Disposable trace output writable"):await finish();quit(2);return
	f.store_var(trajectory);f.close()
	var results:Array=[]
	for high in [false,true]:
		for order in [[false,true,true,false],[true,false,false,true]]:
			var times:Array=[];var calls:Array=[]
			for fast in order:
				var probe:=DrawProbe.new();probe.fast=fast;probe.high=high;root.add_child(probe);await process_frame
				probe.usec=0;probe.draws=0;probe.icons=0;probe.capsules=0
				for rows in trajectory:
					probe.rows=rows;probe.queue_redraw();await process_frame
				check(probe.draws==421 and probe.icons==421 and probe.capsules==0,"Exact measured actual callback sequence and submitted icon count")
				times.append(probe.usec);calls.append([probe.draws,probe.icons,probe.capsules])
				probe.queue_free();await process_frame
			results.append({"high":high,"order":order,"usec":times,"calls":calls})
	print("PICKUP CALLBACK "+JSON.stringify({"results":results,"failures":failures}));await finish();quit(int(not failures.is_empty()))
