extends "s19_strategy_rank_matrix_smoke.gd"
## Actual authenticated full route and live fixed HP; no diagnostic HP override.
const NORMAL_HP:=[[90,16,16,16],[60,12,12],[100,16],[120,16,16],[64,12],[140,16,16,16]]
const EXPERT_HP:=[[80,10,10],[105,12,12],[90,10,10],[130,12,12],[120,12,12],[132,12,12]]
func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	var ordinary:=root.get_node("LocalProfile");var untouched:Dictionary=ordinary.profile.duplicate(true)
	var mode:=0;var sector:=0;var band:=1;var strategy:=0
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--v19-case="):
			var parts:=String(arg).get_slice("=",1).split(":")
			if parts.size()!=4:quit(1);return
			mode=int(parts[0]);sector=int(parts[1]);band=int(parts[2]);strategy=int(parts[3])
	var expert:=mode in [1,3];var route:String=Session.CHAIN[sector];var base:int=(Carry.EXPERT_BASE if expert else Carry.NORMAL_BASE)[sector]
	var rank:int=[maxi(1,base-2),base,maxi(base+2,15 if expert else 10)][band]
	var store:=CurrentLab.fresh();store.set_meta("starfall_rc3_lab_strategy",true)
	var before:Dictionary=store.profile.duplicate(true);var scene:=CurrentLab.mount_current(store,ModeNames[mode],route,rank,Fit.current_draft(store)) as Sortie
	check(scene!=null,"Actual terminal approach admitted")
	if scene==null:quit(1);return
	var seed:=Seed.derive("%032x"%(19001+mode*100+sector),Domains[mode])
	if scene._normal_campaign!=null:scene._normal_campaign._diagnostic_seed=seed
	else:scene._expert_foundation._diagnostic_seed=seed
	root.add_child(scene);await quiet(scene)
	var manifest:=scene.private_strategy_manifest()
	check(manifest.get("ok",false) and Grammar.verify(manifest) and manifest.seed==seed,"Paid actual authored approach")
	var approach:=play_row(scene,sector%2==1,rank,"careful",33000,false,false,true)
	var boss:=scene._terminal
	check(boss!=null and approach.alive and not boss.core_destroyed(),"Actual terminal, natural carried rank")
	if boss==null:quit(1);return
	var start:=scene.run.elapsed_time;var entry:=scene.run.primary_tier;var stock:Array=boss.hp.duplicate()
	var trial:Array=(EXPERT_HP if expert else NORMAL_HP)[sector]
	check(stock==trial,"Actual production flagship fixed HP, independent of rank")
	if not expert and sector==3:check(boss.core_travel_speed==180.0 and boss.independent_assembly,"Actual visible Regent travel completes before shutter")
	if not expert and sector==4:check(boss.core_travel_speed==75.0 and boss.early_open_when_disarmed and boss.core_open_window==2.6,"Actual Custodian interruptible window")
	var state:=[false,0,0,0,0];var parts:Array=[]
	var hook:=func(_bolt):state[2]+=1
	var curve:=func(_curve):state[3]+=1
	var damaged:=func(part:int,destroyed:bool):
		if destroyed and part>0:parts.append({"part":part,"at":scene.run.elapsed_time-start})
	scene.hostile_bolt_committed.connect(hook);boss.curve_launched.connect(curve);boss.actual_part_damage.connect(damaged)
	var observe:=func(_s,_tick):
		var now:=boss.exposed(0)
		if now and not state[0]:state[1]+=1
		state[0]=now
		state[4]+=int(boss.active_pressure_rail()!=null)
	var result:=play_row(scene,sector%2==1,entry,"n04_priority" if strategy==1 else "careful",9000,false,false,false,true,&"",observe)
	check(result.clear and result.source_q==result.settled_q and state[1]>=2,"Actual multi-opening paid terminal clear")
	check(store.profile==before and ordinary.profile==untouched and not scene._victory_saved,"No test gear banked")
	print("V19 live row "+JSON.stringify({"mode":mode,"sector":sector,"band":band,"strategy":strategy,"entry":entry,"stock":stock,"seconds":snappedf(scene.run.elapsed_time-start,.001),"openings":state[1],"bolts":state[2],"curves":state[3],"rail_ticks":state[4],"parts":parts,"end_rank":scene.run.primary_tier,"hits":result.hits,"clear":result.clear,"alive":result.alive,"final_hp":boss.hp,"offers":result.offers,"collected":result.collected,"failures":failures}))
	await close_scene(scene);store.free();quit(int(failures>0))
