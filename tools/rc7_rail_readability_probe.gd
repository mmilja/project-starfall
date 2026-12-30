extends "rc7_parallax_readability_probe.gd"
## Genuine committed rail warning/live visual witness. No synthetic hazard,
## geometry, timing, actor, reward or game authority changes.
const RAIL_ROUTES:=["dead_colony","event_horizon"]
const RAIL_SEARCH_STEPS:=14400
var rail_rows:Array[Dictionary]=[]
var rail_coverage:Array[Dictionary]=[]

func rail_identity(scene:Sortie,rail)->Dictionary:
	var projector=scene._waves.rail_projector(rail)
	return {"wave_index":scene._waves.wave_index,"attack_id":str(rail.attack_id),
		"cadence_parent_id":str(rail.cadence_parent_id),"left":rail.left,"right":rail.right,
		"escape_x":rail.escape_x,"warning_at":scene._waves._wave_started_at+rail.warning_at,
		"active_at":scene._waves._wave_started_at+rail.active_at(),
		"ends_at":scene._waves._wave_started_at+rail.ends_at(),
		"projector_id":str(projector.id) if projector!=null else "",
		"projector_muzzle":str(projector.muzzle) if projector!=null else "",
		"projector_kind":projector.kind if projector!=null else -1}

func rail_state(scene:Sortie,rail)->Dictionary:
	var state:Dictionary=motion_state(scene)
	state["rail"]=rail_identity(scene,rail)
	state["active"]=scene._waves.rail_active(rail)
	state["wave_time"]=scene._waves._time
	return state

func sample_rail(scene:Sortie,img:Image,rail)->Dictionary:
	# Observed samples of actual dangerous width and safe gap. Across
	# warning/live game times these are descriptive, not isolated delta.
	var actual:Array=[]
	var edge_ratios:Array[float]=[]
	var lane_gap_ratios:Array[float]=[]
	var edge_step:=5.0
	var left:float=rail.left
	var right:float=rail.right
	var full:=Rect2i(Vector2i.ZERO,img.get_size())
	for fraction:float in [.19,.32,.45,.58,.71,.83]:
		var y:float=scene.field_rect.position.y+scene.field_rect.size.y*fraction
		var anchors:Dictionary={"lane":Vector2(lerpf(left,right,.32),y),"center":Vector2((left+right)*.5,y),"gap":Vector2(rail.escape_x,y),
			"left_edge":Vector2(left,y),"left_inside":Vector2(left+edge_step,y),"left_outside":Vector2(left-edge_step,y),
			"right_edge":Vector2(right,y),"right_inside":Vector2(right-edge_step,y),"right_outside":Vector2(right+edge_step,y)}
		var colors:Dictionary={}
		var pixels:Dictionary={}
		for key:String in anchors:
			var p:Vector2i=view_point(scene,img,anchors[key])
			if not full.has_point(p):continue
			var c:Color=img.get_pixelv(p)
			colors[key]=c
			pixels[key]={"at":str(p),"rgb":rgb8(c)}
		if colors.has("lane") and colors.has("gap"):lane_gap_ratios.append(ratio(colors.lane,colors.gap))
		for edge:String in ["left","right"]:
			if colors.has(edge+"_edge") and colors.has(edge+"_inside") and colors.has(edge+"_outside"):
				edge_ratios.append(minf(ratio(colors[edge+"_edge"],colors[edge+"_inside"]),ratio(colors[edge+"_edge"],colors[edge+"_outside"])))
		actual.append({"y":y,"pixels":pixels})
	edge_ratios.sort();lane_gap_ratios.sort()
	return {"samples":actual,"edge_sample_count":edge_ratios.size(),"gap_sample_count":lane_gap_ratios.size(),
		"min_edge_ratio":edge_ratios.front() if not edge_ratios.is_empty() else 0.0,
		"median_edge_ratio":edge_ratios[floori((edge_ratios.size()-1)*.5)] if not edge_ratios.is_empty() else 0.0,
		"median_lane_gap_ratio":lane_gap_ratios[floori((lane_gap_ratios.size()-1)*.5)] if not lane_gap_ratios.is_empty() else 0.0,
		"human_readability_qualified":false}

func capture_rail(scene:Sortie,rail,stage:String)->void:
	var before:Dictionary=rail_state(scene,rail)
	var identity:Dictionary=before.rail
	var was_processing:bool=scene._fittings.is_processing()
	scene._fittings.set_process(false)
	var old_settings:Dictionary=live.profile.settings.duplicate(true)
	var actual_active:bool=scene._waves.rail_active(rail)
	check(scene._waves.current_rail()==rail and actual_active==(stage=="active"),"Actual committed rail phase")
	check(identity.right>identity.left and identity.ends_at>identity.active_at and identity.active_at>identity.warning_at and before.wave_time+0.000001>=identity.warning_at and before.wave_time+0.000001<identity.ends_at,"Actual authored collision width and warning/live schedule")
	check(identity.escape_x<identity.left or identity.escape_x>identity.right,"Actual authored escape x outside live dangerous lane")
	if not identity.projector_id.is_empty():
		var projector=scene._waves.rail_projector(rail)
		check(projector in scene._waves.world_projectors and projector.muzzle.is_equal_approx(Vector2((rail.left+rail.right)*.5,0.0)),"Actual world projector centered on committed rail")
	var actor_id:=""
	var actor_serial:=-1
	var actor_at:=Vector2.ZERO
	var actor_radius:=0.0
	var projectile_at:=Vector2.ZERO
	var projectile_found:=false
	for actor in scene._waves.live_enemies:
		if actor.visibility>=1.0 and scene.field_rect.grow(-32.0).has_point(actor.position) and actor.position.x>=rail.left and actor.position.x<=rail.right:
			actor_id=actor.spawn.id
			actor_serial=actor.serial
			actor_at=actor.position
			actor_radius=maxf(8.0,actor.definition.sprite_size*.45)
			break
	for bolt in scene._bolts:
		if scene.field_rect.grow(-8.0).has_point(bolt.position) and bolt.position.x>=rail.left and bolt.position.x<=rail.right:
			projectile_at=bolt.position;projectile_found=true;break
	set_style(scene,"standard")
	live.profile.settings["Warning outlines"]=false
	var original:Image=await rendered(scene)
	var full:=Rect2i(Vector2i.ZERO,original.get_size())
	var original_sha:String=region_hash(original,full)
	var results:Array=[]
	for style:String in ["standard","contrast","reduced","low","outlines"]:
		set_style(scene,"standard" if style=="outlines" else style)
		live.profile.settings["Warning outlines"]=style=="outlines"
		var img:Image=await rendered(scene)
		var sampled:Dictionary=sample_rail(scene,img,rail)
		check(sampled.gap_sample_count==6 and sampled.edge_sample_count>0,"Actual lane/safe gap and boundary samples")
		sampled.merge({"style":style,"full_sha256":region_hash(img,full),"ship":local_ship_metric(scene,img,scene._ship.position,15.0)})
		if not actor_id.is_empty():sampled["actor"]=local_ship_metric(scene,img,actor_at,actor_radius)
		if projectile_found:sampled["projectile"]=local_ship_metric(scene,img,projectile_at,5.0)
		if not identity.projector_id.is_empty():
			var projector=scene._waves.rail_projector(rail)
			var projector_roi:Rect2i=roi(scene,img,projector.muzzle,35.0)
			sampled["projector_roi"]=str(projector_roi)
			sampled["projector_sha256"]=region_hash(img,projector_roi)
		save_png(img,scene.sector_id+"-"+stage+"-"+style)
		set_style(scene,"standard")
		live.profile.settings["Warning outlines"]=false
		var restored:Image=await rendered(scene)
		var restored_sha:String=region_hash(restored,full)
		check(restored_sha==original_sha,"Actual rail Standard pixel A/B/A restoration "+style)
		check(rail_state(scene,rail)==before,"Exact frozen active rail state/authority/receipt unchanged "+style)
		sampled["restored_sha256"]=restored_sha
		results.append(sampled)
	save_png(original,scene.sector_id+"-"+stage+"-standard-control")
	live.profile.settings=old_settings
	scene._show_damage_feedback()
	scene._fittings.set_process(was_processing)
	check(rail_state(scene,rail)==before,"Actual rail gameplay/source/profile authority restored")
	rail_rows.append({"route":scene.sector_id,"stage":stage,"identity":identity,
		"active":actual_active,"actual_state":before,"raw_state_sha256":JSON.stringify(before).sha256_text(),
		"source":scene.private_strategy_manifest().source_signature,"time":scene.run.elapsed_time,
		"actor_id":actor_id,"actor_serial":actor_serial,"actual_actor_position":str(actor_at),
		"projectile_observed":projectile_found,"actual_projectile_position":str(projectile_at),
		"baseline_sha256":original_sha,"styles":results})

func observe_rails(scene:Sortie)->void:
	var selected=null
	var warning:=false
	var active:=false
	var ticks:=0
	var seen_pending:=0
	var warning_count:=0
	for i in RAIL_SEARCH_STEPS:
		if not scene.run.is_alive() or scene._terminal!=null:break
		pilot_step(scene,false)
		ticks+=1
		if not scene.run.is_alive() or scene._terminal!=null:break
		var pending=scene._waves.precommit_rail_width()
		if pending!=null:seen_pending+=1
		var rail=scene._waves.current_rail()
		if rail==null:continue
		if not scene._waves.rail_active(rail):
			warning_count+=1
			if selected==null:
				selected=rail
				await capture_rail(scene,rail,"warning")
				warning=true
		elif selected!=null and rail==selected and warning:
			check(rail_identity(scene,rail)==rail_rows.back().identity,"Same authored rail source/width/schedule/projector through genuine phase transition")
			await capture_rail(scene,rail,"active")
			active=true
			break
		if not failures.is_empty():break
	release_controls(scene)
	rail_coverage.append({"route":scene.sector_id,"warning":warning,"active":active,"pending_width_samples":seen_pending,
		"warning_samples":warning_count,"search_ticks":ticks,"elapsed":scene.run.elapsed_time,
		"alive":scene.run.is_alive(),"terminal_reached":scene._terminal!=null,
		"complete_authentic_pair":warning and active})

func verify()->void:
	if not check(Scope.cyclic_active(),"Expected exact cyclic exported current entry"):quit(2);return
	if not check(not logic_only and DisplayServer.get_name()!="headless","Expected graphical renderer for rail witness"):quit(2);return
	var fixture:String=OS.get_environment("PERF_FIXTURE")
	if not check(FileAccess.get_sha256(fixture)==FIXTURE_SHA,"Pinned generated profile"):quit(2);return
	output_dir=OS.get_environment("RC7_RAIL_CAPTURE_DIR")
	if not check(not output_dir.is_empty() and DirAccess.make_dir_recursive_absolute(output_dir)==OK,"Native rail evidence output directory"):quit(2);return
	root.size=Vector2i(720,960)
	live=root.get_node("LocalProfile");live_before=live.profile.duplicate(true)
	store=Store.new();store.save_path=Scope.campaign_path()
	for key in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(key,true)
	store.profile=store._read_valid(fixture)
	if not check(not store.profile.is_empty(),"Actual validated historical profile"):await finish();quit(2);return
	profile_before=store.profile.duplicate(true)
	save_existed=FileAccess.file_exists(store.save_path)
	save_sha=FileAccess.get_sha256(store.save_path) if save_existed else ""
	for route:String in RAIL_ROUTES:
		live.profile.settings=live_before.settings.duplicate(true)
		var scene:Sortie=await open_route(route)
		if scene==null:break
		set_style(scene,"standard")
		await observe_rails(scene)
		await leave(scene)
		if not failures.is_empty():break
	live.profile.settings=live_before.settings
	var unchanged:bool=store.profile==profile_before and live.profile==live_before and FileAccess.file_exists(store.save_path)==save_existed and (not save_existed or FileAccess.get_sha256(store.save_path)==save_sha) and FileAccess.get_sha256(fixture)==FIXTURE_SHA
	check(unchanged,"Fixture, save bytes and memory unchanged")
	check(sources.size()==2 and rail_coverage.size()==2,"Both genuine physical routes accounted for")
	print("RAIL READABILITY WITNESS "+JSON.stringify({"engine":Engine.get_version_info().string,"display":DisplayServer.get_name(),
		"renderer":RenderingServer.get_video_adapter_name(),"logic_only":logic_only,"sources":sources,
		"coverage":rail_coverage,"witnesses":rail_rows,"profile_unchanged":unchanged,"failures":failures,
		"production_mutation":false,"human_readability_qualified":false}))
	await finish()
	quit(int(not failures.is_empty()))
