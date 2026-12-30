extends "rc7_combat_feedback_capture.gd"
## Read-only actual authored arrival-cue lead/readability audit.
## Uses real campaign entry, normal pilot, existing cue and existing styles.
## No draw geometry, warning timing, source, spawn or production mutation.
const SEARCH_STEPS:=14400
const LEAD_EARLY_MIN:=0.55
const LEAD_MID_MAX:=0.36
const LEAD_LATE_MAX:=0.12
var arrival_sweeps:Array[Dictionary]=[]
var route_sweeps:Array[Dictionary]=[]

func lum_channel(x:float)->float:
	return x/12.92 if x<=0.04045 else pow((x+0.055)/1.055,2.4)

func luminance(c:Color)->float:
	return 0.2126*lum_channel(c.r)+0.7152*lum_channel(c.g)+0.0722*lum_channel(c.b)

func ratio(a:Color,b:Color)->float:
	var x:float=luminance(a)
	var y:float=luminance(b)
	return (maxf(x,y)+0.05)/(minf(x,y)+0.05)

func rgb8(c:Color)->Array[int]:
	return [roundi(c.r*255.0),roundi(c.g*255.0),roundi(c.b*255.0)]

func view_point(scene:Sortie,image:Image,point:Vector2)->Vector2i:
	var scale:Vector2=Vector2(image.get_size())/root.get_visible_rect().size
	return Vector2i(((scene.get_global_transform_with_canvas()*point)*scale).round())

func cue_anchor(scene:Sortie,cue:Dictionary)->Vector2:
	var origin:Vector2=cue.origin
	var field:Rect2=scene._waves._field
	return origin.clamp(field.position+Vector2(24,30),field.end-Vector2(24,30))

# Exact local pixel-scope envelope of the existing authored arrow and
# tail, including dark backing width and raster antialias margin.
func cue_scope(scene:Sortie,image:Image,cue:Dictionary)->Dictionary:
	var at:Vector2=cue_anchor(scene,cue)
	var f:Vector2=cue.direction
	var tail:Vector2=at-f*17.0
	var arrow:PackedVector2Array=Present.arrival_arrow(at,f)
	var points:Array[Vector2i]=[view_point(scene,image,tail),view_point(scene,image,at)]
	for point:Vector2 in arrow:points.append(view_point(scene,image,point))
	var low:Vector2i=points[0]
	var high:Vector2i=points[0]
	for point:Vector2i in points:
		low=low.min(point)
		high=high.max(point)
	var rect:=Rect2i(low-Vector2i(4,4),high-low+Vector2i(9,9)).intersection(Rect2i(Vector2i.ZERO,image.get_size()))
	return {"id":str(cue.id),"origin":str(cue.origin),"direction":str(cue.direction),
		"lead":cue.lead,"anchor":str(at),"tail":str(tail),"arrow":str(arrow),
		"rect":[rect.position.x,rect.position.y,rect.size.x,rect.size.y]}

func measure_shaft(scene:Sortie,img:Image,cue:Dictionary)->Dictionary:
	# Measure actual shaft center and its adjacent rendered backing samples.
	# Avoid tips, compare both sides conservatively, keep exact observed
	# coordinates/RGBs. Not a human or full warning-accessibility test.
	var at:Vector2=cue_anchor(scene,cue)
	var f:Vector2=cue.direction
	var across:Vector2=f.orthogonal()
	var rect:=Rect2i(Vector2i.ZERO,img.get_size())
	var observations:Array=[]
	var ratios:Array[float]=[]
	for distance:float in [15.0,13.0,11.0,9.0]:
		var aim:Vector2=at-f*distance
		var samples:Array[Vector2i]=[]
		for offset:float in [0.0,-0.6,0.6]:
			var p:Vector2i=view_point(scene,img,aim+across*offset)
			if rect.has_point(p) and not samples.has(p):samples.append(p)
		var sides:Array[Vector2i]=[view_point(scene,img,aim+across*2.0),view_point(scene,img,aim-across*2.0)]
		if samples.is_empty() or not rect.has_point(sides[0]) or not rect.has_point(sides[1]):continue
		var bright:Vector2i=samples[0]
		for p:Vector2i in samples:
			if luminance(img.get_pixelv(p))>luminance(img.get_pixelv(bright)):bright=p
		var ink:Color=img.get_pixelv(bright)
		var left:Color=img.get_pixelv(sides[0])
		var right:Color=img.get_pixelv(sides[1])
		var measured:float=minf(ratio(ink,left),ratio(ink,right))
		ratios.append(measured)
		observations.append({"distance_from_tip":distance,"shaft_at":str(bright),"shaft_rgb":rgb8(ink),
			"backing_a_at":str(sides[0]),"backing_a_rgb":rgb8(left),"backing_b_at":str(sides[1]),
			"backing_b_rgb":rgb8(right),"conservative_ratio":measured})
	ratios.sort()
	return {"samples":observations,"sample_count":ratios.size(),"min_ratio":ratios.front() if not ratios.is_empty() else 0.0,
		"median_ratio":ratios[floori((ratios.size()-1)*.5)] if not ratios.is_empty() else 0.0,
		"max_ratio":ratios.back() if not ratios.is_empty() else 0.0,"below_3_to_1_reference":not ratios.is_empty() and ratios.front()<3.0,"human_readability_qualified":false}

func capture_arrival(scene:Sortie,cue:Dictionary,stage:String)->void:
	var before:Dictionary=snapshot(scene)
	var before_cues:Array=Present.arrivals(scene._waves).duplicate(true)
	var was_processing:bool=scene._fittings.is_processing()
	scene._fittings.set_process(false)
	var row:Dictionary={"stage":stage,"route":scene.sector_id,"source":scene.private_strategy_manifest().source_signature,
		"receipts_sha256":before.receipts_sha256,"time":scene.run.elapsed_time,"source_id":str(cue.id),
		"origin":str(cue.origin),"direction":str(cue.direction),"lead":cue.lead,"anchor":str(cue_anchor(scene,cue)),
		"wave_index":scene._waves.wave_index,"scheduled_at":scene._waves._time+float(cue.lead),
		"cue_count":before_cues.size(),"isolated":isolated_cue(scene,before_cues,cue),"concealed_ambush":scene._waves._ambushes.has(cue.id),
		"styles":[]}
	set_style(scene,"standard")
	# The integrated UI track deliberately changes the actual Pause opener.
	# Isolate only its draw alpha (not layout, visibility, input or authority)
	# on BOTH packs, and retain actual visible A/B/A evidence independently.
	var nav:Node=scene.get_node("Navigation")
	var opener:Button=nav.opener
	if not check(opener!=null and opener.get_parent()==nav and opener.text=="Pause" and opener.is_visible_in_tree() and not opener.disabled and opener.get_child_count()==0,"Actual single flight Pause opener"):return
	var old_modulate:Color=opener.self_modulate
	var old_rect:Rect2=opener.get_global_rect()
	var old_visible:bool=opener.visible
	var old_focus:int=opener.focus_mode
	var old_action:int=opener.action_mode
	var visible_frame:Image=await rendered(scene)
	var full:=Rect2i(Vector2i.ZERO,visible_frame.get_size())
	var scale:Vector2=Vector2(visible_frame.get_size())/root.get_visible_rect().size
	# Actual control bounds plus one antialias fringe; this local bound
	# checks the control's own A/B only, never masks arrow comparisons.
	var start:Vector2=(old_rect.position*scale).floor()
	var end:Vector2=(old_rect.end*scale).ceil()
	var pause_rect:=Rect2i(Vector2i(start)-Vector2i.ONE,Vector2i(end-start)+Vector2i(2,2)).intersection(full)
	var visible_sha:String=region_hash(visible_frame,full)
	opener.self_modulate=Color(old_modulate.r,old_modulate.g,old_modulate.b,0.0)
	var original:Image=await rendered(scene)
	var standard_hash:String=region_hash(original,full)
	var pause_delta:int=count_changed(visible_frame,original,full)
	var pause_outside:int=pause_delta-count_changed(visible_frame,original,pause_rect)
	check(pause_delta>0 and pause_outside==0 and opener.get_global_rect()==old_rect and opener.visible==old_visible,"Only actual Pause drawing isolated; layout and visibility retained")
	save_png(visible_frame,scene.sector_id+"-"+stage+"-visible-pause")
	row["pause_isolation"]={"control":"Navigation.opener","caption":opener.text,"control_rect":str(old_rect),"pixel_rect":[pause_rect.position.x,pause_rect.position.y,pause_rect.size.x,pause_rect.size.y],
		"original_visible":old_visible,"original_alpha":old_modulate.a,"focus_mode":old_focus,"action_mode":old_action,
		"visible_sha256":visible_sha,"isolated_sha256":standard_hash,"changed_pixels":pause_delta,"outside_control_changed_pixels":pause_outside}
	var scopes:Array[Dictionary]=[]
	for active:Dictionary in before_cues:scopes.append(cue_scope(scene,original,active))
	row["active_cue_scopes"]=scopes
	for style:String in ["standard","contrast","reduced","low"]:
		set_style(scene,style)
		var image:Image=await rendered(scene)
		var samples:Dictionary=measure_shaft(scene,image,cue)
		var area:Rect2i=roi(scene,image,cue_anchor(scene,cue),30.0)
		var settings:Dictionary=live.profile.settings
		samples.merge({"style":style,"actual_strength":Present.arrival_strength(cue.lead,settings),
			"full_sha256":region_hash(image,full),"roi_sha256":region_hash(image,area),"roi":str(area)})
		check(samples.sample_count==4,"Actual shaft and adjacent backing samples for "+style)
		row.styles.append(samples)
		save_png(image,scene.sector_id+"-"+stage+"-"+style)
		# Each actual alternate style must restore the same original full
		# frozen frame; independent full-image restoration after each.
		set_style(scene,"standard")
		var restored:Image=await rendered(scene)
		check(region_hash(restored,full)==standard_hash,"Actual arrival Standard frozen frame restored after "+style)
		if style!="standard":save_png(restored,scene.sector_id+"-"+stage+"-restored-"+style)
	set_style(scene,"standard")
	opener.self_modulate=old_modulate
	var visible_restored:Image=await rendered(scene)
	var visible_restored_sha:String=region_hash(visible_restored,full)
	check(visible_restored_sha==visible_sha and opener.self_modulate==old_modulate and opener.get_global_rect()==old_rect and opener.visible==old_visible and opener.focus_mode==old_focus and opener.action_mode==old_action,"Exact real visible Pause A/B/A restore and original control state")
	row.pause_isolation["visible_restored_sha256"]=visible_restored_sha
	save_png(visible_restored,scene.sector_id+"-"+stage+"-visible-pause-restored")
	scene._fittings.set_process(was_processing)
	check(snapshot(scene)==before and Present.arrivals(scene._waves)==before_cues,"Actual arrival source, accepted receipts, live state and cues unchanged by style sampling")
	check(row.styles.size()==4,"Four real graphical arrival styles")
	row["restored_full_sha256"]=standard_hash
	arrival_sweeps.append(row)

func isolated_cue(scene:Sortie,cues:Array,cue:Dictionary)->bool:
	var anchor:Vector2=cue_anchor(scene,cue)
	for other:Dictionary in cues:
		if other.id!=cue.id and anchor.distance_to(cue_anchor(scene,other))<36.0:return false
	return true

func observe_lead_sweep(scene:Sortie)->void:
	var selected:Dictionary={}
	var selected_wave:=-1
	var selected_at:=-1.0
	var early:=false
	var mid:=false
	var late:=false
	var sampled:=0
	var peak_lead:=0.0
	for tick in SEARCH_STEPS:
		if not scene.run.is_alive() or scene._terminal!=null:break
		pilot_step(scene,false)
		if not scene.run.is_alive():break
		var cues:Array=Present.arrivals(scene._waves)
		if not selected.is_empty() and (scene._waves.wave_index!=selected_wave or scene._waves._time>=selected_at):break
		for cue:Dictionary in cues:
			sampled+=1
			peak_lead=maxf(peak_lead,float(cue.lead))
			if selected.is_empty():
				if cue.lead>=LEAD_EARLY_MIN and isolated_cue(scene,cues,cue):
					selected=cue.duplicate(true)
					selected_wave=scene._waves.wave_index
					selected_at=scene._waves._time+float(cue.lead)
					check(not scene._waves._ambushes.has(cue.id),"Actual selected arrival is not concealed ambush")
					await capture_arrival(scene,cue,"early")
					early=true
					break
				continue
			if cue.id!=selected.id:continue
			check(cue.origin==selected.origin and cue.direction==selected.direction and absf(scene._waves._time+float(cue.lead)-selected_at)<0.00001 and not scene._waves._ambushes.has(cue.id),"Real arrival cue source, scheduled time, direction and concealment stable through lead sweep")
			if not mid and cue.lead<=LEAD_MID_MAX and cue.lead>LEAD_LATE_MAX:
				await capture_arrival(scene,cue,"mid")
				mid=true
			elif mid and not late and cue.lead<=LEAD_LATE_MAX and cue.lead>0.0:
				await capture_arrival(scene,cue,"late")
				late=true
			break
		if late or not failures.is_empty():break
	release_controls(scene)
	route_sweeps.append({"route":scene.sector_id,"source_id":str(selected.get("id","")),
		"wave_index":selected_wave,"scheduled_at":selected_at,"early":early,"mid":mid,"late":late,"sampled_cues":sampled,"sampled_peak_lead":peak_lead,
		"elapsed":scene.run.elapsed_time,"alive":scene.run.is_alive(),"terminal_reached":scene._terminal!=null})
	# A missing full lead window is not a failure or a manufactured cue.

func verify()->void:
	if not check(Scope.cyclic_active(),"Expected exact cyclic exported current entry"):quit(2);return
	if not check(not logic_only and DisplayServer.get_name()!="headless","Expected graphical renderer for arrival visibility witness"):quit(2);return
	var fixture:String=OS.get_environment("PERF_FIXTURE")
	if not check(FileAccess.get_sha256(fixture)==FIXTURE_SHA,"Pinned generated profile"):quit(2);return
	output_dir=OS.get_environment("RC7_ARRIVAL_LEAD_CAPTURE_DIR")
	if not check(not output_dir.is_empty() and DirAccess.make_dir_recursive_absolute(output_dir)==OK,"Native arrival evidence output directory"):quit(2);return
	root.size=Vector2i(720,960)
	live=root.get_node("LocalProfile");live_before=live.profile.duplicate(true)
	store=Store.new();store.save_path=Scope.campaign_path()
	for key in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(key,true)
	store.profile=store._read_valid(fixture)
	if not check(not store.profile.is_empty(),"Actual validated historical profile"):await finish();quit(2);return
	profile_before=store.profile.duplicate(true)
	save_existed=FileAccess.file_exists(store.save_path)
	save_sha=FileAccess.get_sha256(store.save_path) if save_existed else ""
	# Two genuine routes, no artificial spawn or timing adjustment.
	for route:String in ["orbital_defense","final_armada"]:
		var scene:Sortie=await open_route(route)
		if scene==null:break
		set_style(scene,"standard")
		await observe_lead_sweep(scene)
		await leave(scene)
		if not failures.is_empty():break
	live.profile.settings=live_before.settings
	var unchanged:bool=store.profile==profile_before and live.profile==live_before and FileAccess.file_exists(store.save_path)==save_existed and (not save_existed or FileAccess.get_sha256(store.save_path)==save_sha) and FileAccess.get_sha256(fixture)==FIXTURE_SHA
	check(unchanged,"Fixture, save bytes and memory unchanged")
	check(sources.size()==2 and route_sweeps.size()==2,"Both actual current routes observed")
	print("ARRIVAL LEAD WITNESS "+JSON.stringify({"engine":Engine.get_version_info().string,"display":DisplayServer.get_name(),
		"renderer":RenderingServer.get_video_adapter_name(),"logic_only":logic_only,"sources":sources,
		"route_sweeps":route_sweeps,"witnesses":arrival_sweeps,"profile_unchanged":unchanged,"failures":failures}))
	await finish()
	quit(int(not failures.is_empty()))
