extends "r16_core_balance_baseline.gd"
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")

func verify()->void:
	root.size=Vector2i(720,960)
	check(Scope.editor_requested(),"Private source scope")
	var live:=root.get_node("LocalProfile");var untouched:Dictionary=live.profile.duplicate(true)
	var lab:=Lab.fresh()
	if lab==null:quit(1);return
	var initial:Dictionary=lab.profile.duplicate(true)
	var orders:={}
	var variants:={}
	for i in range(1,7):
		var c:=Dynamic.compile(Fit.ROUTE,"%016x"%i,"r18_orbital")
		check(c.ok and Dynamic.verify(c),"Exact seeded Orbital source")
		if not c.ok:continue
		check(c.total_q==656 and c.gates=={&"relay_formation":201,&"center_flanks":361} and c.added.size()==9,"Actual source-calibrated debit and fixed gates")
		check(c.tuned.has(&"rook_lanes") and c.tuned[&"rook_lanes"].to==6.5,"Single source timing correction")
		orders[str(c.receipts.map(func(row):return row.wave))]=true
		variants[str(c.added)]=true
	check(orders.size()>1 and variants.size()>1,"Actual seeded order and variant variation")
	var count:=0
	var high:=0
	var min_high:=INF
	var max_quiet:=0.0
	for rank in [1,3,5,8,10]:
		for mouse in [false,true]:
			var scene:=Lab.mount(lab,"Normal",Fit.ROUTE,rank,Fit.current_draft(lab),false,"r18_orbital") as Sortie
			if scene==null:quit(1);return
			scene._normal_campaign._diagnostic_seed=Seed.derive("0000000000000000000000000000000"+("1" if mouse else "2"),Seed.NORMAL)
			root.add_child(scene);scene.set_physics_process(false);scene._ship.set_physics_process(false)
			var manifest:=scene.private_rc2_manifest()
			check(manifest.ok and manifest.total_q==656,"Actual live redesigned route")
			var row:=play_row(scene,mouse,rank,"fast")
			print("R18 actual ",JSON.stringify(row))
			check(row.clear and row.settled_q==656 and row.capsules==3,"Actual viable route, preserved paid carriers")
			if rank>=8:
				high+=1;min_high=minf(min_high,row.seconds);max_quiet=maxf(max_quiet,row.quiet)
				check(row.clear and row.seconds>=120.0 and row.quiet<=3.005,"Actual fast high-tier clear minimum and quiet target")
			count+=1
			scene.queue_free();await process_frame
	var stationary:=Lab.mount(lab,"Normal",Fit.ROUTE,8,Fit.current_draft(lab),false,"r18_orbital") as Sortie
	stationary._normal_campaign._diagnostic_seed=Seed.derive("00000000000000000000000000000001",Seed.NORMAL)
	root.add_child(stationary);stationary.set_physics_process(false);stationary._ship.set_physics_process(false)
	var row:=play_row(stationary,false,8,"stationary")
	print("R18 stationary ",JSON.stringify(row))
	check(int(row.contact_waves.get("r18_entry_sweep",0))>0,"Stationary high-tier fire through actual crossing is not safe")
	stationary.queue_free();await process_frame
	check(lab.profile==initial and live.profile==untouched and count==10 and high==4,"Actual complete nonbanking evidence")
	print("R18 Orbital actual rows=%d high=%d min_high=%.3f quiet=%.3f stationary_hits=%d failures=%d"%[count,high,min_high,max_quiet,row.hits,failures])
	lab.free();quit(int(failures>0))
