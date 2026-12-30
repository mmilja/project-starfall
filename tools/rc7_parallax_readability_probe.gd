extends "rc7_arrival_lead_readability_probe.gd"
## Actual native parallax witness. Only existing decorative time/setting
## changes on an otherwise frozen real route; no gameplay or art change.
const MOTION_ROUTES:=["orbital_defense","dead_colony","crimson_nebula","the_hive","event_horizon","final_armada"]
const MOTION_SEARCH_STEPS:=3600
var motion_rows:Array[Dictionary]=[]
var motion_coverage:Array[Dictionary]=[]

func motion_state(scene:Sortie)->Dictionary:
	var friendly:Array=[]
	for shot in scene._cannon.pulses:
		friendly.append([str(shot.position),str(shot.direction),shot.launch_tier,shot.profile_range,shot.split_remaining,shot.drawn_as_fork_child])
	var hostile:Array=[]
	for bolt in scene._bolts:
		var owner:Dictionary={}
		if bolt.threat_source!=null:
			var source:Variant=bolt.threat_source
			owner={"kind":source.kind,"id":source.authored_id,"serial":source.instance_serial,"anchor":str(source.launch_anchor),"committed_at":source.committed_at}
		hostile.append([bolt.serial,str(bolt.position),str(bolt.velocity),bolt.age,bolt.radius,bolt.shieldable,owner])
	return {"game":snapshot(scene),"ship":str(scene._ship.position),"field":str(scene.field_rect),
		"friendly":friendly,"hostile":hostile,"arrivals":Present.arrivals(scene._waves).duplicate(true),
		"root":scene.qualification_attempt().seed.root,"visual_events":scene._range._visual_events.duplicate(true)}

func motion_offsets(layer)->Array:
	var values:Array=[layer.orbital_truss_offset(0),layer.orbital_truss_offset(1)]
	match layer.index:
		1:values=[layer.colony_conveyor_offset(0),layer.colony_conveyor_offset(1)]
		2:values=[layer.crimson_filament_offset(0),layer.crimson_filament_offset(1)]
		3:values=[layer.hive_rib_offset(0),layer.hive_rib_offset(1)]
		4:values=[layer.horizon_echo_offset(0),layer.horizon_echo_offset(1)]
		5:values=[layer.armada_fleet_offset(0),layer.armada_fleet_offset(1)]
	return values

# Exact current independent decorative speed/period contract from the
# original layer. This verifies actual offsets even at subpixel phase.
func expected_motion_offsets(index:int,clock:float)->Array:
	var contracts:Array=[[1.8,4.1,240.0],[1.15,3.15,180.0],[.8,2.6,360.0],[1.0,2.2,300.0],[.70,1.65,420.0],[1.3,3.25,320.0]]
	var rates:Array=contracts[index]
	return [fposmod(clock*float(rates[0]),float(rates[2])),fposmod(clock*float(rates[1]),float(rates[2]))]

func motion_style(scene:Sortie,style:String,moving:bool,phase:float)->void:
	set_style(scene,style)
	var settings:Dictionary=live.profile.settings
	settings["Background Motion"]=moving
	settings["Background Brightness"]=100
	scene._show_damage_feedback()
	# The +12 phase is an explicit decorative-time sample, not a game
	# time advance or a forced actor/cue. Uses the real existing layer.
	scene._core_backdrop.compose(phase,settings)
	scene.queue_redraw()

func local_ship_metric(scene:Sortie,img:Image,point:Vector2,radius:float)->Dictionary:
	# Observed local silhouette/background luminance statistic; not a
	# segmented foreground mask or human recognition qualification.
	var full:=Rect2i(Vector2i.ZERO,img.get_size())
	var inner:Array[float]=[]
	var backing:Array[float]=[]
	var sample_points:Array=[]
	for angle:int in range(0,360,45):
		var direction:=Vector2.from_angle(deg_to_rad(float(angle)))
		for factor:float in [0.35,0.65,1.35,1.65]:
			var p:=view_point(scene,img,point+direction*radius*factor)
			if not full.has_point(p):continue
			var c:Color=img.get_pixelv(p)
			if factor<1.0:inner.append(luminance(c))
			else:backing.append(luminance(c))
			sample_points.append({"at":str(p),"rgb":rgb8(c),"inside":factor<1.0})
	inner.sort();backing.sort()
	var ratio_value:=0.0
	if not inner.is_empty() and not backing.is_empty():
		var ink:float=inner[floori((inner.size()-1)*.75)]
		var bg:float=backing[floori((backing.size()-1)*.50)]
		ratio_value=(maxf(ink,bg)+.05)/(minf(ink,bg)+.05)
	var area:Rect2i=roi(scene,img,point,radius*1.8)
	return {"position":str(point),"radius":radius,"roi":str(area),"roi_sha256":region_hash(img,area),
		"inner_samples":inner.size(),"backing_samples":backing.size(),"p75_inner_vs_p50_ring_ratio":ratio_value,
		"samples":sample_points,"human_readability_qualified":false}

func capture_motion(scene:Sortie,cue:Dictionary,ticks:int)->void:
	var layer=scene._core_backdrop
	var backdrop:Node2D=scene.get_node("Backdrop")
	var planet:TextureRect=scene.get_node("Backdrop/Planet")
	if not check(layer!=null and layer.get_parent()==backdrop and backdrop.z_index<0,"Actual decorative layer behind combat"):return
	var before:Dictionary=motion_state(scene)
	var was_processing:bool=scene._fittings.is_processing()
	scene._fittings.set_process(false)
	var old_settings:Dictionary=live.profile.settings.duplicate(true)
	var old_clock:float=layer.scroll_clock
	var old_density:int=layer.density
	var phase:float=scene.run.elapsed_time
	var variants:Array=[]
	var actor_id:=""
	var actor_serial:=-1
	var actor_position:=Vector2.ZERO
	var actor_radius:=0.0
	for actor in scene._waves.live_enemies:
		if actor.visibility>=1.0 and scene.field_rect.grow(-32.0).has_point(actor.position):
			actor_id=actor.spawn.id
			actor_serial=actor.serial
			actor_position=actor.position
			actor_radius=maxf(8.0,actor.definition.sprite_size*.45)
			break
	motion_style(scene,"standard",false,phase)
	var baseline:Image=await rendered(scene)
	var full:=Rect2i(Vector2i.ZERO,baseline.get_size())
	var baseline_sha:String=region_hash(baseline,full)
	var prior_by_style:Dictionary={}
	for case:Array in [["standard-off","standard",false,phase],["standard-on","standard",true,phase],["standard-on-phase12","standard",true,phase+12.0],
		["low-off","low",false,phase],["low-on","low",true,phase],["low-on-phase12","low",true,phase+12.0]]:
		motion_style(scene,case[1],case[2],case[3])
		var img:Image=await rendered(scene)
		var metrics:Dictionary={"variant":case[0],"style":case[1],"motion":case[2],"decorative_phase":case[3],"actual_clock":layer.scroll_clock,
			"density":layer.density,"offsets":motion_offsets(layer),"particle_1":str(layer.particle_position(1)),
			"full_sha256":region_hash(img,full),"ship":local_ship_metric(scene,img,scene._ship.position,15.0)}
		check(is_equal_approx(layer.scroll_clock,float(case[3]) if case[2] else 0.0) and layer.density==(24 if case[1]=="low" else 48),"Actual background clock/density "+case[0])
		var offsets_expected:Array=expected_motion_offsets(layer.index,layer.scroll_clock)
		check(is_equal_approx(float(metrics.offsets[0]),float(offsets_expected[0])) and is_equal_approx(float(metrics.offsets[1]),float(offsets_expected[1])),"Actual exact independent decorative offsets "+case[0])
		metrics["expected_offsets"]=offsets_expected
		# Compare within identical effects style. No claims that Low-vs-
		# Standard differences are exclusively background changes.
		if not case[2]:prior_by_style[case[1]]=img
		else:
			var static_img:Image=prior_by_style[case[1]]
			metrics["changed_pixels_vs_static_same_style"]=count_changed(static_img,img,full)
			# The actual first Orbital cue is at 1/60s; its fractional
			# offsets may quantize to zero raster changes. Keep this
			# sample descriptive, require actual movement at the separately
			# declared +12s phase in every route and both effects modes.
			if String(case[0]).ends_with("-phase12"):
				check(metrics.changed_pixels_vs_static_same_style>0,"Actual +12s moving backdrop differs from static same style")
		if not cue.is_empty():
			var arrow:Dictionary=measure_shaft(scene,img,cue)
			check(arrow.sample_count==4,"Actual authored arrival shaft and backing samples")
			metrics["arrival"]=arrow
		if not actor_id.is_empty():metrics["actor"]=local_ship_metric(scene,img,actor_position,actor_radius)
		save_png(img,scene.sector_id+"-"+case[0])
		motion_style(scene,"standard",false,phase)
		var restored:Image=await rendered(scene)
		var restored_sha:String=region_hash(restored,full)
		check(restored_sha==baseline_sha,"Exact graphical static A/B/A restoration "+case[0])
		check(motion_state(scene)==before,"Frozen actual route/source/ship/projectiles/receipts/cues unchanged "+case[0])
		metrics["restored_sha256"]=restored_sha
		variants.append(metrics)
	save_png(baseline,scene.sector_id+"-static-control")
	# Restore original live settings and observed layer state, not just
	# Standard screenshot state; no persisted settings writes.
	live.profile.settings=old_settings
	scene._show_damage_feedback()
	layer.compose(old_clock,old_settings)
	scene._fittings.set_process(was_processing)
	check(layer.scroll_clock==old_clock and layer.density==old_density and motion_state(scene)==before,"Original live backdrop and exact raw gameplay restored")
	motion_rows.append({"route":scene.sector_id,"source":scene.private_strategy_manifest().source_signature,
		"actual_state":before,"raw_state_sha256":JSON.stringify(before).sha256_text(),"elapsed":phase,"search_ticks":ticks,
		"art":planet.texture.resource_path,"detail":layer._detail.resource_path,
		"actor_id":actor_id,"actor_serial":actor_serial,"actual_actor_position":str(actor_position),
		"arrival_id":str(cue.get("id","")),"arrival_lead":cue.get("lead",-1.0),
		"arrival_origin":str(cue.get("origin",Vector2.ZERO)),"arrival_direction":str(cue.get("direction",Vector2.ZERO)),
		"baseline_sha256":baseline_sha,"variants":variants})

func observe_motion(scene:Sortie)->void:
	var selected:Dictionary={}
	var ticks:=0
	for i in MOTION_SEARCH_STEPS:
		if not scene.run.is_alive() or scene._terminal!=null:break
		pilot_step(scene,false)
		ticks+=1
		if not scene.run.is_alive() or scene._terminal!=null:break
		var cues:Array=Present.arrivals(scene._waves)
		for cue:Dictionary in cues:
			if cue.lead>=0.30 and isolated_cue(scene,cues,cue) and not scene._waves._ambushes.has(cue.id):
				selected=cue
				break
		if not selected.is_empty():break
	release_controls(scene)
	if not scene.run.is_alive() or scene._terminal!=null:
		motion_coverage.append({"route":scene.sector_id,"status":"not_observed","reason":"left_live_combat_during_search","search_ticks":ticks})
		return
	var before_rows:int=motion_rows.size()
	await capture_motion(scene,selected,ticks)
	# A runtime-aborted or failed capture cannot claim observed pixels.
	if not check(motion_rows.size()==before_rows+1,"Actual native route capture completed"):return
	motion_coverage.append({"route":scene.sector_id,"status":"observed","arrival_observed":not selected.is_empty(),"search_ticks":ticks,"elapsed":scene.run.elapsed_time})

func verify()->void:
	if not check(Scope.cyclic_active(),"Expected exact cyclic exported current entry"):quit(2);return
	if not check(not logic_only and DisplayServer.get_name()!="headless","Expected graphical renderer for parallax witness"):quit(2);return
	var fixture:String=OS.get_environment("PERF_FIXTURE")
	if not check(FileAccess.get_sha256(fixture)==FIXTURE_SHA,"Pinned generated profile"):quit(2);return
	output_dir=OS.get_environment("RC7_PARALLAX_CAPTURE_DIR")
	if not check(not output_dir.is_empty() and DirAccess.make_dir_recursive_absolute(output_dir)==OK,"Native parallax evidence output directory"):quit(2);return
	root.size=Vector2i(720,960)
	live=root.get_node("LocalProfile");live_before=live.profile.duplicate(true)
	store=Store.new();store.save_path=Scope.campaign_path()
	for key in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(key,true)
	store.profile=store._read_valid(fixture)
	if not check(not store.profile.is_empty(),"Actual validated historical profile"):await finish();quit(2);return
	profile_before=store.profile.duplicate(true)
	save_existed=FileAccess.file_exists(store.save_path)
	save_sha=FileAccess.get_sha256(store.save_path) if save_existed else ""
	for route:String in MOTION_ROUTES:
		live.profile.settings=live_before.settings.duplicate(true)
		var scene:Sortie=await open_route(route)
		if scene==null:break
		set_style(scene,"standard")
		await observe_motion(scene)
		await leave(scene)
		if not failures.is_empty():break
	live.profile.settings=live_before.settings
	var unchanged:bool=store.profile==profile_before and live.profile==live_before and FileAccess.file_exists(store.save_path)==save_existed and (not save_existed or FileAccess.get_sha256(store.save_path)==save_sha) and FileAccess.get_sha256(fixture)==FIXTURE_SHA
	check(unchanged,"Fixture, save bytes and memory unchanged")
	check(sources.size()==6 and motion_coverage.size()==6,"All six actual physical routes accounted for")
	print("PARALLAX WITNESS "+JSON.stringify({"engine":Engine.get_version_info().string,"display":DisplayServer.get_name(),
		"renderer":RenderingServer.get_video_adapter_name(),"logic_only":logic_only,"sources":sources,
		"coverage":motion_coverage,"witnesses":motion_rows,"profile_unchanged":unchanged,"failures":failures,
		"production_mutation":false,"human_readability_qualified":false}))
	await finish()
	quit(int(not failures.is_empty()))
