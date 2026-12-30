extends SceneTree
## Opt-in actual combat presentation witness. The frozen A/B/A render
## comparison toggles only the single real presentation event (or shield
## impact timestamp) temporarily; collision, source, reward and time never move.
const Store := preload("res://profile/local_profile.gd")
const Scope := preload("res://rc/private_scope.gd")
const Route := preload("res://profile/campaign_route_contract.gd")
const Sortie := preload("res://combat/sortie.gd")
const Present := preload("res://combat/enemy_presentation.gd")
const Bank := preload("res://rc/rc7_cyclic_seed_bank.gd")
const Feedback := preload("res://combat/combat_feedback_visual.gd")
const FIXTURE_SHA := "183aeaf6c3b7c8edd3bbfd0b718fa1324ca622dfab71092e4c4d51277fc5a25b"
const STEP := 1.0/60.0
const STYLES := ["standard","contrast","reduced","low"]
var live:Node
var store:Node
var live_before:Dictionary
var profile_before:Dictionary
var save_existed:=false
var save_sha:=""
var failures:Array[String]=[]
var pixel_cases:Array[Dictionary]=[]
var ambush_cases:Array[Dictionary]=[]
var sources:Array[Dictionary]=[]
var receipts:Array[Dictionary]=[]
var output_dir:=""
var logic_only:=false
var ambush_baseline:=false
var ambush_predecessor:=false

func _initialize()->void:
	logic_only="--logic-only" in OS.get_cmdline_user_args()
	ambush_baseline="--ambush-baseline" in OS.get_cmdline_user_args()
	ambush_predecessor="--ambush-predecessor" in OS.get_cmdline_user_args()
	call_deferred("verify")

func check(ok:bool, detail:String)->bool:
	if not ok:
		failures.append(detail)
		printerr("VFX FAIL ",detail)
	return ok

func frames(n:int)->void:
	for i in n:await process_frame

func press(parent:Node,name:String)->bool:
	var b:=parent.find_child(name,true,false) as Button
	if not check(b!=null and b.is_visible_in_tree() and not b.disabled,"Actual visible enabled action "+name):return false
	b.grab_focus();b.pressed.emit()
	return true

func open_route(route:String)->Sortie:
	Route.open_normal_title(self,store)
	await scene_changed;await frames(3)
	var menu:=current_scene
	if not press(menu.options,"Campaign"):return null
	await frames(3)
	var name:="StartNormalRouteQualification" if route=="orbital_defense" else "Replay"+route.to_pascal_case()
	if not press(menu.options,name):return null
	await scene_changed;await frames(3)
	if not press(current_scene.options,"LaunchLiveRoute"):return null
	await scene_changed
	var scene:=current_scene as Sortie
	if not check(scene!=null and scene.sector_id==route and scene._range.physical_drop_origins and scene.run.is_alive(),"Actual admitted physical campaign route "+route):return null
	scene.set_physics_process(false);scene._ship.set_physics_process(false)
	var manifest:Dictionary=scene.private_strategy_manifest()
	var attempt:Dictionary=scene.qualification_attempt()
	if not check(not manifest.is_empty() and not attempt.is_empty() and scene.encounter==manifest.encounter and scene._waves.budget._receipts==manifest.receipts,"Actual route source and immutable receipts"):return null
	if Scope.cyclic_active() and not check(Bank.rows().any(func(row):return row.root==attempt.seed.root and row.source_signature==manifest.source_signature and row.total_q==manifest.total_q),"Exact certified cyclic bank root"):return null
	sources.append({"route":route,"root":attempt.seed.root,"source":manifest.source_signature,"total_q":manifest.total_q,"entry_tier":scene.run.primary_tier})
	for player in scene.find_children("*","AudioStreamPlayer",true,false):player.stop()
	await frames(3);OS.delay_msec(75);await frames(2)
	for player in scene.find_children("*","AudioStreamPlayer",true,false):player.stream=null
	return scene

func set_style(scene:Sortie,style:String)->void:
	var set:Dictionary=live.profile.settings
	set["High contrast"]=style=="contrast"
	set["Reduced flash"]=style=="reduced"
	set["Gameplay Effects"]="Low" if style=="low" else "Standard"
	set["Reduced shake"]=true
	set["Background Motion"]=false
	scene._show_damage_feedback()
	scene.queue_redraw()

func rendered(scene:Sortie)->Image:
	scene.queue_redraw()
	await frames(3)
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func roi(scene:Sortie,image:Image,point:Vector2,radius:float)->Rect2i:
	# Current Classic viewport is aspect-fit. Convert the actual world
	# anchor through its canvas transform, then into texture pixels.
	var scale:=Vector2(image.get_size())/root.get_visible_rect().size
	var center:Vector2=(scene.get_global_transform_with_canvas()*point)*scale
	var edge:=Vector2.ONE*radius*maxf(scale.x,scale.y)
	return Rect2i(Vector2i((center-edge).floor()),Vector2i((edge*2).ceil())).intersection(Rect2i(Vector2i.ZERO,image.get_size()))

func region_hash(image:Image,rect:Rect2i)->String:
	var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256)
	h.update(image.get_region(rect).get_data());return h.finish().hex_encode()

func count_changed(a:Image,b:Image,rect:Rect2i)->int:
	var count:=0
	for y in range(rect.position.y,rect.end.y):
		for x in range(rect.position.x,rect.end.x):
			if a.get_pixel(x,y)!=b.get_pixel(x,y):count+=1
	return count

func save_png(image:Image,name:String)->void:
	check(image.save_png(output_dir.path_join(name+".png"))==OK,"Actual native capture "+name)

func snapshot(scene:Sortie)->Dictionary:
	# Include live authority facts, not transient effect state.
	var actors:Array=[]
	for actor in scene._waves.live_enemies:
		actors.append([actor.serial,actor.spawn.id,actor.health,actor.position,actor.visibility])
	var pickups:Array=[]
	for item in scene._range._pickups:pickups.append([item.kind,item.position,item.origin_id,item.provenance])
	var capsules:Array=[]
	for item in scene._range._capsules:capsules.append([item.id,item.position,item.proof])
	return {"time":scene.run.elapsed_time,"values":scene.run.pickup_values(),"pending":scene.run.pending_unlocks.duplicate(true),"actors":actors,"pickups":pickups,"capsules":capsules,"debit":scene._waves.budget.resolved_q,"receipts_sha256":JSON.stringify(scene._waves.budget._receipts).sha256_text(),"signature":scene.private_strategy_manifest().source_signature}

func compare_event(scene:Sortie,event:Dictionary,label:String)->void:
	var index:=scene._range._visual_events.find(event)
	if not check(index>=0 and Feedback.event_visible(event,scene.run.elapsed_time),"Real unexpired presentation event "+label):return
	var before:=snapshot(scene)
	var effect_before:Array=scene._range._visual_events.duplicate(true)
	var was_processing:bool=scene._fittings.is_processing()
	scene._fittings.set_process(false)
	for style in STYLES:
		set_style(scene,style)
		if logic_only:continue
		var a:=await rendered(scene)
		if not check(a!=null and not a.is_empty(),"Native image "+label):break
		scene._range._visual_events.remove_at(index)
		var b:=await rendered(scene)
		scene._range._visual_events.insert(index,event)
		var restored:=await rendered(scene)
		var region:=roi(scene,a,event.at,30.0)
		if not check(region.has_area() and b!=null and not b.is_empty() and restored!=null and not restored.is_empty(),"Actual region "+label):break
		var changed:=count_changed(a,b,region)
		var same:=region_hash(a,region)==region_hash(restored,region)
		check(changed>0 and same,"Visible, locally stable real "+label+" in "+style)
		pixel_cases.append({"kind":label,"style":style,"changed_pixels":changed,"restored":same,"region":str(region)})
		save_png(a,label+"-"+style)
		save_png(b,label+"-"+style+"-without-event")
	set_style(scene,"standard")
	scene._fittings.set_process(was_processing)
	check(snapshot(scene)==before and scene._range._visual_events==effect_before,"A/B restores all real gameplay and presentation state")

func compare_shield(scene:Sortie,actor)->void:
	if not check(scene._waves.field_shield_active(actor) and not scene._waves.can_damage(actor) and actor.visibility>=1.0 and scene.run.elapsed_time-actor.field_shield_hit_at<.18,"Actual visible blocked impact"):return
	var before:=snapshot(scene)
	var stamp:float=actor.field_shield_hit_at
	var was_processing:bool=scene._fittings.is_processing()
	scene._fittings.set_process(false)
	for style in STYLES:
		set_style(scene,style)
		if logic_only:continue
		var a:=await rendered(scene)
		if not check(a!=null and not a.is_empty(),"Actual shield image"):break
		actor.field_shield_hit_at=-INF
		var b:=await rendered(scene)
		actor.field_shield_hit_at=stamp
		var restored:=await rendered(scene)
		var edge:float=maxf(actor.radius,actor.definition.sprite_size*.5)+10.0
		var rect:=roi(scene,a,actor.position,edge)
		if not check(rect.has_area() and b!=null and not b.is_empty() and restored!=null and not restored.is_empty(),"Actual shield region"):break
		var changed:=count_changed(a,b,rect)
		var same:=region_hash(a,rect)==region_hash(restored,rect)
		var should_change:bool=style in ["standard","contrast"]
		check(same and ((changed>0)==should_change),"Real glints present only in Standard and High Contrast: "+style)
		pixel_cases.append({"kind":"shield","style":style,"changed_pixels":changed,"restored":same,"region":str(rect)})
		save_png(a,"shield-"+style)
		save_png(b,"shield-"+style+"-without-glints")
	set_style(scene,"standard")
	scene._fittings.set_process(was_processing)
	check(snapshot(scene)==before and is_equal_approx(actor.field_shield_hit_at,stamp),"A/B restores exact gameplay and impact stamp")

func release_controls(scene:Sortie)->void:
	for action in [scene.control_action(&"primary_fire"),&"steer_left",&"steer_right"]:Input.action_release(action)

func pilot_step(scene:Sortie,shield_focus:bool)->void:
	var ship:=scene._ship
	var waves:=scene._waves
	var target:=360.0
	var cost:=INF
	for actor in waves.live_enemies:
		if actor.visibility<1.0 or actor.position.y<0.0 or actor.position.y>=ship.position.y:continue
		var shielded:=shield_focus and waves.field_shield_active(actor)
		if not shielded and not waves.can_damage(actor):continue
		var travel:=maxf(0.0,ship.position.y-actor.position.y)/800.0
		var age:=scene.run.elapsed_time-actor.started_at+travel
		if actor.ambush!=null:age-=actor.ambush.reveal_start
		var future:Vector2=waves.cyclic_position_at(actor,scene.run.elapsed_time+travel) if actor.cyclic else actor.route.position_at(age)
		var score:=absf(ship.position.x-future.x)-(1000.0 if shielded else (500.0 if actor.required else 0.0))
		if score<cost:cost=score;target=future.x
	for item in scene._range._pickups:
		if not shield_focus and item.position.y>ship.position.y-180.0 and item.position.y<ship.position.y+26.0:
			target=item.position.x;break
	var rail:=waves.current_rail()
	if rail!=null:target=rail.escape_x
	# Avoid near-future hostile bolts without teleporting the actual ship.
	var threats:Array=[]
	for bolt in scene._bolts:
		if bolt.velocity.y<=1.0:continue
		var eta:float=(ship.position.y-bolt.position.y)/bolt.velocity.y
		if eta>=-.07 and eta<=.65:threats.append([bolt.position.x+bolt.velocity.x*maxf(eta,0.0),maxf(eta,0.0),bolt.radius+26.0])
	if not threats.is_empty():
		var best:=INF
		var choices:Array=[clampf(target,72.0,648.0),ship.position.x]
		for i in 13:choices.append(72.0+48.0*i)
		var selected:=target
		for x:float in choices:
			var score:=absf(x-target)
			for threat in threats:
				if absf(move_toward(ship.position.x,x,ship._speed*float(threat[1]))-float(threat[0]))<float(threat[2]):score+=1000.0
			if score<best:best=score;selected=x
		target=selected
	Input.action_release(&"steer_left");Input.action_release(&"steer_right")
	if absf(target-ship.position.x)>4.6:Input.action_press(&"steer_right" if target>ship.position.x else &"steer_left")
	Input.action_press(scene.control_action(&"primary_fire"))
	ship._physics_process(STEP)
	scene._physics_process(STEP)
	scene._fittings._process(STEP)

func observe_route(scene:Sortie,shield_focus:bool)->void:
	var deaths:Array[Dictionary]=[]
	var accepted:Array[Dictionary]=[]
	var on_death:=func(wave:int,id:StringName,at:Vector2):deaths.append({"wave":wave,"source":id,"position":at,"time":scene.run.elapsed_time})
	var on_pickup:=func(kind:int,before:Dictionary,after:Dictionary):
		if before!=after:accepted.append({"kind":kind,"before":before,"after":after,"time":scene.run.elapsed_time})
	scene._waves.authored_enemy_defeated.connect(on_death)
	scene.run.pickup_applied.connect(on_pickup)
	var kill_done:=false
	var pickup_done:=false
	var shield_done:=false
	var arrival_done:=false
	for _tick in 18000: # witness search only, not a sector timeout
		if not scene.run.is_alive() or scene._terminal!=null:break
		var old_pickups:Array[Vector2]=[]
		for item in scene._range._pickups:old_pickups.append(item.position)
		deaths.clear();accepted.clear()
		pilot_step(scene,shield_focus)
		if not scene.run.is_alive():break
		if not shield_focus and not arrival_done:
			var cues:=Present.arrivals(scene._waves)
			if not cues.is_empty():
				var cue:Dictionary=cues[0]
				receipts.append({"kind":"arrival","source":cue.id,"origin":str(cue.origin),"direction":str(cue.direction),"lead":cue.lead})
				for style in ["standard","contrast","low"]:
					set_style(scene,style)
					if not logic_only:
						var view:=await rendered(scene)
						if check(view!=null and not view.is_empty(),"Actual arrival cue screenshot"):save_png(view,"arrival-"+style)
				set_style(scene,"standard")
				arrival_done=true
		for event in scene._range._visual_events:
			if not is_equal_approx(float(event.time),scene.run.elapsed_time):continue
			if not shield_focus and not event.recovery and not kill_done and deaths.any(func(d):return d.position==event.at and d.time==event.time):
				receipts.append({"kind":"death","actual":deaths.duplicate(true),"at":str(event.at)})
				await compare_event(scene,event,"death")
				kill_done=true
			elif not shield_focus and event.recovery and not pickup_done and not accepted.is_empty() and event.at in old_pickups:
				receipts.append({"kind":"pickup","actual":accepted.duplicate(true),"at":str(event.at)})
				await compare_event(scene,event,"pickup")
				pickup_done=true
		if shield_focus and not shield_done:
			for actor in scene._waves.live_enemies:
				if actor.visibility>=1.0 and scene.field_rect.grow(-48.0).has_point(actor.position) and scene._waves.field_shield_active(actor) and scene.run.elapsed_time-actor.field_shield_hit_at<.18:
					receipts.append({"kind":"shield","source":actor.spawn.id,"serial":actor.serial,"at":str(actor.position),"timestamp":actor.field_shield_hit_at,"health":actor.health})
					await compare_shield(scene,actor)
					shield_done=true
					break
		if (shield_focus and shield_done) or (not shield_focus and kill_done and pickup_done and arrival_done):break
	release_controls(scene)
	scene._waves.authored_enemy_defeated.disconnect(on_death)
	scene.run.pickup_applied.disconnect(on_pickup)
	check(shield_done if shield_focus else (kill_done and pickup_done and arrival_done),"Actual live witness found on "+scene.sector_id)

# C04: use the actual Final Armada replay, never a fabricated or mutated
# actor. The previously oversized fog used RGB 432448 at full concealment.
# It must be gone while the exact existing amber edge warning stays visible.
func ink_count(image:Image,rect:Rect2i,ink:Color,tolerance:float)->int:
	var count:=0
	var target:=Vector3(ink.r,ink.g,ink.b)
	for y in range(rect.position.y,rect.end.y):
		for x in range(rect.position.x,rect.end.x):
			var color:=image.get_pixel(x,y)
			if Vector3(color.r,color.g,color.b).distance_to(target)<tolerance:count+=1
	return count

func observe_ambush(scene:Sortie)->void:
	var seen:=false
	for _tick in 1800: # only a deterministic witness search, not a sector cap
		if not scene.run.is_alive() or scene._terminal!=null:break
		pilot_step(scene,false)
		for actor in scene._waves.live_enemies:
			if actor.ambush==null or actor.visibility!=0.0:continue
			var radius:float=maxf(actor.radius,actor.definition.sprite_size)+8.0
			if not scene.field_rect.grow(radius).has_point(actor.position):continue
			var before:=snapshot(scene)
			var left:bool=actor.ambush.side==AmbushEvent.Side.LEFT
			var age:float=scene.run.elapsed_time-actor.started_at
			var marker_center:=Vector2(scene.field_rect.position.x+21.0 if left else scene.field_rect.end.x-21.0,actor.position.y)
			check(scene.private_core_ui() and not scene._waves.can_damage(actor) and age<actor.ambush.reveal_start and age<actor.ambush.first_attack,"Real hidden, unhittable, pre-reveal/pre-attack authored ambush")
			receipts.append({"kind":"ambush","source":actor.spawn.id,"serial":actor.serial,"side":"left" if left else "right","at":str(actor.position),"marker_center":str(marker_center),"age":age,"visibility":actor.visibility,"reveal_start":actor.ambush.reveal_start,"reveal_end":actor.ambush.reveal_end,"first_attack":actor.ambush.first_attack,"receipt_hash":before.receipts_sha256})
			var was_processing:bool=scene._fittings.is_processing()
			scene._fittings.set_process(false)
			for style in STYLES:
				set_style(scene,style)
				if logic_only:continue
				var view:=await rendered(scene)
				if not check(view!=null and not view.is_empty(),"Actual ambush image"):break
				var former_fog:=roi(scene,view,actor.position,radius)
				var marker:=roi(scene,view,marker_center,24.0)
				var fog_pixels:=ink_count(view,former_fog,Color("432448"),.02)
				var marker_pixels:=ink_count(view,marker,Color("ffcf81"),.12)
				# Historical removal witness expects old fog; current predecessor
				# regression mode (and current candidate) require it absent.
				check(former_fog.has_area() and marker.has_area() and (fog_pixels>0 if ambush_baseline else fog_pixels==0) and marker_pixels>0,"Expected former solid fog state and exact amber warning in "+style)
				ambush_cases.append({"style":style,"former_fog_pixels":fog_pixels,"marker_pixels":marker_pixels,"former_fog_region":str(former_fog),"marker_region":str(marker),"marker_sha256":region_hash(view,marker) if marker.has_area() else ""})
				save_png(view,"ambush-"+style)
			set_style(scene,"standard")
			scene._fittings.set_process(was_processing)
			check(snapshot(scene)==before and actor.visibility==0.0,"Frozen ambush screenshots preserve actual actor, time, source and receipts")
			seen=true
			break
		if seen:break
	release_controls(scene)
	check(seen,"Actual concealed Final Armada entrant found")

func leave(scene:Sortie)->void:
	var prior:=current_scene
	check(scene.leave_normal_campaign(),"Actual nonbanking return from sortie")
	await scene_changed;await frames(4)
	check(current_scene!=prior and not is_instance_valid(scene),"Actual sortie removed on return")

func finish()->void:
	if is_instance_valid(live) and not live_before.is_empty():live.profile.settings=live_before.settings
	if is_instance_valid(current_scene):current_scene.queue_free();await frames(6)
	OS.delay_msec(350);await frames(4)
	if is_instance_valid(store):store.free()

func verify()->void:
	if not check(not (ambush_baseline and ambush_predecessor),"Choose either historic fog-removal baseline or current predecessor parity"):quit(2);return
	if not check(Scope.cyclic_active() or (logic_only and Scope.editor_requested()),"Expected exact cyclic exported entry; only logic diagnostic permits editor"):quit(2);return
	if not check(logic_only or DisplayServer.get_name()!="headless","Expected graphical renderer for pixel witness"):quit(2);return
	var fixture:=OS.get_environment("PERF_FIXTURE")
	if not check(FileAccess.get_sha256(fixture)==FIXTURE_SHA,"Pinned generated profile"):quit(2);return
	output_dir=OS.get_environment("RC7_VFX_CAPTURE_DIR")
	if not logic_only and not check(not output_dir.is_empty() and DirAccess.make_dir_recursive_absolute(output_dir)==OK,"Native evidence output directory"):quit(2);return
	root.size=Vector2i(720,960)
	live=root.get_node("LocalProfile");live_before=live.profile.duplicate(true)
	store=Store.new();store.save_path=Scope.campaign_path()
	for key in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(key,true)
	store.profile=store._read_valid(fixture)
	if not check(not store.profile.is_empty(),"Actual validated historical profile"):await finish();quit(2);return
	profile_before=store.profile.duplicate(true)
	save_existed=FileAccess.file_exists(store.save_path)
	save_sha=FileAccess.get_sha256(store.save_path) if save_existed else ""
	for route in (["final_armada"] if (ambush_baseline or ambush_predecessor) else ["orbital_defense","the_hive","final_armada"]):
		var scene:=await open_route(route)
		if scene==null:break
		set_style(scene,"standard")
		if route=="final_armada":await observe_ambush(scene)
		else:await observe_route(scene,route=="the_hive")
		await leave(scene)
		if not failures.is_empty():break
	live.profile.settings=live_before.settings
	var unchanged:bool=store.profile==profile_before and live.profile==live_before and FileAccess.file_exists(store.save_path)==save_existed and (not save_existed or FileAccess.get_sha256(store.save_path)==save_sha) and FileAccess.get_sha256(fixture)==FIXTURE_SHA
	check(unchanged,"Fixture, save bytes and memory unchanged")
	check((sources.size()==1 and receipts.size()==1 and (logic_only or ambush_cases.size()==4)) if (ambush_baseline or ambush_predecessor) else (sources.size()==3 and receipts.size()>=5 and (logic_only or (pixel_cases.size()==12 and ambush_cases.size()==4))),"Exact actual routes and all requested graphical evidence cases")
	print("VFX WITNESS "+JSON.stringify({"engine":Engine.get_version_info().string,"display":DisplayServer.get_name(),"logic_only":logic_only,"ambush_baseline":ambush_baseline,"ambush_predecessor":ambush_predecessor,"sources":sources,"receipts":receipts,"pixels":pixel_cases,"ambush_pixels":ambush_cases,"profile_unchanged":unchanged,"failures":failures}))
	await finish()
	quit(int(not failures.is_empty()))
