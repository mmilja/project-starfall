# Read-only actual Normal campaign trace; same R16 pilot, starting roots,
# hardware and route carry logic as the already-qualified S19 native runs.
extends "s19_strategy_four_modes_smoke.gd"

func audit_actual(scene:Sortie,mouse:bool)->Dictionary:
	await quiet(scene)
	var waves:=scene._waves
	var strategy:=scene.private_strategy_manifest()
	var expected_revision:=19 if Scope.rc7_active() else 0
	check(strategy.get("base",{}).get("pressure_revision",0)==expected_revision,"Actual source revision")
	var records:Dictionary={};var pending:Dictionary={};var outcomes:Dictionary={}
	var mark:=func(serial:int,reason:String):
		if not records.has(serial) or outcomes.has(serial):
			check(false,"Missing/duplicate actor disposition %d %s"%[serial,reason]);return
		outcomes[serial]=reason;pending.erase(serial)
	var entered:=func(wave:int,actor):
		check(not records.has(actor.serial),"Unique actual entrant serial")
		records[actor.serial]={"wave":String(scene.encounter.waves[wave].id),"wave_index":wave,"source":String(actor.spawn.id),"model":String(actor.definition.model_key()),"hp":actor.max_health,"required":actor.required,"count_slot":"_count_" in String(actor.spawn.id)}
		pending[actor.serial]=actor
	var killed:=func(serial:int):mark.call(serial,"player_kill")
	var exited:=func(wave:int,source:StringName,_pos:Vector2):
		var candidates:Array=[]
		for serial in pending:
			if records[serial].wave_index==wave and records[serial].source==String(source):candidates.append(serial)
		check(candidates.size()==1,"Unique live authored exit source")
		if candidates.size()==1:mark.call(candidates[0],"route_exit")
	var clear_wave:=func(wave:int):
		for serial in pending.keys():
			if records[serial].wave_index!=wave:continue
			var actor=pending[serial]
			if actor.health==0 and not actor.spawn.demo_rail_panel_for.is_empty():mark.call(serial,"hostile_demo_panel_removed")
			elif actor.withdrawing() and waves._time+Run.TIME_EPSILON >= actor.withdraw_at+waves.WITHDRAW_SECONDS:mark.call(serial,"withdrawal_completed")
			else:mark.call(serial,"wave_clear_removal")
	var observe:=func(_scene,_tick):
		for serial in pending.keys():
			var actor=pending[serial]
			if actor in waves.live_enemies:continue
			if actor.health==0 and not actor.spawn.demo_rail_panel_for.is_empty():mark.call(serial,"hostile_demo_panel_removed")
			elif actor.withdrawing():mark.call(serial,"withdrawal_completed")
			else:mark.call(serial,"unclassified_removal")
	waves.enemy_entered.connect(entered);waves.enemy_defeated.connect(killed);waves.authored_enemy_exited.connect(exited);waves.wave_cleared.connect(clear_wave)
	for actor in waves.live_enemies:entered.call(waves.wave_index,actor)
	var row:=play_row(scene,mouse,scene.run.primary_tier,"careful",33000,false,false,false,false,&"",observe)
	observe.call(scene,0)
	waves.enemy_entered.disconnect(entered);waves.enemy_defeated.disconnect(killed);waves.authored_enemy_exited.disconnect(exited);waves.wave_cleared.disconnect(clear_wave)
	var totals:Dictionary={};var by_wave:Dictionary={};var by_model:Dictionary={};var by_origin:Dictionary={}
	for serial in records:
		var record:Dictionary=records[serial]
		var result:String=outcomes.get(serial,"still_live")
		totals[result]=int(totals.get(result,0))+1
		var wave:Dictionary=by_wave.get(record.wave,{})
		wave[result]=int(wave.get(result,0))+1;by_wave[record.wave]=wave
		var model:Dictionary=by_model.get(record.model,{})
		model[result]=int(model.get(result,0))+1;by_model[record.model]=model
		var origin:="added_count_slot" if record.count_slot else "other"
		var origin_totals:Dictionary=by_origin.get(origin,{})
		origin_totals[result]=int(origin_totals.get(result,0))+1;by_origin[origin]=origin_totals
	var authored:=0
	for w in strategy.encounter.waves:
		if w.terminal_encounter==null:authored+=w.spawns.size()
	check(outcomes.size()==records.size() and not totals.has("unclassified_removal") and not totals.has("still_live"),"Complete actor conservation")
	check(row.kill_count==int(totals.get("player_kill",0)),"Matched R16 lethal event count")
	check(row.source_q==strategy.total_q and row.source_q==row.settled_q and scene._waves.return_reserve_completed(strategy.return_certificate),"Actual paid source and settlement")
	print("ARRIVAL AUDIT "+JSON.stringify({"route":row.route,"revision":expected_revision,"seed":row.seed,"authored":authored,"realized":records.size(),"dispositions":totals,"by_wave":by_wave,"by_model":by_model,"by_origin":by_origin,"rank":row.rank,"end_tier":row.end_tier,"seconds":row.seconds,"preboss":row.preboss,"boss_seconds":row.boss_seconds,"source_q":row.source_q,"kill_count":row.kill_count,"clear":row.clear}))
	return row

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	var live:=root.get_node("LocalProfile");var untouched:Dictionary=live.profile.duplicate(true)
	DirAccess.make_dir_recursive_absolute(Scope.campaign_path().get_base_dir())
	var store:=fresh(Scope.campaign_path());set_integrated(store);store.set_meta("starfall_rc2_paced_expert",true);store.set_meta("starfall_rc3_rank_carry",true);store.set_meta("starfall_rc3_strategy",true)
	var menu:=await title_for(store)
	menu.options.get_node("StartNormalRouteQualification").pressed.emit();await scene_changed
	var session:Session=current_scene._normal_campaign
	var rows:Array=[]
	var Carry=preload("res://profile/campaign_rank_carry.gd")
	for i in Session.CHAIN.size():
		var route:String=Session.CHAIN[i]
		session._diagnostic_seed=Seed.derive("%032x"%(1501+i),Seed.NORMAL)
		current_scene.options.get_node("LaunchLiveRoute").pressed.emit();await scene_changed
		var scene:=current_scene as Sortie;await quiet(scene)
		check(proof(scene,Dynamic.NormalRecipes[route]) and scene._normal_campaign==session and scene.run.primary_tier_cap==20,"Actual campaign route "+route)
		var expected:int=Carry.NORMAL_BASE[i] if i==0 else maxi(Carry.NORMAL_BASE[i],int(rows.back().end_tier))
		check(scene.run.primary_tier==expected and scene.run.passive_shields==0,"Exact incoming tier")
		var row:=await audit_actual(scene,i%2==1)
		check(row.clear and scene._victory_saved,"Actual Normal clear and save "+route)
		if not scene._victory_saved:quit(1);return
		rows.append(row)
		if i<5:scene.get_node("%NextSector").pressed.emit();await scene_changed
	check(session.attest_live_completion(store).get("qualification")==Session.RC2_RECORD_CLASS and live.profile==untouched,"Isolated complete campaign")
	print("ARRIVAL AUDIT COMPLETE stages=",rows.size()," failures=",failures)
	await close_scene(current_scene);store.free();await process_frame;await process_frame;quit(int(failures>0))
