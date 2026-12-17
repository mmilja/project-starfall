extends "s19_strategy_rank_matrix_smoke.gd"
const OrbitalCommand:=preload("res://combat/expert_orbital_command.gd")

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	var store:=CurrentLab.fresh()
	store.set_meta("starfall_rc3_lab_strategy",true)
	var chosen:=-1
	var anticipate:="--q08-anticipate" in OS.get_cmdline_user_args()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--q08-mode="):chosen=int(arg.get_slice("=",1))
	for mode in [1,3]:
		if chosen>=0 and mode!=chosen:continue
		var rank:int=Carry.EXPERT_BASE[0]
		var draft:=Fit.current_draft(store)
		draft.gear.primary="plasma_spreader"
		var scene:=CurrentLab.mount_current(store,ModeNames[mode],Fit.ROUTE,rank,draft) as Sortie
		if scene==null:quit(1);return
		var seed:=Seed.derive("%032x"%(19001+mode*100),Domains[mode])
		scene._expert_foundation._diagnostic_seed=seed
		root.add_child(scene);await quiet(scene)
		var proof:=scene.private_strategy_manifest()
		check(proof.get("ok",false) and proof.seed==seed and Grammar.verify(proof),"Authentic Orbital Bullet/Expert source")
		var wave:StringName=scene.encounter.waves.back().id
		var row:=play_row(scene,mode%2==1,rank,"careful",33000,false,false,false,true,wave)
		check(row.alive and scene.encounter.waves[scene._waves.wave_index].id==wave,"Actual pace and actors reached the terminal")
		var action:=scene.control_action(&"primary_fire")
		var initial_time:float=scene.run.elapsed_time
		var fired:=0
		var prediction_frames:=0
		for _tick in 7200:
			if not scene.run.is_alive() or (scene._terminal!=null and scene._terminal.outcome!=Terminal.Outcome.FIGHTING):break
			var boss:=scene._terminal as OrbitalCommand
			var fire:=false
			if boss!=null:
				var beam_trip:=maxf(0.0,scene._ship.position.y-boss.target_center(0).y-boss.target_radius(0))/480.0
				var until:=INF
				if boss.phase==OrbitalCommand.Phase.COMMITTED:until=maxf(0.0,OrbitalCommand.COMMITTED_OPEN-boss.elapsed)
				if boss.phase==OrbitalCommand.Phase.EARLY_APPROACH:until=maxf(0.0,OrbitalCommand.EARLY_OPEN-boss.elapsed)
				var opening:=OrbitalCommand.EARLY_WINDOW if boss._early_path else OrbitalCommand.COMMITTED_WINDOW
				var in_window:=boss.exposed(0) if not anticipate else (is_finite(until) and beam_trip>=until and beam_trip<until+opening) or (boss.exposed(0) and boss.elapsed+beam_trip<opening)
				fire=in_window and absf(scene._ship.position.x-boss.target_center(0).x)<15.0
				prediction_frames+=int(fire and not boss.exposed(0))
			fired+=int(fire)
			if fire:Input.action_press(action)
			else:Input.action_release(action)
			var lane:float=curve_safe_target(scene,360.0)
			steer(scene,lane,true)
			scene._physics_process(STEP)
		Input.action_release(action)
		var b:=scene._terminal as OrbitalCommand
		var evidence:Dictionary=b.proof() if b!=null else {}
		evidence.merge({"mode":ModeNames[mode],"anticipate_visible_countdown":anticipate,"fired_ticks":fired,"predicted_ticks":prediction_frames,"boss_time":snappedf(scene.run.elapsed_time-initial_time,.001),"alive":scene.run.is_alive(),"core_destroyed":b!=null and b.core_destroyed(),"banked":scene._victory_saved})
		check(not scene._victory_saved and live.profile==untouched,"No Lab or career bank")
		print("Q08 actual Orbital ",JSON.stringify(evidence))
		await close_scene(scene)
	store.free();quit(int(failures>0))
