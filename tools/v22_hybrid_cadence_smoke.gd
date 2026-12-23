extends "s19_strategy_rank_matrix_smoke.gd"
const Evidence:=preload("res://profile/strategy_source_evidence.gd")
const Cadence:=preload("res://combat/strategy/rook_cadence.gd")
const Source:=preload("res://combat/threat_source.gd")
const SLOTS:=[&"r18_relay_patrol",&"r19_salvage_link",&"r20_4_4",&"r21_2_4",&"r22_4_2",&"r23_1_2"]
func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	var ordinary:=root.get_node("LocalProfile");var untouched:Dictionary=ordinary.profile.duplicate(true)
	var store:=CurrentLab.fresh();store.set_meta("starfall_rc3_lab_strategy",true);var before:Dictionary=store.profile.duplicate(true)
	var selected:=-1
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--v22-sector="):selected=int(arg.get_slice("=",1))
	var routes:=0;var clears:=0;var witnessed:=0;var commits:=0
	for i in 6:
		if selected>=0 and selected!=i:continue
		var route:String=Session.CHAIN[i];var slot:StringName=SLOTS[i];var actor_id:=StringName(String(slot)+"_bh_"+str([0,0,1,1,0,0][i]))
		var rank:int=Carry.EXPERT_BASE[i];var seed:=Seed.derive("%032x"%(19001+200+i),Seed.EXPERT_BULLET_CAMPAIGN)
		var scene:=CurrentLab.mount_current(store,"Expert Bullet Hell",route,rank,Fit.current_draft(store)) as Sortie
		check(scene!=null,"Authenticated dense route")
		if scene==null:quit(1);return
		scene._expert_foundation._diagnostic_seed=seed;root.add_child(scene);await quiet(scene)
		var manifest:=scene.private_strategy_manifest()
		check(manifest.get("ok",false) and Grammar.verify(manifest) and manifest.seed==seed and manifest.total_q==Evidence.expected("expert_bullet",i,Evidence.current_version("expert_bullet",i)),"Exact revised Bullet source debit")
		if not manifest.get("ok",false):quit(1);return
		var partial:=play_row(scene,i%2==1,rank,"careful",33000,false,false,false,true,slot)
		check(partial.alive and scene.encounter.waves[scene._waves.wave_index].id==slot,"Actual paid cadence packet reached")
		var emitted:Array[Dictionary]=[];var volleys:Array[float]=[];var expected:=0;var seen:=false
		var hook:=func(b):
			if b.threat_source!=null and b.threat_source.authored_id==actor_id:
				check(b.threat_source.kind==Source.Kind.ENEMY_MUZZLE and b.threat_source.launch_anchor.is_equal_approx(b.position),"Actual named wing muzzle")
				emitted.append({"time":scene.run.elapsed_time,"origin":b.position})
				if volleys.is_empty() or absf(volleys.back()-scene.run.elapsed_time)>.001:volleys.append(scene.run.elapsed_time)
		scene.hostile_bolt_committed.connect(hook)
		Input.action_release(scene.control_action(&"primary_fire"))
		for tick in range(1100):
			if not scene.run.is_alive() or scene.encounter.waves[scene._waves.wave_index].id!=slot:break
			var actor=scene._waves.belt_member(actor_id)
			if actor!=null and actor.position.y>=0.0 and actor.visibility>=1.0:
				seen=true
				expected=Cadence.clocks(actor.spawn.attack_at_seconds,actor.route.travel_seconds,actor.spawn.rook_cadence_multiplier).size()
				check(actor.spawn.rook_cadence_multiplier in [2,3] and expected>=3,"Actual finite authored faster wing")
				if expected>0 and volleys.size()==expected:break
			var target:=360.0
			for a in scene._waves.live_enemies:
				if a.definition.behavior==EnemyDefinition.Behavior.WRAITH:target=610.0 if a.route.points[0].x<360 else 110.0
				if a.spawn.id==actor_id and absf(target-a.position.x)<70:target=610.0 if a.position.x<360 else 110.0
			if scene._waves.current_rail()!=null:target=scene._waves.current_rail().escape_x
			steer(scene,curve_safe_target(scene,target),i%2==1);scene._physics_process(STEP)
		scene.hostile_bolt_committed.disconnect(hook)
		check(seen and expected>=3 and volleys.size()==expected and emitted.size()==2*expected,"Actual complete faster cadence witness "+route+str([seen,expected,volleys.size(),emitted.size()]))
		for n in range(1,volleys.size()):require_interval(volleys[n]-volleys[n-1],expected)
		for n in range(0,emitted.size()-1,2):
			check(is_equal_approx(emitted[n].time,emitted[n+1].time) and is_equal_approx(emitted[n+1].origin.x-emitted[n].origin.x,18.0),"Two source-visible lane bolts per volley")
		witnessed+=int(seen and expected>=3 and volleys.size()==expected and emitted.size()==2*expected);commits+=emitted.size()
		var outcome:=play_row(scene,i%2==1,scene.run.primary_tier,"careful",33000,false,false,false,true)
		check(outcome.clear and outcome.source_q==outcome.settled_q and outcome.seconds>=120 and scene._waves.return_reserve_completed(manifest.return_certificate),"Full actual Bullet sector, paid reserve and cadence witness")
		clears+=int(outcome.clear);routes+=1
		check(store.profile==before and ordinary.profile==untouched and not scene._victory_saved,"No test banking")
		print("V22 cadence live ",route," slot=",slot," wing_commits=",emitted.size()," clear=",outcome.clear," seconds=",outcome.seconds," q=",manifest.total_q)
		await close_scene(scene)
	print("V22 Hybrid cadence routes=%d wings=%d commits=%d clears=%d failures=%d"%[routes,witnessed,commits,clears,failures]);store.free();quit(int(failures>0))

func require_interval(value:float,number:int)->void:
	var expected:=2.4/float(number-1)
	check(absf(value-expected)<=.034,"Actual finite wing interval matches requested cadence")
