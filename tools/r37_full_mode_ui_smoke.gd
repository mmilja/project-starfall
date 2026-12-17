extends "r32_integrated_candidate_smoke.gd"
const FullJ:=preload("res://profile/full_bullet_journey.gd")
const FR:=preload("res://profile/full_bullet_records.gd")
const Density:=preload("res://combat/pressure/bullet_campaign_library.gd")

func title_for(store:Node)->Node:
	Route.open_normal_title(self,store);await scene_changed
	var title:=current_scene
	if not title.options.has_node("StartNormalRouteQualification"):
		title.options.get_node("Campaign").pressed.emit();await process_frame
	return title

func check_shared_hangar(panel:Node, context:String)->void:
	var display:=panel.find_child("FitPreview",true,false)
	var source:=panel.find_child("FitSource",true,false)
	check(display!=null and source is OptionButton and display.find_child("ActualFittings",true,false)!=null,"Shared fitted UI on actual "+context)

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	var store:=Store.new();store.save_path=Scope.campaign_path();set_integrated(store);store.profile=store.fresh_profile()
	var menu:=await title_for(store)
	for name in ["ExpertCampaign","BulletHellCampaign","ExpertBulletHellCampaign"]:
		check(menu.options.has_node(name) and menu.options.get_node(name).disabled,"Fresh visible locked mode "+name)
	await close_scene(menu)
	check(store.load_profile()==OK and FR.valid(store.profile[FR.KEY],store.profile,store),"Actual previous R36 cold verified records")
	var before:Dictionary=store.profile.duplicate(true)
	# Check intermediate entitlement state without fabricating a parent:
	# keep genuine Normal proof and remove unrelated completed Expert/Bullet
	# records from this disposable UI fixture, never write it to disk.
	store.profile.erase(ER.KEY);store.profile.erase(FR.KEY)
	menu=await title_for(store)
	check(not menu.options.get_node("ExpertCampaign").disabled and not menu.options.get_node("BulletHellCampaign").disabled and menu.options.get_node("ExpertBulletHellCampaign").disabled,"Normal alone admits Expert and full Bullet, not Expert Bullet")
	await close_scene(menu);store.profile=before.duplicate(true)
	var count:=0
	for mode in FR.MODES:
		var button:String="ExpertBulletHellCampaign" if mode==FR.MODES[1] else "BulletHellCampaign"
		menu=await title_for(store)
		check(not menu.options.get_node(button).disabled,"Genuine cold mode available "+mode)
		menu.options.get_node(button).pressed.emit();await process_frame
		var panel:=menu.get_node_or_null("FullBulletBriefing")
		if panel==null:check(false,"Mode briefing missing");quit(1);return
		check_shared_hangar(panel,mode+" title entry")
		panel.find_child("LaunchFullBulletStage",true,false).pressed.emit();await scene_changed
		var scene:=current_scene as Sortie;await quiet(scene)
		var dense:Dictionary=scene.full_bullet_manifest()
		check(scene._expert_journey is FullJ and scene.sector_id==Fit.ROUTE and not dense.is_empty() and dense.mode==mode and Density.verify(dense) and scene.run.primary_tier==(8 if mode==FR.MODES[1] else 3),"Actual mode starts Orbital with correct rank/cap")
		if dense.is_empty():quit(1);return
		var proof:String=scene.qualification_attempt().receipt;scene.retry();await quiet(scene)
		check(proof!=scene.qualification_attempt().receipt and scene.full_bullet_manifest().mode==mode,"UI launch fresh retry maintains mode")
		check(scene.leave_normal_campaign(),"Return to campaign");await scene_changed
		menu=current_scene
		check(menu.options.get_node(button).has_focus(),"Return focus "+mode)
		var replay_name:String=mode.to_pascal_case()+"ReplayFinalArmada"
		check(menu.options.has_node(replay_name),"Cold complete full mode replay visible")
		menu.options.get_node(replay_name).pressed.emit();await process_frame
		panel=menu.get_node_or_null("FullBulletBriefing")
		if panel==null:check(false,"Mode replay briefing missing");quit(1);return
		check_shared_hangar(panel,mode+" standalone replay")
		panel.find_child("LaunchFullBulletStage",true,false).pressed.emit();await scene_changed
		scene=current_scene as Sortie;await quiet(scene)
		check(scene.sector_id==Fit.ARMADA and scene._expert_journey.origin().kind=="standalone" and scene.full_bullet_manifest().mode==mode,"Actual unlocked standalone different route")
		check(scene.leave_normal_campaign(),"Replay returns");await scene_changed
		await close_scene(current_scene);count+=1
	check(store.profile==before,"Menu, retry and opened replays never bank")
	print("R37 actual four mode menu starts=%d replay=%d failures=%d"%[count,count,failures])
	store.free();await process_frame;await process_frame;quit(int(failures>0))
