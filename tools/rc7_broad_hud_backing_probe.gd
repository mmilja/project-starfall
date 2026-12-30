extends "rc7_hud_palette_alpha_sweep_probe.gd"
## Broad actual six-sector .60 backing comparison, independent of the
## existing dense/single-ROI palette sweep. Real launch and pilot only.
## Production HUD, spawn, timing, geometry, settings persistence unchanged.
const BROAD_ALPHA:=0.60
const BROAD_STEPS_PER_SCALE:=3600
const BROAD_SCALES:=[100,175]
const BROAD_ROUTES:=["orbital_defense","dead_colony","crimson_nebula","the_hive","event_horizon","final_armada"]
var broad_rows:Array[Dictionary]=[]
var broad_coverage:Array[Dictionary]=[]

func actual_palette_scale(scene:Sortie,percent:int,style:String)->void:
	var settings:Dictionary=live.profile.settings
	settings["UI scale"]=percent
	set_style(scene,style)
	scene.apply_ui_scale()
	var strip:OriginalStrip=scene._core_status
	set_actual_hud_palette(strip,style=="contrast")

func drawn_panel(scene:Sortie,strip:OriginalStrip,dimensions:Vector2i)->Rect2i:
	var scale:Vector2=Vector2(dimensions)/root.get_visible_rect().size
	var origin:Vector2=strip.get_global_rect().position*scale
	# Current helper's actual 250x30 draw frame, with a two-pixel AA margin.
	# Avoid counting the container's wider invisible layout rect as backing.
	var extent:Vector2=Vector2(250,30)*strip.ui_scale*scale
	return Rect2i(Vector2i(origin.floor())-Vector2i(2,2),Vector2i(extent.ceil())+Vector2i(4,4)).intersection(Rect2i(Vector2i.ZERO,dimensions))

func overlap_actor(scene:Sortie,panel:Rect2i,dimensions:Vector2i)->Dictionary:
	var scale:Vector2=Vector2(dimensions)/root.get_visible_rect().size
	var edge:Vector2=Vector2.ONE*32.0*maxf(scale.x,scale.y)
	var best:=Rect2i()
	var actor_id:=""
	var serial:=-1
	var at:=Vector2.ZERO
	for actor in scene._waves.live_enemies:
		if actor.visibility<1.0 or not scene.field_rect.has_point(actor.position):continue
		var center:Vector2=(scene.get_global_transform_with_canvas()*actor.position)*scale
		var region:=Rect2i(Vector2i((center-edge).floor()),Vector2i((edge*2).ceil())).intersection(panel)
		if region.get_area()>best.get_area():
			best=region
			actor_id=actor.spawn.id
			serial=actor.serial
			at=actor.position
	return {"id":actor_id,"serial":serial,"at":str(at),"roi":best,"area":best.get_area()}

func capture_broad_pair(scene:Sortie,percent:int,search_ticks:int,found_overlap:bool)->void:
	var original:OriginalStrip=scene._core_status
	if not check(original!=null and original.visible and original._current_layout,"Actual current status strip present on broad route"):return
	var state:Dictionary=projectile_state(scene)
	var was_processing:bool=scene._fittings.is_processing()
	scene._fittings.set_process(false)
	var old_modulate:Color=original.self_modulate
	var old_child_count:int=original.get_child_count()
	var styles:Array=[]
	var standard_palette:Dictionary={}
	for style:String in ["standard","contrast"]:
		actual_palette_scale(scene,percent,style)
		var explicit_contrast:bool=style=="contrast"
		var opaque:Image=await rendered(scene)
		var full:=Rect2i(Vector2i.ZERO,opaque.get_size())
		var rect:Rect2=original.get_global_rect()
		var panel:Rect2i=drawn_panel(scene,original,opaque.get_size())
		var actor:Dictionary=overlap_actor(scene,panel,opaque.get_size())
		var palette:Dictionary=palette_pixels(opaque,panel)
		var palette_hash:String=region_hash(opaque,panel)
		check(original.high_contrast==explicit_contrast and is_equal_approx(original.ui_scale,percent/100.0),"Actual production HUD scale/palette "+scene.sector_id+" "+str(percent)+" "+style)
		if style=="standard":standard_palette={"pixels":palette,"hash":palette_hash}
		else:check(palette.white>standard_palette.pixels.white and palette.cyan<standard_palette.pixels.cyan and palette_hash!=standard_palette.hash,"Actual High Contrast palette visibly selected for broad route")
		var trial:=TrialStrip.new()
		original.add_child(trial)
		trial.mouse_filter=Control.MOUSE_FILTER_IGNORE
		trial.position=Vector2.ZERO
		trial.self_modulate=old_modulate
		trial._current_layout=original._current_layout
		trial.apply_scale(percent)
		trial.configure(original.tier,original.tier_cap,original.charges,original.charge_cap,original.shields,original.shield_cap,original.high_contrast)
		trial.size=original.size
		original.self_modulate=Color(1.0,1.0,1.0,0.0)
		var control:Image=await rendered(scene)
		var opaque_hash:String=region_hash(opaque,full)
		var control_equal:bool=region_hash(control,full)==opaque_hash
		var geometry_equal:bool=trial.get_global_rect()==rect
		check(control_equal and geometry_equal,"Broad exact opaque control and geometry "+scene.sector_id+" "+str(percent)+" "+style)
		trial.panel_alpha=BROAD_ALPHA
		trial.queue_redraw()
		var alternative:Image=await rendered(scene)
		trial.panel_alpha=0.0
		trial.queue_redraw()
		var clear:Image=await rendered(scene)
		trial.free()
		original.self_modulate=old_modulate
		var restored:Image=await rendered(scene)
		var restored_equal:bool=region_hash(restored,full)==opaque_hash
		var outside_changes:int=count_changed(opaque,alternative,full)-count_changed(opaque,alternative,panel)
		check(restored_equal and original.get_child_count()==old_child_count,"Broad exact original control restored and trial freed")
		check(outside_changes==0,"Broad alternative changes only actual drawn HUD footprint")
		var actor_roi:Rect2i=actor.roi
		var metrics:Dictionary=backing_metrics(opaque,alternative,clear,panel,actor_roi)
		metrics.merge(reveal_strength(opaque,alternative,clear,actor_roi))
		metrics.merge({"style":style,"actual_hud_high_contrast":original.high_contrast,"alpha":BROAD_ALPHA,
			"palette_pixels":palette,"opaque_panel_sha256":palette_hash,"opaque_clone_equal":control_equal,
			"geometry_equal":geometry_equal,"restored_equal":restored_equal,"outside_changes":outside_changes,
			"source_actor_id":actor.id,"actor_serial":actor.serial,"actor_position":actor.at,"actor_roi":str(actor_roi),
			"actor_overlap_area":actor.area,"panel_rect":str(panel),"control_rect":str(rect),
			"opaque_sha256":opaque_hash,"alternative_sha256":region_hash(alternative,full),
			"clear_sha256":region_hash(clear,full),"restored_sha256":region_hash(restored,full),
			"meets_sampled_4_5_to_1":metrics.min_trial_neighbor_contrast>=4.5,
			"human_readability_qualified":false})
		styles.append(metrics)
		var prefix:=scene.sector_id+"-"+str(percent)+"-"+style
		save_png(opaque,prefix+"-opaque")
		save_png(alternative,prefix+"-alpha60")
		save_png(clear,prefix+"-clear-backing")
		save_png(restored,prefix+"-restored")
	actual_palette_scale(scene,percent,"standard")
	await rendered(scene)
	scene._fittings.set_process(was_processing)
	check(projectile_state(scene)==state,"Actual frozen broad authority/projectile/source/profile values unchanged")
	check(styles.size()==2,"Both actual HUD palettes for broad route")
	broad_rows.append({"route":scene.sector_id,"scale":percent,"time":scene.run.elapsed_time,"search_ticks":search_ticks,
		"found_overlap":found_overlap,"source":scene.private_strategy_manifest().source_signature,
		"receipts_sha256":state.game.receipts_sha256,"raw_state_sha256":JSON.stringify(state).sha256_text(),
		"actual_state":state,"styles":styles})

func observe_broad_route(scene:Sortie)->void:
	for percent:int in BROAD_SCALES:
		if not scene.run.is_alive() or scene._terminal!=null:
			broad_coverage.append({"route":scene.sector_id,"scale":percent,"status":"not_observed","reason":"not_in_live_combat"})
			continue
		actual_palette_scale(scene,percent,"standard")
		await rendered(scene)
		var found:=false
		var ticks:=0
		for i in BROAD_STEPS_PER_SCALE:
			if not scene.run.is_alive() or scene._terminal!=null:break
			pilot_step(scene,false)
			ticks+=1
			if not scene.run.is_alive() or scene._terminal!=null:break
			if i%6!=0:continue
			var strip:OriginalStrip=scene._core_status
			var panel:Rect2i=drawn_panel(scene,strip,Vector2i(root.get_visible_rect().size))
			var actor:Dictionary=overlap_actor(scene,panel,Vector2i(root.get_visible_rect().size))
			if actor.area>=64:
				found=true
				break
		release_controls(scene)
		if not scene.run.is_alive() or scene._terminal!=null:
			broad_coverage.append({"route":scene.sector_id,"scale":percent,"status":"not_observed","reason":"left_live_combat_during_search","search_ticks":ticks})
			continue
		# If no actor overlaps during the search, still capture actual live
		# background/contrast at this scale. Do not invent an actor ROI.
		await capture_broad_pair(scene,percent,ticks,found)
		broad_coverage.append({"route":scene.sector_id,"scale":percent,"status":"observed",
			"found_overlap":found,"search_ticks":ticks,"elapsed":scene.run.elapsed_time})
		if not failures.is_empty():break

func verify()->void:
	if not check(Scope.cyclic_active(),"Expected exact cyclic exported current entry"):quit(2);return
	if not check(not logic_only and DisplayServer.get_name()!="headless","Expected graphical renderer for broad HUD witness"):quit(2);return
	var fixture:String=OS.get_environment("PERF_FIXTURE")
	if not check(FileAccess.get_sha256(fixture)==FIXTURE_SHA,"Pinned generated profile"):quit(2);return
	output_dir=OS.get_environment("RC7_BROAD_HUD_CAPTURE_DIR")
	if not check(not output_dir.is_empty() and DirAccess.make_dir_recursive_absolute(output_dir)==OK,"Native broad HUD evidence output directory"):quit(2);return
	root.size=Vector2i(720,960)
	live=root.get_node("LocalProfile");live_before=live.profile.duplicate(true)
	store=Store.new();store.save_path=Scope.campaign_path()
	for key in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(key,true)
	store.profile=store._read_valid(fixture)
	if not check(not store.profile.is_empty(),"Actual validated historical profile"):await finish();quit(2);return
	profile_before=store.profile.duplicate(true)
	save_existed=FileAccess.file_exists(store.save_path)
	save_sha=FileAccess.get_sha256(store.save_path) if save_existed else ""
	for route:String in BROAD_ROUTES:
		# Reset temporary scale and palette before the genuine route entry.
		live.profile.settings=live_before.settings.duplicate(true)
		var scene:Sortie=await open_route(route)
		if scene==null:break
		await observe_broad_route(scene)
		await leave(scene)
		if not failures.is_empty():break
	live.profile.settings=live_before.settings
	var unchanged:bool=store.profile==profile_before and live.profile==live_before and FileAccess.file_exists(store.save_path)==save_existed and (not save_existed or FileAccess.get_sha256(store.save_path)==save_sha) and FileAccess.get_sha256(fixture)==FIXTURE_SHA
	check(unchanged,"Fixture, save bytes and memory unchanged")
	check(sources.size()==6 and broad_coverage.size()==12,"All six actual current routes and both requested scales accounted for")
	print("BROAD HUD WITNESS "+JSON.stringify({"engine":Engine.get_version_info().string,"display":DisplayServer.get_name(),
		"renderer":RenderingServer.get_video_adapter_name(),"logic_only":logic_only,"sources":sources,
		"coverage":broad_coverage,"witnesses":broad_rows,"profile_unchanged":unchanged,"failures":failures,
		"production_mutation":false,"human_readability_qualified":false}))
	await finish()
	quit(int(not failures.is_empty()))
