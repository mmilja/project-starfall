extends "c29r_horizon_qualification_smoke.gd"
func heldout()->Dictionary:
	var roots:={"original":[],"mirror":[]}
	for i in range(256,4096):
		var id:="%032x"%i
		var seed:=Seed.derive(id,Seed.NORMAL)
		var m:=HorizonLibrary.compile("%016x"%seed.enemy)
		if m.ok and roots[m.choice].size()<2:roots[m.choice].append(id)
		if roots.original.size()==2 and roots.mirror.size()==2:break
	return roots

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile");var untouched:Dictionary=live.profile.duplicate(true)
	var roots:=heldout();var rows:Array[Dictionary]=[]
	check(roots.original.size()==2 and roots.mirror.size()==2,"Held-out four raw roots")
	for shape in roots:
		for id in roots[shape]:
			for mouse in [false,true]:
				for tier in [1,2,9,10]:
					for hit in [false,true]:
						var store:=horizon_store("user://c16-probe/ah05-%d.save"%rows.size())
						var scene:=mount_horizon(store,id)
						if scene==null:quit(1);return
						await quiet(scene)
						var contacts:Array[Dictionary]=[]
						scene.run.core_damage_accepted.connect(func(row:Dictionary):contacts.append(row.duplicate(true)))
						var probe:="hit_right" if hit else "near_left"
						if shape=="mirror":probe="hit_left" if hit else "near_right"
						var row:=fly_horizon(scene,mouse,tier,false,"interrupt",probe)
						check(row.rim_contacts==int(hit),"Actual curved contact versus adjacent safe lane")
						if hit and tier==1:check(not row.alive and not row.banked and not row.complete and contacts.size()==1,"Actual fatal contact at rank one, no bank")
						else:check(row.complete and row.banked and row.alive,"Actual live recovery clear")
						var summary:={"shape":shape,"root":id,"mouse":mouse,"entry":tier,"hit":hit,"alive":row.alive,"complete":row.complete,"banked":row.banked,"finish":row.finish_tier,"offered":row.offered,"collected":row.collected,"contacts":row.contacts,"accepted_contacts":contacts}
						rows.append(summary)
						scene.queue_free();await process_frame;store.free()
	check(rows.size()==64 and rows.filter(func(r):return r.complete).size()==56 and live.profile==untouched,"64 actual flights, 56 clears and eight genuine fatalities")
	print("AH05 actual hit recovery ",JSON.stringify(rows))
	print("AH05 real hit recovery rows=",rows.size()," failures=",failures)
	quit(int(failures>0))
