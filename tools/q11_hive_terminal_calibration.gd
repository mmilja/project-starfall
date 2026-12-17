extends "s19_strategy_rank_matrix_smoke.gd"
const HiveRegentAudit := preload("res://combat/brood_regent.gd")
const HiveSovereignAudit := preload("res://combat/expert_hive_sovereign.gd")


## One live late-part subcase. Track a previously committed bolt by
## serial, not by spawn count or the fact that its writer still exists.
func witness_late_part(scene:Sortie,boss:Terminal,mouse:bool)->void:
	var action:=scene.control_action(&"primary_fire")
	var serials:Array[int]=[]
	var after:Array[int]=[]
	var part:=2
	var attached:=false
	var break_origins:Array[Vector2]=[]
	var witness:=func(damaged_part:int,destroyed:bool):
		if damaged_part==part and destroyed:break_origins.append(scene.to_local(boss.to_global(boss.target_center(part))))
	boss.actual_part_damage.connect(witness)
	for _tick in 900:
		if not scene.run.is_alive() or boss.outcome!=Terminal.Outcome.FIGHTING:break
		if boss.hp[part]<=0:break
		var point:=boss.target_center(part)
		for bolt in scene._bolts:
			if bolt.threat_source!=null and String(bolt.threat_source.authored_id).get_file() in ["organ","node_2"]:
				if bolt.position.y<scene._ship.position.y-32.0 and bolt.serial not in serials:serials.append(bolt.serial)
		if boss is HiveSovereignAudit:
			attached=part in boss._committed or (boss.phase in [HiveSovereignAudit.Phase.FIRST,HiveSovereignAudit.Phase.SECOND] and boss.active_side+1==part and boss.elapsed>=HiveSovereignAudit.LEAD-.40)
		elif boss is HiveRegentAudit:
			attached=boss.beat in [HiveRegentAudit.Beat.FIRE_FIRST,HiveRegentAudit.Beat.FIRE_SECOND,HiveRegentAudit.Beat.OPEN]
		steer(scene,point.x,mouse)
		if attached and boss.exposed(part) and absf(point.x-scene._ship.position.x)<15.0:Input.action_press(action)
		else:Input.action_release(action)
		scene._physics_process(STEP)
	Input.action_release(action)
	for bolt in scene._bolts:
		if bolt.serial in serials:after.append(bolt.serial)
	boss.actual_part_damage.disconnect(witness)
	var recoveries:=scene._terminal_recovery.trace.filter(func(row):return row.has("offered"))
	check(recoveries.size()==1 and recoveries[0].part==part and break_origins.size()==1 and recoveries[0].source_position.is_equal_approx(break_origins[0]),"Recovery originates at the actual part")
	print("Q11 late part ",JSON.stringify({"part":part,"destroyed":boss.hp[part]==0,"committed_serials":serials,"surviving_serials":after,"alive":scene.run.is_alive()}))
	check(boss.hp[part]==0 and not after.is_empty(),"A real late hit takes its part offline without erasing already committed bolts")


func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	var store:=CurrentLab.fresh()
	store.set_meta("starfall_rc3_lab_strategy",true)
	var chosen:=0
	var factor:=1.0
	var hull_override:=0
	var window_override:=0.0
	var controlled_rank:=0
	var selected:=false
	var late:="--q11-late-witness" in OS.get_cmdline_user_args()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--q11-mode="):chosen=int(arg.get_slice("=",1))
		if arg.begins_with("--q11-factor="):factor=float(arg.get_slice("=",1))
		if arg.begins_with("--q11-boss-rank="):controlled_rank=int(arg.get_slice("=",1))
		if arg=="--q11-select-parts":selected=true
		if arg.begins_with("--q11-core="):hull_override=int(arg.get_slice("=",1))
		if arg.begins_with("--q11-window="):window_override=float(arg.get_slice("=",1))
	var mode:=chosen
	var route:=Fit.HIVE
	var rank:int=(Carry.EXPERT_BASE if mode in [1,3] else Carry.NORMAL_BASE)[3]
	var scene:=CurrentLab.mount_current(store,ModeNames[mode],route,rank,Fit.current_draft(store)) as Sortie
	if scene==null:quit(1);return
	var seed:=Seed.derive("%032x"%(19103+mode*100),Domains[mode])
	if scene._normal_campaign!=null:scene._normal_campaign._diagnostic_seed=seed
	else:scene._expert_foundation._diagnostic_seed=seed
	root.add_child(scene);await quiet(scene)
	var proof:=scene.private_strategy_manifest()
	check(proof.get("ok",false) and proof.seed==seed and Grammar.verify(proof),"Authentic Hive source")
	var approach:=play_row(scene,mode==2,rank,"careful",33000,false,false,true)
	var boss:=scene._terminal
	check(approach.alive and boss!=null and not boss.core_destroyed(),"Real paid approach and authored Hive flagship")
	if boss==null:quit(1);return
	if controlled_rank>0:scene.run.primary_tier=controlled_rank
	var entry:=scene.run.primary_tier
	var stock:int=boss.hp[0]
	var hp:=hull_override if hull_override>0 else roundi(stock*factor)
	if hp!=stock:boss.hp[0]=hp
	if window_override>0 and boss is HiveRegentAudit:boss._intact_organ_core_window=window_override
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
	if late:witness_late_part(scene,boss,mode==2)
	var result:=play_row(scene,mode==2,entry,"selected" if selected else "careful",9000,false,false,false,true,&"",observer)
	scene.hostile_bolt_committed.disconnect(hook)
	boss.curve_launched.disconnect(curve)
	check(result.clear and result.alive and openings[0]>0,"Actual Hive boss cleared in a visible opening")
	check(not scene._victory_saved and live.profile==untouched,"No Lab or career bank")
	print("Q11 Hive terminal ",JSON.stringify({"mode":ModeNames[mode],"input_rank":rank,"entry_rank":entry,"stock_hp":stock,"trial_hp":hp,"boss_seconds":snappedf(scene.run.elapsed_time-start,.001),"openings":openings[0],"core_open_seconds":result.open_seconds,"accepted_contacts":result.hits,"hostile_bolts":bolts[0],"curves":bolts[1],"remaining_parts":boss.hp,"recovery":scene._terminal_recovery.trace if scene._terminal_recovery!=null else [],"orders":boss.proof() if boss.has_method("proof") else {},"alive":result.alive,"clear":result.clear}))
	await close_scene(scene)
	store.free();quit(int(failures>0))
