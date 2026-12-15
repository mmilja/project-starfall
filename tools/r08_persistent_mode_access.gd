extends "b02_bullet_hell_mode_smoke.gd"
const Scope:=preload("res://rc/private_scope.gd")

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	check(Scope.editor_requested(),"Explicit isolated private source verification")
	if not Scope.editor_requested():quit(1);return
	var live:=root.get_node("LocalProfile");var untouched:Dictionary=live.profile.duplicate(true)
	DirAccess.make_dir_recursive_absolute(Scope.campaign_path().get_base_dir())
	var store:=fresh(Scope.campaign_path())
	store.set_meta("starfall_hardened_pacing",true)
	var auth:=await normal_warden_chain(store)
	if auth==null:quit(1);return
	var witness:=auth.attest_live_completion(store)
	check(witness.get("qualification")==Session.HARDENED_RECORD_CLASS,"Actual full Normal witness")
	var original:Dictionary=store.profile.duplicate(true)
	current_scene.queue_free();await process_frame;store.free()
	var cold:=Store.new();cold.save_path=Scope.campaign_path();cold.set_meta("starfall_private_rc",true);cold.set_meta("starfall_hardened_pacing",true)
	check(cold.load_profile()==OK and cold.profile==original,"Actual Normal cold record")
	cold.set_meta("starfall_rc2_integrated",true)
	check(not Records.private_live_candidate_completed(cold) and Journey.from_saved_normal(cold,Fit.inspect(cold,Fit.ROUTE,Fit.current_draft(cold),true).fit)==null,"Historical v2 witness stays valid but cannot mint expanded RC2 Expert")
	cold.remove_meta("starfall_rc2_integrated")
	var invalid:=Store.new();invalid.save_path=Scope.campaign_path();invalid.set_meta("starfall_private_rc",true);invalid.profile=invalid.fresh_profile()
	var bad_fit:=Fit.inspect(invalid,Fit.ROUTE,Fit.current_draft(invalid),true)
	check(Journey.from_saved_normal(invalid,bad_fit.fit)==null,"Fresh profile does not mint saved Expert access")
	var bad_bullet:=Fit.inspect(invalid,Fit.ARMADA,Fit.current_draft(invalid),true)
	check(BJ.from_saved_normal(invalid,bad_bullet.fit)==null,"Fresh profile does not mint saved Bullet access")
	invalid.free()
	Route.open_normal_title(self,cold);await scene_changed
	current_scene.options.get_node("Campaign").pressed.emit();await process_frame
	var menu:=current_scene
	check(not menu.options.get_node("ExpertCampaign").disabled and not menu.options.get_node("BulletHellCampaign").disabled,"Both independently available from cold title")
	menu.options.get_node("BulletHellCampaign").pressed.emit();await process_frame
	var panel:=menu.get_node_or_null("BulletHellBriefing")
	if panel==null:check(false,"Saved Bullet briefing unavailable");quit(1);return
	panel.find_child("LaunchBulletHell",true,false).pressed.emit()
	await scene_changed
	var scene:=current_scene as Sortie
	await quiet(scene)
	var journey:=scene._expert_journey as BJ
	check(journey!=null and scene.run.primary_tier==9 and scene.run.primary_tier_cap==10,"Actual saved Bullet start")
	cold.save_path=BLOCKED
	var row:=guide_bullet(scene,false,9,"fast")
	check(row.complete and row.accepted and not journey.settled() and scene.get_node("%SaveRetry").visible,"Actual saved-authority Bullet frozen result")
	cold.save_path=Scope.campaign_path()
	scene.get_node("%SaveRetry").pressed.emit()
	check(journey.settled() and cold.profile.get(BR.KEY,{}).get("runs",[]).size()==1,"Actual saved-authority Bullet record bank")
	var rest:Dictionary=cold.profile.duplicate(true);rest.erase(BR.KEY)
	check(rest==original,"Bullet does not alter Normal or Expert")
	current_scene.queue_free();await process_frame;cold.free()
	cold=Store.new();cold.save_path=Scope.campaign_path();cold.set_meta("starfall_private_rc",true);cold.set_meta("starfall_hardened_pacing",true)
	check(cold.load_profile()==OK and cold.profile.get(BR.KEY,{}).get("runs",[]).size()==1,"Cold Bullet record")
	Route.open_normal_title(self,cold);await scene_changed
	current_scene.options.get_node("Campaign").pressed.emit();await process_frame
	menu=current_scene
	check(not menu.options.get_node("ExpertCampaign").disabled and not menu.options.get_node("BulletHellCampaign").disabled,"Both remain available after Bullet and cold restart")
	menu.options.get_node("ExpertCampaign").pressed.emit();await process_frame
	panel=menu.get_node_or_null("ExpertJourneyBriefing")
	if panel==null:check(false,"Saved Expert briefing unavailable");quit(1);return
	panel.find_child("LaunchExpertStage",true,false).pressed.emit();await scene_changed
	scene=current_scene as Sortie;await quiet(scene)
	check(scene._expert_journey!=null and scene.run.primary_tier==8 and scene.run.primary_tier_cap==15 and scene._expert_foundation.origin().kind=="campaign","Actual saved-auth Expert campaign entry")
	check(live.profile==untouched and not Records.publicly_eligible(cold.profile),"No ordinary/public mutation")
	print("R08 actual Normal cold independent Bullet bank and Expert entry failures=",failures)
	current_scene.queue_free();await process_frame;cold.free();quit(int(failures>0))
