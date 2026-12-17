extends "r32_integrated_candidate_smoke.gd"
const CurrentLab:=preload("res://rc/test_lab.gd")
const Grammar:=preload("res://combat/strategy/strategy_grammar.gd")
const Carry:=preload("res://profile/campaign_rank_carry.gd")
const Domains:=[Seed.NORMAL,Seed.EXPERT,Seed.BULLET_CAMPAIGN,Seed.EXPERT_BULLET_CAMPAIGN]
const ModeNames:=["Normal","Expert","Bullet Hell","Expert Bullet Hell"]

## Optional RC4 telemetry. The default S19 gate and pilot are unchanged.
func q01_play(scene:Sortie, mouse:bool, rank:int)->Dictionary:
	var evidence:Dictionary={"first_core_exposure":-1.0,"first_part_damage":-1.0,"first_part_loss":-1.0,"opening_windows":0,"was_open":false,"boss_start":-1.0,"active_hazard_ticks":0}
	var on_part:=func(_part:int, destroyed:bool):
		var elapsed:=snappedf(scene.run.elapsed_time,.001)
		if evidence.first_part_damage<0:evidence.first_part_damage=elapsed
		if destroyed and evidence.first_part_loss<0:evidence.first_part_loss=elapsed
	var on_child:=func(child:Node):
		if child == scene._terminal:
			scene._terminal.actual_part_damage.connect(on_part)
			evidence.boss_start=snappedf(scene.run.elapsed_time,.001)
	scene.child_entered_tree.connect(on_child)
	var sample:=func(s:Sortie,_tick:int):
		var boss:=s._terminal
		var active:=not s._bolts.is_empty() or (s._waves.current_rail()!=null and s._waves.rail_active(s._waves.current_rail()))
		evidence.active_hazard_ticks+=int(active)
		if boss==null:return
		var exposed:=boss.exposed(0)
		if exposed and not evidence.was_open:
			evidence.opening_windows+=1
			if evidence.first_core_exposure<0:evidence.first_core_exposure=snappedf(s.run.elapsed_time,.001)
		evidence.was_open=exposed
	var row:=play_row(scene,mouse,rank,"careful",33000,false,false,false,true,&"",sample)
	scene.child_entered_tree.disconnect(on_child)
	if scene._terminal!=null and scene._terminal.actual_part_damage.is_connected(on_part):
		scene._terminal.actual_part_damage.disconnect(on_part)
	evidence.erase("was_open")
	evidence["sampled_hazard_seconds"]=snappedf(evidence.active_hazard_ticks*STEP,.001)
	evidence.erase("active_hazard_ticks")
	row["boss_evidence"]=evidence
	return row

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	check(Scope.editor_requested(),"Private editor scope")
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	var store:=CurrentLab.fresh()
	store.set_meta("starfall_rc3_lab_strategy",true)
	var lab_before:Dictionary=store.profile.duplicate(true)
	var full:bool="--strategy-matrix-full" in OS.get_cmdline_user_args()
	var q01:bool="--rc4-baseline" in OS.get_cmdline_user_args()
	var selected_mode:=-1
	var selected_route:=-1
	var q01_gear:="pulse_cannon"
	for arg in OS.get_cmdline_user_args():
		if String(arg).begins_with("--strategy-matrix-mode="):
			selected_mode=int(String(arg).get_slice("=",1))
		if String(arg).begins_with("--rc4-route="):
			var route_arg:=String(arg).get_slice("=",1)
			selected_route=route_arg.to_int() if route_arg.is_valid_int() else -2
		if String(arg).begins_with("--rc4-gear="):q01_gear=String(arg).get_slice("=",1)
	if selected_mode!=-1 and (selected_mode<0 or selected_mode>3):
		check(false,"Mode shard must be 0 through 3");quit(1);return
	if selected_route!=-1 and (not q01 or selected_mode<0 or selected_route<0 or selected_route>=6):
		check(false,"Q01 route shard requires valid mode and sector index");quit(1);return
	if q01_gear not in ["pulse_cannon","plasma_spreader"] or (q01_gear!="pulse_cannon" and not q01):
		check(false,"Q01 supports Pulse Cannon or Plasma Spreader");quit(1);return
	var count:=0;var clears:=0;var low_recovery:=0;var dead:=0;var timeouts:=0
	var min_duration:=INF;var max_quiet:=0.0;var actual_contacts:=0
	for mode in 4:
		if selected_mode>=0 and selected_mode!=mode:continue
		for i in 6:
			if selected_route>=0 and selected_route!=i:continue
			var route:String=Session.CHAIN[i]
			var expert:=mode in [1,3]
			var cap:=30 if expert else 20
			var base:int=(Carry.EXPERT_BASE if expert else Carry.NORMAL_BASE)[i]
			var ranks:Array=([maxi(1,base-2),base,15 if expert else 10,cap] if q01 else [maxi(1,base-2),base,cap]) if full else [base]
			var source_signature:=""
			for rank_index in ranks.size():
				var rank:int=ranks[rank_index]
				for mouse in ([false,true] if full else [(i+mode)%2==1]):
					var draft:=Fit.current_draft(store)
					if q01:draft.gear.primary=q01_gear
					var scene:=CurrentLab.mount_current(store,ModeNames[mode],route,rank,draft) as Sortie
					check(scene!=null,"Actual current Lab route admission")
					if scene==null:quit(1);return
					var seed:=Seed.derive("%032x"%((19001+mode*100+i) if q01 else (2000+mode*100+i*10+rank)),Domains[mode])
					if scene._normal_campaign!=null:scene._normal_campaign._diagnostic_seed=seed
					else:scene._expert_foundation._diagnostic_seed=seed
					root.add_child(scene);await quiet(scene)
					var source:=scene.private_strategy_manifest()
					check(source.get("ok",false) and Grammar.verify(source) and source.seed==seed and scene.run.primary_tier==rank and scene.run.primary_tier_cap==cap and scene.is_private_lab(),"Exact strategic Lab source and explicit rank")
					if not source.get("ok",false):quit(1);return
					var row:=q01_play(scene,mouse,rank) if q01 else play_row(scene,mouse,rank,"careful",33000,false,false,false,true)
					if q01:
						if source_signature.is_empty():source_signature=source.source_signature
						check(source.source_signature==source_signature and row.primary==q01_gear,"Q01 holds source and primary fixed")
						row["rank_class"]=["low","expected","high","rare"][rank_index] if full else "expected"
						row["mode"]=ModeNames[mode]
						row["gear"]=draft.gear
						row["source_signature"]=source.source_signature
						print("Q01 row ",JSON.stringify(row))
					count+=1;actual_contacts+=row.hits
					if row.clear:
						clears+=1;min_duration=minf(min_duration,row.seconds);max_quiet=maxf(max_quiet,row.quiet)
						check(row.seconds>=120 and row.quiet<=4.0 and row.source_q==source.total_q and row.source_q==row.settled_q and scene._waves.return_reserve_completed(source.return_certificate),"Actual complete paid Lab stage")
						if rank<base and row.collected>0:low_recovery+=1
					elif row.alive:timeouts+=1
					else:dead+=1
					if not full and not q01:check(row.clear,"Representative current strategy route survived")
					check(not scene._victory_saved and store.profile==lab_before and live.profile==untouched and not FileAccess.file_exists(store.save_path),"Actual mode/sector Lab has zero bank")
					await close_scene(scene)
	var source_count:=(1 if selected_route>=0 else 6) if selected_mode>=0 else 24
	check(count==source_count*((8 if q01 else 6) if full else 1),"Complete declared rank/input matrix")
	print("S19b actual Lab strategy rows=%d clears=%d low_recovery=%d deaths=%d timeouts=%d min_clear=%.3f peak_quiet=%.3f contacts=%d failures=%d"%[count,clears,low_recovery,dead,timeouts,min_duration,max_quiet,actual_contacts,failures])
	if selected_mode>=0:print("S19b %s matrix shard mode=%d rows=%d failures=%d"%["full" if full else "representative",selected_mode,count,failures])
	store.free();quit(1 if failures>0 else 0)
