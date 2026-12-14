extends "b02_bullet_hell_mode_smoke.gd"
func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile");var untouched:Dictionary=live.profile.duplicate(true)
	var store:=fresh("user://c16-probe/ah-paced-auth.save")
	store.set_meta("starfall_hardened_pacing",true)
	var auth:=await normal_warden_chain(store)
	if auth==null:check(false,"Actual hardened route chain failed");quit(1);return
	var witness:=auth.attest_live_completion(store)
	check(not witness.is_empty() and witness.qualification==Session.HARDENED_RECORD_CLASS and witness.ordered_receipts.size()==6,"Actual hardened full campaign witness")
	var cold:=Store.new();cold.save_path=store.save_path
	check(cold.load_profile()==OK and cold.profile==store.profile,"Actual hardened cold save");cold.free()
	var stock:=Fit.inspect(store,Fit.ARMADA,Fit.current_draft(store),true)
	check(BJ.start(store,auth,stock.fit)!=null and Journey.campaign(store,auth,Fit.inspect(store,Fit.ROUTE,Fit.current_draft(store),true).fit)!=null,"Actual paced Normal witness admits both separate modes")
	check(live.profile==untouched and not Records.publicly_eligible(store.profile),"No public mutation")
	print("Hardening actual paced Normal campaign stages=6 failures=",failures)
	current_scene.queue_free();await process_frame;store.free();quit(int(failures>0))
