extends "r16_core_balance_baseline.gd"
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")

func verify()->void:
	root.size=Vector2i(720,960)
	check(Scope.editor_requested(),"Private source scope")
	var live:=root.get_node("LocalProfile");var untouched:Dictionary=live.profile.duplicate(true)
	var lab:=Lab.fresh()
	if lab==null:quit(1);return
	var initial:Dictionary=lab.profile.duplicate(true)
	var rows:=0
	var variants:={}
	var masks:={}
	for seed in ["0000000000000001","0000000000000002"]:
		for v in Dynamic.VARIANTS:
			var candidate:=Dynamic.compile(Fit.ROUTE,seed,"r17_probe:"+v)
			check(candidate.ok and Dynamic.verify(candidate),"Exact compiled named variant "+v)
			if not candidate.ok:continue
			check(candidate.base.total_q==365 and candidate.total_q>365 and candidate.gates.size()==2 and candidate.receipts.size()==candidate.base.receipts.size()+3,"Actual paid packet delta and revised gate prices")
			var catalog:=Dynamic.Catalog.new(candidate.encounter,Dynamic.Field.CLASSIC)
			var enemy:EnemyDefinition=catalog.enemies[StringName("r17_patrol_lead_rook_"+v)]
			var route:FlightRoute=catalog.routes[&"r17_patrol_lead_path"]
			variants[v]=[enemy.health,enemy.radius,enemy.sprite_size,route.travel_seconds,candidate.total_q]
			for key in candidate.added:masks[str(candidate.added[key].right)]=true
			var tampered:=candidate.duplicate();tampered.total_q+=1;tampered.make_read_only()
			check(not Dynamic.verify(tampered),"Reject fabricated debit")
			var actual:WaveDefinition=candidate.encounter.waves[candidate.old_to_new[1]-1]
			var actor:SpawnEvent=actual.spawns[0]
			actor.jammed_intent=true
			check(not Dynamic.verify(candidate) and not Dynamic.legality(actual,catalog).ok,"Reject hidden actor/source signature")
			actor.jammed_intent=false
			route.points[0]=Vector2(9000,-5)
			check(not Dynamic.verify(candidate),"Reject modified path")
			rows+=1
	check(masks.size()==2 and variants.base.slice(0,4)==[6,25.0,67.0,6.0],"Actual original Rook source")
	check(variants.light_shape[0]==variants.base[0] and variants.light_shape[1]<variants.base[1] and variants.light_shape[3]==variants.base[3],"Shape-only comparison")
	check(variants.light_health[0]<variants.base[0] and variants.light_health.slice(1,4)==variants.base.slice(1,4),"Health-only comparison")
	check(variants.fast_path.slice(0,3)==variants.base.slice(0,3) and variants.fast_path[3]<variants.base[3],"Speed-only comparison")
	check(variants.heavy_shape[0]==variants.base[0] and variants.heavy_shape[1]>variants.base[1] and variants.heavy_shape[3]==variants.base[3],"Heavy shape-only")
	check(variants.heavy_health[0]>variants.base[0] and variants.heavy_health.slice(1,4)==variants.base.slice(1,4),"Heavy HP-only")
	check(variants.slow_path.slice(0,3)==variants.base.slice(0,3) and variants.slow_path[3]>variants.base[3],"Slow speed-only")
	check(not Dynamic.compile(Fit.ROUTE,"0000000000000001","r17_probe:infinite").ok,"Reject unknown route profile")
	check(not Dynamic._pool("patrol_pair",["light","heavy"]).ok,"Unequal debit pool cannot move fixed gates")
	var selected:={}
	var thresholds:={}
	for i in range(1,9):
		var c:=Dynamic.compile(Fit.ROUTE,"%016x"%i,"r17_seeded")
		check(c.ok and Dynamic.verify(c),"Exact seeded equal-debit recipe")
		if not c.ok:continue
		if thresholds.is_empty():thresholds=c.gates
		check(c.gates==thresholds and c.total_q==464,"Fixed gate thresholds across random source variants")
		for key in c.added:selected[c.added[key].variant]=true
	check(selected.size()>=2,"Seed changes actual named actor variant, not just mirror")
	var actual_rows:=0
	for rank in [1,8]:
		for mouse in [false,true]:
			var recipe:="r17_probe:"+("light" if rank==1 else "heavy")
			var scene:=Lab.mount(lab,"Normal",Fit.ROUTE,rank,Fit.current_draft(lab),false,recipe) as Sortie
			if scene==null:quit(1);return
			scene._normal_campaign._diagnostic_seed=Seed.derive("0000000000000000000000000000000"+("1" if mouse else "2"),Seed.NORMAL)
			root.add_child(scene);scene.set_physics_process(false);scene._ship.set_physics_process(false)
			var manifest:=scene.private_rc2_manifest()
			check(Dynamic.verify(manifest) and scene._waves.budget._total_q==manifest.total_q,"Actual live separate director install")
			var runtime_geometry:={}
			var on_hit:=func(_wave:int,id:StringName,_serial:int):
				if not String(id).begins_with("r17_"):return
				var enemy=scene._waves._member(id,scene.run.elapsed_time)
				if enemy!=null:
					check(enemy.radius==enemy.definition.radius and enemy.max_health==enemy.definition.health and enemy.route.exits_on_completion,"Real actor owns actual scaled geometry / finite route")
					runtime_geometry[id]=true
			scene._waves.authored_enemy_hit.connect(on_hit)
			var row:=play_row(scene,mouse,rank,"fast")
			scene._waves.authored_enemy_hit.disconnect(on_hit)
			check(runtime_geometry.size()>=8,"Real damage to new source actors")
			check(row.clear and row.settled_q==manifest.total_q and row.source_q==manifest.total_q,"Actual complete expanded route")
			var actual_packets:=scene._waves.budget.events().filter(func(x):return x.event=="settle" and String(x.packet).begins_with("rc2/"))
			check(actual_packets.size()==3,"All new priced packets settled")
			for event in scene._adaptive_pickup.trace:check(not String(event.get("id","")).begins_with("r17"),"No new fake recovery token")
			if rank==8:
				scene._defeat_menu.hide()
				scene.retry()
				check(Dynamic.verify(scene.private_rc2_manifest()) and scene.private_rc2_manifest().seed!=manifest.seed,"Actual fresh Retry expands newly verified baseline")
			actual_rows+=1
			scene.queue_free();await process_frame
	check(lab.profile==initial and live.profile==untouched and actual_rows==4,"No lab or profile bank")
	print("R17 named dynamic source variants=%d actual_routes=%d failures=%d"%[rows,actual_rows,failures])
	lab.free();quit(int(failures>0))
