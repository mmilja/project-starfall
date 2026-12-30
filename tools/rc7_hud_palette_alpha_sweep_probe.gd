extends "rc7_hud_backing_readability_probe.gd"
## Compare backing opacity using the original control's actual configured
## palette, after all prior dense and C07 HUD witnesses have completed.
## This is an opt-in diagnostic. No production code, layout or authority edit.
const ALPHA_OPTIONS:=[0.60,0.70,0.82]

func set_actual_hud_palette(strip:OriginalStrip,enabled:bool)->void:
	# The older helper updates combat effects but does not refresh the
	# frozen status strip. Use the actual production configuration method.
	strip.configure(strip.tier,strip.tier_cap,strip.charges,strip.charge_cap,
		strip.shields,strip.shield_cap,enabled)

func palette_pixels(image:Image,rect:Rect2i)->Dictionary:
	var white:=0
	var cyan:=0
	for y in range(rect.position.y,rect.end.y):
		for x in range(rect.position.x,rect.end.x):
			var c:Color=image.get_pixel(x,y)
			if color_matches(c,Color.WHITE):white+=1
			if color_matches(c,Color("d2eef4")) or color_matches(c,Color("9ee8d7")):cyan+=1
	return {"white":white,"cyan":cyan}

func rgb_distance(a:Color,b:Color)->float:
	return absf(a.r-b.r)+absf(a.g-b.g)+absf(a.b-b.b)

func reveal_strength(opaque:Image,alternative:Image,clear:Image,area:Rect2i)->Dictionary:
	# Source-associated backing ROI only. No segmentation or claim of
	# identifying every underlying enemy pixel. Contrast-rich backing pixels
	# give a stronger visibility diagnostic than counting changed pixels.
	var candidate_delta:=0.0
	var maximum_delta:=0.0
	var salient_count:=0
	for y in range(area.position.y,area.end.y):
		for x in range(area.position.x,area.end.x):
			var a:Color=opaque.get_pixel(x,y)
			if not color_matches(a,PANEL_INK):continue
			var reference_delta:float=rgb_distance(a,clear.get_pixel(x,y))
			if reference_delta<0.30:continue
			salient_count+=1
			maximum_delta+=reference_delta
			candidate_delta+=rgb_distance(a,alternative.get_pixel(x,y))
	return {"salient_backing_pixels":salient_count,
		"salient_reference_delta":maximum_delta,"salient_trial_delta":candidate_delta,
		"salient_reveal_fraction":candidate_delta/maximum_delta if maximum_delta>0.0 else 0.0}

func capture_dense_state(scene:Sortie,mode:String,kind:String,points:Dictionary)->void:
	await super.capture_dense_state(scene,mode,kind,points)
	if logic_only or mode!="normal" or kind!="dense" or not failures.is_empty():return
	var original:OriginalStrip=scene._core_status
	if not check(original!=null and original.visible and original._current_layout,"Actual current status strip present for palette sweep"):return
	var state:Dictionary=projectile_state(scene)
	var was_processing:bool=scene._fittings.is_processing()
	scene._fittings.set_process(false)
	var old_modulate:Color=original.self_modulate
	var old_palette:bool=original.high_contrast
	var old_child_count:int=original.get_child_count()
	var old_values:Array=[original.tier,original.tier_cap,original.charges,original.charge_cap,original.shields,original.shield_cap,original.ui_scale]
	var initial:Image=await rendered(scene)
	var full:=Rect2i(Vector2i.ZERO,initial.get_size())
	var initial_hash:String=region_hash(initial,full)
	var report:Array=[]
	var standard_palette:Dictionary={}
	for style:String in ["standard","contrast","reduced","low"]:
		set_style(scene,style)
		var explicit_contrast:bool=style=="contrast"
		set_actual_hud_palette(original,explicit_contrast)
		var opaque:Image=await rendered(scene)
		var scale:Vector2=Vector2(opaque.get_size())/root.get_visible_rect().size
		var rect:Rect2=original.get_global_rect()
		var panel:Rect2i=Rect2i(Vector2i((rect.position*scale).floor()),Vector2i((rect.size*scale).ceil())).intersection(full)
		var palette:Dictionary=palette_pixels(opaque,panel)
		var palette_hash:String=region_hash(opaque,panel)
		check(original.high_contrast==explicit_contrast,"Actual status-strip production contrast configure for "+style)
		if style=="standard":standard_palette={"pixels":palette,"hash":palette_hash}
		elif style=="contrast":
			check(palette.white>standard_palette.pixels.white and palette.cyan<standard_palette.pixels.cyan and palette_hash!=standard_palette.hash,"Actual High Contrast HUD palette differs visibly from Standard")
		var source_region:=Rect2i()
		var actor_id:=""
		for actor in scene._waves.live_enemies:
			if actor.visibility<1.0:continue
			var overlap:Rect2i=roi(scene,opaque,actor.position,32.0).intersection(panel)
			if overlap.get_area()>source_region.get_area():
				source_region=overlap
				actor_id=actor.spawn.id
		var trial:=TrialStrip.new()
		original.add_child(trial)
		trial.mouse_filter=Control.MOUSE_FILTER_IGNORE
		trial.position=Vector2.ZERO
		trial.self_modulate=old_modulate
		trial._current_layout=original._current_layout
		trial.apply_scale(roundi(original.ui_scale*100.0))
		trial.configure(original.tier,original.tier_cap,original.charges,original.charge_cap,original.shields,original.shield_cap,original.high_contrast)
		trial.size=original.size
		original.self_modulate=Color(1.0,1.0,1.0,0.0)
		var control:Image=await rendered(scene)
		var opaque_hash:String=region_hash(opaque,full)
		var control_equal:bool=region_hash(control,full)==opaque_hash
		var geometry_equal:bool=trial.get_global_rect()==rect
		check(control_equal and geometry_equal,"Palette sweep exact opaque control and geometry "+style)
		trial.panel_alpha=0.0
		trial.queue_redraw()
		var clear:Image=await rendered(scene)
		var observations:Array=[]
		save_png(opaque,"normal-hud-palette-"+style+"-opaque")
		save_png(clear,"normal-hud-palette-"+style+"-clear-backing")
		for alpha:float in ALPHA_OPTIONS:
			trial.panel_alpha=alpha
			trial.queue_redraw()
			var alternative:Image=await rendered(scene)
			var outside_changes:int=count_changed(opaque,alternative,full)-count_changed(opaque,alternative,panel)
			check(outside_changes==0,"Palette sweep alternative affects only actual HUD footprint "+style)
			var metrics:Dictionary=backing_metrics(opaque,alternative,clear,panel,source_region)
			metrics.merge(reveal_strength(opaque,alternative,clear,source_region))
			metrics.merge({"alpha":alpha,"outside_changes":outside_changes,
				"alternative_sha256":region_hash(alternative,full),
				"meets_sampled_4_5_to_1":metrics.min_trial_neighbor_contrast>=4.5,
				"human_readability_qualified":false})
			observations.append(metrics)
			save_png(alternative,"normal-hud-palette-"+style+"-alpha-"+str(roundi(alpha*100.0)))
		trial.free()
		original.self_modulate=old_modulate
		var restored:Image=await rendered(scene)
		var restored_equal:bool=region_hash(restored,full)==opaque_hash
		check(restored_equal and original.get_child_count()==old_child_count,"Palette sweep exact restored original and removed trial "+style)
		save_png(restored,"normal-hud-palette-"+style+"-restored")
		report.append({"style":style,"actual_hud_high_contrast":original.high_contrast,
			"palette_pixels":palette,"opaque_panel_sha256":palette_hash,
			"source_actor_id":actor_id,"actor_roi":str(source_region),"panel_rect":str(panel),
			"opaque_sha256":opaque_hash,"clear_sha256":region_hash(clear,full),
			"restored_sha256":region_hash(restored,full),"opaque_clone_equal":control_equal,
			"geometry_equal":geometry_equal,"restored_equal":restored_equal,"trials":observations})
	set_style(scene,"standard")
	set_actual_hud_palette(original,old_palette)
	var final_image:Image=await rendered(scene)
	scene._fittings.set_process(was_processing)
	var all_restored:bool=region_hash(final_image,full)==initial_hash
	check(all_restored and original.high_contrast==old_palette and original.get_child_count()==old_child_count and old_values==[original.tier,original.tier_cap,original.charges,original.charge_cap,original.shields,original.shield_cap,original.ui_scale],"Original actual status-strip configuration and frame restored after entire palette sweep")
	check(projectile_state(scene)==state,"Actual frozen authority/projectile/source/profile values unchanged by palette sweep")
	check(report.size()==4,"Four real HUD palette sweep styles")
	dense_rows.back()["hud_palette_alpha_sweep"]={"styles":report,
		"all_restored":all_restored,"production_mutation":false,"human_readability_qualified":false}
