extends "s19_strategy_rank_matrix_smoke.gd"


func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	var store:=CurrentLab.fresh()
	store.set_meta("starfall_rc3_lab_strategy",true)
	var chosen:=0
	var factor:=1.0
	var controlled_rank:=0
	var selected:=false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--q12-mode="):chosen=int(arg.get_slice("=",1))
		if arg.begins_with("--q12-factor="):factor=float(arg.get_slice("=",1))
		if arg.begins_with("--q12-boss-rank="):controlled_rank=int(arg.get_slice("=",1))
		if arg=="--q12-select-parts":selected=true
	var mode:=chosen
	var route:=Fit.HORIZON
	var rank:int=(Carry.EXPERT_BASE if mode in [1,3] else Carry.NORMAL_BASE)[4]
	var scene:=CurrentLab.mount_current(store,ModeNames[mode],route,rank,Fit.current_draft(store)) as Sortie
	if scene==null:quit(1);return
	var seed:=Seed.derive("%032x"%(19203+mode*100),Domains[mode])
	if scene._normal_campaign!=null:scene._normal_campaign._diagnostic_seed=seed
	else:scene._expert_foundation._diagnostic_seed=seed
	root.add_child(scene);await quiet(scene)
	var proof:=scene.private_strategy_manifest()
	check(proof.get("ok",false) and proof.seed==seed and Grammar.verify(proof),"Authentic Horizon source")
	var approach:=play_row(scene,mode==2,rank,"careful",33000,false,false,true)
	var boss:=scene._terminal
	check(approach.alive and boss!=null and not boss.core_destroyed(),"Real paid approach and authored Horizon flagship")
	if boss==null:quit(1);return
	if controlled_rank>0:scene.run.primary_tier=controlled_rank
	var entry:=scene.run.primary_tier
	var stock:int=boss.hp[0]
	var hp:=roundi(stock*factor)
	if factor!=1.0:boss.hp[0]=hp
	var start:=scene.run.elapsed_time
	var bolts:=[0,0]
	var hook:=func(_bolt):bolts[0]+=1
	var curve:=func(_curve):bolts[1]+=1
	scene.hostile_bolt_committed.connect(hook)
	boss.curve_launched.connect(curve)
	var openings:=[0,false]
	var observer:=func(_scene,_tick):
		var now:=boss.exposed(0)
		if now and not openings[1]:openings[0]+=1
		openings[1]=now
	var result:=play_row(scene,mode==2,entry,"selected" if selected else "careful",9000,false,false,false,true,&"",observer)
	scene.hostile_bolt_committed.disconnect(hook)
	boss.curve_launched.disconnect(curve)
	check(result.clear and result.alive and openings[0]>0,"Actual Horizon boss cleared in a visible opening")
	check(not scene._victory_saved and live.profile==untouched,"No Lab or career bank")
	print("Q12 Horizon terminal ",JSON.stringify({"mode":ModeNames[mode],"input_rank":rank,"entry_rank":entry,"stock_hp":stock,"trial_hp":hp,"boss_seconds":snappedf(scene.run.elapsed_time-start,.001),"openings":openings[0],"core_open_seconds":result.open_seconds,"accepted_contacts":result.hits,"hostile_bolts":bolts[0],"curves":bolts[1],"remaining_parts":boss.hp,"recovery":scene._terminal_recovery.trace if scene._terminal_recovery!=null else [],"orders":boss.proof() if boss.has_method("proof") else {},"alive":result.alive,"clear":result.clear}))
	await close_scene(scene)
	store.free();quit(int(failures>0))
