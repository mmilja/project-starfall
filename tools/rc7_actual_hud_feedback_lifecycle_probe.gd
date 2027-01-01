extends "rc7_campaign_tabs_smoke.gd"
## Real current four-mode entry, physical controlled pickup/contact boundary
## and native pause/return. Tests actual status and priority feedback only,
## not a natural drop schedule or a balance sample.
const State:=preload("res://combat/run_state.gd")
const MODE_IDS:=["normal","expert","bullet_campaign","expert_bullet_campaign"]
const OPENER_IDS:=["StartNormalRouteQualification","ExpertCampaign","BulletHellCampaign","ExpertBulletHellCampaign"]
var cases:=0
var transitions:=0
func frames()->void:
	await process_frame;await process_frame;await process_frame;await process_frame
func action(button:Button,controller:bool)->void:
	if controller:await joy_activate(button)
	else:await keyboard_activate(button)
	await frames()
func quiet(scene:Node)->void:
	scene.set_physics_process(false);scene._ship.set_physics_process(false)
	var players:=scene.find_children("*","AudioStreamPlayer",true,false)+scene.find_children("*","AudioStreamPlayer2D",true,false)
	for p in players:p.stop()
	await frames();OS.delay_msec(75);await frames()
	for p in players:p.stream=null
func step(scene:Node,count:=1)->void:
	for i in count:scene._physics_process(1.0/60.0)
	await frames()
func pickup(scene:Node,kind:int)->void:
	scene._range._add_pickup(kind,scene._ship.position)
	await step(scene)
func contact(scene:Node)->void:
	scene._launch_terminal_bolt(scene._ship.position,Vector2.DOWN)
	await step(scene)
func status(scene:Node,tag:String)->void:
	var strip:Control=scene._core_status
	var run:State=scene.run
	var live:=root.get_node("LocalProfile")
	var scale:int=live.profile.settings["UI scale"]
	var actual:Array=[run.primary_tier,run.primary_tier_cap,run.missile_charges,run.missile_capacity,run.passive_shields,run.passive_shield_cap]
	var text_value:="Weapon tier %d of %d; secondary charges %d of %d; shields %d of %d."%actual
	check(strip.visible and strip._current_layout and strip.accessibility_name=="Flight status" and strip.accessibility_description==text_value and Array(strip._visual_state.slice(0,6))==actual and strip.ui_scale==scale/100.0 and strip.high_contrast==live.profile.settings["High contrast"],"Actual status icon facts, accessible description and scale agree with run "+tag)
	var readout:Control=scene.get_node("Overlay/Hud/Readout")
	var bounds:=root.get_visible_rect()
	var opener:Control=scene.get_node("Navigation").opener
	var visible:Array[Control]=[]
	for child in readout.get_children():
		if child is Control and child.is_visible_in_tree() and child.get_global_rect().size.y>0.0:visible.append(child)
	var distinct:=true
	for i in visible.size():
		if not bounds.grow(1.0).encloses(visible[i].get_global_rect()) or (opener.visible and opener.get_global_rect().intersects(visible[i].get_global_rect())):distinct=false
		for j in range(i+1,visible.size()):
			if visible[i].get_global_rect().intersects(visible[j].get_global_rect()):distinct=false
	check(distinct and bounds.grow(1.0).encloses(strip.get_global_rect()) and not strip.get_global_rect().intersects(opener.get_global_rect()),"Actual visible status and feedback rows separate from each other and Pause "+tag)
	var facts:=0
	for name in ["ContactFact","PickupFact","ClearFact"]:
		facts+=int(scene.get_node("%"+name).visible)
	check(facts<=1,"At most one live feedback fact shown "+tag)
	transitions+=1
func inspect(index:int,scale:int,controller:bool)->void:
	var title:=await title_for()
	await action(title.campaign_tabs_control().get_node("CampaignTab"+MODE_IDS[index].to_pascal_case()),controller)
	await action(title.options.get_node(OPENER_IDS[index]),controller)
	var shell:Node=current_scene if index==0 else title.get_node_or_null("ExpertJourneyBriefing" if index==1 else "FullBulletBriefing")
	check(is_instance_valid(shell),"Actual mode Hangar entered")
	if not is_instance_valid(shell):return
	var launch:=shell.find_child("LaunchLiveRoute" if index==0 else ("LaunchExpertStage" if index==1 else "LaunchFullBulletStage"),true,false) as Button
	var career:Dictionary=store.profile.duplicate(true)
	var live:=root.get_node("LocalProfile")
	var profile:Dictionary=live.profile.duplicate(true);var bytes:=FileAccess.get_file_as_bytes(live.save_path)
	await action(launch,controller)
	var scene:=current_scene
	var tag:="%d/%s"%[scale,MODE_IDS[index]]
	check(scene!=null and scene.has_method("_show_results") and scene.sector_id=="orbital_defense","Actual live Orbital sortie entry "+tag)
	if scene==null or not scene.has_method("_show_results"):return
	await quiet(scene)
	var run:State=scene.run
	var rank:int=run.primary_tier;var ammo:int=run.missile_charges
	var contact_fact:=scene.get_node("%ContactFact") as Label
	var pickup_fact:=scene.get_node("%PickupFact") as Label
	check(run.is_alive() and rank<run.primary_tier_cap and run.passive_shields==0 and ammo>0,"Actual admitted starting resources "+tag)
	await status(scene,tag+"/entry")
	# The current admitted source suppresses unauthored ordinary weapon
	# drops; this is intentional. Check that authority instead of inventing
	# an adaptive recovery. Exercise score feedback with an allowed pickup.
	await pickup(scene,State.Pickup.WEAPON)
	check(run.primary_tier==rank and not pickup_fact.visible,"Current authored-weapon suppression stays authoritative "+tag)
	var score_before:int=run.score
	await pickup(scene,State.Pickup.SCORE)
	check(run.score>score_before and pickup_fact.visible and pickup_fact.text=="+%d score"%(run.score-score_before),"Actual physical score pickup names exact gain "+tag)
	await status(scene,tag+"/score")
	await key(KEY_X);await frames()
	check(run.missile_charges==ammo-1,"Actual native secondary input spends exactly one charge "+tag)
	await status(scene,tag+"/spent")
	await pickup(scene,State.Pickup.MISSILE)
	check(run.missile_charges==ammo and pickup_fact.visible and pickup_fact.text=="Secondary +1","Actual physical ammo pickup restores charge and names it "+tag)
	await status(scene,tag+"/ammo")
	await pickup(scene,State.Pickup.SHIELD)
	check(run.passive_shields==1 and pickup_fact.visible and pickup_fact.text=="Shield +1 · 1 / %d"%run.passive_shield_cap,"Actual physical shield pickup lights resource and names it "+tag)
	await status(scene,tag+"/shield")
	await contact(scene)
	check(run.passive_shields==0 and run.primary_tier==rank and contact_fact.visible and not pickup_fact.visible and "Shield spent" in contact_fact.text,"Actual shield absorption has priority and preserves rank "+tag)
	await status(scene,tag+"/absorbed")
	# A later real pickup must retain its own visibility lifetime even while
	# the previous contact has priority. No time, resource or authority override.
	await step(scene,20)
	score_before=run.score
	await pickup(scene,State.Pickup.SCORE)
	var queued_score:=" +%d score"%(run.score-score_before)
	queued_score=queued_score.strip_edges()
	check(run.score>score_before and contact_fact.visible and not pickup_fact.visible and pickup_fact.text==queued_score,"Actual later score pickup stored under accepted contact priority "+tag)
	await status(scene,tag+"/priority")
	await step(scene,35)
	check(not contact_fact.visible and pickup_fact.visible and pickup_fact.text==queued_score,"Actual queued pickup feedback appears after contact expires "+tag)
	await status(scene,tag+"/pickup-revealed")
	await step(scene,50)
	check(not contact_fact.visible and not pickup_fact.visible,"Actual feedback naturally expires "+tag)
	await contact(scene)
	check(run.primary_tier==rank-1 and contact_fact.visible and "Tier %d → %d"%[rank,rank-1] in contact_fact.text,"Actual unshielded contact explains exact lost tier "+tag)
	await status(scene,tag+"/rank-loss")
	check(store.profile==career and live.profile==profile and FileAccess.get_file_as_bytes(live.save_path)==bytes,"Controlled contacts and pickups do not change campaign/profile "+tag)
	await key(KEY_ESCAPE);await frames()
	var nav:=scene.get_node("Navigation")
	var back:Button
	for child in nav.options.get_children():
		if child is Button and child.text=="Back to Campaign":back=child;break
	var witness:WeakRef=weakref(scene)
	await action(back,not controller)
	var returned:=current_scene
	check(not paused and witness.get_ref()==null and returned.options.get_node(OPENER_IDS[index]).has_focus() and store.profile==career,"Actual exit restores original mode without banking "+tag)
	print("ACTUAL HUD FEEDBACK ",tag," transitions=",transitions," rank=",rank," ammo=",ammo)
	await quiet_title(returned);cases+=1
func quiet_title(scene:Node)->void:
	var players:=scene.find_children("*","AudioStreamPlayer",true,false)
	for p in players:p.stop()
	await frames();OS.delay_msec(75);await frames()
	for p in players:p.stream=null
	players.clear();scene.queue_free();await frames()
func verify()->void:
	if not Scope.cyclic_active():quit(2);return
	store=Store.new();store.save_path=Scope.campaign_path()
	for k in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(k,true)
	var history:Dictionary=store._read_valid(OS.get_environment("PERF_FIXTURE"))
	if history.is_empty():quit(2);return
	store.profile=history.duplicate(true)
	var live:=root.get_node("LocalProfile")
	var original:Dictionary=live.profile.settings.duplicate(true)
	var scales:=[100,125,150,175];var sizes:=[Vector2i(540,720),Vector2i(1280,720),Vector2i(1024,768),Vector2i(1920,1080)]
	for i in scales.size():
		root.size=sizes[i];await frames()
		var fixture:=original.duplicate(true);fixture["UI scale"]=scales[i];fixture["High contrast"]=i%2==1
		check(root.get_node("Access").save(fixture),"Isolated UI scale and contrast fixture saved")
		for index in [i,(i+2)%4]:await inspect(index,scales[i],index==i)
	check(root.get_node("Access").save(original),"Restore isolated original settings")
	check(cases==8 and transitions==72 and store.profile==history,"Complete matrix; permanent history preserved")
	store.free();await frames()
	print("ACTUAL HUD FEEDBACK LIFECYCLE cases=",cases," transitions=",transitions," checks=",checks," failures=",failures)
	quit(int(failures!=0))
