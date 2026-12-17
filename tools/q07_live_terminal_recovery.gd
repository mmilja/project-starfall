extends "s19_strategy_rank_matrix_smoke.gd"

const BossLoot:=preload("res://combat/terminal_recovery.gd")
const DropRules:=preload("res://combat/adaptive_recovery.gd")

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	var store:=CurrentLab.fresh()
	store.set_meta("starfall_rc3_lab_strategy",true)
	var lab_before:Dictionary=store.profile.duplicate(true)
	var only:=-1
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--q07-mode="):only=int(arg.get_slice("=",1))
	var stages:=0
	var offered:=0
	var missed:=0
	for mode in 4:
		if only>=0 and only!=mode:continue
		for i in 6:
			var route:String=Session.CHAIN[i]
			var expert:=mode in [1,3]
			var rank:int=(Carry.EXPERT_BASE if expert else Carry.NORMAL_BASE)[i]
			var scene:=CurrentLab.mount_current(store,ModeNames[mode],route,rank,Fit.current_draft(store)) as Sortie
			if scene==null:check(false,"Could not mount exact current "+route);quit(1);return
			var seed:=Seed.derive("%032x"%(71000+mode*100+i),Domains[mode])
			if scene._normal_campaign!=null:scene._normal_campaign._diagnostic_seed=seed
			else:scene._expert_foundation._diagnostic_seed=seed
			root.add_child(scene);await quiet(scene)
			var manifest:=scene.private_strategy_manifest()
			check(manifest.get("ok",false) and manifest.seed==seed and Grammar.verify(manifest),"Authentic current source: "+route)
			if not manifest.get("ok",false):quit(1);return
			var wave:StringName=scene.encounter.waves.back().id
			var mouse:=i%2==1
			var row:=play_row(scene,mouse,rank,"careful",33000,false,false,false,true,wave)
			check(row.alive and scene.encounter.waves[scene._waves.wave_index].id==wave,"Paid actual preboss flight reached: "+route)
			var contact:={}
			# Controlled target geometry after a real paid approach, not
			# a request to measure this pilot's damage or boss completion.
			for _tick in 650:
				if not scene.run.is_alive():break
				Input.action_release(scene.control_action(&"primary_fire"))
				steer(scene,curve_safe_target(scene,360.0),mouse)
				scene._physics_process(STEP)
				if scene._terminal_recovery==null:continue
				contact=real_component_hit(scene)
				if not contact.is_empty():break
			check(not contact.is_empty() and scene._terminal_recovery!=null,"Live authenticated boss recovery hook: "+route)
			if contact.is_empty() or scene._terminal_recovery==null:quit(1);return
			var terminal:=scene._terminal
			var goal:=scene._manifest_recovery.terminal_expected_rank_centi()
			var pickup_range=scene._range
			pickup_range.expire_adaptive_offers(scene._waves.wave_index,&"diagnostic_setup")
			scene.run.primary_tier=1
			var part:int=contact.part
			var id:=StringName("%s%s/%d" % [BossLoot.PREFIX,terminal.scene_file_path.get_file().get_basename(),part])
			var chance:=DropRules.base_chance(goal,1,scene.run.primary_tier_cap)
			var expected:=DropRules.sample_uint32(seed.loot,id)*DropRules.SCALE<chance*DropRules.UINT32_RANGE
			var from:Vector2=contact.start
			var at:Vector2=contact.center
			check(pickup_range.hit_target(from,at,1000,terminal,true) and terminal.hp[part]==0 and scene.run.primary_tier==1,"Actual accepted component hit without auto-credit: "+route)
			scene._physics_process(STEP)
			check(scene.run.is_alive() and not terminal.core_destroyed() and scene._terminal_recovery.trace.size()==1,"Actual frame closes the part recovery transaction once: "+route)
			if scene._terminal_recovery.trace.size()==1:
				var paid:Dictionary=scene._terminal_recovery.trace[0]
				check(paid.id==id and paid.offered==expected and paid.source_position==at,"Exact deterministic offer and original position: "+route)
				check(pickup_range.has_adaptive_offer()==expected,"Visible physical pickup matches decision: "+route)
				if expected:
					pickup_range.advance_pickups(STEP,scene.field_rect,at,at)
					check(scene.run.primary_tier==2 and not pickup_range.has_adaptive_offer(),"Actual collection adds only a temporary rank: "+route)
					offered+=1
				else:missed+=1
			check(not scene._victory_saved and not FileAccess.file_exists(store.save_path) and store.profile==lab_before and live.profile==untouched,"No Lab or career bank: "+route)
			print("Q07 live case ",ModeNames[mode]," ",route," part=",part," offered=",expected)
			stages+=1
			await close_scene(scene)
	store.free()
	check(stages==(6 if only>=0 else 24) and offered>0 and offered+missed==stages,"Complete stated authored terminal sample")
	print("Q07 live terminal routes=%d offered=%d missed=%d failures=%d" % [stages,offered,missed,failures])
	quit(int(failures>0))

func real_component_hit(scene:Sortie)->Dictionary:
	var boss:=scene._terminal
	for part in range(1,boss.hp.size()):
		if not boss.exposed(part):continue
		var point:=boss.target_center(part)
		if not scene.field_rect.has_point(point):continue
		for axis:Vector2 in [Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT,Vector2.UP]:
			var start:=point+axis*(boss.target_radius(part)+6)
			if int(boss.first_contact(start,point).x)==part:
				return {"part":part,"start":start,"center":point}
	return {}
