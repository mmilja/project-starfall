extends "s19_strategy_rank_matrix_smoke.gd"

const N04_POLICIES:=["careful","n04_center","n04_priority"]
const N04_BANDS:=["low","expected","high"]
const N04_COUNTS:=[4,6,2,3,3]

func percentile(values:Array[int], fraction:float)->int:
	if values.is_empty():return -1
	return values[clampi(ceili(float(values.size())*fraction)-1,0,values.size()-1)]

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	check(Scope.editor_requested(),"Private source scope")
	var filters:Array[int]=[-1,-1,-1,-1,-1]
	var selectors:=Array(OS.get_cmdline_user_args()).filter(func(arg):return arg.begins_with("--n04-case="))
	if selectors.size()>1:check(false,"N04 accepts at most one case selector")
	if selectors.size()==1:
		var tokens:=String(selectors[0]).get_slice("=",1).split(":")
		if tokens.size()!=5:check(false,"N04 selector expects mode:sector:root:band:policy")
		else:
			for i in 5:
				if not tokens[i].is_valid_int() or int(tokens[i])<-1 or int(tokens[i])>=N04_COUNTS[i]:check(false,"Invalid N04 selector component")
				else:filters[i]=int(tokens[i])
	if failures>0:quit(1);return
	var expected:=1
	for i in 5:expected*=N04_COUNTS[i] if filters[i]<0 else 1
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	var store:=CurrentLab.fresh()
	store.set_meta("starfall_rc3_lab_strategy",true)
	var lab_before:Dictionary=store.profile.duplicate(true)
	var seen:Dictionary={}
	var signatures:Dictionary={}
	for mode in 4:
		if filters[0]>=0 and filters[0]!=mode:continue
		for sector in 6:
			if filters[1]>=0 and filters[1]!=sector:continue
			var route:String=Session.CHAIN[sector]
			var expert:=mode in [1,3]
			var base:int=(Carry.EXPERT_BASE if expert else Carry.NORMAL_BASE)[sector]
			var ranks:=[maxi(1,base-2),base,maxi(base+2,15 if expert else 10)]
			for root_index in 2:
				if filters[2]>=0 and filters[2]!=root_index:continue
				var seed:=Seed.derive("%032x"%(19001+root_index*10000+mode*100+sector),Domains[mode])
				var source_id:="%d:%d:%d"%[mode,sector,root_index]
				var mouse:bool=(mode+sector+root_index)%2==1
				for band in 3:
					if filters[3]>=0 and filters[3]!=band:continue
					for policy in 3:
						if filters[4]>=0 and filters[4]!=policy:continue
						var case_id:="%s:%d:%d"%[source_id,band,policy]
						var draft:=Fit.current_draft(store)
						draft.gear.primary="pulse_cannon"
						var scene:=CurrentLab.mount_current(store,ModeNames[mode],route,ranks[band],draft) as Sortie
						check(scene!=null,"N04 admits actual private route")
						if scene==null:quit(1);return
						if scene._normal_campaign!=null:scene._normal_campaign._diagnostic_seed=seed
						else:scene._expert_foundation._diagnostic_seed=seed
						root.add_child(scene);await quiet(scene)
						var manifest:=scene.private_strategy_manifest()
						check(manifest.get("ok",false) and Grammar.verify(manifest) and manifest.seed==seed and scene.run.primary_tier==ranks[band] and scene.is_private_lab(),"N04 source, tier and Lab authority")
						if not manifest.get("ok",false):quit(1);return
						if not signatures.has(source_id):signatures[source_id]=manifest.source_signature
						check(signatures[source_id]==manifest.source_signature,"N04 matched exact source ignores rank/policy")
						var bolt_counts:Array[int]=[]
						var emissions:=[0,0]
						var opening_state:=[false,0,0]
						var committed:=func(_bolt):emissions[0 if scene._terminal==null else 1]+=1
						var observe:=func(s:Sortie,_tick:int):
							if s._terminal==null:bolt_counts.append(s._bolts.size())
							else:
								var opened:bool=s._terminal.exposed(0)
								if opened and not opening_state[0]:opening_state[1]+=1
								opening_state[0]=opened
								opening_state[2]+=1
						scene.hostile_bolt_committed.connect(committed)
						var row:=play_row(scene,mouse,ranks[band],N04_POLICIES[policy],33000,false,false,false,true,&"",observe)
						scene.hostile_bolt_committed.disconnect(committed)
						bolt_counts.sort()
						check(row.source_q==manifest.total_q and row.settled_q<=row.source_q and (not row.clear or (row.settled_q==row.source_q and scene._waves.return_reserve_completed(manifest.return_certificate))),"N04 paid source, full settlement only on clear")
						check(not scene._victory_saved and store.profile==lab_before and live.profile==untouched and not FileAccess.file_exists(store.save_path),"N04 no banking")
						check(not seen.has(case_id),"N04 unique case")
						seen[case_id]=true
						row.merge({"id":case_id,"mode":ModeNames[mode],"mode_index":mode,"sector_index":sector,"root_index":root_index,"band":N04_BANDS[band],"policy":N04_POLICIES[policy],"source_signature":manifest.source_signature,"gates_q":manifest.gates,"preboss_bolt_commits":emissions[0],"boss_bolt_commits":emissions[1],"preboss_bolt_samples":bolt_counts.size(),"preboss_active_bolts_p50":percentile(bolt_counts,.5),"preboss_active_bolts_p90":percentile(bolt_counts,.9),"boss_openings":opening_state[1],"boss_observed_ticks":opening_state[2],"return_events":scene._waves.return_events(),"final_boss_hp":scene._terminal.hp if scene._terminal!=null else []},true)
						print("N04 row ",JSON.stringify(row))
						await close_scene(scene)
	check(seen.size()==expected,"N04 complete requested Cartesian shard")
	store.free()
	print("N04 complete rows=%d failures=%d"%[seen.size(),failures])
	quit(int(failures>0))
