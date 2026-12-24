extends "l02_encounter_lab_smoke.gd"
const Menu:=preload("res://rc/test_lab_menu.gd")

func launch_probe(lab:Node,mode:StringName)->Dictionary:
	var spec:=ELab.choose(String(mode),Fit.COLONY,19211,&"r19_gantry_dive")
	if spec.is_empty():return {}
	var scene:=Lab.mount_encounter_spec(lab,10,Fit.current_draft(lab),spec) as Sortie
	if scene==null:return {}
	prep(scene);await process_frame
	var bolts:Array=[]
	var capture:=func(b):
		if b.threat_source!=null and b.threat_source.kind==0:
			bolts.append({"id":String(b.threat_source.authored_id),"time":b.threat_source.committed_at,"anchor":b.threat_source.launch_anchor,"speed":b.velocity.length(),"shieldable":b.shieldable,"serial":b.serial})
	scene.hostile_bolt_committed.connect(capture)
	# Keep the real sources alive in both flights for the same observation
	# interval. This is a source contract, not the balance pilot.
	var result:=fly_packet(scene,true,360)
	scene.hostile_bolt_committed.disconnect(capture)
	check(scene._waves.validation_errors.is_empty() and not scene._victory_saved,"Valid nonbanking stress route")
	await close_scene(scene)
	return {"spec":spec,"bolts":bolts,"result":result}

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	await process_frame
	await process_frame
	var boot:=root.get_node("PrivateCoreBoot");var lab:Node=boot.lab_store()
	var live:=root.get_node("LocalProfile");var before:Dictionary=live.profile.duplicate(true);var lab_before:Dictionary=lab.profile.duplicate(true)
	boot.open_test_lab();await process_frame;await process_frame
	var menu:=current_scene as Menu
	if menu==null:quit(1);return
	var i:=Lab.MENU_MODES.find(Lab.STRESS_MODE)
	check(i>=0 and menu.mode.get_item_metadata(i)==Lab.STRESS_MODE,"Stress mode visible in actual menu")
	menu.mode.select(i);menu.mode.item_selected.emit(i)
	check(menu.boss.disabled and not menu.boss.button_pressed and menu.rank.max_value==20,"Stress scope excludes boss-only")
	menu.sector.select(1);menu.sector.item_selected.emit(1)
	menu.isolate.button_pressed=true;menu.seed_text.text="19211";menu.load_packets.pressed.emit()
	check(not menu.launch.disabled and not menu.packet_preview.is_empty(),"Stress mode uses exact live packet selection")
	var base:Dictionary=await launch_probe(lab,&"Bullet Hell")
	var stress:Dictionary=await launch_probe(lab,StringName(Lab.STRESS_MODE))
	if base.is_empty() or stress.is_empty():check(false,"Source probe admission");quit(1);return
	check(base.spec.seed==stress.spec.seed and base.spec.signature==stress.spec.signature and base.spec.row==stress.spec.row,"Matched receipt and seed")
	var companions:=0
	var originals:=0
	for j in range(1,stress.bolts.size()):
		var bolt:Dictionary=stress.bolts[j];var previous:Dictionary=stress.bolts[j-1]
		if bolt.id==previous.id and bolt.time==previous.time and bolt.anchor==previous.anchor and bolt.shieldable and previous.shieldable and is_equal_approx(bolt.speed,previous.speed*.65):
			check(bolt.serial==previous.serial+1,"Separate real collision object")
			companions+=1
		else:originals+=1
	check(companions>0,"Actual source-owned ordinary shot companionship observed")
	check(stress.bolts.size()>base.bolts.size(),"More actual hostile bolts than matched Bullet Hell")
	check(Lab.mount_current(lab,Lab.STRESS_MODE,Fit.COLONY,10,Fit.current_draft(lab),true)==null,"No stress boss only")
	check(lab.profile==lab_before and live.profile==before and not FileAccess.file_exists(lab.save_path),"No stress banking")
	print("L12 actual stress companions=%d base_bolts=%d stress_bolts=%d failures=%d"%[companions,base.bolts.size(),stress.bolts.size(),failures]);quit(int(failures>0))
