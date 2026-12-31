extends "rc7_lab_recovery_caption_smoke.gd"
## Real current source and physical recovery; no bank, synthetic reward, or
## forced damage. Compare authored identity to current display policy only.
const PickupArt:=preload("res://combat/pickup_presentation.gd")
const Gear:=preload("res://profile/module_catalog.gd")
const ID:=&"quick_charge_cell"
const AUTHORED:="Quick Charge Cell"
const CURRENT:="Rig B · Supply Cell"
var native_count:=0
func witness_caption(scene:Sortie,anchor:Vector2,kind:String)->void:
	var path:=OS.get_environment("RC7_UI_CAPTURE_DIR")
	if path.is_empty() or DisplayServer.get_name()=="headless":return
	scene.queue_redraw()
	await process_frame;await process_frame
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	var pos:=scene.get_global_transform_with_canvas()*anchor
	check(image!=null and not image.is_empty() and Rect2(Vector2.ZERO,root.get_visible_rect().size).has_point(pos),"Actual on-screen rig "+kind)
	if image!=null and not image.is_empty():
		check(image.save_png(path.path_join("rig-recovery-"+kind+".png"))==OK,"Actual native rig "+kind+" capture")
		native_count+=1

func verify()->void:
	if not Scope.cyclic_active():printerr("Expected current RC7 export");quit(2);return
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	var lab:=Lab.fresh()
	lab.set_meta("starfall_rc3_lab_strategy",true)
	var profile:Dictionary=lab.profile.duplicate(true)
	var scene:=Lab.mount_current(lab,"Normal",Fit.HIVE,8,Fit.current_draft(lab)) as Sortie
	check(scene!=null,"Actual current full-sector Hive Lab with disposable unrestricted fitting catalog")
	if scene==null:quit(1);return
	scene._normal_campaign._diagnostic_seed=Seed.derive("%032x"%6,Seed.NORMAL)
	root.add_child(scene);await quiet(scene)
	var authority:String=scene.qualification_attempt().receipt
	var fire:=scene.control_action(&"primary_fire")
	var carrier_found:=false
	var killed:={}
	var on_kill:=func(_wave:int,id:StringName,at:Vector2):killed[id]=at
	scene._waves.authored_enemy_defeated.connect(on_kill)
	var capsule=null
	for tick in 24000:
		if not scene.run.is_alive():break
		var target:=360.0
		for enemy in scene._waves.live_enemies:
			var recovery:=scene._waves.sector_recovery(enemy.spawn.id)
			if not carrier_found and recovery.get("id")==ID and enemy.visibility>=1.0 and enemy.position.y>40 and enemy.position.x>100 and enemy.position.x<620:
				carrier_found=true
				check(recovery.label==AUTHORED and Gear.rig_upgrade_label(String(ID))==CURRENT,"Actual carrier keeps authored label and canonical current identity")
				# Same renderer widths, unscaled world font sizes.
				var rendered_name:String=PickupArt.recovery_caption(ID,recovery.label,true)
				check(rendered_name==CURRENT,"Actual marked carrier current displayed caption")
				check(ThemeDB.fallback_font.get_string_size(rendered_name,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x<=200,"Current carrier label fits existing center bounds")
				print("RIG RECOVERY carrier authored=",recovery.label," displayed=",rendered_name," at=",enemy.position)
				await witness_caption(scene,enemy.position, "carrier")
			if scene._waves.can_damage(enemy) and enemy.visibility>=1.0:
				target=enemy.position.x
				if enemy.required:break
		steer(scene,safe_target(scene,target),false)
		Input.action_press(fire)
		scene._physics_process(STEP)
		for item in scene._range._capsules:
			if item.id==ID:capsule=item;break
		if capsule!=null:break
	for action in [fire,&"steer_left",&"steer_right"]:Input.action_release(action)
	scene._waves.authored_enemy_defeated.disconnect(on_kill)
	check(carrier_found and capsule!=null,"Actual marked Hive carrier and falling capsule reached")
	if capsule==null:quit(1);return
	check(capsule.display_name==AUTHORED and capsule.proof==&"kill" and killed.values().has(capsule.birth_position),"Actual physical capsule preserves authored label, kill proof and source position")
	var caption:String=PickupArt.recovery_caption(ID,capsule.display_name,true)
	check(caption==CURRENT,"Actual falling capsule current display caption")
	check(PickupArt.recovery_caption(ID,AUTHORED,false)==AUTHORED and PickupArt.recovery_caption(&"flux_regulator","Flux Regulator",true)=="Rig A · Flux Regulator" and PickupArt.recovery_caption(&"threadbeam","Threadbeam",true)=="Threadbeam","Exact legacy and ordinary gear captions preserved; second rig label standardized")
	check(ThemeDB.fallback_font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x<=160,"Current capsule label fits existing center bounds")
	print("RIG RECOVERY capsule authored=",capsule.display_name," displayed=",caption," at=",capsule.position)
	await witness_caption(scene,capsule.position,"capsule")
	var lane:=clampf(capsule.position.x,72,648)
	var names:Array=[]
	scene._range.equipment_collected.connect(func(id:StringName,label:String):if id==ID:names.append(label))
	for _i in 420:
		var ship_at:=Vector2(lane,864)
		scene._range.advance_pickups(STEP,scene.field_rect,ship_at,ship_at)
		if scene.run.pending_unlocks.has(ID):break
	check(scene.run.pending_unlocks.has(ID) and names==[AUTHORED],"Actual collection retains authored signal and pending identity")
	check(scene.qualification_attempt().receipt==authority and lab.profile==profile and not FileAccess.file_exists(lab.save_path) and live.profile==untouched,"Source authority and disposable profile unchanged")
	capsule=null
	await close_scene(scene);lab.free()
	print("RC7 RIG RECOVERY CAPTION native=",native_count," failures=",failures)
	quit(int(failures>0))
