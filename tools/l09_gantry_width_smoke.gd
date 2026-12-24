extends "l02_encounter_lab_smoke.gd"
## Real Lab source guard/draw-scope contract + matched response diagnostic.
## A headless cue query is not proof of framebuffer visibility or reaction.
const SOURCE_SIGS:={19002:"c3373baafaba8a0e67bdde394676c9491dfc875125bf3b3b69a632b258a1a0a7",45002:"bb4a94751dca6773074e5eabfcd627dacaba2e621e3008b3a40b75f06a7ccfd7"}
const CASES:=[[19002,"preview",&"r19_gantry_rail"],[45002,"preview",&"r19_gantry_rail"],[19002,"cancel_before",&"r19_gantry_rail"],[19002,"cancel_after",&"r19_gantry_rail"],[19002,"unrelated",&"r19_approach_rail"]]

func observe(scene:Sortie,style:String)->Dictionary:
	var waves:=scene._waves;var ship:=scene._ship;var action:=scene.control_action(&"primary_fire")
	var wave:WaveDefinition=scene.encounter.waves[waves.wave_index]
	var rail:=wave.rails[0]
	var preview_t:=-1.0;var band_t:=-1.0;var active_t:=-1.0;var preview_ticks:=0;var overlap:=0;var safe:=0;var cancelled:=[-1.0];var committed:=[-1.0];var active_x:=0.0;var preview_edges:Array=[];var preview_escape:=0.0
	var controller:=func(_id,attack,commit,at):
		if attack!=rail.attack_id:return
		if commit:committed[0]=at
		else:cancelled[0]=at
	waves.controller_resolved.connect(controller)
	for tick in roundi(3.8*60):
		if scene._trial_finished or not scene.run.is_alive():break
		var time:=scene.run.elapsed_time;var pending:=waves.precommit_rail_width();var actual:=waves.current_rail()
		if pending!=null:
			preview_ticks+=1
			var activation=waves.activations[pending.attack_id];var owner=waves._member(activation.owner.id,time);var projector=waves.rail_projector(pending)
			check(pending==rail and actual==null and not activation.committed and not activation.resolved and activation.charging and not waves.rail_active(pending),"L09 exact pending draw-only resource, no committed state")
			check(owner!=null and owner.visibility>=1.0 and projector!=null and absf(projector.muzzle.x-(rail.left+rail.right)*.5)<.001,"L09 actual visible source and exact width")
			if preview_t<0.0:preview_t=time;preview_edges=[pending.left,pending.right];preview_escape=pending.escape_x
		if actual!=null:
			check(pending==null,"L09 no double warning after committed state")
			if band_t<0.0:band_t=time
			if waves.rail_active(actual) and active_t<0.0:active_t=time;active_x=ship.position.x
		if cancelled[0]>=0.0:check(pending==null and actual==null,"L09 no ghost after canceled charge")
		if style=="unrelated":check(pending==null,"L09 unrelated uncontrolled rail never gains pending preview")
		if time<1.6-.001 and style!="unrelated":check(pending==null,"L09 no precursor before physical charge")
		var target:=648.0 if rail.escape_x<360.0 else 72.0
		var fire:=false
		if style=="preview" and preview_t>=0.0 and time>=preview_t+.25-.0001:target=preview_escape
		if style=="unrelated":target=rail.escape_x
		if style in ["cancel_before","cancel_after"]:
			var owner=waves._member(&"r19_gantry_rail_lead",time)
			if owner!=null:
				target=owner.route.position_at(time-owner.started_at+maxf(0.0,ship.position.y-owner.position.y)/800.0).x
				fire=style=="cancel_before" or time>=.95
		if fire:Input.action_press(action)
		else:Input.action_release(action)
		var old_x:=ship.position.x
		steer(scene,target,true);scene._physics_process(STEP)
		var active:=waves.current_rail()
		if active!=null and waves.rail_active(active):
			if maxf(old_x,ship.position.x)+12.0>=active.left and minf(old_x,ship.position.x)-12.0<=active.right:overlap+=1
			else:safe+=1
	for key in [action,&"steer_left",&"steer_right"]:Input.action_release(key)
	var contacts:=scene.run.core_unshielded_contacts
	if style=="preview":
		check(is_equal_approx(preview_t,1.6) and preview_ticks==48 and preview_edges==[rail.left,rail.right] and is_equal_approx(preview_escape,rail.escape_x),"L09 exact width cue for 48 ticks from actual owner charge")
		check(is_equal_approx(committed[0],2.4) and is_equal_approx(band_t,2.4) and is_equal_approx(active_t,3.15),"L09 unchanged real commit and active timing")
		check(overlap==0 and safe==30 and contacts==0,"L09 matched delayed response clears all active ticks")
	elif style=="cancel_before":check(preview_ticks==0 and cancelled[0]>=0 and cancelled[0]<1.6 and band_t<0 and active_t<0,"L09 before-charge destruction suppresses preview and committed attack")
	elif style=="cancel_after":check(is_equal_approx(preview_t,1.6) and preview_ticks>0 and cancelled[0]>1.6 and cancelled[0]<2.4 and band_t<0 and active_t<0,"L09 canceled actual charge removes pending preview, no committed attack")
	else:check(preview_ticks==0 and band_t>=0 and active_t>=0,"L09 unrelated baseline rail still commits normally")
	var outcome:=fly_packet(scene,true,0) if not scene._trial_finished and scene.run.is_alive() else {"clear":waves.lab_packet_finished,"contacts":contacts}
	waves.controller_resolved.disconnect(controller)
	return {"preview_t":preview_t,"preview_ticks":preview_ticks,"edges":preview_edges,"escape":preview_escape,"band_t":band_t,"commit_t":committed[0],"active_t":active_t,"active_x":active_x,"cancel_t":cancelled[0],"overlap_ticks":overlap,"safe_ticks":safe,"observation_contacts":contacts,"outcome":outcome}

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	check(Scope.editor_requested(),"L09 private source scope")
	var live:=root.get_node("LocalProfile");var initial:Dictionary=live.profile.duplicate(true)
	var lab:=Lab.fresh();lab.set_meta("starfall_rc3_lab_strategy",true);var before:Dictionary=lab.profile.duplicate(true)
	var count:=0
	for c in CASES:
		var spec:=ELab.choose("Normal","dead_colony",int(c[0]),c[2])
		if spec.is_empty():check(false,"L09 actual source unavailable");quit(1);return
		var scene:=Lab.mount_encounter_spec(lab,8,Fit.current_draft(lab),spec) as Sortie
		if scene==null:check(false,"L09 actual Lab source unavailable");quit(1);return
		prep(scene);await process_frame
		check(ELab.matches(scene.private_strategy_manifest(),spec) and scene._waves.wave_index==spec.row.index,"L09 exact current strategy source")
		if c[2]==&"r19_gantry_rail":check(spec.signature==SOURCE_SIGS[c[0]] and spec.row=={"index":14,"wave":&"r19_gantry_rail","variant":"r19_gantry_rail","debit_q":50,"start_q":659,"end_q":709},"L09 same baseline source signature and receipt")
		var result:=observe(scene,c[1]);result.merge({"seed":c[0],"style":c[1],"wave":c[2],"source":spec.signature,"receipt":spec.row})
		var events:=scene._waves.budget.events()
		check(result.outcome.clear and scene._waves.validation_errors.is_empty() and not scene._victory_saved and scene._terminal==null and events.size()==2 and events[0].event=="commit" and events[1].event=="settle" and events[1].resolved_q==spec.row.end_q,"L09 unchanged paid clear without bank")
		print("L09 rail "+JSON.stringify(result));count+=1
		await close_scene(scene)
	check(lab.profile==before and live.profile==initial and not FileAccess.file_exists(lab.save_path),"L09 no save or career mutations")
	lab.free();print("L09 rail cases=%d failures=%d"%[count,failures]);quit(int(failures>0))
