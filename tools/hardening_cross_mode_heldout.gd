extends "b01_bullet_pressure_smoke.gd"
func heldout_roots()->Dictionary:
	var roots:={}
	for i in range(8192,8448):
		var id:="%032x"%i
		var m:=XArmada.compile("%016x"%Seed.derive(id,Seed.EXPERT).enemy)
		var matched:bool=m.ok and ((m.choice=="left_first" and m.base.choice=="original") or (m.choice=="right_first" and m.base.choice=="mirror"))
		if matched and not roots.has(m.choice):roots[m.choice]=id
		if roots.has("left_first") and roots.has("right_first") and id not in roots.values():
			var pressure:=BP.compile("%016x"%Seed.derive(id,Seed.BULLET).enemy,2)
			if matched and pressure.ok and pressure.base.choice=="original":roots["bullet_original"]=id
		if roots.size()==3:break
	check(roots.size()==3,"Fresh held-out independent shapes")
	return roots

func mount_normal_fit(store:Node,fit:Dictionary,root_id:String)->Sortie:
	var session:=Session.from_title(store,Fit.ARMADA,false,false,true,root_id,false,{},true)
	if session==null:check(false,"Isolated fixed-root hardened Normal admission");return null
	var scene:=Fit.scene_for(fit).instantiate() as Sortie
	scene.sector_id=Fit.ARMADA;scene.encounter=ArmadaLibrary.Source
	check(scene.configure_core_campaign_sortie(store,"",{},session,fit),"Actual isolated Normal fit")
	for audio in scene.find_children("*","AudioStreamPlayer",true,false):audio.stream=null
	root.add_child(scene);await quiet(scene)
	check(ArmadaLibrary.verify(scene.armada_qualification_manifest()) and scene.run.primary_tier==9 and scene.run.primary_tier_cap==10 and scene.run.passive_shields==0,"Actual Normal source and entry")
	return scene

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile");var untouched:Dictionary=live.profile.duplicate(true)
	var roots:=heldout_roots()
	var prior_roots:=stage_roots();var colony_roots:=foundry_roots();var crimson_shapes:=crimson_roots();var hive_shapes:=expert_hive_roots();var horizon_shapes:=expert_horizon_roots()
	var store:=fresh("user://c16-probe/ah07-auth.save");store.set_meta("starfall_hardened_pacing",true)
	var auth:=await normal_warden_chain(store)
	if auth==null:quit(1);return
	var normal_scene:=current_scene as Sortie
	normal_scene.set_physics_process(false);normal_scene._ship.set_physics_process(false)
	if normal_scene._core_bindings!=null:normal_scene._core_bindings.release();normal_scene._core_bindings=null
	var witness:=auth.attest_live_completion(store)
	check(witness.qualification==Session.HARDENED_RECORD_CLASS,"Actual hardened Normal witness")
	var prior:=Fit.inspect(store,Fit.ROUTE,Fit.current_draft(store),true)
	var colony:=Fit.inspect(store,Fit.COLONY,Fit.current_draft(store),true)
	var crimson:=Fit.inspect(store,Fit.CRIMSON,Fit.current_draft(store),true)
	var hive:=Fit.inspect(store,Fit.HIVE,Fit.current_draft(store),true)
	var horizon:=Fit.inspect(store,Fit.HORIZON,Fit.current_draft(store),true)
	var rows:Array[Dictionary]=[]
	for side in ["left_first","right_first","bullet_original"]:
		for mouse in [false,true]:
			for module in ["pulse_cannon","warden_plasma_cannon"]:
				var draft:=Fit.current_draft(store);draft.gear.primary=module
				if module=="warden_plasma_cannon":
					draft.gear.utility="engine_accelerator";draft.secondary_path="A";draft.utility_path="A"
				var chosen:=Fit.inspect(store,Fit.ARMADA,draft,true)
				check(chosen.ok,"Actually acquired role available")
				var id:String=roots[side]
				var normal_store:=armada_store("user://c16-probe/ah07-normal-%d.save"%rows.size())
				var loan:Dictionary=normal_store.profile.duplicate(true)
				loan.owned_modules=store.profile.owned_modules.duplicate()
				check(normal_store.save_profile(loan)==OK,"Only previously earned gear loan, no copied record authority")
				var f:=Fit.inspect(normal_store,Fit.ARMADA,draft,true)
				check(f.ok and f.fit.gear==chosen.fit.gear,"Same explicit selected fit")
				var normal:=await mount_normal_fit(normal_store,f.fit,id)
				if normal==null:quit(1);return
				var normal_seed:Dictionary=normal.normal_campaign_attempt().seed
				var n:=fly_armada(normal,mouse,9,"signal","interrupt","natural")
				check(n.complete and n.banked and n.resolved_q==93,"Actual held-out Normal clear")
				normal.queue_free();await process_frame;normal_store.free()
				var expert:=await mount_admiral(store,auth,prior.fit,colony.fit,crimson.fit,hive.fit,horizon.fit,chosen.fit,prior_roots.left_first,colony_roots.left_first,crimson_shapes.left_first,hive_shapes.left_first,horizon_shapes.left_first,id,mouse)
				if expert==null:quit(1);return
				var expert_seed:Dictionary=expert.expert_foundation_attempt().seed
				var e:=guide_admiral(expert,mouse,14,"cross")
				check(e.complete and e.accepted and not e.banked and e.resolved_q==180,"Actual held-out Expert local result")
				expert.queue_free();await process_frame
				var b:=await pair(store,auth,chosen.fit,id,mouse,9,"fast")
				if b.is_empty():quit(1);return
				check(b.base.complete and b.candidate.complete and b.safe_technical and b.pressure_increased,"Actual held-out raised pressure")
				var bullet_seed:=Seed.derive(id,Seed.BULLET)
				check(normal_seed.root==expert_seed.root and expert_seed.root==bullet_seed.root and normal_seed.enemy!=expert_seed.enemy and expert_seed.enemy!=bullet_seed.enemy and normal_seed.enemy!=bullet_seed.enemy and normal_seed.loot!=expert_seed.loot and expert_seed.loot!=bullet_seed.loot and normal_seed.loot!=bullet_seed.loot,"Same raw root, distinct mode streams")
				check(auth.attest_live_completion(store)==witness and not Records.publicly_eligible(store.profile),"Actual witness unchanged, still private")
				rows.append({"root":id,"mouse":mouse,"module":module,"normal_contacts":n.contacts,"expert_contacts":e.contacts,"bullet_control_contacts":b.base.contacts,"bullet_candidate_contacts":b.candidate.contacts,"normal_q":n.resolved_q,"expert_q":e.resolved_q,"bullet_q":b.candidate.actual_q,"delta":b.delta,"strict":b.matched_qualified,"pressure_increased":b.pressure_increased})
	check(rows.size()==12 and live.profile==untouched,"All twelve held-out cross-mode sets")
	normal_scene.queue_free();await process_frame;store.free()
	print("AH07 held-out cross-mode ",JSON.stringify(rows))
	print("AH07 cross-mode sets=",rows.size()," failures=",failures)
	quit(int(failures>0))
