extends "rc7_dense_effects_readability_probe.gd"
## Opt-in actual native presentation-only HUD backing comparison.
const OriginalStrip := preload("res://ui/core_status_strip.gd")
class TrialStrip:
	extends "res://ui/core_status_strip.gd"
	var panel_alpha:=1.0
	func _draw_current()->void:
		var ink:=Color.WHITE if high_contrast else Color("d2eef4")
		var quiet:=Color("d4dee5") if high_contrast else Color("93acbb")
		var tint:=Color.WHITE if high_contrast else Color("9ee8d7")
		var panel:=PackedVector2Array([Vector2(4,0),Vector2(246,0),Vector2(250,4),Vector2(250,26),Vector2(246,30),Vector2(4,30),Vector2(0,26),Vector2(0,4)])
		draw_colored_polygon(panel,Color(CombatConsole.PANEL,panel_alpha))
		panel.append(panel[0])
		draw_polyline(panel,Color.WHITE if high_contrast else CombatConsole.EDGE,1.0,true)
		var rank_icon:=Console.glyph("rank")
		if rank_icon!=null:draw_texture_rect(rank_icon,Rect2(5,6,18,18),false,tint)
		draw_string(ThemeDB.fallback_font,Vector2(25,21),"%d/%d"%[tier,tier_cap],HORIZONTAL_ALIGNMENT_LEFT,-1,18,ink)
		for x in [85.0,166.0]:
			draw_line(Vector2(x,5),Vector2(x,25),quiet,1)
		if charge_cap>4:
			var ammo_icon:=Console.glyph("ammo")
			if ammo_icon!=null:draw_texture_rect(ammo_icon,Rect2(92,6,18,18),false,ink)
			draw_string(ThemeDB.fallback_font,Vector2(112,21),"%d/%d"%[charges,charge_cap],HORIZONTAL_ALIGNMENT_LEFT,-1,17,ink)
		else:
			for index in mini(charge_cap,4):
				var x:=96.0+index*18.0
				_slot(PackedVector2Array([Vector2(x,6),Vector2(x+6,15),Vector2(x,24),Vector2(x-6,15)]),index<charges,ink,quiet)
		if shield_cap>4:
			var shield_icon:=Console.glyph("shield")
			if shield_icon!=null:draw_texture_rect(shield_icon,Rect2(172,6,18,18),false,tint)
			draw_string(ThemeDB.fallback_font,Vector2(194,21),"%d/%d"%[shields,shield_cap],HORIZONTAL_ALIGNMENT_LEFT,-1,17,ink)
		else:
			for index in mini(shield_cap,4):
				var x:=177.0+index*18.0
				_slot(PackedVector2Array([Vector2(x-7,6),Vector2(x+7,6),Vector2(x+5,19),Vector2(x,24),Vector2(x-5,19)]),index<shields,tint,quiet)
	

const TRIAL_ALPHA:=0.82
const PANEL_INK:=Color("101c2a")
const CORE_GLYPH_COLORS:=[Color.WHITE,Color("d2eef4"),Color("9ee8d7"),Color("93acbb"),Color("d4dee5")]

func lum_channel(x:float)->float:
	return x/12.92 if x<=0.04045 else pow((x+0.055)/1.055,2.4)

func luminance(c:Color)->float:
	return 0.2126*lum_channel(c.r)+0.7152*lum_channel(c.g)+0.0722*lum_channel(c.b)

func contrast_ratio(a:Color,b:Color)->float:
	var x:float=luminance(a)
	var y:float=luminance(b)
	return (maxf(x,y)+0.05)/(minf(x,y)+0.05)

func color_matches(a:Color,b:Color)->bool:
	return absf(a.r-b.r)<0.012 and absf(a.g-b.g)<0.012 and absf(a.b-b.b)<0.012

func core_ink(c:Color)->bool:
	for ink:Color in CORE_GLYPH_COLORS:
		if color_matches(c,ink):return true
	return false

func backing_metrics(opaque:Image,trial:Image,clear:Image,panel:Rect2i,actor_region:Rect2i)->Dictionary:
	var changed:=0
	var glyph_pixels:=0
	var glyph_changed:=0
	var contrasts:=0
	var minimum_opaque:=99.0
	var minimum_trial:=99.0
	var source_reveal:=0
	var source_possible:=0
	for y in range(panel.position.y,panel.end.y):
		for x in range(panel.position.x,panel.end.x):
			var p:=Vector2i(x,y)
			var a:Color=opaque.get_pixelv(p)
			var b:Color=trial.get_pixelv(p)
			if a!=b:changed+=1
			if core_ink(a):
				glyph_pixels+=1
				if a!=b:glyph_changed+=1
				# Fully ink-colored pixels with adjacent opaque backing are
				# an auditable local contrast sample, not a human/AA check.
				for offset:Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
					var q:=p+offset
					if not panel.has_point(q):continue
					var old:Color=opaque.get_pixelv(q)
					if not color_matches(old,PANEL_INK):continue
					contrasts+=1
					minimum_opaque=minf(minimum_opaque,contrast_ratio(a,old))
					minimum_trial=minf(minimum_trial,contrast_ratio(b,trial.get_pixelv(q)))
			if actor_region.has_point(p) and color_matches(a,PANEL_INK) and clear.get_pixelv(p)!=a:
				source_possible+=1
				if a!=b:source_reveal+=1
	return {"changed_pixels":changed,"core_ink_pixels":glyph_pixels,"core_ink_changed_pixels":glyph_changed,
		"contrast_samples":contrasts,"min_opaque_neighbor_contrast":minimum_opaque if contrasts>0 else 0.0,
		"min_trial_neighbor_contrast":minimum_trial if contrasts>0 else 0.0,
		"overlapping_actor_roi_revealable_backing_pixels":source_possible,
		"overlapping_actor_roi_revealed_backing_pixels":source_reveal}

func capture_dense_state(scene:Sortie,mode:String,kind:String,points:Dictionary)->void:
	await super.capture_dense_state(scene,mode,kind,points)
	if logic_only or mode!="normal" or kind!="dense" or not failures.is_empty():return
	var original:OriginalStrip=scene._core_status
	if not check(original!=null and original.visible and original._current_layout,"Actual current status strip present"):return
	var state:Dictionary=projectile_state(scene)
	var was_processing:bool=scene._fittings.is_processing()
	scene._fittings.set_process(false)
	var old_modulate:Color=original.self_modulate
	var old_child_count:int=original.get_child_count()
	var report:Array=[]
	# The original stays in its real layout. Its self-modulate affects only
	# its own drawing, while an exact presentation-only child draws in the
	# same transform. Opaque baseline equivalence is a mandatory precondition.
	for style:String in ["standard","contrast","reduced","low"]:
		set_style(scene,style)
		var opaque:Image=await rendered(scene)
		var scale:Vector2=Vector2(opaque.get_size())/root.get_visible_rect().size
		var rect:Rect2=original.get_global_rect()
		var panel:Rect2i=Rect2i(Vector2i((rect.position*scale).floor()),Vector2i((rect.size*scale).ceil())).intersection(Rect2i(Vector2i.ZERO,opaque.get_size()))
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
		var full:=Rect2i(Vector2i.ZERO,opaque.get_size())
		var original_hash:String=region_hash(opaque,full)
		var control_equal:bool=region_hash(control,full)==original_hash
		var geometry_equal:bool=trial.get_global_rect()==rect
		trial.panel_alpha=TRIAL_ALPHA;trial.queue_redraw()
		var alternative:Image=await rendered(scene)
		trial.panel_alpha=0.0;trial.queue_redraw()
		var clear:Image=await rendered(scene)
		trial.free()
		original.self_modulate=old_modulate
		var restored:Image=await rendered(scene)
		var restored_equal:bool=region_hash(restored,full)==original_hash
		var outside_changes:int=count_changed(opaque,alternative,full)-count_changed(opaque,alternative,panel)
		check(control_equal and geometry_equal,"Exact opaque replacement pixels and geometry for "+style)
		check(restored_equal and original.get_child_count()==old_child_count,"Exact original HUD restored and temporary control freed for "+style)
		check(outside_changes==0,"Alternative affects only actual HUD footprint "+style)
		var metrics:Dictionary=backing_metrics(opaque,alternative,clear,panel,source_region)
		# Contrast and improvement are diagnostic, not silently qualified.
		metrics.merge({"style":style,"trial_alpha":TRIAL_ALPHA,"opaque_clone_equal":control_equal,
			"restored_equal":restored_equal,"geometry_equal":geometry_equal,"outside_changes":outside_changes,
			"source_actor_id":actor_id,"actor_roi":str(source_region),"panel_rect":str(panel),
			"opaque_sha256":original_hash,"alternative_sha256":region_hash(alternative,full),
			"clear_sha256":region_hash(clear,full),
			"meets_sampled_4_5_to_1":metrics.min_trial_neighbor_contrast>=4.5,
			"human_readability_qualified":false})
		report.append(metrics)
		save_png(opaque,"normal-hud-"+style+"-opaque")
		save_png(alternative,"normal-hud-"+style+"-trial")
		save_png(clear,"normal-hud-"+style+"-clear-backing")
		save_png(restored,"normal-hud-"+style+"-restored")
	set_style(scene,"standard")
	scene._fittings.set_process(was_processing)
	check(projectile_state(scene)==state,"Actual frozen authority/projectile/source/profile values unchanged by temporary HUD presentation")
	check(report.size()==4,"Four real HUD effects styles")
	dense_rows.back()["hud_backing_trial"]=report
