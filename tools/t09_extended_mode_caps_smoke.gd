extends "r16_core_balance_baseline.gd"

const TierVisual:=preload("res://art/vanguard/tier_visual.gd")

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile")
	var live_before:Dictionary=live.profile.duplicate(true)
	var lab:=Lab.fresh()
	var before:Dictionary=lab.profile.duplicate(true)
	var primaries:Array=Fit.Modules.SLOT_MODULES.primary
	var rows:=0
	var hits:=0
	var art:=0
	for primary in primaries:
		for tier in range(1,31):
			var description:=TierVisual.describe(primary,tier)
			check(description.tier==tier and not description.label.is_empty() and (primary=="threadbeam" or not description.events.is_empty()),"Actual full visual model "+primary+" rank "+str(tier))
			art+=1
	for mode in ["Normal","Expert"]:
		var rank:=20 if mode=="Normal" else 30
		for primary in primaries:
			var draft:=Fit.current_draft(lab)
			draft.gear.primary=primary
			var scene:=Lab.mount_current(lab,mode,Fit.ROUTE,rank,draft,false) as Sortie
			if scene==null:check(false,"Actual Lab mount "+str([mode,primary]));quit(1);return
			if mode=="Normal":scene._normal_campaign._diagnostic_seed=Seed.derive("%032x"%101,Seed.NORMAL)
			else:scene._expert_foundation._diagnostic_seed=Seed.derive("%032x"%101,Seed.EXPERT)
			root.add_child(scene);await quiet(scene)
			check(scene.is_private_lab() and scene.run.primary_tier==rank and scene.extended_rank_cap()==rank and scene.run.primary_tier_cap==rank and scene._manifest_recovery._drop._profile.rank_cap()==rank,"Actual authorized mode, rank, drop cap, weapon "+str([mode,primary]))
			var action:=scene.control_action(&"primary_fire")
			Input.action_press(action)
			var fired:=false
			for tick in 480:
				var x:=360.0
				for enemy in scene._waves.live_enemies:
					if scene._waves.can_damage(enemy):
						x=enemy.position.x
						break
				steer(scene,x,true);scene._physics_process(STEP)
				if primary=="threadbeam":
					if scene._beam_profile_rank==rank:fired=true;break
				else:
					if scene._cannon.pulses.any(func(shot):return shot.launch_tier==rank):fired=true;break
			Input.action_release(action)
			check(fired,"Actual maximum-rank firing and contact-dispatch path "+str([mode,primary]))
			if scene.run.primary_tier==rank and scene.run.passive_shields==0 and scene.run.invulnerability_remaining==0:
				scene._launch_terminal_bolt(scene._ship.position,Vector2.DOWN)
				scene._physics_process(STEP)
				check(scene.run.primary_tier==rank-1 and scene.run.is_alive(),"Actual unshielded high-rank contact spends one rank")
				hits+=int(scene.run.primary_tier==rank-1)
			else:check(false,"Diagnostic contact preconditions no spare shield or preexisting contact")
			var receipt:String=scene.qualification_attempt().receipt
			scene.retry();await quiet(scene)
			check(scene.run.primary_tier==rank and scene.run.primary_tier_cap==rank and scene.run.passive_shields==0 and receipt!=scene.qualification_attempt().receipt and not scene._victory_saved,"Actual new Lab retry and no bank")
			rows+=1
			scene.queue_free();await process_frame
	for mode in Lab.DISPLAY_MODES:
		var cap:=30 if mode in ["Expert","Expert Bullet Hell"] else 20
		var invalid:=Lab.mount_current(lab,mode,Fit.ROUTE,cap+1,Fit.current_draft(lab))
		check(invalid==null,"Mode refuses unsupported rank "+mode)
		if invalid!=null:invalid.free()
	check(lab.profile==before and live.profile==live_before,"All actual tests remain isolated")
	lab.free()
	print("T09 actual maximum rank weapon routes=%d accepted_hits=%d visual_rows=%d failures=%d"%[rows,hits,art,failures])
	quit(1 if failures>0 else 0)
