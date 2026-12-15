extends "hardening_pacing_campaign_smoke.gd"
const Offer:=preload("private_playtest_mode_offer.gd")
func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile");var untouched:Dictionary=live.profile.duplicate(true)
	var store:=fresh("user://c16-probe/ah09-auth.save")
	store.set_meta("starfall_hardened_pacing",true)
	check(not Offer.attach(null,store),"No premature offers")
	var auth:=await normal_warden_chain(store)
	if auth==null:quit(1);return
	var scene:=current_scene as Sortie
	check(auth.attest_live_completion(store).qualification==Session.HARDENED_RECORD_CLASS,"Actual hardened Normal witness")
	check(Offer.attach(scene,store) and Offer.attach(scene,store),"Exactly existing separate mode offers after actual full Normal")
	var parent:=scene.get_node("%RetryButton").get_parent()
	check(parent.find_children("StartExpertBriefing","Button",true,false).size()==1 and parent.find_children("StartBulletHellBriefing","Button",true,false).size()==1 and live.profile==untouched,"No duplicated mode buttons or public mutation")
	print("AH09 private manual entry actual Normal witness and two mode offers failures=",failures)
	scene.queue_free();await process_frame;store.free();quit(int(failures>0))
