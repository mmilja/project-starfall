extends "rc7_l42_four_modes_smoke.gd"
## Targeted actual campaign entry / real sector clear / Continue / Back / Launch.
## Uses existing full-stage policy and source checks, not fabricated result state.
func verify()->void:
	root.size=Vector2i(720,960)
	if not Scope.cyclic_active():printerr("Expected isolated candidate");quit(2);return
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	var live:=root.get_node("LocalProfile");var live_before:Dictionary=live.profile.duplicate(true)
	var fixture:=OS.get_environment("PERF_FIXTURE");var fixture_hash:=FileAccess.get_sha256(fixture)
	var mode:=OS.get_environment("PERF_MODE")
	if mode not in ["expert","bullet_campaign"]:quit(2);return
	var store:=Store.new();store.save_path=Scope.campaign_path()
	for key in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(key,true)
	store.profile=store._read_valid(fixture)
	if store.profile.is_empty():quit(1);return
	var menu:=await title_for(store)
	var tab:Button=menu.campaign_tabs_control().get_node("CampaignTab"+mode.to_pascal_case())
	tab.pressed.emit();await process_frame;await process_frame
	var action:Button=menu.options.get_node("ExpertCampaign" if mode=="expert" else "BulletHellCampaign")
	check(action.is_visible_in_tree() and not action.disabled,"Actual enabled campaign start")
	action.pressed.emit();await process_frame;await process_frame
	var panel_name:="ExpertJourneyBriefing" if mode=="expert" else "FullBulletBriefing"
	var launch_name:="LaunchExpertStage" if mode=="expert" else "LaunchFullBulletStage"
	var overlay:=menu.get_node_or_null(panel_name)
	check(overlay!=null and not menu.panel.visible,"Actual menu-origin underlay hidden")
	if failures>0 or overlay==null:quit(1);return
	overlay.find_child(launch_name,true,false).pressed.emit();await scene_changed
	var scene:=current_scene as Sortie;await quiet(scene)
	check(not is_instance_valid(menu) and not is_instance_valid(overlay) and scene.sector_id=="orbital_defense" and scene._expert_journey!=null,"Actual Launch removes old menu/overlay without leaking")
	var row:=await actual(scene,false)
	check(row.clear and scene.expert_diagnostic_completed(),"Actual real first sector clear")
	if failures>0:printerr("Actual clear unavailable");await close_scene(scene);store.free();quit(1);return
	var next:Button=scene.get_node("%NextSector")
	check(next.visible and not next.disabled,"Actual Continue offered")
	if failures>0:quit(1);return
	var prior_nodes:Array=[]
	for child in scene.get_children():
		if child is CanvasItem or child is CanvasLayer:prior_nodes.append({"node":child,"visible":child.visible})
	next.pressed.emit();await process_frame;await process_frame
	overlay=scene.get_node_or_null(panel_name)
	check(overlay!=null and prior_nodes.all(func(r):return is_instance_valid(r.node) and r.node.visible==r.visible),"Post-clear continuation keeps all prior canvas-root visibility")
	if failures>0 or overlay==null:quit(1);return
	var back:Button=overlay.find_child("Back",true,false);back.pressed.emit();await process_frame;await process_frame
	check(not is_instance_valid(overlay) and next.visible and next.has_focus() and prior_nodes.all(func(r):return is_instance_valid(r.node) and r.node.visible==r.visible),"Actual Continue Back restores original visibility and focus")
	next.pressed.emit();await process_frame;await process_frame
	overlay=scene.get_node_or_null(panel_name)
	check(overlay!=null and prior_nodes.all(func(r):return is_instance_valid(r.node) and r.node.visible==r.visible),"Reopen real continuation retains scene visibility")
	if failures>0 or overlay==null:quit(1);return
	overlay.find_child(launch_name,true,false).pressed.emit();await scene_changed
	var subsequent:=current_scene as Sortie;await quiet(subsequent)
	check(not is_instance_valid(scene) and not is_instance_valid(overlay) and subsequent.sector_id=="dead_colony","Actual Continue Launch removes old scene and admits next route")
	check(live.profile==live_before and FileAccess.get_sha256(fixture)==fixture_hash,"Only isolated generated campaign changed, fixture/live profile untouched")
	print("UNDERLAY CONTINUATION mode=%s clear=%s seconds=%s failures=%d"%[mode,row.clear,row.seconds,failures])
	await close_scene(subsequent);store.free();quit(int(failures>0))
