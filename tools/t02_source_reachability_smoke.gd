extends SceneTree
const Lab:=preload("res://rc/test_lab.gd")
const Fit:=preload("res://profile/core_fit_contract.gd")
const Session:=preload("res://profile/normal_campaign_session.gd")
const Seed:=preload("res://combat/core_attempt_seed.gd")
const ER:=preload("res://profile/expert_campaign_records.gd")
const BR:=preload("res://profile/full_bullet_records.gd")
func _initialize()->void:verify.call_deferred()
func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	var lab:=Lab.fresh()
	var count:=0
	var failures:=0
	var totals:Dictionary={}
	for mode in Lab.DISPLAY_MODES:
		var expert:bool=mode in ["Expert","Expert Bullet Hell"]
		var highest:=0
		for i in Session.CHAIN.size():
			var rank:int=ER.ENTRIES[i] if expert else BR.NORMAL_ENTRY[i]
			var scene=Lab.mount_current(lab,mode,Session.CHAIN[i],rank,Fit.current_draft(lab))
			if scene==null:quit(1);return
			if expert:scene._expert_foundation._diagnostic_seed=Seed.derive("%032x"%101,Seed.EXPERT)
			else:scene._normal_campaign._diagnostic_seed=Seed.derive("%032x"%101,Seed.NORMAL)
			root.add_child(scene)
			scene.set_physics_process(false);scene._ship.set_physics_process(false)
			var rows:Array=scene._manifest_recovery._slots
			var distinct:={}
			for row in rows:distinct[row[0]]=true
			var upper:=rank+distinct.size()
			if distinct.size()!=rows.size() or not scene._manifest_recovery.physical_drop_origins:failures+=1
			if i>=2:highest=maxi(highest,upper)
			count+=1
			print("T02 audit ",mode," ",Session.CHAIN[i]," start=",rank," source_tokens=",distinct.size()," ideal_upper=",upper)
			scene.queue_free();await process_frame
		totals[mode]=highest
		if highest<(30 if expert else 20):failures+=1
	lab.free()
	print("T02 source token audit routes=%d normal_late_upper=%d expert_late_upper=%d bullet_late_upper=%d expert_bullet_late_upper=%d failures=%d"%[count,totals["Normal"],totals["Expert"],totals["Bullet Hell"],totals["Expert Bullet Hell"],failures])
	quit(1 if failures>0 or count!=24 else 0)
