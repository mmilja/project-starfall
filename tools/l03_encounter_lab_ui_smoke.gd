extends "l02_encounter_lab_smoke.gd"
const Menu:=preload("res://rc/test_lab_menu.gd")

func wait_frame_scene()->void:
	await process_frame;await process_frame

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	await wait_frame_scene()
	var boot:=root.get_node("PrivateCoreBoot")
	var live:=root.get_node("LocalProfile");var before:Dictionary=live.profile.duplicate(true)
	var lab:Node=boot.lab_store();var lab_before:Dictionary=lab.profile.duplicate(true)
	boot.open_test_lab();await wait_frame_scene()
	var menu:=current_scene as Menu
	if menu==null:check(false,"Actual Extras Test Lab menu");quit(1);return
	check(not menu.isolate.button_pressed and not menu.packet_controls.visible,"Ordinary full-sector remains default")
	menu.sector.select(1);menu.rank.value=10
	menu.isolate.button_pressed=true
	menu.seed_text.text="2";menu.load_packets.pressed.emit()
	check(menu.packet_controls.visible and not menu.boss.button_pressed and not menu.launch.disabled,"Actual isolated selection controls")
	var preview:Dictionary=menu.packet_preview
	var selection_count:=menu.packet.item_count
	menu.load_packets.pressed.emit()
	check(is_same(preview,menu.packet_preview) and menu.packet.item_count==selection_count,"Reloading identical preview does not compile or rebuild")
	var wave:StringName=preview.rows[0].wave
	var spec_from_preview:=ELab.choose_preview(preview,"Normal",Fit.COLONY,2,wave)
	check(not spec_from_preview.is_empty() and spec_from_preview.signature==preview.signature and spec_from_preview.row==preview.rows[0],"Exact visible row becomes nonbanking request")
	check(ELab.choose_preview(preview,"Normal",Fit.COLONY,3,wave).is_empty() and ELab.choose_preview(preview,"Normal",Fit.COLONY,2,&"missing").is_empty() and ELab.choose_preview(preview,"Normal","orbital_defense",2,wave).is_empty() and ELab.choose_preview(preview,"Expert",Fit.COLONY,2,wave).is_empty(),"Stale seed, mode, route and missing row rejected")
	for i in menu.packet.item_count:
		if menu.packet.get_item_metadata(i).wave==&"r19_approach_rail":menu.packet.select(i);break
	menu.packet.item_selected.emit(menu.packet.selected)
	check(menu.packet.get_selected_metadata().wave==&"r19_approach_rail","Actual source row selection")
	menu.launch.pressed.emit();await wait_frame_scene()
	var scene:=current_scene as Sortie
	if scene==null:check(false,"Actual selected encounter entry");quit(1);return
	scene.set_physics_process(false);scene._ship.set_physics_process(false)
	var spec:Dictionary=scene._lab_packet_spec.duplicate(true)
	check(spec.row.wave==&"r19_approach_rail" and spec.number==2 and ELab.matches(scene.private_strategy_manifest(),spec),"Menu launches exact selected encounter")
	var first:=fly_packet(scene,true,60)
	check(first.clear,"Actual menu-launched packet clears")
	scene._retry_button.pressed.emit();await wait_frame_scene()
	var repeat:=current_scene as Sortie
	if repeat==null:check(false,"Actual Repeat encounter entry");quit(1);return
	repeat.set_physics_process(false);repeat._ship.set_physics_process(false)
	check(repeat._lab_packet_spec==spec and repeat.run.primary_tier==10 and repeat._waves.budget.events().size()==1,"Repeat recreates exact seed, packet and rank")
	var second:=fly_packet(repeat,true,60)
	check(first==second,"Same seed and scripted input reproduces result")
	repeat.get_node("%DefeatReturnButton").pressed.emit();await wait_frame_scene()
	menu=current_scene as Menu
	if menu==null:check(false,"Actual back to Test Lab");quit(1);return
	check(menu.isolate.button_pressed and menu.seed_text.text=="2" and menu.packet.get_selected_metadata().wave==spec.row.wave and int(menu.rank.value)==10,"Return remembers isolated selection only in memory")
	# Actual loss: rank one, remain in an authored rail's indicated danger lane.
	menu.rank.value=1;menu.launch.pressed.emit();await wait_frame_scene()
	scene=current_scene as Sortie
	if scene==null:check(false,"Actual low rank encounter entry");quit(1);return
	scene.set_physics_process(false);scene._ship.set_physics_process(false)
	for tick in 2400:
		if not scene.run.is_alive() or scene._trial_finished:break
		var rail:=scene._waves.current_rail()
		if rail!=null:steer(scene,(rail.left+rail.right)/2.0,true)
		else:steer(scene,360.0,true)
		scene._physics_process(STEP)
	check(not scene.run.is_alive() and scene._trial_finished and not scene._waves.lab_packet_finished and scene._waves.budget.failed and not scene._victory_saved,"Actual lethal authored rail stops nonbanking encounter")
	check(scene.get_node("%ResultTitle").text=="Encounter lost" and scene._retry_button.text=="Repeat encounter" and not scene.get_node("%SaveRetry").visible,"Loss result offers fixed repeat only")
	check(lab.profile==lab_before and live.profile==before and not FileAccess.file_exists(lab.save_path),"Menu/repeat/loss never banks profile")
	print("L03 actual menu fixed_repeat=1 loss=1 profile_isolation=1 failures=%d"%failures)
	quit(int(failures>0))
