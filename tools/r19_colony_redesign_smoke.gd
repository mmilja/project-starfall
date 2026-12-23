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
	for i in range(1,7):
		var c:=Dynamic.compile(Fit.COLONY,"%016x"%i,"r19_colony")
		check(c.ok and Dynamic.verify(c),"Exact seeded Colony source")
		if not c.ok:continue
		check(c.total_q==772 and c.gates=={&"p02_broken_conveyor":302,&"p04_relay_gantry":484} and c.added.size()==12,"Actual source-calibrated debit and fixed gates")
		check(c.tuned.has(&"p02_broken_conveyor") and c.tuned[&"p02_broken_conveyor"].to==20.0 and c.tuned[&"p02_broken_conveyor"].before_q==42 and c.tuned[&"p02_broken_conveyor"].after_q==47,"Actual repriced conveyor timing")
		orders[str(c.receipts.map(func(row):return row.wave))]=true
	check(orders.size()>1,"Actual seeded order variation")
	var count:=0
	var high:=0
	var min_high:=INF
	var max_quiet:=0.0
	var safe_rails:=0
	var high_rails:=0
	for rank in [1,3,5,8,10]:
		for mouse in [false,true]:
			var scene:=Lab.mount(lab,"Normal",Fit.COLONY,rank,Fit.current_draft(lab),false,"r19_colony") as Sortie
			if scene==null:quit(1);return
			scene._normal_campaign._diagnostic_seed=Seed.derive("0000000000000000000000000000000"+("1" if mouse else "2"),Seed.NORMAL)
			root.add_child(scene);scene.set_physics_process(false);scene._ship.set_physics_process(false)
			var manifest:=scene.private_rc2_manifest()
			check(manifest.ok and manifest.total_q==772,"Actual live redesigned route")
			var row:=play_row(scene,mouse,rank,"fast",12000)
			print("R19 actual ",JSON.stringify(row))
			check(row.clear and row.settled_q==772 and row.capsules==1,"Actual viable route, preserved paid carrier")
			var original:=0
			for key in row.rail_witness:
				var entry:Dictionary=row.rail_witness[key]
				if not String(key).begins_with("r19_"):
					original+=1
					check(entry.inside==0 and entry.ticks>0,"Actual original safe crossing "+String(key))
				if entry.inside==0:safe_rails+=1
				if rank>=8:high_rails+=1
			# The Gantry Tender may be interrupted before its first commit;
			# all other original and authored rail witnesses remain mandatory.
			check(original==5 and row.rail_witness.size() in [10,11],"Five original and five ordinary rails plus conditional Tender")
			for id in ["r19_approach_rail","r19_salvage_rail","r19_conveyor_rail","r19_loading_rail","r19_furnace_rail"]:
				check(row.rail_witness.has(id+":0"),"All unmodified dynamic rails still present: "+id)
			check(row.rail_witness.size()==10 or row.rail_witness.has("r19_gantry_rail:0"),"Only owned Tender rail can be suppressed")
			if rank>=8:
				high+=1;min_high=minf(min_high,row.seconds);max_quiet=maxf(max_quiet,row.quiet)
				check(row.clear and row.seconds>=120.0 and row.quiet<=3.005,"Actual fast high-tier clear minimum and quiet target")
			count+=1
			scene._core_sfx.reset()
			for audio in scene.find_children("*","AudioStreamPlayer",true,false):audio.stop();audio.stream=null
			scene.queue_free();await process_frame
	check(lab.profile==initial and live.profile==untouched and count==10 and high==4,"Actual complete nonbanking evidence")
	print("R19 Colony actual rows=%d high=%d min_high=%.3f quiet=%.3f safe_rails=%d high_rails=%d failures=%d"%[count,high,min_high,max_quiet,safe_rails,high_rails,failures])
	lab.free();await process_frame;await process_frame;quit(int(failures>0))
