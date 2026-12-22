extends SceneTree
## N05: source-derived opportunity census. Mount actual Lab routes but never advance combat.
const Lab:=preload("res://rc/test_lab.gd")
const Fit:=preload("res://profile/core_fit_contract.gd")
const Session:=preload("res://profile/normal_campaign_session.gd")
const Seed:=preload("res://combat/core_attempt_seed.gd")
const ER:=preload("res://profile/expert_campaign_records.gd")
const BR:=preload("res://profile/full_bullet_records.gd")
const Drop:=preload("res://combat/adaptive_recovery.gd")
const ROOTS:=16
const EXPECTED_NORMAL:=[19,17,15,17,17,15]
const EXPECTED_EXPERT:=[21,19,17,19,19,17]

var failures:=0
var rows:=0

func _initialize()->void:
	verify.call_deferred()

func need(ok:bool,what:String)->bool:
	if not ok:
		failures+=1
		printerr("N05 census: "+what)
	return ok

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	var lab:=Lab.fresh()
	lab.set_meta("starfall_rc3_lab_strategy",true)
	var before:Dictionary=lab.profile.duplicate(true)
	var choice:Array[int]=[-1,-1,0,ROOTS]
	var selectors:=Array(OS.get_cmdline_user_args()).filter(func(arg):return arg.begins_with("--n05-case="))
	if selectors.size()>1:need(false,"At most one census selector")
	if selectors.size()==1:
		var pieces:=String(selectors[0]).get_slice("=",1).split(":")
		if pieces.size()!=4 or not Array(pieces).all(func(x):return x.is_valid_int()):
			need(false,"N05 selector is mode:sector:root_start:root_count")
		else:
			for j in 4:choice[j]=int(pieces[j])
	need(choice[0]>=-1 and choice[0]<4 and choice[1]>=-1 and choice[1]<6 and choice[2]>=0 and choice[3]>0 and choice[2]+choice[3]<=ROOTS,"Admitted census shard")
	if failures>0:lab.free();quit(1);return
	for mode_index in Lab.DISPLAY_MODES.size():
		if choice[0]>=0 and choice[0]!=mode_index:continue
		var mode:String=Lab.DISPLAY_MODES[mode_index]
		var expert:bool=mode in ["Expert","Expert Bullet Hell"]
		var cap:=30 if expert else 20
		for i in Session.CHAIN.size():
			if choice[1]>=0 and choice[1]!=i:continue
			var rank:int=ER.ENTRIES[i] if expert else BR.NORMAL_ENTRY[i]
			var finish:int=ER.EXPECTED[i] if expert else BR.NORMAL_EXPECTED[i]
			var count:int=EXPECTED_EXPERT[i] if expert else EXPECTED_NORMAL[i]
			for offset in range(choice[2],choice[2]+choice[3]):
				var seed_root:=101+offset
				var route:String=Session.CHAIN[i]
				var id:="%s/%s/%d"%[mode,route,seed_root]
				var scene=Lab.mount_current(lab,mode,route,rank,Fit.current_draft(lab))
				if scene==null:
					need(false,id+" mount failed");continue
				var domain:String=Seed.EXPERT_BULLET_CAMPAIGN if mode=="Expert Bullet Hell" else (Seed.BULLET_CAMPAIGN if mode=="Bullet Hell" else (Seed.EXPERT if expert else Seed.NORMAL))
				var seed:=Seed.derive("%032x"%seed_root,domain)
				if expert:scene._expert_foundation._diagnostic_seed=seed
				else:scene._normal_campaign._diagnostic_seed=seed
				root.add_child(scene)
				scene.set_physics_process(false);scene._ship.set_physics_process(false)
				var pilot=scene._manifest_recovery
				var source:Dictionary=scene.private_strategy_manifest()
				if not need(pilot!=null and source.get("ok",false) and source.seed==seed,id+" actual pilot and strategy source"):
					scene.queue_free();await process_frame;continue
				var profile=pilot._drop._profile
				var slots:Array=pilot._slots.duplicate(true)
				slots.sort_custom(func(a,b):return a[3]<b[3] if a[3]!=b[3] else String(a[0])<String(b[0]))
				var tokens:Array=[]
				var unique:={}
				var distinct_sources:={}
				need(slots.size()==count and profile.rank_cap()==cap and profile.final_expected_rank_centi()==finish*100 and scene.run.primary_tier==rank and pilot.physical_drop_origins and pilot.strict_origins_enabled,id+" source count, rank targets, strict origins")
				for slot in slots:
					var token:Dictionary=profile.opportunity(slot[0])
					if not need(not token.is_empty() and not unique.has(slot[0]) and slot[1]>=0 and slot[1]<scene.encounter.waves.size()-1,id+" unique nonterminal token"):
						continue
					unique[slot[0]]=true
					var wave:WaveDefinition=scene.encounter.waves[slot[1]]
					var actor_count:int=wave.spawns.filter(func(a):return a.id==slot[2]).size()
					var source_id:="%s/%s"%[wave.id,slot[2]]
					need(actor_count==1 and not distinct_sources.has(source_id) and token.source==slot[2] and token.progress_quarters==slot[3] and slot[5]==&"kill",id+" actual unique lethal actor "+source_id)
					distinct_sources[source_id]=true
					var chances:Array[int]=[]
					for r in range(1,cap+1):
						chances.append(Drop.base_chance(token.expected_rank_centi,r,cap,pilot._drop._base))
					tokens.append({"token":String(slot[0]),"wave_index":slot[1],"wave":String(wave.id),"actor":String(slot[2]),"q":slot[3],"expected_centi":token.expected_rank_centi,"chance_bp":chances})
				need(tokens.size()==count,id+" complete token rows")
				need(scene.is_private_lab() and not scene._victory_saved,id+" no bank")
				print("N05 row "+JSON.stringify({"id":"source/"+id,"kind":"source","mode":mode,"route":route,"sector_index":i,"root":seed_root,"entry":rank,"expected_finish":finish,"cap":cap,"base_bp":pilot._drop._base,"total_q":source.total_q,"source_signature":source.source_signature,"tokens":tokens}))
				rows+=1
				scene.queue_free();await process_frame
	need(lab.profile==before and live.profile==untouched,"Lab and ordinary profile isolation")
	lab.free()
	need(rows==(4 if choice[0]<0 else 1)*(6 if choice[1]<0 else 1)*choice[3],"complete census shard")
	print("N05 complete rows=%d failures=%d"%[rows,failures])
	quit(1 if failures>0 else 0)

