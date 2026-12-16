extends "r32_integrated_candidate_smoke.gd"
const CurrentLab:=preload("res://rc/test_lab.gd")
const Grammar:=preload("res://combat/strategy/strategy_grammar.gd")
const Carry:=preload("res://profile/campaign_rank_carry.gd")
const Domains:=[Seed.NORMAL,Seed.EXPERT,Seed.BULLET_CAMPAIGN,Seed.EXPERT_BULLET_CAMPAIGN]
const ModeNames:=["Normal","Expert","Bullet Hell","Expert Bullet Hell"]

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
	var selected_mode:=-1
	for arg in OS.get_cmdline_user_args():
		if String(arg).begins_with("--strategy-matrix-mode="):
			selected_mode=int(String(arg).get_slice("=",1))
	if selected_mode!=-1 and (selected_mode<0 or selected_mode>3):
		check(false,"Mode shard must be 0 through 3");quit(1);return
	var count:=0;var clears:=0;var low_recovery:=0;var dead:=0;var timeouts:=0
	var min_duration:=INF;var max_quiet:=0.0;var actual_contacts:=0
	for mode in 4:
		if selected_mode>=0 and selected_mode!=mode:continue
		for i in 6:
			var route:String=Session.CHAIN[i]
			var expert:=mode in [1,3]
			var cap:=30 if expert else 20
			var base:int=(Carry.EXPERT_BASE if expert else Carry.NORMAL_BASE)[i]
			var ranks:Array=[maxi(1,base-2),base,cap] if full else [base]
			for rank in ranks:
				for mouse in ([false,true] if full else [(i+mode)%2==1]):
					var draft:=Fit.current_draft(store)
					var scene:=CurrentLab.mount_current(store,ModeNames[mode],route,rank,draft) as Sortie
					check(scene!=null,"Actual current Lab route admission")
					if scene==null:quit(1);return
					var seed:=Seed.derive("%032x"%(2000+mode*100+i*10+rank),Domains[mode])
					if scene._normal_campaign!=null:scene._normal_campaign._diagnostic_seed=seed
					else:scene._expert_foundation._diagnostic_seed=seed
					root.add_child(scene);await quiet(scene)
					var source:=scene.private_strategy_manifest()
					check(source.get("ok",false) and Grammar.verify(source) and source.seed==seed and scene.run.primary_tier==rank and scene.run.primary_tier_cap==cap and scene.is_private_lab(),"Exact strategic Lab source and explicit rank")
					if not source.get("ok",false):quit(1);return
					var row:=play_row(scene,mouse,rank,"careful",33000,false,false,false,true)
					count+=1;actual_contacts+=row.hits
					if row.clear:
						clears+=1;min_duration=minf(min_duration,row.seconds);max_quiet=maxf(max_quiet,row.quiet)
						check(row.seconds>=120 and row.quiet<=4.0 and row.source_q==source.total_q and row.source_q==row.settled_q and scene._waves.return_reserve_completed(source.return_certificate),"Actual complete paid Lab stage")
						if rank<base and row.collected>0:low_recovery+=1
					elif row.alive:timeouts+=1
					else:dead+=1
					if not full:check(row.clear,"Representative current strategy route survived")
					check(not scene._victory_saved and store.profile==lab_before and live.profile==untouched and not FileAccess.file_exists(store.save_path),"Actual mode/sector Lab has zero bank")
					await close_scene(scene)
	check(count==((36 if selected_mode>=0 else 144) if full else (6 if selected_mode>=0 else 24)),"Complete declared rank/input matrix")
	print("S19b actual Lab strategy rows=%d clears=%d low_recovery=%d deaths=%d timeouts=%d min_clear=%.3f peak_quiet=%.3f contacts=%d failures=%d"%[count,clears,low_recovery,dead,timeouts,min_duration,max_quiet,actual_contacts,failures])
	if selected_mode>=0:print("S19b %s matrix shard mode=%d rows=%d failures=%d"%["full" if full else "representative",selected_mode,count,failures])
	store.free();quit(1 if failures>0 else 0)
