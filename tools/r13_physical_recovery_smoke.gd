extends "c29r_horizon_qualification_smoke.gd"
const Lab := preload("res://rc/test_lab.gd")
const Scope := preload("res://rc/private_scope.gd")
const Field := preload("res://combat/combat_field.gd")
const PickupRange := preload("res://combat/weapon_range.gd")

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	check(Scope.editor_requested(),"Private source scope")
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	var store:=Lab.fresh()
	if store==null:quit(1);return
	var before:Dictionary=store.profile.duplicate(true)
	var rows:=0
	var kills:=0
	var offers:=0
	var caught:=0
	var timed:=0
	var clears:=0
	var exits:=0
	var raw_kinds := {}
	var ground_kinds := {}
	for route in Session.CHAIN:
		for rank in [1,6,9]:
			var scene:=Lab.mount_current(store,"Normal",route,rank,Fit.current_draft(store)) as Sortie
			if scene==null:quit(1);return
			# Deterministic nonbanking diagnostic seeds, still genuine authored
			# director variants and independent loot draws.
			scene._normal_campaign._diagnostic_seed=Seed.derive("%032x"%(rows+1),Seed.NORMAL)
			root.add_child(scene)
			scene.set_physics_process(false);scene._ship.set_physics_process(false)
			check(scene._range.physical_drop_origins and scene._waves.strict_physical_rewards,"Actual current kill-only placement policy")
			var director:=scene._waves
			var known:={}
			var on_kill:=func(wave:int,id:StringName,at:Vector2):
				known["%s:%s"%[director._encounter.waves[wave].id,id]]=at
			var on_raw:=func(kind:int,at:Vector2):
				var proof: Dictionary = director.pickup_origin_context
				var key := "%s:%s" % [proof.get("wave_id",""),proof.get("source","")]
				check(proof.get("proof") == &"kill" and known.has(key) and known.get(key)==at,"Raw reward uses exact actual killed actor and wave")
				raw_kinds[kind] = int(raw_kinds.get(kind, 0)) + 1
				var grounded := scene._range._pickups.any(func(item):
					return item.kind == kind and item.birth_position == at and item.origin_id == proof.get("source") and item.adaptive_id.is_empty() and item.provenance == &"kill")
				var replaced := kind == Run.Pickup.WEAPON and scene._range.suppress_authored_weapon_pickups
				check(grounded != replaced,"Raw reward materializes once unless replaced by adaptive weapon policy")
				if grounded: ground_kinds[kind] = int(ground_kinds.get(kind, 0)) + 1
			director.authored_enemy_defeated.connect(on_kill)
			director.pickup_spawned.connect(on_raw)
			var recovery := scene._manifest_recovery
			var slots: Array = recovery._slots
			var slotmap:={}
			for row in slots:slotmap[row[0]]=row
			var evaluator := recovery._drop
			var fire:=scene.control_action(&"primary_fire")
			var seen:={}
			var last_trace:=0
			for tick in 11000:
				if not scene.run.is_alive() or scene._terminal!=null:break
				var target:=360.0
				for enemy in director.live_enemies:
					if director.can_damage(enemy) and enemy.visibility>=1.0:target=enemy.position.x;break
				for item in scene._range._pickups:
					if not item.adaptive_id.is_empty() and item.position.y>scene._ship.position.y-200.0 and item.position.y<scene._ship.position.y+26:
						target=item.position.x;break
				target=curve_safe_target(scene,target)
				steer(scene,target,false)
				Input.action_press(fire)
				scene._physics_process(STEP)
				for i in range(last_trace,recovery.trace.size()):
					var event:Dictionary=recovery.trace[i]
					if event.has("removed"):
						if event.removed==&"collected":caught+=1
						continue
					check(not seen.has(event.id) and slotmap.has(event.id),"One actual keyed opportunity")
					seen[event.id]=true
					check(event.placement_policy=="physical_origin_v2","Explicit private placement version")
					if event.sample>=0:
						check(event.sample==Drop.sample_uint32(scene.qualification_attempt().seed.loot,event.id),"Independent sample unchanged")
						check(event.chance==Drop.threshold(event.expected_rank_centi,event.effective_rank,scene.run.primary_tier_cap,event.dry_before,evaluator._base),"Actual coefficients and pity unchanged")
					var row:Array=slotmap[event.id]
					match event.proof:
						&"kill":
							var key:="%s:%s"%[event.source_wave_id,event.source_actor]
							check(event.source_actor==row[2] and event.source_wave_id==director._encounter.waves[row[1]].id,"Explicit actual actor separate from token")
							check(known.has(key) and event.position==known.get(key),"Exact actual kill position, both x and y")
							kills+=1
						&"timed":
							timed+=1
						&"clear":clears+=1
						&"exit":exits+=1
					if event.outcome==Drop.Outcome.OFFERED:
						offers+=1
						var actual=scene._range._pickups.filter(func(item):return item.adaptive_id==event.id)
						check(actual.size()==1 and actual[0].birth_position==event.position and actual[0].position==event.position and actual[0].provenance==event.proof and actual[0].origin_id==event.source_actor,"Physical offer born at exact event origin")
				last_trace=recovery.trace.size()
			for action in [fire,&"steer_left",&"steer_right"]:Input.action_release(action)
			check(director.validation_errors.is_empty() and (not director.budget.failed or not scene.run.is_alive()),"Actual route budget; only genuine defeat may end it early")
			rows+=1
			director.authored_enemy_defeated.disconnect(on_kill)
			director.pickup_spawned.disconnect(on_raw)
			scene.queue_free();await process_frame
	# Actual escape witness: allow the original Armada signal Rook to
	# complete its authored path (no artificial kill or grant).
	var escaping:=Lab.mount_current(store,"Normal",Fit.ARMADA,6,Fit.current_draft(store)) as Sortie
	escaping._normal_campaign._diagnostic_seed=Seed.derive("00000000000000000000000000000003",Seed.NORMAL)
	root.add_child(escaping);escaping.set_physics_process(false);escaping._ship.set_physics_process(false)
	var escaped:={}
	var on_exit:=func(wave:int,id:StringName,at:Vector2):
		if id == &"signal_rook": escaped["%d:%s"%[wave,id]]=at
	escaping._waves.authored_enemy_exited.connect(on_exit)
	for tick in 1800:
		if not escaping.run.is_alive() or not escaped.is_empty():break
		escaping._physics_process(STEP)
	var exit_row:=escaping._manifest_recovery.trace.filter(func(row):return row.get("proof")==&"exit" or row.get("id")==&"armada.picket.rook")
	check(exit_row.is_empty() and not escaped.is_empty(),"Actual unshot Armada Rook exit produces no pickup opportunity")
	exits+=exit_row.size()
	escaping._waves.authored_enemy_exited.disconnect(on_exit)
	escaping.queue_free();await process_frame
	# Explicit contact-isolated edge, last-wave, and fatal tests, using the
	# actual private runtime range (no invented achievement/bank).
	var edge:=Lab.mount_current(store,"Normal",Fit.ROUTE,3,Fit.current_draft(store)) as Sortie
	root.add_child(edge);edge.set_physics_process(false);edge._ship.set_physics_process(false)
	var r:=edge._range
	var spawn:=Vector2(-5,300)
	r.add_adaptive_offer(&"r13_edge",spawn,0,&"kill")
	check(r._pickups[0].position==spawn,"Exact off-field birth")
	r.expire_adaptive_offers(0,&"wave_clear")
	check(r.has_adaptive_offer(),"Last actor drop survives real wave boundary")
	r.advance_pickups(0.1,Field.CLASSIC,edge._ship.position,edge._ship.position)
	check(r._pickups[0].position.x>spawn.x and r._pickups[0].position.x<72 and r._pickups[0].position.y>spawn.y,"Continuous edge drift, not teleport")
	for i in range(50):r.advance_pickups(.1,Field.CLASSIC,Vector2(72,864),Vector2(72,864))
	check(not r.has_adaptive_offer() and edge.run.primary_tier==4,"Actual swept collection at reachable edge")
	r.add_adaptive_offer(&"r13_miss",Vector2(640,950),0,&"kill")
	r.advance_pickups(.1,Field.CLASSIC,Vector2(72,864),Vector2(72,864))
	check(not r.has_adaptive_offer() and edge.run.primary_tier==4,"Physical miss earns no tier")
	r.add_adaptive_offer(&"r13_fatal",Vector2(360,300),0,&"kill")
	edge.run.primary_tier=1;edge.run.advance(.1);edge.run.queue_core_contact(Run.ContactSource.BOLT,1,&"r13_fatal",&"Diagnostic")
	edge.run.settle_core_contacts()
	edge._manifest_recovery.settle(edge.run,r,edge._waves.wave_index,null)
	check(not edge.run.is_alive() and not r.has_adaptive_offer(),"Fatal invalidates outstanding adaptive offer")
	check(store.profile==before and live.profile==untouched and kills>0 and offers>0 and caught>0 and timed==0 and clears==0 and exits==0,"Real kills and collections only, with no bank")
	check(raw_kinds.get(Run.Pickup.WEAPON,0)>0 and raw_kinds.get(Run.Pickup.SHIELD,0)>0 and raw_kinds.get(Run.Pickup.MISSILE,0)>0,"Raw weapon/shield/secondary all exercise actual sources")
	check(ground_kinds.get(Run.Pickup.SHIELD,0)>0 and ground_kinds.get(Run.Pickup.MISSILE,0)>0,"Ordinary shield and secondary are physical objects")
	print("R47 raw physical kinds ",raw_kinds,"; materialized ",ground_kinds)
	print("R13 actual physical recovery placement rows=%d kills=%d offered=%d collected=%d timed=%d clears=%d exits=%d failures=%d"%[rows,kills,offers,caught,timed,clears,exits,failures])
	edge.queue_free();await process_frame;store.free();quit(int(failures>0))
