extends "s19_strategy_rank_matrix_smoke.gd"
const OpeningWarden:=preload("res://combat/iron_warden.gd")

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	var store:=CurrentLab.fresh()
	store.set_meta("starfall_rc3_lab_strategy",true)
	var chosen:=0
	var hp:=0
	var rank:=3
	var diagnostic_boss_rank:=0
	var style:="selected" if "--q08-components" in OS.get_cmdline_user_args() else "careful"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--q08-mode="):chosen=int(arg.get_slice("=",1))
		if arg.begins_with("--q08-hp="):hp=int(arg.get_slice("=",1))
		if arg.begins_with("--q08-rank="):rank=int(arg.get_slice("=",1))
		if arg.begins_with("--q08-boss-rank="):diagnostic_boss_rank=int(arg.get_slice("=",1))
	var mode:=chosen
	var scene:=CurrentLab.mount_current(store,ModeNames[mode],Fit.ROUTE,rank,Fit.current_draft(store)) as Sortie
	if scene==null:quit(1);return
	var seed:=Seed.derive("%032x"%(19001+mode*100),Domains[mode])
	if scene._normal_campaign!=null:scene._normal_campaign._diagnostic_seed=seed
	else:scene._expert_foundation._diagnostic_seed=seed
	root.add_child(scene);await quiet(scene)
	var proof:=scene.private_strategy_manifest()
	check(proof.get("ok",false) and proof.seed==seed and Grammar.verify(proof),"Authentic Orbital source")
	var approach:=play_row(scene,mode==2,rank,"careful",33000,false,false,true)
	var boss:=scene._terminal as OpeningWarden
	check(approach.alive and boss!=null and not boss.core_destroyed(),"Real paid approach and authored Orbital flagship")
	if boss==null:quit(1);return
	if diagnostic_boss_rank>0:scene.run.primary_tier=diagnostic_boss_rank
	var entry:=scene.run.primary_tier
	var stock:int=boss.hp[0]
	if hp>0:boss.hp[0]=hp
	var measured_hp:int=boss.hp[0]
	var start:=scene.run.elapsed_time
	var bolts:=[0,0]
	var hook:=func(_bolt):bolts[0]+=1
	var curve:=func(_curve):bolts[1]+=1
	scene.hostile_bolt_committed.connect(hook)
	boss.curve_launched.connect(curve)
	var openings:=[0,false,0,0]
	var observer:=func(_scene,_tick):
		var now:=boss.exposed(0)
		if now and not openings[1]:openings[0]+=1
		openings[1]=now
		openings[2]+=int(boss.beat==OpeningWarden.Beat.SWEEP and boss.hp[OpeningWarden.Part.PLASMA]>0)
		openings[3]+=int(boss.beat==OpeningWarden.Beat.VOLLEY and boss.hp[OpeningWarden.Part.MISSILE]>0 and boss.volley_firing())
	var result:=play_row(scene,mode==2,entry,style,9000,false,false,false,true,&"",observer)
	scene.hostile_bolt_committed.disconnect(hook)
	boss.curve_launched.disconnect(curve)
	check(not scene._victory_saved and live.profile==untouched,"No Lab or career bank")
	print("Q08 Normal Warden ",JSON.stringify({"mode":ModeNames[mode],"input_rank":rank,"entry_rank":entry,"stock_hp":stock,"trial_hp":measured_hp,"boss_seconds":snappedf(scene.run.elapsed_time-start,.001),"openings":openings[0],"sweep_ticks":openings[2],"missile_ticks":openings[3],"pilot":style,"end_rank":scene.run.primary_tier,"core_open_seconds":result.open_seconds,"accepted_contacts":result.hits,"hostile_bolts":bolts[0],"curves":bolts[1],"remaining_parts":boss.hp,"alive":result.alive,"clear":result.clear}))
	await close_scene(scene)
	store.free();quit(int(failures>0))
