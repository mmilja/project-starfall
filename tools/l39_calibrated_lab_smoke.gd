extends "l02_encounter_lab_smoke.gd"
const Menu:=preload("res://rc/test_lab_menu.gd")

func frames()->void:
	await process_frame;await process_frame

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	await frames()
	var boot:=root.get_node("PrivateCoreBoot")
	var live:=root.get_node("LocalProfile");var before:Dictionary=live.profile.duplicate(true)
	var lab:Node=boot.lab_store();var lab_before:Dictionary=lab.profile.duplicate(true)
	boot.open_test_lab();await frames()
	var menu:=current_scene as Menu
	if menu==null:check(false,"Actual Test Lab menu");quit(1);return
	check(not menu.calibration.button_pressed and not menu.boss.disabled,"Baseline remains default")
	menu.calibration.button_pressed=true
	check(menu.boss.disabled and menu._pressure_revision()==17,"Uniform profile selects revision 17")
	menu.sector.select(0);menu.rank.value=3
	menu.launch.pressed.emit();await frames()
	var scene:=current_scene as Sortie
	if scene==null:check(false,"Full calibrated entry");quit(1);return
	scene.set_physics_process(false);scene._ship.set_physics_process(false)
	var source:=scene.private_strategy_manifest()
	check(scene.is_private_lab() and not source.is_empty() and source.get("base",{}).get("pressure_revision",0)==17 and scene._waves.budget!=null and scene._waves.wave_index==0 and scene.run.primary_tier==3 and scene._lab_packet_spec.is_empty(),"Actual complete calibrated source begins at sector entry")
	boot.open_test_lab();await frames()
	menu=current_scene as Menu
	if menu==null:check(false,"Return to lab");quit(1);return
	menu.calibration.button_pressed=true
	var i:=Lab.MENU_MODES.find(Lab.STRESS_MODE)
	menu.mode.select(i);menu.mode.item_selected.emit(i)
	menu.sector.select(1);menu.rank.value=6
	menu.isolate.button_pressed=true;menu.seed_text.text="240001";menu.load_packets.pressed.emit()
	check(not menu.launch.disabled and menu.packet_preview.get("pressure_revision",0)==17,"Calibrated isolated source menu")
	if menu.launch.disabled:quit(1);return
	menu.launch.pressed.emit();await frames()
	scene=current_scene as Sortie
	if scene==null:check(false,"Isolated calibrated entry");quit(1);return
	scene.set_physics_process(false);scene._ship.set_physics_process(false)
	var spec:Dictionary=scene._lab_packet_spec.duplicate(true)
	check(scene._lab_pressure_revision==17 and spec.get("pressure_revision",0)==17 and scene.private_strategy_manifest().get("base",{}).get("density_level",0)==2 and ELab.matches(scene.private_strategy_manifest(),spec) and scene.run.primary_tier==6,"Exact revision, density, seed and rank")
	var first:=fly_packet(scene,true,60)
	check(first.clear or not scene.run.is_alive(),"Real calibrated packet resolves or defeats")
	scene._retry_button.pressed.emit();await frames()
	var repeat:=current_scene as Sortie
	if repeat==null:check(false,"Calibrated repeat entry");quit(1);return
	repeat.set_physics_process(false);repeat._ship.set_physics_process(false)
	check(repeat._lab_packet_spec==spec and repeat._lab_pressure_revision==17 and ELab.matches(repeat.private_strategy_manifest(),spec),"Repeat preserves exact calibration")
	check(lab.profile==lab_before and live.profile==before and not FileAccess.file_exists(lab.save_path),"Calibrated playtest never banks")
	check(Lab.mount_current(lab,"Normal",Fit.ROUTE,3,Fit.current_draft(lab),true,17)==null,"Calibrated boss-only rejected")
	print("L39 calibrated menu full=1 isolated=1 repeat=1 no_bank=1 failures=%d"%failures)
	quit(int(failures>0))
